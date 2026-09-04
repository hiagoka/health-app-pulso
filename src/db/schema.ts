/**
 * DDL do SQLite local. Colunas em snake_case, convenção do projeto (o domínio
 * em src/domain usa camelCase, a camada de DB é quem traduz nos dois
 * sentidos, ver os repositórios em ./repositories).
 *
 * Cada tabela espelha um schema Zod do Bloco A:
 *  - profile          -> OnboardingData (src/domain/onboarding.ts). Linha
 *    única no v1, sem autenticação, por isso o CHECK (id = 1).
 *  - training_plans, plan_days, exercises -> TrainingPlan / PlanDay /
 *    Exercise (src/domain/plan.ts).
 *  - workout_logs     -> WorkoutLog (src/domain/workoutLog.ts).
 *  - sync_queue        -> fila outbox da nota de arquitetura. Criada aqui,
 *    mas ociosa no v1: nada grava nem consome dela ainda, é do v2.
 *
 * `training_plans`, `plan_days` e `exercises` ganham um `id` gerado pela
 * camada de DB (ver src/db/id.ts), porque o domínio não carrega esse id (só
 * `Exercise.id`, que é opcional e pode chegar preenchido). `plan_id` e
 * `day_id` existem só para reconstruir a árvore no SELECT, o domínio não os
 * conhece.
 *
 * A coluna de `exercises` que guarda a ordem de execução chama-se
 * `exercise_order`, não `order`, porque ORDER é palavra reservada do SQL.
 * Mapeia para `Exercise.order` no domínio.
 */

export const CREATE_PROFILE_TABLE = `
CREATE TABLE IF NOT EXISTS profile (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  objetivo TEXT NOT NULL,
  nivel TEXT NOT NULL,
  dias_disponiveis INTEGER NOT NULL,
  equipamento TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
`.trim();

export const CREATE_TRAINING_PLANS_TABLE = `
CREATE TABLE IF NOT EXISTS training_plans (
  id TEXT PRIMARY KEY,
  version INTEGER NOT NULL,
  status TEXT NOT NULL,
  generated_at TEXT NOT NULL,
  goal TEXT NOT NULL,
  level TEXT NOT NULL,
  days_per_week INTEGER NOT NULL
);
`.trim();

export const CREATE_PLAN_DAYS_TABLE = `
CREATE TABLE IF NOT EXISTS plan_days (
  id TEXT PRIMARY KEY,
  plan_id TEXT NOT NULL REFERENCES training_plans(id) ON DELETE CASCADE,
  day_index INTEGER NOT NULL,
  focus TEXT NOT NULL
);
`.trim();

export const CREATE_EXERCISES_TABLE = `
CREATE TABLE IF NOT EXISTS exercises (
  id TEXT PRIMARY KEY,
  day_id TEXT NOT NULL REFERENCES plan_days(id) ON DELETE CASCADE,
  exercise_order INTEGER NOT NULL,
  name TEXT NOT NULL,
  sets INTEGER NOT NULL,
  reps TEXT NOT NULL,
  load_kg REAL NOT NULL,
  rest_seconds INTEGER,
  notes TEXT
);
`.trim();

export const CREATE_WORKOUT_LOGS_TABLE = `
CREATE TABLE IF NOT EXISTS workout_logs (
  id TEXT PRIMARY KEY,
  exercise_id TEXT NOT NULL REFERENCES exercises(id),
  completed_at TEXT NOT NULL,
  load_kg_actual REAL NOT NULL,
  reps INTEGER NOT NULL,
  rpe INTEGER NOT NULL,
  avg_heart_rate REAL,
  active_calories REAL,
  created_at TEXT NOT NULL
);
`.trim();

/**
 * Fila outbox. Ociosa no v1 (ver comentário acima do arquivo): nenhum
 * repositório do Bloco B lê ou escreve aqui. `entity_type` e `entity_id`
 * apontam para a linha de origem (por exemplo, `workout_logs` e o id da
 * série), `operation` é o tipo de ação pendente e `payload` guarda o corpo
 * JSON a sincronizar quando o worker do v2 existir.
 */
export const CREATE_SYNC_QUEUE_TABLE = `
CREATE TABLE IF NOT EXISTS sync_queue (
  id TEXT PRIMARY KEY,
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  operation TEXT NOT NULL,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  synced_at TEXT
);
`.trim();

/** Todas as instruções DDL do schema inicial, na ordem de dependência de FKs. */
export const SCHEMA_V1_STATEMENTS: readonly string[] = [
  CREATE_PROFILE_TABLE,
  CREATE_TRAINING_PLANS_TABLE,
  CREATE_PLAN_DAYS_TABLE,
  CREATE_EXERCISES_TABLE,
  CREATE_WORKOUT_LOGS_TABLE,
  CREATE_SYNC_QUEUE_TABLE,
];
