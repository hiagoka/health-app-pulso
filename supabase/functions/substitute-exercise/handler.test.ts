import { assert, assertEquals, assertStringIncludes } from '@std/assert';

import { FakeAiClient } from '../generate-plan/aiClient.fake.ts';
import { FakeEntitlementGateway } from '../generate-plan/entitlementGateway.fake.ts';
import { handleSubstituteExercise } from './handler.ts';
import { buildSubstitutePrompt } from './prompt.ts';
import { SubstituteRequestSchema } from './domain/substituteRequest.ts';

import type { EntitlementRecord } from '../generate-plan/handler.ts';

const userId = 'user-1';
const premium: Record<string, EntitlementRecord> = {
  'user-1': { isPremium: true, freeGenerationUsedAt: null },
};
const free: Record<string, EntitlementRecord> = {
  'user-1': { isPremium: false, freeGenerationUsedAt: '2026-09-01T00:00:00.000Z' },
};

const validOutput = {
  name: 'Supino inclinado com halteres',
  sets: 3,
  reps: '10-12',
  loadKg: 14,
  restSeconds: 75,
  notes: null,
};

function requestBody(overrides: Record<string, unknown> = {}) {
  return {
    exercise: {
      order: 2,
      name: 'Supino reto',
      sets: 4,
      reps: '8-10',
      loadKg: 40,
      restSeconds: 90,
      notes: null,
    },
    dayFocus: 'Peito e tríceps',
    otherExercises: ['Tríceps corda'],
    equipment: ['halteres'],
    goal: 'ganho_massa',
    level: 'intermediario',
    reason: 'Dor no ombro',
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

function deps(aiClient: FakeAiClient, seed = premium, extra: { maxRetries?: number } = {}) {
  return { aiClient, entitlement: new FakeEntitlementGateway(seed), clock: fakeClock(), ...extra };
}

Deno.test('handleSubstituteExercise — sem login devolve 401 sem chamar a IA', async () => {
  const ai = new FakeAiClient([validOutput]);
  const result = await handleSubstituteExercise(requestBody(), null, deps(ai));
  assertEquals(result.status, 401);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleSubstituteExercise — payload inválido devolve 400 sem chamar a IA', async () => {
  const ai = new FakeAiClient([validOutput]);
  const semEquipamento = await handleSubstituteExercise(
    requestBody({ equipment: [] }),
    userId,
    deps(ai),
  );
  const semExercicio = await handleSubstituteExercise({ dayFocus: 'x' }, userId, deps(ai));
  assertEquals(semEquipamento.status, 400);
  assertEquals(semExercicio.status, 400);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleSubstituteExercise — motivo acima de 300 caracteres devolve 400', async () => {
  const ai = new FakeAiClient([validOutput]);
  const result = await handleSubstituteExercise(
    requestBody({ reason: 'a'.repeat(301) }),
    userId,
    deps(ai),
  );
  assertEquals(result.status, 400);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleSubstituteExercise — usuário free ou sem linha recebe 403 sem chamar a IA', async () => {
  const ai = new FakeAiClient([validOutput]);
  assertEquals((await handleSubstituteExercise(requestBody(), userId, deps(ai, free))).status, 403);
  assertEquals((await handleSubstituteExercise(requestBody(), userId, deps(ai, {}))).status, 403);
  assertEquals(ai.callCount, 0);
});

Deno.test('handleSubstituteExercise — premium: devolve o exercício na posição do original', async () => {
  const ai = new FakeAiClient([validOutput]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 1);
  assertEquals(result.body.exercise, {
    order: 2,
    name: 'Supino inclinado com halteres',
    sets: 3,
    reps: '10-12',
    loadKg: 14,
    restSeconds: 75,
    notes: null,
  });
  assertEquals(result.body.meta.retries, 0);
  assertEquals(result.body.meta.latencyMs, 100);
});

Deno.test('handleSubstituteExercise — campos opcionais ausentes viram null', async () => {
  const ai = new FakeAiClient([{ name: 'Flexão', sets: 3, reps: '10', loadKg: 0 }]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.exercise.restSeconds, null);
  assertEquals(result.body.exercise.notes, null);
});

Deno.test('handleSubstituteExercise — resposta inválida e depois válida: 1 retry', async () => {
  const ai = new FakeAiClient([{ name: '', sets: 3 }, validOutput]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 2);
  assertEquals(result.body.meta.retries, 1);
});

Deno.test('handleSubstituteExercise — sugerir o mesmo exercício ou um que já está no dia conta como inválido', async () => {
  const mesmo = { ...validOutput, name: '  supino RETO ' };
  const repetido = { ...validOutput, name: 'Tríceps corda' };
  const ai = new FakeAiClient([mesmo, repetido, validOutput]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(ai.callCount, 3);
  assertEquals(result.body.exercise.name, 'Supino inclinado com halteres');
});

Deno.test('handleSubstituteExercise — retries esgotados devolvem 502, nunca um exercício inventado', async () => {
  const ai = new FakeAiClient([{ name: '' }]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assertEquals(result.status, 502);
  assertEquals(ai.callCount, 3);
});

Deno.test('handleSubstituteExercise — erro de rede da IA conta como tentativa e termina em 502', async () => {
  const ai = new FakeAiClient([new Error('timeout')]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assertEquals(result.status, 502);
  assertEquals(ai.callCount, 3);
});

Deno.test('handleSubstituteExercise — respeita maxRetries customizado', async () => {
  const ai = new FakeAiClient([{ name: '' }]);
  const result = await handleSubstituteExercise(
    requestBody(),
    userId,
    deps(ai, premium, { maxRetries: 0 }),
  );
  assertEquals(result.status, 502);
  assertEquals(ai.callCount, 1);
});

Deno.test('buildSubstitutePrompt — traz equipamento, exercícios do dia e o motivo delimitado', () => {
  const prompt = buildSubstitutePrompt(SubstituteRequestSchema.parse(requestBody()));
  assertStringIncludes(prompt, 'Equipamento disponível: halteres.');
  assertStringIncludes(prompt, 'Tríceps corda');
  assertStringIncludes(prompt, '<motivo>\nDor no ombro\n</motivo>');
  assertStringIncludes(prompt, '"Supino reto"');
});

Deno.test('buildSubstitutePrompt — sem motivo não abre o bloco <motivo>', () => {
  const prompt = buildSubstitutePrompt(
    SubstituteRequestSchema.parse(requestBody({ reason: null, otherExercises: [] })),
  );
  assertStringIncludes(prompt, 'não informou o motivo');
  assertStringIncludes(prompt, 'Não há outros exercícios');
  assert(!prompt.includes('<motivo>'));
});

Deno.test('handleSubstituteExercise — o prompt enviado à IA leva o equipamento do request', async () => {
  const ai = new FakeAiClient([validOutput]);
  await handleSubstituteExercise(
    requestBody({ equipment: ['kettlebell', 'elasticos'] }),
    userId,
    deps(ai),
  );
  assertStringIncludes(ai.lastPrompt ?? '', 'kettlebell, elásticos');
});

Deno.test('handleSubstituteExercise — recusa o que força o lugar com dor, e diz o porquê à IA', async () => {
  const avoid = ['supino', 'desenvolvimento'];
  const ruim = { ...validOutput, avoid };
  const boa = { ...validOutput, avoid, name: 'Peck deck' };
  const body = requestBody({ reason: 'aparelho ocupado', dor: 'dor no ombro' });

  const ai = new FakeAiClient([ruim, boa]);
  const result = await handleSubstituteExercise(body, userId, deps(ai));
  assert(result.status === 200);
  assertEquals(result.body.exercise.name, 'Peck deck');
  assert(!('avoid' in result.body.exercise));
  assertStringIncludes(ai.lastPrompt ?? '', '<dor>\ndor no ombro\n</dor>');
  assertStringIncludes(
    ai.lastPrompt ?? '',
    'Você já sugeriu "Supino inclinado com halteres", que força o lugar com dor',
  );

  // Sem alternativa segura, não sugere nada.
  const insiste = await handleSubstituteExercise(body, userId, deps(new FakeAiClient([ruim])));
  assertEquals(insiste.status, 502);
});

Deno.test('handleSubstituteExercise — sem dor no perfil, o bloco não vai no pedido', async () => {
  for (const dor of [undefined, ' ']) {
    const ai = new FakeAiClient([validOutput]);
    await handleSubstituteExercise(requestBody({ dor }), userId, deps(ai));
    assert(!ai.lastPrompt?.includes('<dor>'));
  }
});
