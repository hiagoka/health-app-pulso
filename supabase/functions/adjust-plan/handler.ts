import { UNAUTHENTICATED_ERROR } from '../_shared/auth.ts';
import { parseWithResult } from '../generate-plan/domain/result.ts';
import { AdjustRequestSchema } from './domain/adjustRequest.ts';
import {
  FEEDBACK_OUTPUT_SPEC,
  FeedbackReadingSchema,
  isAvoided,
  mentionsPain,
  normalizeName,
  reportsPain,
} from './domain/feedbackReading.ts';
import { adjustDays } from './domain/progression.ts';
import { buildFeedbackPrompt, buildRetryPrompt } from './prompt.ts';
import { logInvocation } from './logger.ts';

import type { AiClient } from '../generate-plan/aiClient.ts';
import type { EntitlementGateway } from '../generate-plan/handler.ts';
import type { TrainingPlan } from '../generate-plan/domain/plan.ts';
import type { FeedbackReading } from './domain/feedbackReading.ts';

/**
 * Ajuste semanal do plano, só para premium. A IA interpreta o feedback e
 * `domain/progression.ts` calcula as mudanças. Lógica pura em relação a HTTP,
 * no mesmo molde de `generate-plan/handler.ts`: `index.ts` é a única camada
 * que conhece `Deno.serve`/CORS.
 */
export interface AdjustPlanDeps {
  aiClient: AiClient;
  /** Só a leitura: o ajuste não consome nem marca nada em `entitlements`. */
  entitlement: Pick<EntitlementGateway, 'get'>;
  /** Máximo de retries APÓS a 1ª tentativa. Default 2 (até 3 tentativas no total). */
  maxRetries?: number;
  now?: () => Date;
  clock?: () => number;
}

export interface AdjustPlanResponseBody {
  plan: TrainingPlan;
  meta: {
    /** true quando não deu para ler o feedback e o plano devolvido é o atual, sem mudanças. */
    fallbackUsed: boolean;
    /** O usuário falou de dor, mesmo que nenhum exercício tenha sido pausado. */
    painReported: boolean;
    /** Há dor, mas não se sabe onde: o plano volta sem mudanças e o app pergunta. */
    painAreaMissing: boolean;
    retries: number;
    latencyMs: number;
  };
}

export type AdjustPlanResult =
  | { status: 200; body: AdjustPlanResponseBody }
  | { status: 400; body: { error: string } }
  | { status: 401; body: { error: string } }
  | { status: 403; body: { error: string } };

/** Cabeçalho espelhando `meta.fallbackUsed`, exposto via CORS em index.ts. */
export const FALLBACK_HEADER = 'x-adjust-plan-fallback';

export async function handleAdjustPlan(
  rawBody: unknown,
  userId: string | null,
  deps: AdjustPlanDeps,
): Promise<AdjustPlanResult> {
  const clock = deps.clock ?? (() => performance.now());
  const now = deps.now ?? (() => new Date());
  const maxRetries = deps.maxRetries ?? 2;
  const totalAttempts = maxRetries + 1;

  const start = clock();

  function reject(status: 400 | 401 | 403, error: string, logReason: string): AdjustPlanResult {
    logInvocation({
      event: 'adjust_plan_invocation',
      latencyMs: Math.round(clock() - start),
      retries: 0,
      fallbackUsed: false,
      success: false,
      errorReason: logReason,
    });
    return { status, body: { error } };
  }

  if (!userId) {
    return reject(401, UNAUTHENTICATED_ERROR, 'login ausente ou inválido');
  }

  const requestResult = parseWithResult(AdjustRequestSchema, rawBody);
  if (!requestResult.success) {
    return reject(400, requestResult.error, `payload inválido: ${requestResult.error}`);
  }
  const request = requestResult.data;

  const entitlement = await deps.entitlement.get(userId);
  if (entitlement?.isPremium !== true) {
    return reject(
      403,
      'O ajuste semanal do plano é um recurso do Pulso Premium.',
      'usuário não é premium',
    );
  }

  const current = request.plan;
  const feedback = request.feedback ? request.feedback : null;

  // Sem feedback não há o que interpretar: o ajuste sai só das regras.
  let reading: FeedbackReading | null = null;
  let attemptsUsed = 0;

  if (feedback !== null) {
    const prompt = buildFeedbackPrompt(request, feedback);
    let problem: string | null = null;
    while (reading === null && attemptsUsed < totalAttempts) {
      attemptsUsed += 1;
      try {
        const raw = await deps.aiClient.generateStructured(
          problem === null ? prompt : buildRetryPrompt(prompt, problem),
          FEEDBACK_OUTPUT_SPEC,
        );
        const parsed = parseWithResult(FeedbackReadingSchema, raw);
        if (!parsed.success || !pointsToPlan(parsed.data, current)) continue;
        // Com dor não há troca nenhuma, então não há o que conferir.
        const pain = mentionsPain(feedback) || reportsPain(parsed.data);
        problem = pain ? null : findSwapProblem(parsed.data, current);
        if (problem === null) reading = parsed.data;
      } catch {
        // Erro de rede/HTTP/timeout conta como tentativa inválida, igual ao generate-plan.
      }
    }
  }

  // Com um feedback que não deu para ler, ajustar só pelos números poderia
  // subir a carga de quem relatou dor. Nesse caso, nada muda.
  const fallbackUsed = feedback !== null && reading === null;
  const retries = Math.max(0, attemptsUsed - 1);
  const painReported = (feedback !== null && mentionsPain(feedback)) ||
    (reading !== null && reportsPain(reading));

  const painAreaMissing = reading !== null && lacksPainArea(reading, current);

  const plan: TrainingPlan = fallbackUsed || painAreaMissing ? current : {
    ...current,
    version: current.version + 1,
    status: 'active',
    generatedAt: now().toISOString(),
    days: adjustDays(current, request.summary, reading, painReported, {
      pesoKg: request.pesoKg,
      historico: request.historico,
    }),
  };

  const latencyMs = Math.round(clock() - start);

  logInvocation({
    event: 'adjust_plan_invocation',
    latencyMs,
    retries,
    fallbackUsed,
    success: true,
  });

  return {
    status: 200,
    body: { plan, meta: { fallbackUsed, painReported, painAreaMissing, retries, latencyMs } },
  };
}

