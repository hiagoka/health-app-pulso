import { assertEquals, assertStringIncludes } from '@std/assert';

import { findPlanProblems, normalizeReps, weeklySetRange } from './planQuality.ts';

import type { AiPlanResponse } from './aiPlanResponse.ts';
import type { OnboardingData } from './onboarding.ts';
import type { Musculo } from './planQuality.ts';

const beginner: OnboardingData = {
  objetivo: 'ganho_massa',
  nivel: 'iniciante',
  diasDisponiveis: 2,
  equipamento: ['halteres'],
};

type Day = AiPlanResponse['days'][number];

function day(dayIndex: number, muscles: [Musculo | undefined, number][]): Day {
  return {
    dayIndex,
    focus: 'Corpo inteiro',
    exercises: muscles.map(([muscle, sets], index) => ({
      order: index + 1,
      name: `Exercício ${index + 1}`,
      sets,
      reps: '10-12',
      loadKg: 10,
      muscle,
    })),
  };
}

/** Completa o dia até o mínimo de exercícios, com um músculo que não tem regra. */
function filled(muscles: [Musculo, number][]): [Musculo, number][] {
  const rest = Array.from({ length: Math.max(0, 4 - muscles.length) });
  return [...muscles, ...rest.map((): [Musculo, number] => ['abdomen', 3])];
}

const balanced: [Musculo, number][] = [
  ['peito', 3],
  ['costas', 3],
  ['quadriceps', 3],
  ['posterior', 3],
];

Deno.test('weeklySetRange — massa pede mais séries, e poucos dias baixam o mínimo', () => {
  assertEquals(weeklySetRange({ ...beginner, diasDisponiveis: 4 }), { min: 6, max: 10 });
  assertEquals(weeklySetRange({ ...beginner, diasDisponiveis: 1 }), { min: 3, max: 10 });
  assertEquals(
    weeklySetRange({ ...beginner, objetivo: 'perda_peso', diasDisponiveis: 4 }),
    { min: 4, max: 8 },
  );
});

Deno.test('findPlanProblems — plano equilibrado passa', () => {
  assertEquals(findPlanProblems([day(1, balanced), day(2, balanced)], beginner), []);
});

Deno.test('findPlanProblems — aponta o músculo que falta e o que tem séries de menos ou demais', () => {
  const problems = findPlanProblems(
    [
      day(1, filled([['peito', 3], ['quadriceps', 6]])),
      day(2, filled([['quadriceps', 6], ['posterior', 6]])),
    ],
    beginner,
  );
  assertEquals(problems.length, 3);
  assertStringIncludes(problems[0]!, 'peito: 3 séries');
  assertStringIncludes(problems[1]!, 'nenhum exercício de costas');
  assertStringIncludes(problems[2]!, 'Tire 2');
});

Deno.test('findPlanProblems — força precisa de cada músculo em 2 dias', () => {
  const strength: OnboardingData = { ...beginner, objetivo: 'forca' };
  const single = [
    day(1, filled([['peito', 4], ['costas', 4]])),
    day(2, filled([['quadriceps', 4], ['posterior', 4]])),
  ];
  assertEquals(findPlanProblems(single, strength).length, 4);
  assertEquals(findPlanProblems([day(1, balanced), day(2, balanced)], strength), []);
  assertEquals(
    findPlanProblems([day(1, balanced)], { ...strength, diasDisponiveis: 1 }),
    [],
  );
});

Deno.test('findPlanProblems — cada dia tem de 4 a 6 exercícios', () => {
  const extra = (count: number) =>
    Array.from({ length: count }, (): [Musculo, number] => ['ombros', 2]);
  assertEquals(
    findPlanProblems([day(1, [...balanced, ...extra(2)]), day(2, balanced)], beginner),
    [],
  );
  const problems = findPlanProblems(
    [
      day(1, [['peito', 6], ['costas', 6]]),
      day(2, [...balanced.slice(2), ...balanced.slice(2), ...extra(3)]),
    ],
    beginner,
  );
  assertEquals(problems.length, 2);
  assertStringIncludes(problems[0]!, 'O dia 1 tem 2 exercícios, precisa de 4 a 6. Acrescente 2');
  assertStringIncludes(problems[1]!, 'O dia 2 tem 7 exercícios, precisa de 4 a 6. Tire 1');
});

Deno.test('findPlanProblems — exercício repetido no mesmo dia', () => {
  const repeated = day(1, balanced);
  repeated.exercises[1]!.name = ' exercício 1';
  const problems = findPlanProblems([repeated, day(2, balanced)], beginner);
  assertEquals(problems, ['O dia 1 repete o exercício "exercício 1".']);
});

Deno.test('findPlanProblems — sem o músculo dos exercícios, não conta nada', () => {
  assertEquals(findPlanProblems([day(1, [[undefined, 3]])], beginner), []);
});

Deno.test('normalizeReps — tempo sempre com "s"', () => {
  assertEquals(normalizeReps('Prancha abdominal', '60'), '60s');
  assertEquals(normalizeReps('Prancha abdominal', '30-45'), '30-45s');
  assertEquals(normalizeReps('Prancha abdominal', '30 segundos'), '30s');
  assertEquals(normalizeReps('Prancha lateral', '20-30 seg cada lado'), '20-30s cada lado');
  assertEquals(normalizeReps('Prancha', '30-45s'), '30-45s');
});

Deno.test('normalizeReps — repetição continua repetição', () => {
  assertEquals(normalizeReps('Prancha com toque no ombro', '10-12'), '10-12');
  assertEquals(normalizeReps('Supino reto', '20'), '20');
  assertEquals(normalizeReps('Agachamento', '10 por perna'), '10 por perna');
  assertEquals(normalizeReps('Agachamento', '12 séries'), '12 séries');
});
