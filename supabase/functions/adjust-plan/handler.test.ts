import { assert, assertEquals, assertStringIncludes } from '@std/assert';

import { FakeAiClient } from '../generate-plan/aiClient.fake.ts';
import { FakeEntitlementGateway } from '../generate-plan/entitlementGateway.fake.ts';
import {
  missingFieldRawAiPlan,
  validRawAiPlan,
} from '../generate-plan/domain/__fixtures__/aiPlan.ts';
import { parseAiPlan } from '../generate-plan/domain/aiPlanResponse.ts';
import { TrainingPlanSchema } from '../generate-plan/domain/plan.ts';
import { handleAdjustPlan } from './handler.ts';
import { buildAdjustPrompt } from './prompt.ts';
import { AdjustRequestSchema } from './domain/adjustRequest.ts';

import type { EntitlementRecord } from '../generate-plan/handler.ts';
import type { TrainingPlan } from '../generate-plan/domain/plan.ts';

const userId = 'user-1';
const premium: Record<string, EntitlementRecord> = {
  'user-1': { isPremium: true, freeGenerationUsedAt: null },
};
const freeUsed: Record<string, EntitlementRecord> = {
  'user-1': { isPremium: false, freeGenerationUsedAt: '2026-09-01T00:00:00.000Z' },
};

const parsed = parseAiPlan(validRawAiPlan);
if (!parsed.success) throw new Error('fixture validRawAiPlan deveria ser válida');
/** Plano "atual" do usuário: a fixture válida, já na versão 3. */
const currentPlan: TrainingPlan = { ...parsed.data, version: 3 };

function requestBody(overrides: Record<string, unknown> = {}) {
  return {
    plan: currentPlan,
    summary: {
      sessionsCompleted: 1,
      sessionsPlanned: currentPlan.days.length,
      days: [
        {
          dayIndex: currentPlan.days[0].dayIndex,
          completed: true,
          exercises: [
            {
              name: currentPlan.days[0].exercises[0].name,
              plannedSets: 3,
              completedSets: 3,
              avgLoadKg: 20,
              avgReps: 10,
              avgRpe: 6.5,
            },
          ],
        },
      ],
    },
    feedback: 'Senti o treino leve.',
    ...overrides,
  };
}

function fakeClock(): () => number {
  let t = 0;
  return () => {
    t += 100;
    return t;
  };
}

const fixedNow = () => new Date('2026-10-14T12:00:00.000Z');

function deps(aiClient: FakeAiClient, seed = premium, extra: { maxRetries?: number } = {}) {
  return {
    aiClient,
    entitlement: new FakeEntitlementGateway(seed),
    clock: fakeClock(),
    now: fixedNow,
    ...extra,
  };
}

Deno.test('handleAdjustPlan — sem x-pulso-user-id devolve 400 sem chamar a IA', async () => {
  const ai = new FakeAiClient([validRawAiPlan]);
  const result = await handleAdjustPlan(requestBody(), null, deps(ai));
  assertEquals(result.status, 400);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — payload inválido devolve 400 sem chamar a IA', async () => {
  const ai = new FakeAiClient([validRawAiPlan]);
  const result = await handleAdjustPlan({ plan: currentPlan }, userId, deps(ai));
  assertEquals(result.status, 400);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — feedback acima de 500 caracteres devolve 400', async () => {
  const ai = new FakeAiClient([validRawAiPlan]);
  const result = await handleAdjustPlan(
    requestBody({ feedback: 'a'.repeat(501) }),
    userId,
    deps(ai),
  );
  assertEquals(result.status, 400);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — usuário free recebe 403 sem chamar a IA', async () => {
  const ai = new FakeAiClient([validRawAiPlan]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai, freeUsed));
  assertEquals(result.status, 403);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — usuário sem linha em entitlements recebe 403', async () => {
  const ai = new FakeAiClient([validRawAiPlan]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai, {}));
  assertEquals(result.status, 403);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — premium: ajusta, sobe a versão e usa o relógio injetado', async () => {
  const ai = new FakeAiClient([validRawAiPlan]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 1);
  assertEquals(result.body.meta.fallbackUsed, false);
  assertEquals(result.body.meta.retries, 0);
  assertEquals(result.body.plan.version, 4);
  assertEquals(result.body.plan.status, 'active');
  assertEquals(result.body.plan.generatedAt, '2026-10-14T12:00:00.000Z');
  assert(TrainingPlanSchema.safeParse(result.body.plan).success);
});