/** Um exercício que não está no plano indica que a IA se perdeu. */
function pointsToPlan(reading: FeedbackReading, plan: TrainingPlan): boolean {
  return reading.exercises.every((noted) =>
    plan.days.some((day) =>
      day.dayIndex === noted.dayIndex && day.exercises.some((e) => e.order === noted.order)
    )
  );
}

/**
 * "Estou com dor", sem a parte do corpo nem o exercício. Sem saber onde, a IA
 * não aponta nada ou aponta o plano inteiro.
 */
function lacksPainArea(reading: FeedbackReading, plan: TrainingPlan): boolean {
  if (!reportsPain(reading) || reading.painArea) return false;
  const active = plan.days.flatMap((day) =>
    day.exercises.filter((e) => !e.paused).map((e) => `${day.dayIndex}-${e.order}`)
  );
  const hurting = new Set(
    reading.exercises.filter((e) => e.feeling === 'dor').map((e) => `${e.dayIndex}-${e.order}`),
  );
  const count = active.filter((key) => hurting.has(key)).length;
  return count === 0 || (count === active.length && count > 1);
}

/**
 * Quem diz que não gosta de supino não quer outro supino: todo exercício
 * rejeitado precisa de um substituto que não seja do mesmo movimento nem já
 * esteja no plano (a IA às vezes copia um exercício de outro dia, de outro
 * músculo). Devolve tudo o que está errado, para a IA corrigir de uma
 * vez, ou `null`.
 */
function findSwapProblem(reading: FeedbackReading, plan: TrainingPlan): string | null {
  const problems: string[] = [];
  const planned = plan.days.flatMap((day) => day.exercises.map((e) => e.name));
  const names = new Set(planned.map(normalizeName));
  for (const day of plan.days) {
    for (const exercise of day.exercises) {
      if (exercise.paused) continue;
      const rejected = isAvoided(exercise.name, reading.avoid);
      const swap = reading.exercises.find(
        (e) => e.dayIndex === day.dayIndex && e.order === exercise.order,
      )?.swapFor;
      const where = `"${exercise.name}" (dayIndex ${day.dayIndex}, order ${exercise.order})`;
      if (!swap) {
        if (rejected) problems.push(`faltou o "swapFor" de ${where}`);
        continue;
      }
      if (isAvoided(swap, reading.strains)) {
        problems.push(`"${swap}", no lugar de ${where}, força o lugar com dor do perfil`);
      } else if (isAvoided(swap, reading.avoid)) {
        problems.push(`"${swap}", no lugar de ${where}, é um movimento que o usuário não quer`);
      } else if (rejected && names.has(normalizeName(swap))) {
        problems.push(`"${swap}", no lugar de ${where}, já está no plano ou em outra troca`);
      }
      names.add(normalizeName(swap));
    }
  }
  if (problems.length === 0) return null;
  return `${problems.join('; ')}. Já estão no plano e não servem: ${planned.join(', ')}`;
}
