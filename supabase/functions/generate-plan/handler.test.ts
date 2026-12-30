import { assert, assertEquals } from '@std/assert';

import { TrainingPlanSchema } from './domain/plan.ts';
import {
  invalidEnumRawAiPlan,
  missingFieldRawAiPlan,
  validRawAiPlan,
} from './domain/__fixtures__/aiPlan.ts';
import { FakeAiClient } from './aiClient.fake.ts';
import { FakeEntitlementGateway } from './entitlementGateway.fake.ts';
import { handleGeneratePlan } from './handler.ts';

/** Payload de onboarding de exemplo, válido contra OnboardingSchema. */
const validOnboardingPayload = {
  objetivo: 'ganho_massa',
  nivel: 'intermediario',
  diasDisponiveis: 3,
  equipamento: ['halteres', 'barra_anilhas'],
};

const userId = 'user-1';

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
    userId,
    {
      aiClient,
      entitlement: new FakeEntitlementGateway(),
      clock: fakeClock(),
      now: () => new Date('2026-09-04T12:00:00.000Z'),
    },
  );

  assertEquals(result.status, 400);
  assertEquals(aiClient.callCount, 0);
});

Deno.test('handleGeneratePlan — sem login devolve 401 sem chamar a IA', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const result = await handleGeneratePlan(validOnboardingPayload, null, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 401);
  assertEquals(aiClient.callCount, 0);
});

Deno.test('handleGeneratePlan — sucesso de primeira: 1 chamada, sem retry, sem fallback', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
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
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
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
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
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
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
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
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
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
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.latencyMs, 100);
});

Deno.test('handleGeneratePlan — usuário free sem geração anterior: gera e marca a geração como usada', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const entitlement = new FakeEntitlementGateway();
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  assertEquals(aiClient.callCount, 1);
  assertEquals(entitlement.markedUsers, [userId]);
});

Deno.test('handleGeneratePlan — usuário free que já usou a geração grátis, sem plano guardado, recebe 403 sem chamar a IA', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const entitlement = new FakeEntitlementGateway({
    [userId]: { isPremium: false, freeGenerationUsedAt: '2026-09-01T00:00:00.000Z' },
  });
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 403);
  assertEquals(aiClient.callCount, 0);
  assertEquals(entitlement.markedUsers, []);
});

Deno.test('handleGeneratePlan — usuário premium gera mesmo já tendo usado a geração grátis antes', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const entitlement = new FakeEntitlementGateway({
    [userId]: { isPremium: true, freeGenerationUsedAt: '2026-09-01T00:00:00.000Z' },
  });
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  assertEquals(aiClient.callCount, 1);
  // Premium nunca precisa marcar/consultar o limite de geração grátis de novo.
  assertEquals(entitlement.markedUsers, []);
});

Deno.test('handleGeneratePlan — usuário premium sem linha em entitlements ainda gera normalmente', async () => {
  // Linha nunca existiu (ex.: comprou mas o webhook ainda não chegou) — por
  // segurança, trata como free: isso é coberto pelo teste anterior de
  // "sem geração anterior". Este teste documenta o caso inverso: a tabela
  // tem a linha, mas isPremium ainda não foi setado (webhook atrasado) —
  // mesmo comportamento de usuário free.
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const entitlement = new FakeEntitlementGateway({
    [userId]: { isPremium: false, freeGenerationUsedAt: null },
  });
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement,
    clock: fakeClock(),
    now: () => new Date('2026-09-04T12:00:00.000Z'),
  });

  assertEquals(result.status, 200);
  assertEquals(entitlement.markedUsers, [userId]);
});

Deno.test('handleGeneratePlan — 1 dia por semana aceita o plano de 1 dia da IA, sem fallback', async () => {
  const oneDayPlan = { ...validRawAiPlan, daysPerWeek: 1, days: validRawAiPlan.days.slice(0, 1) };
  const aiClient = new FakeAiClient([oneDayPlan]);
  const result = await handleGeneratePlan(
    { ...validOnboardingPayload, diasDisponiveis: 1 },
    userId,
    { aiClient, entitlement: new FakeEntitlementGateway(), clock: fakeClock() },
  );

  assertEquals(result.status, 200);
  if (result.status !== 200) return;

  assertEquals(result.body.meta.fallbackUsed, false);
  assertEquals(aiClient.callCount, 1);
  assertEquals(result.body.plan.days.length, 1);
  assertEquals(result.body.plan.goal, 'ganho_massa');
});

