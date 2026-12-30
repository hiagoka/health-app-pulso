import { UNAUTHENTICATED_ERROR } from '../_shared/auth.ts';
import { isAvoided, normalizeName } from '../generate-plan/domain/exerciseName.ts';
import { toGymLoad } from '../generate-plan/domain/gymLoad.ts';
import { normalizeReps } from '../generate-plan/domain/planQuality.ts';
import { startingLoadLimit } from '../generate-plan/domain/startingLoad.ts';
import { parseWithResult } from '../generate-plan/domain/result.ts';
import {
  LooseSubstituteOutputSchema,
  MAX_PER_MOVEMENT,
  OPTIONS_SHOWN,
  SubstituteOptionSchema,
  SubstituteRequestSchema,
} from './domain/substituteRequest.ts';
import { SUBSTITUTE_OUTPUT_SPEC } from './outputSpec.ts';
import { buildSubstitutePrompt, buildSwapRetryPrompt } from './prompt.ts';
import { logInvocation } from './logger.ts';

import type { AiClient } from '../generate-plan/aiClient.ts';
import type { Exercise } from '../generate-plan/domain/plan.ts';
import type { Musculo } from '../generate-plan/domain/planQuality.ts';
import type { SubstituteOption } from './domain/substituteRequest.ts';
import type { EntitlementGateway } from '../generate-plan/handler.ts';

/**
 * Opções da IA para trocar um exercício, só para premium. Quem escolhe é o
 * usuário. Lógica pura em relação a HTTP, no mesmo molde de `adjust-plan`:
 * `index.ts` é a única camada que conhece `Deno.serve`/CORS.
 */
export interface SubstituteExerciseDeps {
  aiClient: AiClient;
  /** Só a leitura: a troca não consome nem marca nada em `entitlements`. */
  entitlement: Pick<EntitlementGateway, 'get'>;
  /** Máximo de retries APÓS a 1ª tentativa. Default 2 (até 3 tentativas no total). */
  maxRetries?: number;
  clock?: () => number;
}

/** Um exercício para o app, com o músculo quando ele não é o do original. */
export type SwapOption = Exercise & { otherMuscle?: Musculo };

export interface SubstituteExerciseResponseBody {
  /** De 1 a `OPTIONS_SHOWN` exercícios, na mesma posição (`order`) do original. */
  options: SwapOption[];
  /** A primeira opção, para as versões do app de antes de haver escolha. */
  exercise: Exercise;
  meta: { retries: number; latencyMs: number };
}

export type SubstituteExerciseResult =
  | { status: 200; body: SubstituteExerciseResponseBody }
  | { status: 400; body: { error: string } }
  | { status: 401; body: { error: string } }
  | { status: 403; body: { error: string } }
  | { status: 502; body: { error: string } };

/** Com alguma opção na mão, só vale pedir mais dentro deste tempo. */
const COMPLETE_WITHIN_MS = 10_000;

/**
 * As opções a mostrar. Primeiro as do mesmo músculo; com duas ou mais delas, as
 * de outro nem entram. Depois, uma de cada movimento antes das variações. Dentro
 * disso vale a ordem da IA, que põe as mais indicadas na frente.
 */
function pickOptions(found: SubstituteOption[], muscle: Musculo | undefined): SubstituteOption[] {
  const perMovement = new Map<string, number>();
  const ranked = found.map((option) => {
    const movement = normalizeName(option.movement ?? option.name);
    const round = perMovement.get(movement) ?? 0;
    perMovement.set(movement, round + 1);
    return { option, round, other: isOtherMuscle(option, muscle) ? 1 : 0 };
  }).filter(({ round }) => round < MAX_PER_MOVEMENT);
  const same = ranked.filter(({ other }) => other === 0);
  return (same.length >= 2 ? same : ranked)
    .sort((a, b) => a.other - b.other || a.round - b.round)
    .slice(0, OPTIONS_SHOWN)
    .map(({ option }) => option);
}

function isOtherMuscle(option: SubstituteOption, muscle: Musculo | undefined): boolean {
  return muscle !== undefined && option.muscle !== undefined && option.muscle !== muscle;
}

