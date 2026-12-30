import { z } from 'zod';

import type { AiPlanResponse } from './aiPlanResponse.ts';
import type { OnboardingData } from './onboarding.ts';

/**
 * Regras que um plano recém-criado precisa cumprir. De onde vem cada número, e
 * quais ainda esperam um profissional, está em `docs/estudo-do-treino.md`.
 */

export const MusculoSchema = z.enum([
  'peito',
  'costas',
  'ombros',
  'biceps',
  'triceps',
  'quadriceps',
  'posterior',
  'gluteos',
  'panturrilha',
  'abdomen',
  'corpo_todo',
]);
export type Musculo = z.infer<typeof MusculoSchema>;

/** Os que todo plano precisa treinar. Os menores já trabalham junto com estes. */
export const REQUIRED_MUSCLES = ['peito', 'costas', 'quadriceps', 'posterior'] as const;

export const MUSCLE_LABELS: Record<(typeof REQUIRED_MUSCLES)[number], string> = {
  peito: 'peito',
  costas: 'costas',
  quadriceps: 'frente da coxa (quadriceps)',
  posterior: 'parte de trás da coxa (posterior)',
};

export interface SetRange {
  min: number;
  max: number;
}

const HYPERTROPHY_SETS: Record<OnboardingData['nivel'], SetRange> = {
  iniciante: { min: 6, max: 10 },
  intermediario: { min: 10, max: 14 },
  avancado: { min: 12, max: 18 },
};

const OTHER_SETS: Record<OnboardingData['nivel'], SetRange> = {
  iniciante: { min: 4, max: 8 },
  intermediario: { min: 6, max: 10 },
  avancado: { min: 8, max: 12 },
};

/** Com poucos dias, o mínimo da tabela não cabe: cai para isto por dia. */
const MIN_SETS_PER_DAY = 3;

/** Séries diretas por semana de cada músculo obrigatório. */
export function weeklySetRange(onboarding: OnboardingData): SetRange {
  const table = onboarding.objetivo === 'ganho_massa' ? HYPERTROPHY_SETS : OTHER_SETS;
  const { min, max } = table[onboarding.nivel];
  return { min: Math.min(min, MIN_SETS_PER_DAY * onboarding.diasDisponiveis), max };
}

/** Quantos exercícios cada dia deve ter. Escolha nossa, à espera de um profissional. */
export const EXERCISES_PER_DAY = { min: 4, max: 6 } as const;

/** Força pede cada músculo em 2 dias; com 1 dia na semana, não há como. */
export function needsTwoDays(onboarding: OnboardingData): boolean {
  return onboarding.objetivo === 'forca' && onboarding.diasDisponiveis >= 2;
}

/**
 * O que o plano descumpre, em frases que voltam para a IA na próxima tentativa.
 * Sem o músculo dos exercícios não há o que contar, e a lista sai vazia. Os de
 * `skipped` ficam sem mínimo, porque a dor da pessoa não deixa treinar.
 */
export function findPlanProblems(
  days: AiPlanResponse['days'],
  onboarding: OnboardingData,
  skipped: Musculo[] = [],
): string[] {
  const problems: string[] = [];

  for (const day of days) {
    const names = day.exercises.map((exercise) => exercise.name.trim().toLowerCase());
    const repeated = names.find((name, index) => names.indexOf(name) !== index);
    if (repeated) problems.push(`O dia ${day.dayIndex} repete o exercício "${repeated}".`);
  }

  const exercises = days.flatMap((day) =>
    day.exercises.map((exercise) => ({ ...exercise, dayIndex: day.dayIndex }))
  );
  if (exercises.every((exercise) => exercise.muscle === undefined)) return problems;

  for (const day of days) {
    const count = day.exercises.length;
    if (count < EXERCISES_PER_DAY.min) {
      problems.push(
        `O dia ${day.dayIndex} tem ${count} exercícios, precisa de ${EXERCISES_PER_DAY.min} a ${EXERCISES_PER_DAY.max}. Acrescente ${
          EXERCISES_PER_DAY.min - count
        }, de outros músculos se os do dia já tiverem as séries da semana.`,
      );
    } else if (count > EXERCISES_PER_DAY.max) {
      problems.push(
        `O dia ${day.dayIndex} tem ${count} exercícios, precisa de ${EXERCISES_PER_DAY.min} a ${EXERCISES_PER_DAY.max}. Tire ${
          count - EXERCISES_PER_DAY.max
        }.`,
      );
    }
  }

  const { min, max } = weeklySetRange(onboarding);
  for (const muscle of REQUIRED_MUSCLES) {
    const label = MUSCLE_LABELS[muscle];
    const direct = exercises.filter((exercise) => exercise.muscle === muscle);
    const sets = direct.reduce((total, exercise) => total + exercise.sets, 0);
    const isSkipped = skipped.includes(muscle);
    if (isSkipped && sets <= max) continue;
    if (sets === 0) {
      problems.push(`O plano não tem nenhum exercício de ${label}.`);
    } else if (sets < min) {
      problems.push(
        `${label}: ${sets} séries na semana, precisa de ${min} a ${max}. Acrescente ${min - sets}.`,
      );
    } else if (sets > max) {
      problems.push(
        `${label}: ${sets} séries na semana, precisa de ${min} a ${max}. Tire ${sets - max}.`,
      );
    }
    const trainedDays = new Set(direct.map((exercise) => exercise.dayIndex)).size;
    if (needsTwoDays(onboarding) && trainedDays === 1) {
      problems.push(`${label}: aparece em 1 dia só, precisa aparecer em 2 dias diferentes.`);
    }
  }
  return problems;
}

/** Exercícios de segurar a posição, em que o alvo é tempo. */
const HOLD_NAME = /prancha|isom[eé]tric|cadeirinha|wall sit/i;
/** Abaixo disto, um número solto numa prancha pode ser mesmo repetição (toques). */
const MIN_HOLD_SECONDS = 20;

/**
 * O app reconhece tempo pelo "s" depois do número ("30-45s"). A IA às vezes
 * escreve "30 segundos", ou esquece a unidade numa prancha.
 */
export function normalizeReps(name: string, reps: string): string {
  const text = reps.trim().replace(/(\d)\s*(?:segundos?|segs?|s)(?![\p{L}\d])\.?/giu, '$1s');
  const range = /^(\d+)(?:\s*(?:-|a)\s*\d+)?$/.exec(text);
  return range && HOLD_NAME.test(name) && Number(range[1]) >= MIN_HOLD_SECONDS ? `${text}s` : text;
}
