import { normalizeName } from './exerciseName.ts';
import { toGymLoad } from './gymLoad.ts';

import type { CargaUsada, OnboardingData } from './onboarding.ts';
import type { TrainingPlan } from './plan.ts';

/**
 * Teto da carga com que um exercício novo começa, num plano novo ou numa troca. A IA chuta alto: quem já fez algo
 * parecido parte do que usou, e os outros têm um limite pelo nível e pelo peso
 * do corpo. Os números são cautela nossa, à espera de um profissional, ver
 * `docs/estudo-do-treino.md`.
 */

/** O que se sabe da pessoa para escolher a carga. */
export type LoadProfile = Pick<OnboardingData, 'nivel' | 'pesoKg' | 'historico'>;

interface Movement {
  /** Procurado no nome sem acentos e em minúsculas. */
  pattern: RegExp;
  /** Teto do intermediário, como fração do peso do corpo. */
  share: number;
  /** Feito com um peso só, mesmo com halter: não se divide entre as mãos. */
  single?: boolean;
}

// A ordem importa: vale o primeiro que combinar ("agachamento búlgaro" não é
// agachamento, "panturrilha no leg press" não é leg press).
const MOVEMENTS: Movement[] = [
  { pattern: /panturrilha|gemeos/, share: 0.5 },
  { pattern: /leg ?press/, share: 1 },
  { pattern: /afundo|avanco|passada|bulgaro|step/, share: 0.25 },
  { pattern: /goblet|swing/, share: 0.2, single: true },
  { pattern: /agachamento|hack|squat/, share: 0.5 },
  { pattern: /stiff|romeno/, share: 0.4 },
  { pattern: /\bterra\b|deadlift/, share: 0.5 },
  { pattern: /elevacao pelvica|hip thrust/, share: 0.5 },
  { pattern: /glute|coice/, share: 0.15 },
  { pattern: /abdutora|adutora|abducao|aducao/, share: 0.3 },
  { pattern: /flexora|(flexao|flexor) de (joelho|perna)/, share: 0.25 },
  { pattern: /extensora|extensao de (joelho|perna)/, share: 0.3 },
  { pattern: /(crucifixo|voador|peck ?deck|fly) (inverso|invertido)|face ?pull/, share: 0.12 },
  { pattern: /crucifixo|voador|peck ?deck|cross ?over|\bfly\b/, share: 0.25 },
  { pattern: /supino|chest press/, share: 0.4 },
  { pattern: /pull ?over/, share: 0.2, single: true },
  { pattern: /puxada|pull ?down/, share: 0.4 },
  { pattern: /remada alta/, share: 0.2 },
  { pattern: /remada/, share: 0.35 },
  { pattern: /desenvolvimento|militar|shoulder press|arnold/, share: 0.25 },
  { pattern: /elevacao (lateral|frontal)/, share: 0.16 },
  { pattern: /encolhimento/, share: 0.4 },
  { pattern: /triceps|frances/, share: 0.2 },
  { pattern: /rosca|biceps/, share: 0.2 },
];
/** Para o que não está na lista. */
const OTHER_SHARE = 0.15;

const LEVEL_FACTOR: Record<OnboardingData['nivel'], number> = {
  iniciante: 0.6,
  intermediario: 1,
  avancado: 1.8,
};

/** Quem não contou o peso é tratado como alguém leve. */
const ASSUMED_BODY_KG = 60;

/** Quanto o começo pode passar do que a pessoa já usou. */
const MAX_ABOVE_USED = 1.1;

/** O peso de cada mão, a partir do total numa barra ou máquina, e o contrário. */
const TOTAL_TO_HAND = 0.4;
const HAND_TO_TOTAL = 2;

/** O número é o peso de uma mão só. */
const PER_HAND = /halter|kettlebell|unilateral|arnold|elevacao (lateral|frontal)/;
/** Aqui, mais peso é mais ajuda: um teto deixaria mais difícil. */
const ASSISTED = /gravit|assistid/;

interface Reading {
  name: string;
  movement: Movement | undefined;
  perHand: boolean;
}

function read(rawName: string): Reading {
  const name = normalizeName(rawName);
  const movement = MOVEMENTS.find(({ pattern }) => pattern.test(name));
  return { name, movement, perHand: movement?.single !== true && PER_HAND.test(name) };
}

/** O começo de "8-10", ou `null` se não há número ou se são segundos. */
function minimumReps(reps: string): number | null {
  const match = /^\D*(\d+)/.exec(reps);
  return match && !/\ds/i.test(reps) ? Number(match[1]) : null;
}

/** O que a pessoa usou, visto como carga deste exercício. */
function limitFromHistory(target: Reading, reps: string, history: CargaUsada[]): number | null {
  const sources = history.map((used) => ({ used, reading: read(used.nome) }));
  const sameMovement = sources.filter(({ reading }) =>
    target.movement !== undefined && reading.movement === target.movement
  );
  // Do mais parecido para o menos. Entre iguais, vale o mais leve.
  const closest = [
    sources.filter(({ reading }) => reading.name === target.name),
    sameMovement.filter(({ reading }) => reading.perHand === target.perHand),
    sameMovement,
  ].find((group) => group.length > 0);
  if (!closest) return null;

  const minimum = minimumReps(reps);
  return Math.min(...closest.map(({ used, reading }) => {
    const sides = reading.perHand === target.perHand
      ? 1
      : target.perHand
      ? TOTAL_TO_HAND
      : HAND_TO_TOTAL;
    // Mais repetições que antes pedem menos carga (fórmula de Epley).
    const effort = minimum === null ? 1 : (30 + used.repeticoes) / (30 + minimum);
    return used.cargaKg * sides * Math.min(effort, MAX_ABOVE_USED);
  }));
}

function limitFromLevel(target: Reading, { nivel, pesoKg }: LoadProfile): number {
  const share = target.movement?.share ?? OTHER_SHARE;
  const sides = target.perHand ? TOTAL_TO_HAND : 1;
  return (pesoKg ?? ASSUMED_BODY_KG) * share * LEVEL_FACTOR[nivel] * sides;
}

/** A maior carga com que este exercício pode começar, ou `null` se não há teto. */
export function startingLoadLimit(
  name: string,
  reps: string,
  profile: LoadProfile,
): number | null {
  const target = read(name);
  if (ASSISTED.test(target.name)) return null;
  return toGymLoad(
    limitFromHistory(target, reps, profile.historico ?? []) ??
      limitFromLevel(target, profile),
  );
}

/** O plano com as cargas dentro do teto, e quantas precisaram baixar. */
export function withSafeStartingLoads(
  plan: TrainingPlan,
  profile: LoadProfile,
): { plan: TrainingPlan; lowered: number } {
  let lowered = 0;
  const days = plan.days.map((day) => ({
    ...day,
    exercises: day.exercises.map((exercise) => {
      const limit = startingLoadLimit(exercise.name, exercise.reps, profile);
      if (limit === null || exercise.loadKg <= limit) return exercise;
      lowered += 1;
      return { ...exercise, loadKg: limit };
    }),
  }));
  return { plan: { ...plan, days }, lowered };
}
