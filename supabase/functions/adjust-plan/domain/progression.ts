import type { Exercise, PlanDay, TrainingPlan } from '../../generate-plan/domain/plan.ts';
import type { LoadProfile } from '../../generate-plan/domain/startingLoad.ts';
import type { ExerciseSummary, WeekSummary } from './adjustRequest.ts';
import type { FeedbackReading, Feeling } from './feedbackReading.ts';

import {
  gymLoadBelow,
  nearestGymLoad,
  nextGymLoad,
  previousGymLoad,
} from '../../generate-plan/domain/gymLoad.ts';
import { startingLoadLimit } from '../../generate-plan/domain/startingLoad.ts';
import { isAvoided, normalizeName } from './feedbackReading.ts';

/**
 * Regras de progressão, sem IA: o mesmo treino com o mesmo feedback dá sempre
 * o mesmo plano.
 */

const EASY_RPE = 6;
const RAISE_UP_TO_RPE = 7;
const REDUCE_FROM_RPE = 9;
/** Fazer até esta fração das séries conta como "muitas não foram feitas". */
const FEW_SETS_RATIO = 0.5;

/** Folga de um exercício que entra no lugar de outro. */
const SWAP_CHANGE = -0.1;
/** Outro movimento, e não uma variação: a carga antiga diz pouco sobre a nova. */
const NEW_MOVEMENT_CHANGE = -0.5;
/** Nos pesos leves, o próximo que existe pode ser um pulo maior que isto. */
const MAX_GENTLE_RAISE = 0.1;
const REPS_CAP = 30;
const SECONDS_STEP = 5;
const SECONDS_CAP = 120;

/** Quanto mudar a carga, em fração. Zero mantém. */
type Change = 0 | 0.025 | 0.05 | -0.05 | typeof SWAP_CHANGE | typeof NEW_MOVEMENT_CHANGE;

export function decideChange(
  exercise: Pick<Exercise, 'reps'>,
  done: ExerciseSummary | undefined,
  feeling: Feeling | undefined,
  pain: boolean,
): Change {
  // O que o usuário disse deste exercício vale mesmo sem séries registradas.
  if (feeling === 'pesado') return -0.05;

  if (!done || done.completedSets === 0) return 0;
  if (done.avgRpe !== null && done.avgRpe >= REDUCE_FROM_RPE) return -0.05;
  if (done.completedSets <= done.plannedSets * FEW_SETS_RATIO) return -0.05;

  // Com dor em qualquer lugar, nada sobe nesta semana.
  if (pain || done.completedSets < done.plannedSets) return 0;

  const range = parseReps(exercise.reps);
  if (range && done.avgReps !== null && done.avgReps < range.min) return 0;

  if (done.avgRpe !== null) {
    if (done.avgRpe <= EASY_RPE) return 0.05;
    return done.avgRpe <= RAISE_UP_TO_RPE ? 0.025 : 0;
  }
  // Esforço desconhecido: só sobe com outro sinal de que sobrou.
  const aboveRange = range !== null && done.avgReps !== null && done.avgReps > range.max;
  return aboveRange || feeling === 'leve' ? 0.025 : 0;
}

/** Carga nova, num peso que existe na academia. Toda mudança move ao menos um. */
export function applyToLoad(plannedKg: number, performedKg: number | null, change: Change): number {
  if (change === 0) return plannedKg;
  const planned = plannedKg > 0 ? plannedKg : Infinity;
  // Parte do que a pessoa levantou de verdade, que pode não ser o planejado.
  const performed = performedKg !== null && performedKg > 0 ? performedKg : plannedKg;
  const target = performed * (1 + change);
  if (change > 0) {
    return Math.max(nearestGymLoad(target), nextGymLoad(performed));
  }
  // Reduzir nunca deixa a carga acima do plano.
  return Math.min(
    nearestGymLoad(target),
    previousGymLoad(performed),
    planned === Infinity ? planned : gymLoadBelow(planned),
  );
}

/**
 * Se subir agora seria um pulo grande para quem só sentiu um pouco de folga.
 * Aí o peso espera a pessoa achar fácil.
 */
function isTooBigARaise(exercise: Exercise, done: ExerciseSummary | undefined, change: Change) {
  const performed = done?.avgLoadKg || exercise.loadKg;
  return change === 0.025 && performed > 0 && (done?.avgRpe ?? null) !== null &&
    applyToLoad(exercise.loadKg, performed, change) > performed * (1 + MAX_GENTLE_RAISE) + 0.001;
}

interface RepRange {
  min: number;
  max: number;
  seconds: boolean;
  suffix: string;
}

