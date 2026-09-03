import { parseWorkoutLog, WorkoutLogSchema } from './workoutLog';
import { runSchemaMatrix, type SchemaMatrixCases } from './__fixtures__/schemaMatrix';

/** Série válida de referência. Derive cópias com spread; não mute direto. */
const validWorkoutLog = Object.freeze({
  exerciseId: 'ex_supino_reto',
  completedAt: '2026-09-03T12:00:00.000Z',
  loadKgActual: 60,
  reps: 8,
  rpe: 8,
});

/**
 * Casos para `runSchemaMatrix`. O `WorkoutLog` não tem enum próprio, então o
 * slot `invalidEnum` da matriz é ADAPTADO para "valor de tipo errado num campo
 * restrito": `rpe` (inteiro 1..10) recebido como string. É o análogo mais
 * próximo de "valor fora do conjunto permitido" para este schema.
 */
function workoutLogSchemaCases(): SchemaMatrixCases {
  const { completedAt: _completedAt, ...missingCompletedAt } = validWorkoutLog;
  return {
    valid: { ...validWorkoutLog },
    // campo obrigatório faltando: sem `completedAt`.
    missingField: missingCompletedAt,
    // adaptação (sem enum no schema): `rpe` como string em vez de inteiro.
    invalidEnum: { ...validWorkoutLog, rpe: '8' },
    // número fora de faixa: `rpe` é inteiro 1..10, 11 estoura o teto.
    outOfRange: { ...validWorkoutLog, rpe: 11 },
  };
}

describe('WorkoutLogSchema / parseWorkoutLog', () => {
  // 4 casos obrigatórios: válido + 3 quebrados (não lança, {success:false, error}).
  runSchemaMatrix((input) => parseWorkoutLog(input), workoutLogSchemaCases());

  it('no sucesso devolve { success: true, data } com a série tipada', () => {
    const result = parseWorkoutLog({ ...validWorkoutLog });
    expect(result).toEqual({ success: true, data: { ...validWorkoutLog } });
  });

  it('aceita os campos opcionais avgHeartRate / activeCalories (ociosos até o v3)', () => {
    const result = parseWorkoutLog({
      ...validWorkoutLog,
      avgHeartRate: 142,
      activeCalories: 27.5,
    });
    expect(result.success).toBe(true);
  });

  it('não exige avgHeartRate / activeCalories — série mínima passa sem eles', () => {
    expect(WorkoutLogSchema.safeParse({ ...validWorkoutLog }).success).toBe(true);
  });

  it('rejeita avgHeartRate <= 0 (deve ser > 0)', () => {
    const result = parseWorkoutLog({ ...validWorkoutLog, avgHeartRate: 0 });
    expect(result.success).toBe(false);
  });

  it('rejeita activeCalories negativo (>= 0)', () => {
    const result = parseWorkoutLog({ ...validWorkoutLog, activeCalories: -1 });
    expect(result.success).toBe(false);
  });

  it('rejeita exerciseId vazio — seam com Exercise.id (string não-vazia) do A.1', () => {
    const result = parseWorkoutLog({ ...validWorkoutLog, exerciseId: '' });
    expect(result.success).toBe(false);
    if (!result.success) {
      expect(result.error.trim().length).toBeGreaterThan(0);
    }
  });

  it('rejeita loadKgActual negativo (>= 0)', () => {
    expect(parseWorkoutLog({ ...validWorkoutLog, loadKgActual: -5 }).success).toBe(false);
  });

  it('rejeita reps não inteiro', () => {
    expect(parseWorkoutLog({ ...validWorkoutLog, reps: 8.5 }).success).toBe(false);
  });

  it('rejeita rpe abaixo do piso (0)', () => {
    expect(parseWorkoutLog({ ...validWorkoutLog, rpe: 0 }).success).toBe(false);
  });

  it('rejeita completedAt que não é ISO 8601', () => {
    expect(parseWorkoutLog({ ...validWorkoutLog, completedAt: '03/09/2026' }).success).toBe(false);
  });

  it('nunca lança com entradas não-objeto (null, undefined, primitivos)', () => {
    for (const input of [null, undefined, 0, '', NaN, [], Symbol('s')]) {
      expect(() => parseWorkoutLog(input)).not.toThrow();
      expect(parseWorkoutLog(input).success).toBe(false);
    }
  });
});
