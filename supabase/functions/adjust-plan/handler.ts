import { parseAiPlan } from '../generate-plan/domain/aiPlanResponse.ts';
import { parseWithResult } from '../generate-plan/domain/result.ts';
import { AdjustRequestSchema } from './domain/adjustRequest.ts';
import { buildAdjustPrompt } from './prompt.ts';
import { logInvocation } from './logger.ts';

import type { AiClient } from '../generate-plan/aiClient.ts';
import type { EntitlementGateway } from '../generate-plan/handler.ts';
import type { TrainingPlan } from '../generate-plan/domain/plan.ts';

/**
 * Ajuste semanal do plano, só para premium. Lógica pura em relação a HTTP,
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
    /** true quando os retries se esgotaram e o plano devolvido é o atual, sem mudanças. */
    fallbackUsed: boolean;
    retries: number;
    latencyMs: number;
  };
}

export type AdjustPlanResult =
  | { status: 200; body: AdjustPlanResponseBody }
  | { status: 400; body: { error: string } }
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

  function reject(status: 400 | 403, error: string, logReason: string): AdjustPlanResult {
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
    return reject(400, 'Header x-pulso-user-id ausente.', 'header x-pulso-user-id ausente');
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

  const prompt = buildAdjustPrompt(request);
  const current = request.plan;

  let adjusted: TrainingPlan | undefined;
  let attemptsUsed = 0;

  for (let attempt = 0; attempt < totalAttempts; attempt += 1) {
    attemptsUsed = attempt + 1;
    try {
      const raw = await deps.aiClient.generatePlan(prompt);
      const parsed = parseAiPlan(raw);
      // Um ajuste não pode mudar a quantidade de dias: o app e o histórico de
      // sessões referenciam os treinos por `dayIndex`.
      if (parsed.success && parsed.data.days.length === current.days.length) {
        adjusted = parsed.data;
        break;
      }
    } catch {
      // Erro de rede/HTTP/timeout conta como tentativa inválida, igual ao generate-plan.
    }
  }

  const fallbackUsed = adjusted === undefined;
  const retries = fallbackUsed ? totalAttempts - 1 : attemptsUsed - 1;

  const plan: TrainingPlan = adjusted
    ? {
      ...adjusted,
      version: current.version + 1,
      status: 'active',
      generatedAt: now().toISOString(),
      // Perfil não muda num ajuste, mesmo que a IA devolva outro valor.
      goal: current.goal,
      level: current.level,
      daysPerWeek: current.daysPerWeek,
    }
    : current;

  const latencyMs = Math.round(clock() - start);

  logInvocation({
    event: 'adjust_plan_invocation',
    latencyMs,
    retries,
    fallbackUsed,
    success: true,
  });

  return { status: 200, body: { plan, meta: { fallbackUsed, retries, latencyMs } } };
}