/** Lê "8-10", "12", "30-45s" e "10-12 por perna". `null` se não for número. */
export function parseReps(reps: string): RepRange | null {
  const match = /^\s*(\d+)(?:\s*(?:-|–|a)\s*(\d+))?(.*)$/i.exec(reps);
  if (!match) return null;
  const min = Number(match[1]);
  const suffix = match[3];
  return {
    min,
    max: match[2] === undefined ? min : Number(match[2]),
    seconds: /^\s*s(eg(undos?)?)?\b/i.test(suffix),
    suffix,
  };
}

/** Sem carga, sobe uma repetição (ou 5 s) por ajuste, até um teto. */
function raiseReps(reps: string): string {
  const range = parseReps(reps);
  if (!range || /^\s*min/i.test(range.suffix)) return reps;
  const step = range.seconds ? SECONDS_STEP : 1;
  if (range.max + step > (range.seconds ? SECONDS_CAP : REPS_CAP)) return reps;
  const numbers = range.min === range.max
    ? `${range.min + step}`
    : `${range.min + step}-${range.max + step}`;
  return `${numbers}${range.suffix}`;
}

function adjustExercise(exercise: Exercise, performedKg: number | null, change: Change): Exercise {
  if (change === 0) return exercise;
  if (exercise.loadKg > 0 || (performedKg ?? 0) > 0) {
    return { ...exercise, loadKg: applyToLoad(exercise.loadKg, performedKg, change) };
  }
  if (change > 0) return { ...exercise, reps: raiseReps(exercise.reps) };
  // Peso corporal: alivia uma série, sem passar de duas para uma.
  return { ...exercise, sets: exercise.sets > 2 ? exercise.sets - 1 : exercise.sets };
}

const capitalize = (name: string) => name.charAt(0).toLocaleUpperCase('pt-BR') + name.slice(1);

function adjustDay(
  day: PlanDay,
  summary: WeekSummary,
  reading: FeedbackReading | null,
  pain: boolean,
  profile: LoadProfile,
): PlanDay {
  const doneDay = summary.days.find((d) => d.dayIndex === day.dayIndex && d.completed);
  const names = new Set(day.exercises.map((e) => normalizeName(e.name)));

  const exercises = day.exercises.map((exercise) => {
    // Quem decide a volta é o usuário, no app.
    if (exercise.paused) return exercise;
    const done = doneDay?.exercises.find((e) => e.name === exercise.name);
    const noted = reading?.exercises.find(
      (e) => e.dayIndex === day.dayIndex && e.order === exercise.order,
    );
    // Aliviar a carga ainda forçaria a região dolorida: o exercício sai do treino.
    if (noted?.feeling === 'dor') return { ...exercise, paused: true };

    // O geral só vale para o que foi feito: não há o que concluir do resto.
    const overall = done && done.completedSets > 0 ? reading?.overall : undefined;
    // A IA costuma repetir o geral em cada exercício; isso não é uma citação.
    const own = noted?.feeling === reading?.overall ? undefined : noted?.feeling;
    const decided = decideChange(exercise, done, own ?? overall, pain);
    const change = isTooBigARaise(exercise, done, decided) ? 0 : decided;
    const adjusted = adjustExercise(exercise, done?.avgLoadKg ?? null, change);

    // Com dor não há troca: a variação costuma forçar a mesma região.
    const swap = pain ? null : noted?.swapFor;
    if (!swap || names.has(normalizeName(swap))) return adjusted;
    names.add(normalizeName(swap));
    // Exercício novo: nunca acima do plano, com folga, e dentro do teto dele. Um
    // leg press não diz quanto a pessoa aguenta na cadeira extensora.
    const slack = isAvoided(exercise.name, reading?.avoid) ? NEW_MOVEMENT_CHANGE : SWAP_CHANGE;
    const loadKg = exercise.loadKg > 0 && !noted?.swapBodyweight
      ? Math.min(
        applyToLoad(Math.min(exercise.loadKg, adjusted.loadKg), null, slack),
        startingLoadLimit(swap, exercise.reps, profile) ?? Infinity,
      )
      : 0;
    return { ...adjusted, name: capitalize(swap), loadKg, notes: null };
  });

  return { ...day, exercises };
}

export function adjustDays(
  plan: TrainingPlan,
  summary: WeekSummary,
  reading: FeedbackReading | null,
  /** O usuário falou de dor, no texto ou na leitura da IA. */
  pain = false,
  /** O que se sabe da pessoa, para a carga das trocas. */
  known: Omit<LoadProfile, 'nivel'> = {},
): PlanDay[] {
  const profile = { ...known, nivel: plan.level };
  return plan.days.map((day) => adjustDay(day, summary, reading, pain, profile));
}
