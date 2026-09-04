import { assert, assertEquals } from '@std/assert';

import { TrainingPlanSchema } from '../../../src/domain/plan.ts';
import {
  invalidEnumRawAiPlan,
  missingFieldRawAiPlan,
  validRawAiPlan,
} from '../../../src/domain/__fixtures__/aiPlan.ts';
import { FakeAiClient } from './aiClient.fake.ts';
import { handleGeneratePlan } from './handler.ts';

/** Payload de onboarding de exemplo, válido contra OnboardingSchema. */
const validOnboardingPayload = {
  objetivo: 'ganho_massa',
  nivel: 'intermediario',
  diasDisponiveis: 3,
  equipamento: ['halteres', 'barra_anilhas'],
};

/** Relógio determinístico: latência sempre 100ms, sem depender de tempo real. */
function fakeClock(): () => number {
  let t = 0;
  return () => {
    t += 100;
    return t;
  };
}

Deno.test('handleGeneratePlan — payload de onboarding inválido devolve 400 sem chamar a IA', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const result = await handleGeneratePlan(
    { ...validOnboardingPayload, objetivo: 'ficar_forte' },
    { aiClient, clock: fakeClock(), now: () => new Date('2026-09-04T12:00:00.000Z') },
  );

  assertEquals(result.status, 400);
  assertEquals(aiClient.callCount, 0);
});

Deno.test('handleGeneratePlan — sucesso de primeira: 1 chamada, sem retry, sem fallback', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const result = await handleGeneratePlan(validOnboardingPayload, {
    aiClient,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;

  assertEquals(result.body.meta.fallbackUsed, false);
  assertEquals(result.body.meta.retries, 0);
  assertEquals(aiClient.callCount, 1);
  assert(TrainingPlanSchema.safeParse(result.body.plan).success);
});

Deno.test('handleGeneratePlan — 1ª resposta inválida, 2ª válida: 1 retry, sem fallback', async () => {
  const aiClient = new FakeAiClient([missingFieldRawAiPlan, validRawAiPlan]);
  const result = await handleGeneratePlan(validOnboardingPayload, {
    aiClient,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;

  assertEquals(result.body.meta.fallbackUsed, false);
  assertEquals(result.body.meta.retries, 1);
  assertEquals(aiClient.callCount, 2);
  assert(TrainingPlanSchema.safeParse(result.body.plan).success);
});

Deno.test('handleGeneratePlan — retries esgotados (3 respostas inválidas): cai no fallback fixo', async () => {
  const aiClient = new FakeAiClient([invalidEnumRawAiPlan]); // clamp: mesma resposta inválida nas 3 tentativas
  const result = await handleGeneratePlan(validOnboardingPayload, {
    aiClient,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;

  assertEquals(result.body.meta.fallbackUsed, true);
  assertEquals(result.body.meta.retries, 2);
  assertEquals(aiClient.callCount, 3);
  assert(TrainingPlanSchema.safeParse(result.body.plan).success);
  assertEquals(result.body.plan.generatedAt, '2026-09-04T12:00:00.000Z');
});

Deno.test('handleGeneratePlan — erro de rede da IA conta como tentativa inválida e também cai no fallback', async () => {
  const aiClient = new FakeAiClient([
    new Error('network down'),
    new Error('timeout'),
    new Error('network down'),
  ]);
  const result = await handleGeneratePlan(validOnboardingPayload, {
    aiClient,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;

  assertEquals(result.body.meta.fallbackUsed, true);
  assertEquals(aiClient.callCount, 3);
});

Deno.test('handleGeneratePlan — respeita maxRetries customizado', async () => {
  const aiClient = new FakeAiClient([invalidEnumRawAiPlan]);
  const result = await handleGeneratePlan(validOnboardingPayload, {
    aiClient,
    maxRetries: 0,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;

  assertEquals(aiClient.callCount, 1);
  assertEquals(result.body.meta.fallbackUsed, true);
  assertEquals(result.body.meta.retries, 0);
});

Deno.test('handleGeneratePlan — latencyMs vem do clock injetado, nunca do tempo real', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const result = await handleGeneratePlan(validOnboardingPayload, {
    aiClient,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.latencyMs, 100);
});
