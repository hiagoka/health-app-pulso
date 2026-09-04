import { OnboardingSchema } from '../../../src/domain/onboarding.ts';
import { parseWithResult } from '../../../src/domain/result.ts';
import { parseAiPlan } from '../../../src/domain/aiPlanResponse.ts';
import { buildPrompt } from './prompt.ts';
import { buildFallbackPlan } from './fallbackPlan.ts';
import { logInvocation } from './logger.ts';

import type { TrainingPlan } from '../../../src/domain/plan.ts';
import type { AiClient } from './aiClient.ts';

/**
 * Lógica de negócio da função — pura em relação a HTTP (recebe o body já
 * desserializado, devolve status + body). `index.ts` é a única camada que
 * conhece `Deno.serve`/CORS; isto aqui é o que o teste de contrato exercita
 * diretamente, sem subir servidor.
 */
export interface GeneratePlanDeps {
  /** Injetado: `AnthropicAiClient` em produção, `FakeAiClient` em teste. */
  aiClient: AiClient;
  /** Máximo de retries APÓS a 1ª tentativa. Default 2 (até 3 tentativas no total — premissa 6 do planejamento.md). */
  maxRetries?: number;
  /** Relógio de parede, injetável para testes determinísticos. Default `() => new Date()`. */
  now?: () => Date;
  /** Relógio monotônico p/ medir latência, injetável para testes determinísticos. Default `performance.now`. */
  clock?: () => number;
}

export interface GeneratePlanResponseBody {
  plan: TrainingPlan;
  meta: {
    /** true quando os retries se esgotaram e o plano devolvido é o fixture fixo (premissa 6). */
    fallbackUsed: boolean;
    retries: number;
    latencyMs: number;
  };
}

export type GeneratePlanResult =
  | { status: 200; body: GeneratePlanResponseBody }
  | { status: 400; body: { error: string } };

/** Cabeçalho espelhando `meta.fallbackUsed`, exposto via CORS em index.ts. */
export const FALLBACK_HEADER = 'x-generate-plan-fallback';

export async function handleGeneratePlan(
  rawBody: unknown,
  deps: GeneratePlanDeps,
): Promise<GeneratePlanResult> {
  const clock = deps.clock ?? (() => performance.now());
  const now = deps.now ?? (() => new Date());
  const maxRetries = deps.maxRetries ?? 2;
  const totalAttempts = maxRetries + 1;

  const start = clock();

  const onboardingResult = parseWithResult(OnboardingSchema, rawBody);
  if (!onboardingResult.success) {
    logInvocation({
      event: 'generate_plan_invocation',
      latencyMs: Math.round(clock() - start),
      retries: 0,
      fallbackUsed: false,
      success: false,
      errorReason: `payload de onboarding inválido: ${onboardingResult.error}`,
    });
    return { status: 400, body: { error: onboardingResult.error } };
  }

  const prompt = buildPrompt(onboardingResult.data);

  let plan: TrainingPlan | undefined;
  let attemptsUsed = 0;

  for (let attempt = 0; attempt < totalAttempts; attempt += 1) {
    attemptsUsed = attempt + 1;
    try {
      const raw = await deps.aiClient.generatePlan(prompt);
      const parsed = parseAiPlan(raw);
      if (parsed.success) {
        plan = parsed.data;
        break;
      }
    } catch {
      // Erro de rede/HTTP/timeout da chamada de IA conta como tentativa
      // inválida, igual a uma resposta que falhou o schema — segue pro retry.
    }
  }

  const fallbackUsed = plan === undefined;
  const retries = fallbackUsed ? totalAttempts - 1 : attemptsUsed - 1;

  if (!plan) {
    plan = buildFallbackPlan(now);
  }

  const latencyMs = Math.round(clock() - start);

  logInvocation({
    event: 'generate_plan_invocation',
    latencyMs,
    retries,
    fallbackUsed,
    success: true,
  });

  return {
    status: 200,
    body: { plan, meta: { fallbackUsed, retries, latencyMs } },
  };
}