Deno.test('handleAdjustPlan — perfil do plano atual prevalece sobre o que a IA devolver', async () => {
  const ai = new FakeAiClient([{ ...validRawAiPlan, goal: 'forca', level: 'avancado' }]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.plan.goal, currentPlan.goal);
  assertEquals(result.body.plan.level, currentPlan.level);
});

Deno.test('handleAdjustPlan — 1ª resposta inválida, 2ª válida: 1 retry, sem fallback', async () => {
  const ai = new FakeAiClient([missingFieldRawAiPlan, validRawAiPlan]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 2);
  assertEquals(result.body.meta.retries, 1);
  assertEquals(result.body.meta.fallbackUsed, false);
});

Deno.test('handleAdjustPlan — IA que muda a quantidade de dias conta como tentativa inválida', async () => {
  const menosDias = {
    ...validRawAiPlan,
    days: (validRawAiPlan as { days: unknown[] }).days.slice(0, -1),
  };
  const ai = new FakeAiClient([menosDias, validRawAiPlan]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 2);
  assertEquals(result.body.plan.days.length, currentPlan.days.length);
});

Deno.test('handleAdjustPlan — retries esgotados: devolve o plano atual intacto com fallbackUsed', async () => {
  const ai = new FakeAiClient([missingFieldRawAiPlan]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 3);
  assertEquals(result.body.meta.fallbackUsed, true);
  assertEquals(result.body.meta.retries, 2);
  assertEquals(result.body.plan, currentPlan);
});

Deno.test('handleAdjustPlan — erro de rede da IA conta como tentativa e cai no plano atual', async () => {
  const ai = new FakeAiClient([new Error('timeout')]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.fallbackUsed, true);
  assertEquals(result.body.plan, currentPlan);
});

Deno.test('handleAdjustPlan — respeita maxRetries customizado', async () => {
  const ai = new FakeAiClient([missingFieldRawAiPlan]);
  const result = await handleAdjustPlan(
    requestBody(),
    userId,
    deps(ai, premium, { maxRetries: 0 }),
  );
  assertEquals(result.status, 200);
  assertEquals(ai.callCount, 1);
});

Deno.test('handleAdjustPlan — latencyMs vem do clock injetado', async () => {
  const ai = new FakeAiClient([validRawAiPlan]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.latencyMs, 100);
});

Deno.test('buildAdjustPrompt — inclui o feedback delimitado e o resumo da semana', () => {
  const request = AdjustRequestSchema.parse(requestBody());
  const prompt = buildAdjustPrompt(request);
  assertStringIncludes(prompt, '<feedback>\nSenti o treino leve.\n</feedback>');
  assertStringIncludes(prompt, '1 de 3 treino(s) concluído(s)');
});

Deno.test('buildAdjustPrompt — sem feedback não abre o bloco <feedback>', () => {
  const request = AdjustRequestSchema.parse(requestBody({ feedback: null }));
  const prompt = buildAdjustPrompt(request);
  assertStringIncludes(prompt, 'não deixou feedback');
  assert(!prompt.includes('<feedback>'));
});

Deno.test('buildAdjustPrompt — as faixas de RPE não deixam intervalo sem regra', () => {
  const prompt = buildAdjustPrompt(AdjustRequestSchema.parse(requestBody()));
  assertStringIncludes(prompt, 'RPE médio até 7,');
  assertStringIncludes(prompt, 'RPE médio ficar acima de 7 e abaixo de 9');
  assertStringIncludes(prompt, 'RPE médio for 9 ou mais');
});

Deno.test('buildAdjustPrompt — sem RPE, diz à IA para não supor o esforço', () => {
  const prompt = buildAdjustPrompt(AdjustRequestSchema.parse(requestBody()));
  assertStringIncludes(prompt, 'Com "avgRpe" nulo');
  assertStringIncludes(prompt, 'não suponha que foi leve nem pesado');
});
