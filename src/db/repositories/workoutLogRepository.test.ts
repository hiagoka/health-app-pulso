import type { TrainingPlan } from '../../domain/plan';
import type { WorkoutLog } from '../../domain/workoutLog';
import { createInMemoryTestDriver } from '../__fixtures__/testDriver';
import { runMigrations } from '../migrations';
import { createPlanRepository } from './planRepository';
import { createWorkoutLogRepository } from './workoutLogRepository';

function planFixture(): TrainingPlan {
  return {
    version: 1,
    status: 'active',
    generatedAt: '2026-09-04T12:00:00.000Z',
    goal: 'forca',
    level: 'avancado',
    daysPerWeek: 1,
    days: [
      {
        dayIndex: 1,
        focus: 'Corpo inteiro',
        exercises: [
          {
            id: 'ex_supino',
            order: 1,
            name: 'Supino reto',
            sets: 4,
            reps: '5',
            loadKg: 70,
            restSeconds: 180,
            notes: null,
          },
        ],
      },
    ],
  };
}

/** driver + repositório de log, com um plano já salvo (exercise_id válido para a FK). */
async function setUp() {
  const driver = createInMemoryTestDriver();
  await runMigrations(driver);
  const planRepository = createPlanRepository(driver);
  const workoutLogRepository = createWorkoutLogRepository(driver);
  const plan = await planRepository.savePlan(planFixture());
  const planId = await planRepository.getActivePlanId();
  if (!planId) {
    throw new Error('setUp: plano ativo não encontrado logo após savePlan');
  }
  return { workoutLogRepository, planId, exerciseId: plan.days[0].exercises[0].id as string };
}

function logFixture(exerciseId: string): WorkoutLog {
  return {
    exerciseId,
    completedAt: '2026-09-04T13:00:00.000Z',
    loadKgActual: 70,
    reps: 5,
    rpe: 8,
  };
}

describe('workoutLogRepository', () => {
  it('round trip: append seguido de listByPlan devolve o mesmo log, sem os opcionais do v3', async () => {
    const { workoutLogRepository, planId, exerciseId } = await setUp();
    const original = logFixture(exerciseId);

    await workoutLogRepository.append(original);
    const logs = await workoutLogRepository.listByPlan(planId);

    expect(logs).toEqual([original]);
  });

  it('preserva avgHeartRate e activeCalories quando presentes na entrada', async () => {
    const { workoutLogRepository, planId, exerciseId } = await setUp();
    const original: WorkoutLog = {
      ...logFixture(exerciseId),
      avgHeartRate: 142,
      activeCalories: 27.5,
    };

    await workoutLogRepository.append(original);
    const logs = await workoutLogRepository.listByPlan(planId);

    expect(logs).toEqual([original]);
  });

  it('listByPlan devolve em ordem crescente de completedAt', async () => {
    const { workoutLogRepository, planId, exerciseId } = await setUp();
    const first = { ...logFixture(exerciseId), completedAt: '2026-09-04T13:00:00.000Z', reps: 5 };
    const second = { ...logFixture(exerciseId), completedAt: '2026-09-04T13:05:00.000Z', reps: 4 };

    // insere fora de ordem de propósito
    await workoutLogRepository.append(second);
    await workoutLogRepository.append(first);

    const logs = await workoutLogRepository.listByPlan(planId);
    expect(logs.map((l) => l.completedAt)).toEqual([first.completedAt, second.completedAt]);
  });

  it('listByPlan devolve array vazio para um planId sem logs', async () => {
    const { workoutLogRepository } = await setUp();
    await expect(workoutLogRepository.listByPlan('plano_inexistente')).resolves.toEqual([]);
  });

  it('append devolve o próprio log recebido', async () => {
    const { workoutLogRepository, exerciseId } = await setUp();
    const original = logFixture(exerciseId);

    const appended = await workoutLogRepository.append(original);
    expect(appended).toEqual(original);
  });
});
