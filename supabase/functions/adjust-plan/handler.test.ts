import { assert, assertEquals, assertStringIncludes } from '@std/assert';

import { FakeAiClient } from '../generate-plan/aiClient.fake.ts';
import { FakeEntitlementGateway } from '../generate-plan/entitlementGateway.fake.ts';
import { validRawAiPlan } from '../generate-plan/domain/__fixtures__/aiPlan.ts';
import { parseAiPlan } from '../generate-plan/domain/aiPlanResponse.ts';
import { TrainingPlanSchema } from '../generate-plan/domain/plan.ts';
import { handleAdjustPlan } from './handler.ts';
import { buildFeedbackPrompt, buildRetryPrompt } from './prompt.ts';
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

/** Leituras do feedback que a IA devolveria. */
const leve = { overall: 'leve', pain: false, exercises: [] };
const respostaInvalida = { overall: 'leve' };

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
              plannedSets: 4,
              completedSets: 4,
              avgLoadKg: 60,
              avgReps: 7,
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

Deno.test('handleAdjustPlan — sem login devolve 401 sem chamar a IA', async () => {
  const ai = new FakeAiClient([leve]);
  const result = await handleAdjustPlan(requestBody(), null, deps(ai));
  assertEquals(result.status, 401);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — payload inválido devolve 400 sem chamar a IA', async () => {
  const ai = new FakeAiClient([leve]);
  const result = await handleAdjustPlan({ plan: currentPlan }, userId, deps(ai));
  assertEquals(result.status, 400);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — feedback acima de 500 caracteres devolve 400', async () => {
  const ai = new FakeAiClient([leve]);
  const result = await handleAdjustPlan(
    requestBody({ feedback: 'a'.repeat(501) }),
    userId,
    deps(ai),
  );
  assertEquals(result.status, 400);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — usuário free recebe 403 sem chamar a IA', async () => {
  const ai = new FakeAiClient([leve]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai, freeUsed));
  assertEquals(result.status, 403);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — usuário sem linha em entitlements recebe 403', async () => {
  const ai = new FakeAiClient([leve]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai, {}));
  assertEquals(result.status, 403);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleAdjustPlan — premium: ajusta, sobe a versão e usa o relógio injetado', async () => {
  const ai = new FakeAiClient([leve]);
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

Deno.test('handleAdjustPlan — 1ª resposta inválida, 2ª válida: 1 retry, sem fallback', async () => {
  const ai = new FakeAiClient([respostaInvalida, leve]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 2);
  assertEquals(result.body.meta.retries, 1);
  assertEquals(result.body.meta.fallbackUsed, false);
});

Deno.test('handleAdjustPlan — IA que cita exercício fora do plano conta como tentativa inválida', async () => {
  const perdida = { ...leve, exercises: [{ dayIndex: 1, order: 99, feeling: 'dor' }] };
  const ai = new FakeAiClient([perdida, leve]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 2);
  assertEquals(result.body.meta.fallbackUsed, false);
});

Deno.test('handleAdjustPlan — sem feedback ajusta pelas regras, sem chamar a IA', async () => {
  for (const feedback of [null, undefined, '   ']) {
    const ai = new FakeAiClient([new Error('não deveria ser chamada')]);
    const result = await handleAdjustPlan(requestBody({ feedback }), userId, deps(ai));
    assertEquals(result.status, 200);
    if (result.status !== 200) return;
    assertEquals(ai.callCount, 0);
    assertEquals(result.body.meta.fallbackUsed, false);
    assertEquals(result.body.meta.retries, 0);
    assertEquals(result.body.plan.version, 4);
    // 60 kg com esforço 6,5 e todas as séries feitas.
    assertEquals(result.body.plan.days[0].exercises[0].loadKg, 62.5);
  }
});

Deno.test('handleAdjustPlan — dor no texto impede aumento e troca, mesmo que a IA não perceba', async () => {
  const distraida = {
    ...leve,
    exercises: [{ dayIndex: 1, order: 1, feeling: 'leve', swapFor: 'Supino com pausa' }],
  };
  const ai = new FakeAiClient([distraida]);
  const result = await handleAdjustPlan(
    requestBody({ feedback: 'Foi leve, mas senti dor no ombro.' }),
    userId,
    deps(ai),
  );
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.plan.days, currentPlan.days);
  // O app precisa saber para não dizer que está tudo bem.
  assertEquals(result.body.meta.painReported, true);
});

