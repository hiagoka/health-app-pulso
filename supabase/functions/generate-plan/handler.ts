import { UNAUTHENTICATED_ERROR } from '../_shared/auth.ts';
import { OnboardingSchema } from './domain/onboarding.ts';
import { parseWithResult } from './domain/result.ts';
import { AiPlanResponseSchema, parseAiPlan } from './domain/aiPlanResponse.ts';
import { findPainProblems, skippedMuscles, withoutPainful } from './domain/pain.ts';
import { findPlanProblems } from './domain/planQuality.ts';
import { withSafeStartingLoads } from './domain/startingLoad.ts';
import { buildPrompt, buildRetryPrompt } from './prompt.ts';
import { buildFallbackPlan } from './fallbackPlan.ts';
import { logInvocation } from './logger.ts';

import type { TrainingPlan } from './domain/plan.ts';
import type { AiClient } from './aiClient.ts';

/**
 * Status de assinatura de um usuário, visto do Postgres (tabela
 * `entitlements`, alimentada pelo webhook `revenuecat-webhook`).
 * `freeGenerationUsedAt` é preenchido por esta própria função na primeira
 * geração bem-sucedida de um usuário free — `null` quando a tabela não tem
 * linha nenhuma pra esse usuário ainda (nunca gerou, nunca comprou).
 */
export interface EntitlementRecord {
  /** Já considera o vencimento, ver `premium.ts`. */
  isPremium: boolean;
  freeGenerationUsedAt: string | null;
}

/**
 * Fronteira com a tabela `entitlements`. `index.ts` injeta a implementação
 * real sobre o Postgres (service role); os testes injetam um fake em
 * memória — ver `entitlementGateway.fake.ts`.
 */
export interface EntitlementGateway {
  /** `null` quando o usuário nunca apareceu na tabela. */
  get(userId: string): Promise<EntitlementRecord | null>;
  /**
   * Guarda o plano da geração grátis e marca a geração como usada, numa única
   * gravação: ou as duas coisas acontecem, ou nenhuma. Chamado só depois de
   * uma geração bem-sucedida de um usuário free.
   */
  saveFreePlan(userId: string, plan: TrainingPlan): Promise<void>;
  /** O plano guardado por `saveFreePlan`, ou `null` se não houver um válido. */
  getFreePlan(userId: string): Promise<TrainingPlan | null>;
}

/**
 * Lógica de negócio da função — pura em relação a HTTP (recebe o body já
 * desserializado, devolve status + body). `index.ts` é a única camada que
 * conhece `Deno.serve`/CORS; isto aqui é o que o teste de contrato exercita
 * diretamente, sem subir servidor.
 */
export interface GeneratePlanDeps {
  /** Injetado: `AnthropicAiClient` em produção, `FakeAiClient` em teste. */
  aiClient: AiClient;
  entitlement: EntitlementGateway;
  /** Máximo de retries APÓS a 1ª tentativa. Default 2 (até 3 tentativas no total). */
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
    /** true quando o plano é o da geração grátis já usada, e não um feito para este pedido. */
    savedPlanReturned: boolean;
    retries: number;
    latencyMs: number;
  };
}

export type GeneratePlanResult =
  | { status: 200; body: GeneratePlanResponseBody }
  | { status: 400; body: { error: string } }
  | { status: 401; body: { error: string } }
  | { status: 403; body: { error: string } };

/** Cabeçalho espelhando `meta.fallbackUsed`, exposto via CORS em index.ts. */
export const FALLBACK_HEADER = 'x-generate-plan-fallback';

/**
 * Com um plano utilizável na mão, só vale pedir outro melhor dentro deste
 * tempo: o app desiste da resposta em 60 s.
 */
const IMPROVE_WITHIN_MS = 25_000;