Deno.test('handleGeneratePlan — plano com menos dias que o pedido conta como tentativa inválida', async () => {
  const truncatedPlan = { ...validRawAiPlan, days: validRawAiPlan.days.slice(0, 1) };
  const aiClient = new FakeAiClient([truncatedPlan, validRawAiPlan]);
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;

  assertEquals(result.body.meta.fallbackUsed, false);
  assertEquals(result.body.meta.retries, 1);
  assertEquals(result.body.plan.days.length, 3);
});

Deno.test('handleGeneratePlan — fallback não gasta a geração grátis de um usuário free', async () => {
  const aiClient = new FakeAiClient([invalidEnumRawAiPlan]);
  const entitlement = new FakeEntitlementGateway();
  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement,
    clock: fakeClock(),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;

  assertEquals(result.body.meta.fallbackUsed, true);
  assertEquals(entitlement.markedUsers, []);
});

Deno.test('handleGeneratePlan — nova tentativa do usuário free devolve o mesmo plano sem chamar a IA de novo', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const deps = { aiClient, entitlement: new FakeEntitlementGateway(), clock: fakeClock() };

  // A resposta da primeira chamada se perde no caminho; o app tenta de novo.
  const first = await handleGeneratePlan(validOnboardingPayload, userId, deps);
  const second = await handleGeneratePlan(validOnboardingPayload, userId, deps);

  assertEquals(first.status, 200);
  assertEquals(second.status, 200);
  if (first.status !== 200 || second.status !== 200) return;

  assertEquals(second.body.plan, first.body.plan);
  assertEquals(first.body.meta.savedPlanReturned, false);
  assertEquals(second.body.meta.savedPlanReturned, true);
  assertEquals(second.body.meta.fallbackUsed, false);
  assertEquals(aiClient.callCount, 1);
});

Deno.test('handleGeneratePlan — o plano guardado de um usuário nunca vai para outro', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const deps = { aiClient, entitlement: new FakeEntitlementGateway(), clock: fakeClock() };

  await handleGeneratePlan(validOnboardingPayload, userId, deps);
  await handleGeneratePlan(validOnboardingPayload, 'user-2', deps);

  assertEquals(aiClient.callCount, 2);
});

Deno.test('handleGeneratePlan — falha ao guardar entrega o plano e não gasta a geração grátis', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const entitlement = new FakeEntitlementGateway();
  entitlement.failOnSave = true;
  const deps = { aiClient, entitlement, clock: fakeClock() };

  const first = await handleGeneratePlan(validOnboardingPayload, userId, deps);
  assertEquals(first.status, 200);
  assertEquals(entitlement.markedUsers, []);

  entitlement.failOnSave = false;
  const second = await handleGeneratePlan(validOnboardingPayload, userId, deps);
  assertEquals(second.status, 200);
  assertEquals(aiClient.callCount, 2);
  assertEquals(entitlement.markedUsers, [userId]);
});

Deno.test('handleGeneratePlan — falha ao ler o plano guardado responde 403 sem chamar a IA', async () => {
  const aiClient = new FakeAiClient([validRawAiPlan]);
  const entitlement = new FakeEntitlementGateway({
    [userId]: { isPremium: false, freeGenerationUsedAt: '2026-09-01T00:00:00.000Z' },
  });
  entitlement.failOnRead = true;

  const result = await handleGeneratePlan(validOnboardingPayload, userId, {
    aiClient,
    entitlement,
    clock: fakeClock(),
  });

  assertEquals(result.status, 403);
  assertEquals(aiClient.callCount, 0);
});