export async function handleSubstituteExercise(
  rawBody: unknown,
  userId: string | null,
  deps: SubstituteExerciseDeps,
): Promise<SubstituteExerciseResult> {
  const clock = deps.clock ?? (() => performance.now());
  const maxRetries = deps.maxRetries ?? 2;
  const totalAttempts = maxRetries + 1;

  const start = clock();

  function fail(
    status: 400 | 401 | 403 | 502,
    error: string,
    logReason: string,
    retries = 0,
  ): SubstituteExerciseResult {
    logInvocation({
      event: 'substitute_exercise_invocation',
      latencyMs: Math.round(clock() - start),
      retries,
      success: false,
      errorReason: logReason,
    });
    return { status, body: { error } };
  }

  if (!userId) {
    return fail(401, UNAUTHENTICATED_ERROR, 'login ausente ou inválido');
  }

  const requestResult = parseWithResult(SubstituteRequestSchema, rawBody);
  if (!requestResult.success) {
    return fail(400, requestResult.error, `payload inválido: ${requestResult.error}`);
  }
  const request = requestResult.data;

  const entitlement = await deps.entitlement.get(userId);
  if (entitlement?.isPremium !== true) {
    return fail(
      403,
      'Substituir exercícios com IA é um recurso do Pulso Premium.',
      'usuário não é premium',
    );
  }

  const basePrompt = buildSubstitutePrompt(request);
  let prompt = basePrompt;
  /** O original, o que já está no dia, o que o usuário já viu e as próprias opções. */
  const taken = new Set(
    [request.exercise.name, ...request.otherExercises, ...(request.seen ?? [])].map(normalizeName),
  );
  const avoid: string[] = [];
  const painful: string[] = [];
  let found: SubstituteOption[] = [];
  let muscle: Musculo | undefined;
  let attemptsUsed = 0;

  for (let attempt = 0; attempt < totalAttempts; attempt += 1) {
    attemptsUsed = attempt + 1;
    try {
      const raw = await deps.aiClient.generateStructured(prompt, SUBSTITUTE_OUTPUT_SPEC);
      const parsed = parseWithResult(LooseSubstituteOutputSchema, raw);
      if (parsed.success) {
        avoid.push(...(parsed.data.avoid ?? []));
        muscle ??= parsed.data.muscle;
        // A lista do que evitar pode ter crescido desde a tentativa anterior.
        found = found.filter((option) => !isAvoided(option.name, avoid));
        for (const candidate of parsed.data.options) {
          const option = parseWithResult(SubstituteOptionSchema, candidate);
          if (!option.success) continue;
          if (isAvoided(option.data.name, avoid)) {
            painful.push(option.data.name);
            continue;
          }
          const name = normalizeName(option.data.name);
          if (taken.has(name)) continue;
          taken.add(name);
          found.push(option.data);
        }
        prompt = buildSwapRetryPrompt(basePrompt, painful, found.map((option) => option.name));
      }
    } catch {
      // Erro de rede/HTTP/timeout conta como tentativa inválida, igual às outras functions.
    }
    if (pickOptions(found, muscle).length >= OPTIONS_SHOWN) break;
    if (found.length > 0 && clock() - start > COMPLETE_WITHIN_MS) break;
  }

  if (found.length > 0) {
    const latencyMs = Math.round(clock() - start);
    const retries = attemptsUsed - 1;
    const profile = { nivel: request.level, pesoKg: request.pesoKg, historico: request.historico };
    let loadsLowered = 0;
    const options = pickOptions(found, muscle).map((option): SwapOption => {
      const asked = toGymLoad(option.loadKg);
      const loadKg = Math.min(
        asked,
        startingLoadLimit(option.name, option.reps, profile) ?? Infinity,
      );
      if (loadKg < asked) loadsLowered += 1;
      return {
        order: request.exercise.order,
        name: option.name,
        sets: option.sets,
        reps: normalizeReps(option.name, option.reps),
        loadKg,
        restSeconds: option.restSeconds ?? null,
        notes: option.notes ?? null,
        ...(isOtherMuscle(option, muscle) && { otherMuscle: option.muscle }),
      };
    });
    logInvocation({
      event: 'substitute_exercise_invocation',
      latencyMs,
      retries,
      success: true,
      ...(loadsLowered > 0 && { loadsLowered }),
    });
    return {
      status: 200,
      body: { options, exercise: options[0]!, meta: { retries, latencyMs } },
    };
  }

  return fail(
    502,
    'Não conseguimos sugerir uma alternativa agora. Tente de novo em instantes.',
    'retries esgotados sem uma alternativa válida',
    totalAttempts - 1,
  );
}
