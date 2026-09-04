import { WorkoutLogSchema, type WorkoutLog } from '../../domain/workoutLog';
import type { SqliteDriver } from '../driver';
import { generateId } from '../id';

/**
 * Repositório do log de treino. Traduz entre WorkoutLog (camelCase,
 * src/domain/workoutLog.ts) e a tabela `workout_logs` (snake_case,
 * src/db/schema.ts). `id` e `created_at` são só da tabela, WorkoutLog não os
 * carrega.
 *
 * `avgHeartRate` e `activeCalories` são opcionais e não aceitam null no
 * schema de domínio (`.optional()`, sem `.nullable()`), diferente de
 * `restSeconds`/`notes` em plan.ts. Por isso, ao ler de volta, uma coluna
 * NULL vira ausência da chave no objeto devolvido, não `null`.
 *
 * `listByPlan(planId)` recebe o id gerado pela camada de DB
 * (planRepository.getActivePlanId), não algo que exista no tipo TrainingPlan.
 * O filtro por plano exige um join até training_plans porque workout_logs só
 * referencia `exercise_id` diretamente.
 */
export interface WorkoutLogRepository {
  append(log: WorkoutLog): Promise<WorkoutLog>;
  listByPlan(planId: string): Promise<WorkoutLog[]>;
}

interface WorkoutLogRow {
  exercise_id: string;
  completed_at: string;
  load_kg_actual: number;
  reps: number;
  rpe: number;
  avg_heart_rate: number | null;
  active_calories: number | null;
}

function rowToWorkoutLog(row: WorkoutLogRow): WorkoutLog {
  return WorkoutLogSchema.parse({
    exerciseId: row.exercise_id,
    completedAt: row.completed_at,
    loadKgActual: row.load_kg_actual,
    reps: row.reps,
    rpe: row.rpe,
    ...(row.avg_heart_rate !== null ? { avgHeartRate: row.avg_heart_rate } : {}),
    ...(row.active_calories !== null ? { activeCalories: row.active_calories } : {}),
  });
}

export function createWorkoutLogRepository(driver: SqliteDriver): WorkoutLogRepository {
  return {
    async append(log) {
      const id = generateId('log');
      await driver.runAsync(
        `INSERT INTO workout_logs
           (id, exercise_id, completed_at, load_kg_actual, reps, rpe, avg_heart_rate, active_calories, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          id,
          log.exerciseId,
          log.completedAt,
          log.loadKgActual,
          log.reps,
          log.rpe,
          log.avgHeartRate ?? null,
          log.activeCalories ?? null,
          new Date().toISOString(),
        ],
      );
      return log;
    },

    async listByPlan(planId) {
      const rows = await driver.getAllAsync<WorkoutLogRow>(
        `SELECT wl.exercise_id, wl.completed_at, wl.load_kg_actual, wl.reps, wl.rpe,
                wl.avg_heart_rate, wl.active_calories
         FROM workout_logs wl
         JOIN exercises ex ON ex.id = wl.exercise_id
         JOIN plan_days pd ON pd.id = ex.day_id
         JOIN training_plans tp ON tp.id = pd.plan_id
         WHERE tp.id = ?
         ORDER BY wl.completed_at ASC`,
        [planId],
      );
      return rows.map(rowToWorkoutLog);
    },
  };
}
