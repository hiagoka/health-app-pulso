import type { TrainingPlan } from '../../domain/plan';
import { createInMemoryTestDriver } from '../__fixtures__/testDriver';
import { runMigrations } from '../migrations';
import { createPlanRepository, type PlanRepository } from './planRepository';

/**
 * Plano aninhado de referência. Cada exercício já traz `id` (para o round
 * trip ser uma igualdade exata, sem depender de qual id o banco geraria) e
 * `restSeconds`/`notes` são sempre valores explícitos (número ou null), nunca
 * omitidos, para o mesmo motivo: reflete como a IA normalizada (Bloco A)
 * também sempre preenche esses campos.
 */
function nestedPlanFixture(): TrainingPlan {
  return {
    version: 1,
    status: 'active',
    generatedAt: '2026-09-04T12:00:00.000Z',
    goal: 'ganho_massa',
    level: 'intermediario',
    daysPerWeek: 2,
    days: [
      {
        dayIndex: 1,
        focus: 'Peito e tríceps',
        exercises: [
          {
            id: 'ex_supino_reto',
            order: 1,
            name: 'Supino reto com barra',
            sets: 4,
            reps: '6-8',
            loadKg: 60,
            restSeconds: 120,
            notes: 'Aumente 2,5 kg quando fechar todas as séries',
          },
          {
            id: 'ex_triceps_polia',
            order: 2,
            name: 'Tríceps na polia alta',
            sets: 3,
            reps: '10-12',
            loadKg: 25,
            restSeconds: 60,
            notes: null,
          },
        ],
      },
      {
        dayIndex: 2,
        focus: 'Pernas',
        exercises: [
          {
            id: 'ex_agachamento',
            order: 1,
            name: 'Agachamento livre',
            sets: 4,
            reps: '5-8',
            loadKg: 80,
            restSeconds: 150,
            notes: null,
          },
        ],
      },
    ],
  };
}

async function setUp(): Promise<PlanRepository> {
  const driver = createInMemoryTestDriver();
  await runMigrations(driver);
  return createPlanRepository(driver);
}

describe('planRepository', () => {
  it('round trip: savePlan seguido de getActivePlan devolve o mesmo objeto de domínio', async () => {
    const repo = await setUp();
    const original = nestedPlanFixture();

    await repo.savePlan(original);
    const reloaded = await repo.getActivePlan();

    expect(reloaded).toEqual(original);
  });

  it('savePlan devolve o plano recém salvo, com o mesmo shape de getActivePlan', async () => {
    const repo = await setUp();
    const original = nestedPlanFixture();

    const saved = await repo.savePlan(original);

    expect(saved).toEqual(original);
  });

  it('gera id para exercício sem id na entrada e o preserva na leitura', async () => {
    const repo = await setUp();
    const plan = nestedPlanFixture();
    // simula saída da IA: sem id nenhum nos exercícios
    plan.days[0].exercises[0] = { ...plan.days[0].exercises[0], id: undefined };

    const saved = await repo.savePlan(plan);

    const savedExerciseId = saved.days[0].exercises[0].id;
    expect(savedExerciseId).toBeDefined();
    expect(typeof savedExerciseId).toBe('string');

    const reloaded = await repo.getActivePlan();
    expect(reloaded?.days[0].exercises[0].id).toBe(savedExerciseId);
  });

  it('getActivePlan devolve null quando não há nenhum plano salvo', async () => {
    const repo = await setUp();
    await expect(repo.getActivePlan()).resolves.toBeNull();
  });

  it('getActivePlan ignora planos com status draft ou archived', async () => {
    const repo = await setUp();
    const draft = { ...nestedPlanFixture(), status: 'draft' as const, version: 1 };
    await repo.savePlan(draft);

    await expect(repo.getActivePlan()).resolves.toBeNull();
  });

  it('getActivePlan devolve a versão active mais recente quando há mais de um plano', async () => {
    const repo = await setUp();
    const v1 = { ...nestedPlanFixture(), status: 'archived' as const, version: 1 };
    // v2 simula um plano reajustado, sem ids de exercício (a camada de DB
    // gera novos, os de v1 já ocupam a chave primária de exercises).
    const v2 = {
      ...nestedPlanFixture(),
      status: 'active' as const,
      version: 2,
      daysPerWeek: 3,
      days: nestedPlanFixture().days.map((day) => ({
        ...day,
        exercises: day.exercises.map((exercise) => ({ ...exercise, id: undefined })),
      })),
    };
    await repo.savePlan(v1);
    await repo.savePlan(v2);

    const active = await repo.getActivePlan();
    expect(active?.version).toBe(2);
    expect(active?.daysPerWeek).toBe(3);
  });

  it('getActivePlanId devolve null sem plano e o id do plano ativo depois de salvo', async () => {
    const repo = await setUp();
    await expect(repo.getActivePlanId()).resolves.toBeNull();

    await repo.savePlan(nestedPlanFixture());
    const id = await repo.getActivePlanId();
    expect(typeof id).toBe('string');
    expect(id).not.toHaveLength(0);
  });
});
