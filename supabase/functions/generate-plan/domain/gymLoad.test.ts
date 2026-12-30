import { assert, assertEquals } from '@std/assert';

import { validRawAiPlan } from './__fixtures__/aiPlan.ts';
import { parseAiPlan } from './aiPlanResponse.ts';
import {
  gymLoadBelow,
  nearestGymLoad,
  nextGymLoad,
  previousGymLoad,
  toGymLoad,
} from './gymLoad.ts';

// Os mesmos casos de `PesoAcademiaTests.swift`.
Deno.test('gymLoad — só pesos que existem na academia', () => {
  const cases: [number, number, number, number, number][] = [
    // kg, abaixo, próximo, anterior, mais perto
    [0.5, 1, 1, 1, 1],
    [1, 1, 2, 1, 1],
    [10.5, 10, 11, 10, 10],
    [19.7, 19, 20, 19, 20],
    [20, 20, 22.5, 19, 20],
    [22.5, 22.5, 25, 20, 22.5],
    [42, 40, 42.5, 40, 42.5],
    [0.7 * 50, 35, 37.5, 32.5, 35],
  ];
  for (const [kg, below, next, previous, nearest] of cases) {
    assertEquals(gymLoadBelow(kg), below, `abaixo de ${kg}`);
    assertEquals(nextGymLoad(kg), next, `próximo de ${kg}`);
    assertEquals(previousGymLoad(kg), previous, `anterior de ${kg}`);
    assertEquals(nearestGymLoad(kg), nearest, `perto de ${kg}`);
  }
});

Deno.test('toGymLoad — arredonda para baixo e mantém o peso do corpo', () => {
  assertEquals([0, 0.4, 14, 27, 44].map(toGymLoad), [0, 1, 14, 25, 42.5]);
});

Deno.test('parseAiPlan — a IA não escolhe pesos que não existem', () => {
  const parsed = parseAiPlan(validRawAiPlan);
  assert(parsed.success);
  // Ela mandou 60, 22 e 25.
  assertEquals(parsed.data.days[0]!.exercises.map((exercise) => exercise.loadKg), [60, 20, 25]);
});
