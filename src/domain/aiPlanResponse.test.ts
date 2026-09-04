import { parseAiPlan } from './aiPlanResponse';
import {
  makeNumberOutOfRangeRawAiPlan,
  validRawAiPlan,
  aiPlanSchemaCases,
} from './__fixtures__/aiPlan';
import { runSchemaMatrix } from './__fixtures__/schemaMatrix';

describe('parseAiPlan — matriz obrigatória de schema', () => {
  // Arcabouço A.0: registra os 4 it() (válido + 3 quebrados) contra parseAiPlan.
  runSchemaMatrix(parseAiPlan, aiPlanSchemaCases());
});

describe('parseAiPlan — caso outOfRange (sets: -3)', () => {
  // O fixture deixou outOfRange = days[0].exercises[0].sets = -3 na dependência
  // do range-check de `sets` como int >= 1. Se este teste falhar, o schema
  // NÃO está pegando o caso — avisar o Timoneiro, não silenciar.
  it('rejeita sets negativo sem lançar e com erro string', () => {
    const raw = makeNumberOutOfRangeRawAiPlan();
    const run = () => parseAiPlan(raw);
    expect(run).not.toThrow();

    const result = run();
    expect(result.success).toBe(false);
    if (!result.success) {
      expect(result.error).toMatch(/sets/i);
    }
  });
});

describe('parseAiPlan — normalização', () => {
  /** Cópia JSON pura do payload válido (nunca muta a fixture congelada). */
  function cloneValid(): Record<string, unknown> {
    return JSON.parse(JSON.stringify(validRawAiPlan));
  }

  it('ordena days por dayIndex e exercises por order', () => {
    const raw = cloneValid();
    const days = raw.days as { dayIndex: number; exercises: { order: number }[] }[];
    days.reverse();
    for (const day of days) {
      day.exercises.reverse();
    }

    const result = parseAiPlan(raw);
    expect(result.success).toBe(true);
    if (!result.success) return;

    const dayIndexes = result.data.days.map((d) => d.dayIndex);
    expect(dayIndexes).toEqual([...dayIndexes].sort((a, b) => a - b));
    for (const day of result.data.days) {
      const orders = day.exercises.map((e) => e.order);
      expect(orders).toEqual([...orders].sort((a, b) => a - b));
    }
  });

  it('preenche defaults quando version/status/generatedAt estão ausentes', () => {
    const raw = cloneValid();
    delete raw.version;
    delete raw.status;
    delete raw.generatedAt;

    const before = Date.now();
    const result = parseAiPlan(raw);
    const after = Date.now();

    expect(result.success).toBe(true);
    if (!result.success) return;

    expect(result.data.version).toBe(1);
    expect(result.data.status).toBe('active');
    const generatedAtMs = Date.parse(result.data.generatedAt);
    expect(generatedAtMs).toBeGreaterThanOrEqual(before);
    expect(generatedAtMs).toBeLessThanOrEqual(after);
  });

  it('preserva version/status/generatedAt quando presentes', () => {
    const result = parseAiPlan(cloneValid());
    expect(result.success).toBe(true);
    if (!result.success) return;

    expect(result.data.version).toBe(validRawAiPlan.version);
    expect(result.data.status).toBe(validRawAiPlan.status);
    expect(result.data.generatedAt).toBe(validRawAiPlan.generatedAt);
  });

  it('materializa restSeconds/notes ausentes como null', () => {
    const raw = cloneValid();
    const firstExercise = (raw.days as { exercises: Record<string, unknown>[] }[])[0].exercises[0];
    delete firstExercise.restSeconds;
    delete firstExercise.notes;

    const result = parseAiPlan(raw);
    expect(result.success).toBe(true);
    if (!result.success) return;

    const normalized = result.data.days[0].exercises.find((e) => e.order === 1);
    expect(normalized?.restSeconds).toBeNull();
    expect(normalized?.notes).toBeNull();
  });
});

describe('parseAiPlan — nunca lança em entradas hostis', () => {
  it('devolve { success: false } para null, undefined e primitivos', () => {
    for (const input of [null, undefined, 0, '', NaN, [], 'texto', Symbol('x')]) {
      expect(() => parseAiPlan(input)).not.toThrow();
      const result = parseAiPlan(input);
      expect(result.success).toBe(false);
      if (!result.success) {
        expect(typeof result.error).toBe('string');
        expect(result.error.trim().length).toBeGreaterThan(0);
      }
    }
  });

  it('devolve { success: false } para objeto com days não-array', () => {
    const result = parseAiPlan({ ...JSON.parse(JSON.stringify(validRawAiPlan)), days: 'nope' });
    expect(result.success).toBe(false);
  });
});