/** Plano de 1 dia com `muscles` como músculo principal de cada exercício. */
function rawPlanWith(muscles: string[]) {
  return {
    goal: 'ganho_massa',
    level: 'intermediario',
    daysPerWeek: 1,
    days: [{
      dayIndex: 1,
      focus: 'Corpo inteiro',
      exercises: muscles.map((muscle, index) => ({
        order: index + 1,
        name: `Exercício ${muscle}`,
        muscle,
        sets: 3,
        reps: '10',
        loadKg: 10,
      })),
    }],
  };
}
const oneDayPayload = { ...validOnboardingPayload, diasDisponiveis: 1 };
const goodPlan = rawPlanWith(['peito', 'costas', 'quadriceps', 'posterior']);
const noBackPlan = rawPlanWith(['peito', 'quadriceps', 'posterior']);
const chestOnlyPlan = rawPlanWith(['peito', 'triceps']);

Deno.test('handleGeneratePlan — plano sem costas volta para a IA com a explicação', async () => {
  const aiClient = new FakeAiClient([noBackPlan, goodPlan]);
  const result = await handleGeneratePlan(oneDayPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.retries, 1);
  assertEquals(result.body.plan.days[0]?.exercises.length, 4);
  assert(aiClient.lastPrompt?.includes('O plano não tem nenhum exercício de costas.'));
  // O músculo serve só para a conferência.
  assert(!('muscle' in result.body.plan.days[0]!.exercises[0]!));
});

Deno.test('handleGeneratePlan — sem plano perfeito, entrega o de menos problemas e não o reserva', async () => {
  const aiClient = new FakeAiClient([chestOnlyPlan, noBackPlan, chestOnlyPlan]);
  const result = await handleGeneratePlan(oneDayPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
  });

  assertEquals(result.status, 200);
  if (result.status !== 200) return;
  assertEquals(result.body.meta.fallbackUsed, false);
  assertEquals(aiClient.callCount, 3);
  assertEquals(result.body.plan.days[0]?.exercises.length, 3);
});

Deno.test('handleGeneratePlan — demorando, não insiste em melhorar um plano utilizável', async () => {
  const aiClient = new FakeAiClient([noBackPlan, goodPlan]);
  let t = 0;
  const result = await handleGeneratePlan(oneDayPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: () => (t += 26_000),
  });

  assertEquals(result.status, 200);
  assertEquals(aiClient.callCount, 1);
});

Deno.test('handleGeneratePlan — o peso é opcional, vai no pedido e tem limites', async () => {
  const aiClient = new FakeAiClient([goodPlan]);
  const deps = { aiClient, entitlement: new FakeEntitlementGateway(), clock: fakeClock() };

  await handleGeneratePlan({ ...oneDayPayload, pesoKg: 82.5 }, userId, deps);
  assert(aiClient.lastPrompt?.includes('A pessoa pesa 82.5 kg'));

  const invalid = await handleGeneratePlan({ ...oneDayPayload, pesoKg: 5 }, 'user-2', deps);
  assertEquals(invalid.status, 400);

  await handleGeneratePlan(oneDayPayload, 'user-3', deps);
  assert(aiClient.lastPrompt?.includes('não informou o próprio peso'));
});

/** O plano bom, com supino no peito e a lista do que a dor no ombro não deixa. */
const shoulderPayload = { ...oneDayPayload, dor: 'dor no ombro direito' };
function shoulderPlan(chest: string) {
  const plan = structuredClone(goodPlan);
  plan.days[0]!.exercises[0]!.name = chest;
  return { ...plan, avoid: ['supino', 'desenvolvimento'] };
}

Deno.test('handleGeneratePlan — com dor, o exercício proibido volta para a IA com a explicação', async () => {
  const aiClient = new FakeAiClient([shoulderPlan('Supino reto'), shoulderPlan('Peck deck')]);
  const result = await handleGeneratePlan(shoulderPayload, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
  });

  assert(result.status === 200);
  assertEquals(result.body.meta.retries, 1);
  assertEquals(result.body.plan.days[0]?.exercises[0]?.name, 'Peck deck');
  assert(aiClient.lastPrompt?.includes('dor no ombro direito'));
  assert(aiClient.lastPrompt?.includes('"Supino reto", que força o lugar com dor'));
  assert(!('avoid' in result.body.plan));
});

