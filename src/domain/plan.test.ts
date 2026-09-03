import { ExerciseSchema, PlanDaySchema, TrainingPlanSchema } from './plan';

/** Plano de treino válido mínimo, usado como base dos casos. */
const validPlan = {
  version: 1,
  status: 'active' as const,
  generatedAt: '2026-09-03T12:00:00.000Z',
  goal: 'ganho_massa' as const,
  level: 'intermediario' as const,
  daysPerWeek: 3,
  days: [
    {
      dayIndex: 1,
      focus: 'Peito e tríceps',
      exercises: [
        {
          order: 1,
          name: 'Supino reto',
          sets: 4,
          reps: '6-8',
          loadKg: 60,
          restSeconds: 120,
          notes: null,
        },
        {
          order: 2,
          name: 'Tríceps polia',
          sets: 3,
          reps: '10-12',
          loadKg: 25,
          restSeconds: 60,
          notes: null,
        },
      ],
    },
  ],
};

describe('TrainingPlanSchema', () => {
  it('aceita um plano válido', () => {
    expect(TrainingPlanSchema.safeParse(validPlan).success).toBe(true);
  });

  it('rejeita campo obrigatório faltando (goal)', () => {
    const { goal, ...rest } = validPlan;
    void goal;
    expect(TrainingPlanSchema.safeParse(rest).success).toBe(false);
  });

  it('rejeita status fora do enum', () => {
    expect(TrainingPlanSchema.safeParse({ ...validPlan, status: 'paused' }).success).toBe(false);
  });

  it('rejeita goal fora do enum de produto', () => {
    expect(TrainingPlanSchema.safeParse({ ...validPlan, goal: 'ficar_forte' }).success).toBe(false);
  });

  it('rejeita level fora do enum de produto', () => {
    expect(TrainingPlanSchema.safeParse({ ...validPlan, level: 'expert' }).success).toBe(false);
  });

  it('rejeita daysPerWeek fora da faixa 1..7', () => {
    expect(TrainingPlanSchema.safeParse({ ...validPlan, daysPerWeek: 0 }).success).toBe(false);
    expect(TrainingPlanSchema.safeParse({ ...validPlan, daysPerWeek: 8 }).success).toBe(false);
  });

  it('rejeita daysPerWeek não inteiro', () => {
    expect(TrainingPlanSchema.safeParse({ ...validPlan, daysPerWeek: 3.5 }).success).toBe(false);
  });

  it('rejeita version < 1', () => {
    expect(TrainingPlanSchema.safeParse({ ...validPlan, version: 0 }).success).toBe(false);
  });

  it('rejeita generatedAt que não é ISO datetime', () => {
    expect(TrainingPlanSchema.safeParse({ ...validPlan, generatedAt: '03/09/2026' }).success).toBe(
      false,
    );
  });

  it('rejeita days vazio', () => {
    expect(TrainingPlanSchema.safeParse({ ...validPlan, days: [] }).success).toBe(false);
  });
});

describe('PlanDaySchema', () => {
  const validDay = validPlan.days[0];

  it('aceita um dia válido', () => {
    expect(PlanDaySchema.safeParse(validDay).success).toBe(true);
  });

  it('rejeita focus vazio', () => {
    expect(PlanDaySchema.safeParse({ ...validDay, focus: '' }).success).toBe(false);
  });

  it('rejeita dayIndex < 1', () => {
    expect(PlanDaySchema.safeParse({ ...validDay, dayIndex: 0 }).success).toBe(false);
  });

  it('rejeita dia sem exercícios', () => {
    expect(PlanDaySchema.safeParse({ ...validDay, exercises: [] }).success).toBe(false);
  });
});

describe('ExerciseSchema', () => {
  const validExercise = validPlan.days[0].exercises[0];

  it('aceita um exercício válido', () => {
    expect(ExerciseSchema.safeParse(validExercise).success).toBe(true);
  });

  it('aceita id opcional presente', () => {
    expect(ExerciseSchema.safeParse({ ...validExercise, id: 'abc-123' }).success).toBe(true);
  });

  it('aceita restSeconds e notes ausentes', () => {
    const { restSeconds, notes, ...rest } = validExercise;
    void restSeconds;
    void notes;
    expect(ExerciseSchema.safeParse(rest).success).toBe(true);
  });

  it('aceita restSeconds e notes null', () => {
    expect(
      ExerciseSchema.safeParse({ ...validExercise, restSeconds: null, notes: null }).success,
    ).toBe(true);
  });

  it('rejeita name vazio', () => {
    expect(ExerciseSchema.safeParse({ ...validExercise, name: '' }).success).toBe(false);
  });

  it('rejeita sets < 1 (número fora de faixa)', () => {
    expect(ExerciseSchema.safeParse({ ...validExercise, sets: 0 }).success).toBe(false);
    expect(ExerciseSchema.safeParse({ ...validExercise, sets: -3 }).success).toBe(false);
  });

  it('rejeita sets não inteiro', () => {
    expect(ExerciseSchema.safeParse({ ...validExercise, sets: 2.5 }).success).toBe(false);
  });

  it('rejeita order < 1', () => {
    expect(ExerciseSchema.safeParse({ ...validExercise, order: 0 }).success).toBe(false);
  });

  it('rejeita loadKg negativo', () => {
    expect(ExerciseSchema.safeParse({ ...validExercise, loadKg: -1 }).success).toBe(false);
  });

  it('rejeita restSeconds negativo', () => {
    expect(ExerciseSchema.safeParse({ ...validExercise, restSeconds: -10 }).success).toBe(false);
  });
});
