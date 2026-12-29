import { isAvoided } from './exerciseName.ts';

import type { AiPlanResponse } from './aiPlanResponse.ts';
import type { OnboardingData } from './onboarding.ts';
import type { TrainingPlan } from './plan.ts';
import type { Musculo } from './planQuality.ts';

/**
 * Cuidado com a dor ou lesão contada no onboarding. A IA diz quais movimentos
 * forçam o lugar; conferir que eles não estão no plano é trabalho do código.
 */

/** Mais que isto e a IA estaria usando a dor para fugir das regras. */
const MAX_SKIPPED_MUSCLES = 2;

/** Músculos sem nenhum exercício que poupe o lugar com dor. */
export function skippedMuscles(answer: AiPlanResponse, onboarding: OnboardingData): Musculo[] {
  return onboarding.dor === undefined
    ? []
    : (answer.skippedMuscles ?? []).slice(0, MAX_SKIPPED_MUSCLES);
}

/** Exercícios do plano que a própria IA disse que forçam o lugar com dor. */
export function findPainProblems(answer: AiPlanResponse, onboarding: OnboardingData): string[] {
  if (onboarding.dor === undefined) return [];
  return answer.days.flatMap((day) =>
    day.exercises
      .filter((exercise) => isAvoided(exercise.name, answer.avoid))
      .map((exercise) =>
        `O dia ${day.dayIndex} tem "${exercise.name}", que força o lugar com dor. Troque por um exercício que poupe esse lugar.`
      )
  );
}

/**
 * Tira do plano o que força o lugar com dor. `null` quando algum dia ficaria
 * sem nada: aí o plano não serve.
 */
export function withoutPainful(plan: TrainingPlan, avoid: string[] = []): TrainingPlan | null {
  const days = plan.days.map((day) => ({
    ...day,
    exercises: day.exercises
      .filter((exercise) => !isAvoided(exercise.name, avoid))
      .map((exercise, index) => ({ ...exercise, order: index + 1 })),
  }));
  return days.some((day) => day.exercises.length === 0) ? null : { ...plan, days };
}