Deno.test('handleAdjustPlan — dor pausa só os exercícios que a IA apontou', async () => {
  const comDor = {
    overall: 'normal',
    pain: true,
    exercises: [{ dayIndex: 1, order: 1, feeling: 'dor' }],
  };
  const ai = new FakeAiClient([comDor]);
  const result = await handleAdjustPlan(
    requestBody({ feedback: 'Estou com uma dor no ombro' }),
    userId,
    deps(ai),
  );
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.painReported, true);
  const pausados = result.body.plan.days.flatMap((d) =>
    d.exercises.filter((e) => e.paused).map((e) => [d.dayIndex, e.order])
  );
  assertEquals(pausados, [[1, 1]]);

  // A pausa sobrevive ao próximo ajuste.
  const depois = await handleAdjustPlan(
    requestBody({ plan: result.body.plan, feedback: null }),
    userId,
    deps(ai),
  );
  assertEquals(depois.status, 200);
  if (depois.status !== 200) return;
  assertEquals(depois.body.plan.days[0].exercises[0].paused, true);
  assertEquals(depois.body.meta.painReported, false);
});

Deno.test('handleAdjustPlan — não troca um movimento rejeitado por outro igual', async () => {
  const day = currentPlan.days[0];
  const plan = {
    ...currentPlan,
    days: [{
      ...day,
      exercises: ['Supino reto', 'Supino inclinado', 'Tríceps corda'].map((name, i) => ({
        ...day.exercises[0],
        order: i + 1,
        name,
      })),
    }],
  };
  const leitura = (...trocas: (string | null)[]) => ({
    overall: 'normal',
    pain: false,
    avoid: ['supino'],
    exercises: trocas.map((swapFor, i) => ({
      dayIndex: day.dayIndex,
      order: i + 1,
      feeling: 'normal',
      swapFor,
    })),
  });
  const certa = leitura('Crucifixo', 'Flexão de braço');
  const erradas = [
    leitura('SUPINO com barra', 'Crucifixo'),
    leitura('Crucifixo', null),
    leitura('Crucifixo'),
    leitura('Crucifixo', 'crucifixo'),
    leitura('crucifixo', 'Triceps corda'),
  ];
  for (const errada of erradas) {
    const ai = new FakeAiClient([errada, certa]);
    const result = await handleAdjustPlan(
      requestBody({ plan, feedback: 'não gosto de fazer supino' }),
      userId,
      deps(ai),
    );
    assertEquals(result.status, 200);
    if (result.status !== 200) return;
    assertEquals(ai.callCount, 2, JSON.stringify(errada));
    assertEquals(
      result.body.plan.days[0].exercises.map((e) => e.name),
      ['Crucifixo', 'Flexão de braço', 'Tríceps corda'],
    );
  }
});

Deno.test('handleAdjustPlan — a troca respeita a dor do perfil, que não pausa nada sozinha', async () => {
  const day = currentPlan.days[0];
  const leitura = (swapFor: string) => ({
    overall: 'normal',
    pain: false,
    strains: ['desenvolvimento', 'supino'],
    exercises: [{ dayIndex: day.dayIndex, order: 1, feeling: 'normal', swapFor }],
  });
  const ai = new FakeAiClient([leitura('Desenvolvimento Arnold'), leitura('Peck deck')]);
  const result = await handleAdjustPlan(
    requestBody({ feedback: 'quero trocar o primeiro', dor: 'ombro operado' }),
    userId,
    deps(ai),
  );
  assert(result.status === 200);
  assertEquals(ai.callCount, 2);
  assertStringIncludes(ai.lastPrompt ?? '', '<dor>\nombro operado\n</dor>');
  assertStringIncludes(ai.lastPrompt ?? '', 'força o lugar com dor do perfil');
  assertEquals(result.body.plan.days[0].exercises[0].name, 'Peck deck');
  assertEquals(result.body.meta.painReported, false);
  assert(result.body.plan.days.every((d) => d.exercises.every((e) => !e.paused)));
});

