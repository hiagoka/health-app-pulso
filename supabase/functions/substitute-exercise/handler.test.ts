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

const validOption = {
  name: 'Supino inclinado com halteres',
  sets: 3,
  reps: '10-12',
  loadKg: 14,
  restSeconds: 75,
  notes: null,
};

/** Resposta da IA com uma opção por nome. */
function output(names: string[], avoid: string[] = []) {
  return { avoid, options: names.map((name) => ({ ...validOption, name })) };
}

const names = ['Supino inclinado com halteres', 'Crucifixo', 'Flexão de braço', 'Pullover'];
const validOutput = output([...names, 'Crossover', 'Peck deck']);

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
    pesoKg: 100,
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

Deno.test('handleSubstituteExercise — premium: 4 opções na posição do original', async () => {
  const ai = new FakeAiClient([validOutput]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assert(result.status === 200);
  assertEquals(ai.callCount, 1);
  assertEquals(result.body.options.map((option) => option.name), names);
  assertEquals(result.body.options[0], { order: 2, ...validOption });
  // As versões do app de antes da escolha leem só este.
  assertEquals(result.body.exercise, result.body.options[0]);
  assertEquals(result.body.meta, { retries: 0, latencyMs: 100 });
});

Deno.test('handleSubstituteExercise — campos ausentes viram null, e tempo de prancha ganha o "s"', async () => {
  const ai = new FakeAiClient([
    { options: [{ name: 'Prancha', sets: 3, reps: '30-45', loadKg: 12.5 }] },
  ]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assert(result.status === 200);
  assertEquals(result.body.exercise.restSeconds, null);
  assertEquals(result.body.exercise.notes, null);
  assertEquals(result.body.exercise.reps, '30-45s');
  // 12,5 kg não existe na academia.
  assertEquals(result.body.exercise.loadKg, 12);
});

Deno.test('handleSubstituteExercise — uma opção malformada não derruba as outras', async () => {
  const ai = new FakeAiClient([
    { options: [{ name: '', sets: 3 }, ...validOutput.options.slice(0, 4)] },
  ]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assert(result.status === 200);
  assertEquals(ai.callCount, 1);
  assertEquals(result.body.options.length, 4);
});

Deno.test('handleSubstituteExercise — não repete o original, o dia, o que já foi visto nem as próprias opções', async () => {
  const ai = new FakeAiClient([
    output(['  supino RETO ', 'Triceps corda', 'CRUCIFIXO', 'Pullover', 'pullover']),
    output(['Pullover', 'Peck deck', 'Crossover', 'Flexão de braço']),
  ]);
  const body = requestBody({ seen: ['Crucifixo'] });
  const result = await handleSubstituteExercise(body, userId, deps(ai));
  assert(result.status === 200);
  assertEquals(
    result.body.options.map((option) => option.name),
    ['Pullover', 'Peck deck', 'Crossover', 'Flexão de braço'],
  );
  assertEquals(result.body.meta.retries, 1);
  assertStringIncludes(ai.lastPrompt ?? '', 'já viu e não quis');
  assertStringIncludes(ai.lastPrompt ?? '', 'dê só outras: Pullover.');
});

Deno.test('handleSubstituteExercise — varia o movimento antes de repetir, com até 2 de cada', async () => {
  const option = (movement: string, name: string) => ({ ...validOption, movement, name });
  const remadas = ['A', 'B', 'C', 'D'].map((x) => option('Remada', `Remada ${x}`));
  const ai = new FakeAiClient([
    { options: remadas },
    { options: [option('puxada', 'Puxada'), option('pullover', 'Pullover')] },
  ]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assert(result.status === 200);
  assertEquals(ai.callCount, 2);
  assertEquals(
    result.body.options.map((o) => o.name),
    ['Remada A', 'Puxada', 'Pullover', 'Remada B'],
  );
  assert(!('movement' in result.body.exercise));
});

Deno.test('handleSubstituteExercise — outro músculo só entra se faltar do mesmo, e vai marcado', async () => {
  const option = (muscle: string, name: string) => ({ ...validOption, muscle, name });
  const run = async (options: unknown[]) => {
    const ai = new FakeAiClient([{ muscle: 'peito', options }]);
    const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
    assert(result.status === 200);
    return result.body.options.map((o) => [o.name, o.otherMuscle]);
  };
  const costas = [option('costas', 'Pullover'), option('costas', 'Puxada')];
  assertEquals(
    await run([...costas, option('peito', 'Crossover'), option('peito', 'Peck deck')]),
    [['Crossover', undefined], ['Peck deck', undefined]],
  );
  assertEquals(
    await run([...costas, option('peito', 'Crossover')]),
    [['Crossover', undefined], ['Pullover', 'costas'], ['Puxada', 'costas']],
  );
});

Deno.test('handleSubstituteExercise — com menos de 4, devolve as que tem', async () => {
  const ai = new FakeAiClient([output(['Crucifixo', 'Pullover'])]);
  const result = await handleSubstituteExercise(requestBody(), userId, deps(ai));
  assert(result.status === 200);
  assertEquals(result.body.options.length, 2);
  assertEquals(ai.callCount, 3);

  // Se já demorou, não faz a pessoa esperar por mais.
  const lento = new FakeAiClient([output(['Crucifixo'])]);
  let t = 0;
  const demorado = await handleSubstituteExercise(requestBody(), userId, {
    ...deps(lento),
    clock: () => (t += 11_000),
  });
  assertEquals(demorado.status, 200);
  assertEquals(lento.callCount, 1);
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
  const body = requestBody({ reason: 'aparelho ocupado', dor: 'dor no ombro' });

  const ai = new FakeAiClient([
    output(['Supino inclinado com halteres', 'Flexão de braço'], avoid),
    // A lista cresceu: o que já tinha sido aceito também precisa sair.
    output(['Peck deck', 'Crossover', 'Crucifixo', 'Pullover'], [...avoid, 'flexão de braço']),
  ]);
  const result = await handleSubstituteExercise(body, userId, deps(ai));
  assert(result.status === 200);
  assertEquals(
    result.body.options.map((option) => option.name),
    ['Peck deck', 'Crossover', 'Crucifixo', 'Pullover'],
  );
  assert(!('avoid' in result.body));
  assertStringIncludes(ai.lastPrompt ?? '', '<dor>\ndor no ombro\n</dor>');
  assertStringIncludes(
    ai.lastPrompt ?? '',
    'Você já sugeriu Supino inclinado com halteres, que força o lugar com dor',
  );

  // Sem alternativa segura, não sugere nada.
  const insiste = await handleSubstituteExercise(
    body,
    userId,
    deps(new FakeAiClient([output(['Supino declinado'], avoid)])),
  );
  assertEquals(insiste.status, 502);
});

Deno.test('handleSubstituteExercise — sem dor no perfil, o bloco não vai no pedido', async () => {
  for (const dor of [undefined, ' ']) {
    const ai = new FakeAiClient([validOutput]);
    await handleSubstituteExercise(requestBody({ dor }), userId, deps(ai));
    assert(!ai.lastPrompt?.includes('<dor>'));
  }
});

Deno.test('handleSubstituteExercise — a carga das opções não passa muito do que a pessoa usou', async () => {
  const ask = (loadKg: number) => ({
    options: ['Supino reto com barra', 'Supino com halteres', 'Leg press', 'Flexão de braço']
      .map((name) => ({ ...validOption, name, loadKg: name.startsWith('Flexão') ? 0 : loadKg })),
  });
  const loads = async (loadKg: number, extra: Record<string, unknown>) => {
    const ai = new FakeAiClient([ask(loadKg)]);
    const result = await handleSubstituteExercise(requestBody(extra), userId, deps(ai));
    assert(result.status === 200);
    return { loads: result.body.options.map((option) => option.loadKg), prompt: ai.lastPrompt };
  };
  const historico = [{ nome: 'Supino máquina', cargaKg: 20, repeticoes: 12 }];

  const lowered = await loads(200, { historico });
  assertEquals(lowered.loads, [20, 8, 100, 0]);
  assertStringIncludes(lowered.prompt ?? '', 'Supino máquina: 20 kg x 12');
  // O que já veio leve fica como está.
  assertEquals((await loads(5, { historico })).loads, [5, 5, 5, 0]);
  // Versões antigas do app não mandam nada disso: vale o nível.
  assertEquals((await loads(200, { pesoKg: undefined })).loads, [22.5, 9, 60, 0]);
});