Deno.test('handleGeneratePlan — se a IA insistir, o exercício que força a dor sai do plano', async () => {
  const logs: string[] = [];
  const original = console.log;
  console.log = (line: string) => logs.push(line);
  try {
    const result = await handleGeneratePlan(shoulderPayload, userId, {
      aiClient: new FakeAiClient([shoulderPlan('SUPINO inclinado')]),
      entitlement: new FakeEntitlementGateway(),
      clock: fakeClock(),
    });
    assert(result.status === 200);
    assertEquals(result.body.meta.fallbackUsed, false);
    assertEquals(
      result.body.plan.days[0]?.exercises.map(({ order, name }) => [order, name]),
      [[1, 'Exercício costas'], [2, 'Exercício quadriceps'], [3, 'Exercício posterior']],
    );
  } finally {
    console.log = original;
  }
  // Dado de saúde fica fora do log.
  assert(logs.join().includes('"painfulRemoved":1'));
  assert(!/ombro|supino/i.test(logs.join()));
});

Deno.test('handleGeneratePlan — um dia que só tem o que força a dor não é entregue', async () => {
  const plan = { ...rawPlanWith(['peito', 'costas']), avoid: ['exercício'] };
  const result = await handleGeneratePlan(shoulderPayload, userId, {
    aiClient: new FakeAiClient([plan]),
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
  });
  assert(result.status === 200);
  assertEquals(result.body.meta.fallbackUsed, true);
});

Deno.test('handleGeneratePlan — sem dor contada, a lista da IA não tira nada', async () => {
  for (const dor of [undefined, '  ']) {
    const aiClient = new FakeAiClient([shoulderPlan('Supino reto')]);
    const result = await handleGeneratePlan({ ...oneDayPayload, dor }, userId, {
      aiClient,
      entitlement: new FakeEntitlementGateway(),
      clock: fakeClock(),
    });
    assert(result.status === 200);
    assertEquals(result.body.plan.days[0]?.exercises.length, 4);
    assert(!aiClient.lastPrompt?.includes('<dor>'));
  }
});

Deno.test('handleGeneratePlan — músculo sem exercício seguro fica livre do mínimo, até dois', async () => {
  const run = async (muscles: string[], skippedMuscles: string[]) => {
    const aiClient = new FakeAiClient([{
      ...rawPlanWith(muscles),
      avoid: ['supino'],
      skippedMuscles,
    }]);
    await handleGeneratePlan(shoulderPayload, userId, {
      aiClient,
      entitlement: new FakeEntitlementGateway(),
      clock: fakeClock(),
    });
    return aiClient.callCount;
  };
  assertEquals(await run(['costas', 'quadriceps', 'posterior', 'abdomen'], ['peito']), 1);
  assertEquals(
    await run(['costas', 'biceps', 'triceps', 'abdomen'], ['peito', 'quadriceps', 'posterior']),
    3,
  );
});

Deno.test('handleGeneratePlan — dor longa demais devolve 400', async () => {
  const result = await handleGeneratePlan({ ...oneDayPayload, dor: 'a'.repeat(301) }, userId, {
    aiClient: new FakeAiClient([goodPlan]),
    entitlement: new FakeEntitlementGateway(),
  });
  assertEquals(result.status, 400);
});

Deno.test('handleGeneratePlan — cargas da IA muito acima do que a pessoa usou baixam', async () => {
  const plan = structuredClone(goodPlan);
  Object.assign(plan.days[0]!.exercises[0]!, { name: 'Supino reto com barra', loadKg: 70 });
  Object.assign(plan.days[0]!.exercises[1]!, { name: 'Levantamento terra', loadKg: 90 });
  const aiClient = new FakeAiClient([plan]);
  const historico = [{ nome: 'Supino reto', cargaKg: 20, repeticoes: 12 }];
  const result = await handleGeneratePlan({ ...oneDayPayload, pesoKg: 80, historico }, userId, {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
  });

  assert(result.status === 200);
  const [supino, terra] = result.body.plan.days[0]!.exercises;
  assert(supino!.loadKg <= 22.5 && supino!.loadKg > 0);
  assert(terra!.loadKg < 90 && terra!.loadKg > 0);
  assert(aiClient.lastPrompt?.includes('Supino reto: 20 kg x 12'));

  await handleGeneratePlan(oneDayPayload, 'user-2', {
    aiClient,
    entitlement: new FakeEntitlementGateway(),
    clock: fakeClock(),
  });
  assert(!aiClient.lastPrompt?.includes('<historico>'));
});