Deno.test('handleAdjustPlan — dor sem lugar não muda o plano e pede a região', async () => {
  const todos = currentPlan.days.flatMap((d) =>
    d.exercises.map((e) => ({ dayIndex: d.dayIndex, order: e.order, feeling: 'dor' }))
  );
  const casos = [
    { painArea: null, exercises: [], falta: true },
    { painArea: null, exercises: todos, falta: true },
    // Disse em qual exercício dói: dá para pausar.
    { painArea: null, exercises: todos.slice(0, 1), falta: false },
    { painArea: 'ombro', exercises: todos.slice(0, 1), falta: false },
    // Nada no plano força a região: não adianta perguntar de novo.
    { painArea: 'dedo do pé', exercises: [], falta: false },
  ];
  for (const { falta, ...caso } of casos) {
    const ai = new FakeAiClient([{ overall: 'normal', pain: true, ...caso }]);
    const result = await handleAdjustPlan(
      requestBody({ feedback: 'Estou com dor' }),
      userId,
      deps(ai),
    );
    assertEquals(result.status, 200);
    if (result.status !== 200) return;
    assertEquals(result.body.meta.painAreaMissing, falta, JSON.stringify(caso));
    assertEquals(result.body.meta.painReported, true);
    if (falta) assertEquals(result.body.plan, currentPlan);
  }
});

Deno.test('handleAdjustPlan — sem conseguir ler o comentário, ainda avisa da dor', async () => {
  const ai = new FakeAiClient([new Error('timeout')]);
  const result = await handleAdjustPlan(
    requestBody({ feedback: 'Meu joelho dói' }),
    userId,
    deps(ai),
  );
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.fallbackUsed, true);
  assertEquals(result.body.meta.painReported, true);
});

Deno.test('handleAdjustPlan — retries esgotados: devolve o plano atual intacto com fallbackUsed', async () => {
  const ai = new FakeAiClient([respostaInvalida]);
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
  const ai = new FakeAiClient([respostaInvalida]);
  const result = await handleAdjustPlan(
    requestBody(),
    userId,
    deps(ai, premium, { maxRetries: 0 }),
  );
  assertEquals(result.status, 200);
  assertEquals(ai.callCount, 1);
});

Deno.test('handleAdjustPlan — latencyMs vem do clock injetado', async () => {
  const ai = new FakeAiClient([leve]);
  const result = await handleAdjustPlan(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.latencyMs, 100);
});

Deno.test('buildRetryPrompt — mantém o pedido e diz o que corrigir', () => {
  const prompt = buildRetryPrompt('PEDIDO', 'faltou o "swapFor" do supino');
  assert(prompt.startsWith('PEDIDO'));
  assertStringIncludes(prompt, 'faltou o "swapFor" do supino');
});

Deno.test('buildFeedbackPrompt — delimita o feedback e não manda cargas à IA', () => {
  const request = AdjustRequestSchema.parse(requestBody());
  const prompt = buildFeedbackPrompt(request, 'Senti o treino leve.');
  assertStringIncludes(prompt, '<feedback>\nSenti o treino leve.\n</feedback>');
  assert(!prompt.includes('loadKg'));
  assert(!prompt.includes('avgRpe'));
});

Deno.test('handleAdjustPlan — os pesos usados limitam a troca e não vão para a IA', async () => {
  const [day] = currentPlan.days;
  const [exercise] = day.exercises;
  const ai = new FakeAiClient([{
    overall: 'normal',
    pain: false,
    exercises: [{
      dayIndex: day.dayIndex,
      order: exercise.order,
      feeling: 'normal',
      swapFor: 'Puxada neutra',
    }],
  }]);
  const historico = [{ nome: 'Puxada alta', cargaKg: 7, repeticoes: 12 }];
  const result = await handleAdjustPlan(
    requestBody({ feedback: 'Quero trocar o primeiro.', pesoKg: 80, historico }),
    userId,
    deps(ai),
  );
  assert(result.status === 200);
  const swapped = result.body.plan.days[0].exercises[0];
  assertEquals(swapped.name, 'Puxada neutra');
  assertEquals(swapped.loadKg, 7);
  assert(!ai.lastPrompt?.includes('Puxada alta'));
});