export async function handleGeneratePlan(
  rawBody: unknown,
  userId: string | null,
  deps: GeneratePlanDeps,
): Promise<GeneratePlanResult> {
  const clock = deps.clock ?? (() => performance.now());
  const now = deps.now ?? (() => new Date());
  const maxRetries = deps.maxRetries ?? 2;
  const totalAttempts = maxRetries + 1;

  const start = clock();

  if (!userId) {
    logInvocation({
      event: 'generate_plan_invocation',
      latencyMs: Math.round(clock() - start),
      retries: 0,
      fallbackUsed: false,
      success: false,
      errorReason: 'login ausente ou inválido',
    });
    return { status: 401, body: { error: UNAUTHENTICATED_ERROR } };
  }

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

  const entitlement = await deps.entitlement.get(userId);
  const isPremium = entitlement?.isPremium === true;
  const freeGenerationJaUsada = entitlement?.freeGenerationUsedAt != null;

  if (!isPremium && freeGenerationJaUsada) {
    // A resposta da primeira geração pode não ter chegado ao app: devolve o
    // mesmo plano, sem chamar a IA de novo.
    let saved: TrainingPlan | null = null;
    let readError: string | undefined;
    try {
      saved = await deps.entitlement.getFreePlan(userId);
    } catch (error) {
      // Sem conseguir ler, vale a regra de quem não tem plano guardado.
      readError = error instanceof Error ? error.message : String(error);
    }
    if (saved) {
      const latencyMs = Math.round(clock() - start);
      logInvocation({
        event: 'generate_plan_invocation',
        latencyMs,
        retries: 0,
        fallbackUsed: false,
        success: true,
        savedPlanReturned: true,
      });
      return {
        status: 200,
        body: {
          // Pode ter sido guardado antes de existir um teto de carga.
          plan: withSafeStartingLoads(saved, onboardingResult.data).plan,
          meta: { fallbackUsed: false, savedPlanReturned: true, retries: 0, latencyMs },
        },
      };
    }

    logInvocation({
      event: 'generate_plan_invocation',
      latencyMs: Math.round(clock() - start),
      retries: 0,
      fallbackUsed: false,
      success: false,
      errorReason: readError === undefined
        ? 'geração grátis já utilizada, usuário não é premium'
        : `falha ao ler o plano grátis guardado: ${readError}`,
    });
    return {
      status: 403,
      body: {
        error: 'Você já usou sua geração grátis. Assine o Pulso Premium para gerar um novo plano.',
      },
    };
  }

  const prompt = buildPrompt(onboardingResult.data);

  let plan: TrainingPlan | undefined;
  let problems: string[] = [];
  /** Os primeiros de `problems`. */
  let painProblems = 0;
  let loadsLowered = 0;
  let attemptsUsed = 0;

  for (let attempt = 0; attempt < totalAttempts; attempt += 1) {
    attemptsUsed = attempt + 1;
    try {
      const raw = await deps.aiClient.generatePlan(
        problems.length > 0 ? buildRetryPrompt(prompt, problems) : prompt,
      );
      const parsed = parseAiPlan(raw);
      // O schema aceita de 1 a 7 dias, então um plano com menos (ou mais) dias
      // do que o usuário pediu só é barrado aqui.
      if (parsed.success && parsed.data.days.length === onboardingResult.data.diasDisponiveis) {
        const onboarding = onboardingResult.data;
        const answer = AiPlanResponseSchema.parse(raw);
        const painful = findPainProblems(answer, onboarding);
        const found = [
          ...painful,
          ...findPlanProblems(answer.days, onboarding, skippedMuscles(answer, onboarding)),
        ];
        // O que força o lugar com dor sai de qualquer jeito, mesmo que a IA
        // insista até a última tentativa.
        const safe = painful.length > 0 ? withoutPainful(parsed.data, answer.avoid) : parsed.data;
        // Um plano imperfeito ainda é melhor que o reserva: fica o de menos
        // problemas.
        if (safe && (!plan || found.length < problems.length)) {
          ({ plan, lowered: loadsLowered } = withSafeStartingLoads(safe, onboarding));
          problems = found;
          painProblems = painful.length;
        }
        if (problems.length === 0) break;
      }
    } catch {
      // Erro de rede/HTTP/timeout da chamada de IA conta como tentativa
      // inválida, igual a uma resposta que falhou o schema — segue pro retry.
    }
    if (plan && clock() - start > IMPROVE_WITHIN_MS) break;
  }

  const fallbackUsed = plan === undefined;
  const retries = fallbackUsed ? totalAttempts - 1 : attemptsUsed - 1;

  if (!plan) {
    plan = buildFallbackPlan(now);
  }

  // O plano reserva não é uma geração de verdade: não gasta a geração grátis,
  // para o usuário poder tentar de novo.
  let saveError: string | undefined;
  if (!isPremium && !fallbackUsed) {
    try {
      await deps.entitlement.saveFreePlan(userId, plan);
    } catch (error) {
      // O plano já existe, então o usuário recebe ele mesmo assim. Nada foi
      // gravado, e a geração grátis continua disponível.
      saveError = error instanceof Error ? error.message : String(error);
    }
  }

  const latencyMs = Math.round(clock() - start);

  logInvocation({
    event: 'generate_plan_invocation',
    latencyMs,
    retries,
    fallbackUsed,
    success: true,
    // A dor é dado de saúde: vai só a quantidade.
    ...(problems.length > painProblems && { planProblems: problems.slice(painProblems) }),
    ...(painProblems > 0 && { painfulRemoved: painProblems }),
    ...(loadsLowered > 0 && { loadsLowered }),
    ...(saveError !== undefined && {
      errorReason: `falha ao guardar o plano grátis: ${saveError}`,
    }),
  });

  return {
    status: 200,
    body: { plan, meta: { fallbackUsed, savedPlanReturned: false, retries, latencyMs } },
  };
}
