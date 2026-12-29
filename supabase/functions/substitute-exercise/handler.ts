import { UNAUTHENTICATED_ERROR } from '../_shared/auth.ts';
import { isAvoided } from '../generate-plan/domain/exerciseName.ts';
import { parseWithResult } from '../generate-plan/domain/result.ts';
import { SubstituteOutputSchema, SubstituteRequestSchema } from './domain/substituteRequest.ts';
import { SUBSTITUTE_OUTPUT_SPEC } from './outputSpec.ts';
import { buildPainRetryPrompt, buildSubstitutePrompt } from './prompt.ts';
import { logInvocation } from './logger.ts';

import type { AiClient } from '../generate-plan/aiClient.ts';
import type { Exercise } from '../generate-plan/domain/plan.ts';
import type { EntitlementGateway } from '../generate-plan/handler.ts';

/**
 * Troca de um exercício por uma alternativa sugerida pela IA, só para
 * premium. Lógica pura em relação a HTTP, no mesmo molde de `adjust-plan`:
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

export interface SubstituteExerciseResponseBody {
  /** O novo exercício, na mesma posição (`order`) do original. */
  exercise: Exercise;
  meta: { retries: number; latencyMs: number };
}

export type SubstituteExerciseResult =
  | { status: 200; body: SubstituteExerciseResponseBody }
  | { status: 400; body: { error: string } }
  | { status: 401; body: { error: string } }
  | { status: 403; body: { error: string } }
  | { status: 502; body: { error: string } };

function normalize(name: string): string {
  return name.trim().toLocaleLowerCase('pt-BR');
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
  const proibidos = new Set([request.exercise.name, ...request.otherExercises].map(normalize));

  for (let attempt = 0; attempt < totalAttempts; attempt += 1) {
    try {
      const raw = await deps.aiClient.generateStructured(prompt, SUBSTITUTE_OUTPUT_SPEC);
      const parsed = parseWithResult(SubstituteOutputSchema, raw);
      if (parsed.success && isAvoided(parsed.data.name, parsed.data.avoid)) {
        prompt = buildPainRetryPrompt(basePrompt, parsed.data.name);
        continue;
      }
      // Sugerir o mesmo exercício (ou um que já está no dia) não é uma troca.
      if (parsed.success && !proibidos.has(normalize(parsed.data.name))) {
        const latencyMs = Math.round(clock() - start);
        logInvocation({
          event: 'substitute_exercise_invocation',
          latencyMs,
          retries: attempt,
          success: true,
        });
        return {
          status: 200,
          body: {
            exercise: {
              order: request.exercise.order,
              name: parsed.data.name,
              sets: parsed.data.sets,
              reps: parsed.data.reps,
              loadKg: parsed.data.loadKg,
              restSeconds: parsed.data.restSeconds ?? null,
              notes: parsed.data.notes ?? null,
            },
            meta: { retries: attempt, latencyMs },
          },
        };
      }
    } catch {
      // Erro de rede/HTTP/timeout conta como tentativa inválida, igual às outras functions.
    }
  }

  return fail(
    502,
    'Não conseguimos sugerir uma alternativa agora. Tente de novo em instantes.',
    'retries esgotados sem uma alternativa válida',
    totalAttempts - 1,
  );
}
