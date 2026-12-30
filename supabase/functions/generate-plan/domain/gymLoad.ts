/**
 * Só os pesos que existem na academia: de 1 em 1 kg nos leves, como nos
 * halteres, e de 2,5 em 2,5 kg a partir de 20. O app tem as mesmas contas em
 * `Pulso/Domain/Workout/PesoAcademia.swift`: mudar uma pede mudar a outra.
 */

const FULL_LOAD_KG = 20;
const LIGHTEST_KG = 1;
/** Evita que o ponto flutuante perca um passo (0.7 * 50 = 34.99…). */
const EPSILON = 0.000_001;

/** O maior que não passa de `kg`, e nunca menos que o menor peso. */
export function gymLoadBelow(kg: number): number {
  const step = kg < FULL_LOAD_KG ? 1 : 2.5;
  return Math.max(LIGHTEST_KG, Math.floor(kg / step + EPSILON) * step);
}

export function nextGymLoad(kg: number): number {
  const base = gymLoadBelow(kg);
  if (base > kg) return base;
  return base + (base < FULL_LOAD_KG ? 1 : 2.5);
}

export function previousGymLoad(kg: number): number {
  const base = gymLoadBelow(kg);
  if (base < kg - EPSILON) return base;
  return Math.max(LIGHTEST_KG, base - (base <= FULL_LOAD_KG ? 1 : 2.5));
}

/** O mais perto; no meio do caminho, o mais leve. */
export function nearestGymLoad(kg: number): number {
  const base = gymLoadBelow(kg);
  const next = nextGymLoad(kg);
  return next - kg < kg - base ? next : base;
}

/** Para as cargas que a IA inventa: arredonda para baixo, e zero é peso do corpo. */
export function toGymLoad(kg: number): number {
  return kg > 0 ? gymLoadBelow(kg) : 0;
}
