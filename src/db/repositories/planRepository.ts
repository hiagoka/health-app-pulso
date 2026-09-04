import {
  ExerciseSchema,
  TrainingPlanSchema,
  type Exercise,
  type TrainingPlan,
} from '../../domain/plan';
import type { SqliteDriver } from '../driver';
import { generateId } from '../id';

/**
 * Repositório do plano de treino. Traduz entre TrainingPlan/PlanDay/Exercise
 * (camelCase, src/domain/plan.ts) e as tabelas training_plans, plan_days,
 * exercises (snake_case, src/db/schema.ts).
 *
 * `training_plans.id` e `plan_days.id` são gerados aqui e não aparecem no
 * tipo TrainingPlan, que não carrega id de plano nem de dia. `Exercise.id` é
 * preservado quando já vem preenchido na entrada e gerado quando ausente
 * (mesma regra descrita em plan.ts: quem atribui é a camada de DB).
 *
 * `getActivePlanId` não faz parte do TrainingPlan de domínio (que fica puro,
 * sem esse id), mas outros repositórios (workoutLogRepository.listByPlan)
 * precisam de um jeito de referenciar "o plano ativo agora", daí ela existir
 * como utilitário à parte, fora do formato TrainingPlan.
 */
export interface PlanRepository {
  savePlan(plan: TrainingPlan): Promise<TrainingPlan>;
  getActivePlan(): Promise<TrainingPlan | null>;
  getActivePlanId(): Promise<string | null>;
}

interface TrainingPlanRow {
  id: string;
  version: number;
  status: string;
  generated_at: string;
  goal: string;
  level: string;
  days_per_week: number;
}

interface PlanDayRow {
  id: string;
  day_index: number;
  focus: string;
}

interface ExerciseRow {
  id: string;
  exercise_order: number;
  name: string;
  sets: number;
  reps: string;
  load_kg: number;
  rest_seconds: number | null;
  notes: string | null;
}

export function createPlanRepository(driver: SqliteDriver): PlanRepository {
  async function loadPlanById(planId: string): Promise<TrainingPlan> {
    const planRow = await driver.getFirstAsync<TrainingPlanRow>(
      'SELECT id, version, status, generated_at, goal, level, days_per_week FROM training_plans WHERE id = ?',
      [planId],
    );
    if (!planRow) {
      throw new Error(`training_plans: id ${planId} não encontrado`);
    }

    const dayRows = await driver.getAllAsync<PlanDayRow>(
      'SELECT id, day_index, focus FROM plan_days WHERE plan_id = ? ORDER BY day_index ASC',
      [planId],
    );

    const days = await Promise.all(
      dayRows.map(async (dayRow) => {
        const exerciseRows = await driver.getAllAsync<ExerciseRow>(
          'SELECT id, exercise_order, name, sets, reps, load_kg, rest_seconds, notes FROM exercises WHERE day_id = ? ORDER BY exercise_order ASC',
          [dayRow.id],
        );
        const exercises: Exercise[] = exerciseRows.map((row) =>
          ExerciseSchema.parse({
            id: row.id,
            order: row.exercise_order,
            name: row.name,
            sets: row.sets,
            reps: row.reps,
            loadKg: row.load_kg,
            restSeconds: row.rest_seconds,
            notes: row.notes,
          }),
        );
        return {
          dayIndex: dayRow.day_index,
          focus: dayRow.focus,
          exercises,
        };
      }),
    );

    // Valida a reconstrução contra TrainingPlanSchema. Uma falha aqui é uma
    // violação de invariante do banco (não entrada de usuário), por isso
    // parse (que lança) em vez de parseWithResult.
    return TrainingPlanSchema.parse({
      version: planRow.version,
      status: planRow.status,
      generatedAt: planRow.generated_at,
      goal: planRow.goal,
      level: planRow.level,
      daysPerWeek: planRow.days_per_week,
      days,
    });
  }

  async function getActivePlanId(): Promise<string | null> {
    const row = await driver.getFirstAsync<{ id: string }>(
      "SELECT id FROM training_plans WHERE status = 'active' ORDER BY version DESC LIMIT 1",
    );
    return row?.id ?? null;
  }

  return {
    async savePlan(plan) {
      const planId = generateId('plan');

      await driver.withTransactionAsync(async () => {
        await driver.runAsync(
          `INSERT INTO training_plans (id, version, status, generated_at, goal, level, days_per_week)
           VALUES (?, ?, ?, ?, ?, ?, ?)`,
          [
            planId,
            plan.version,
            plan.status,
            plan.generatedAt,
            plan.goal,
            plan.level,
            plan.daysPerWeek,
          ],
        );

        for (const day of plan.days) {
          const dayId = generateId('day');
          await driver.runAsync(
            'INSERT INTO plan_days (id, plan_id, day_index, focus) VALUES (?, ?, ?, ?)',
            [dayId, planId, day.dayIndex, day.focus],
          );

          for (const exercise of day.exercises) {
            const exerciseId = exercise.id ?? generateId('ex');
            await driver.runAsync(
              `INSERT INTO exercises (id, day_id, exercise_order, name, sets, reps, load_kg, rest_seconds, notes)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
              [
                exerciseId,
                dayId,
                exercise.order,
                exercise.name,
                exercise.sets,
                exercise.reps,
                exercise.loadKg,
                exercise.restSeconds ?? null,
                exercise.notes ?? null,
              ],
            );
          }
        }
      });

      return loadPlanById(planId);
    },

    async getActivePlan() {
      const planId = await getActivePlanId();
      if (!planId) {
        return null;
      }
      return loadPlanById(planId);
    },

    getActivePlanId,
  };
}
