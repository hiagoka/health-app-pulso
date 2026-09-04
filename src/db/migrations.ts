import type { SqliteDriver } from './driver';
import { SCHEMA_V1_STATEMENTS } from './schema';

/**
 * Runner de migration versionado. Cada entrada tem um `version` inteiro
 * crescente e as instruções DDL que ela aplica. Novas migrations (v2, v3)
 * entram como novos itens no fim do array, a v1 nunca é editada depois de
 * publicada.
 */
export interface Migration {
  version: number;
  description: string;
  statements: readonly string[];
}

export const MIGRATIONS: readonly Migration[] = [
  {
    version: 1,
    description:
      'schema inicial: profile, training_plans, plan_days, exercises, workout_logs, sync_queue',
    statements: SCHEMA_V1_STATEMENTS,
  },
];

const CREATE_MIGRATIONS_TABLE = `
CREATE TABLE IF NOT EXISTS _migrations (
  version INTEGER PRIMARY KEY,
  applied_at TEXT NOT NULL
);
`.trim();

interface MigrationRow {
  version: number;
}

/**
 * Aplica as migrations pendentes de MIGRATIONS, em ordem de `version`, contra
 * `driver`. Chamado no boot do app (a chamada em app/_layout.tsx fica para o
 * Bloco E, aqui só a função é exposta).
 *
 * Idempotente: a tabela `_migrations` guarda quais versões já rodaram, então
 * chamar `runMigrations` de novo não reaplica nenhuma e não lança, mesmo que
 * as tabelas já existam (a DDL também usa CREATE TABLE IF NOT EXISTS como
 * segunda camada de segurança).
 */
export async function runMigrations(driver: SqliteDriver): Promise<void> {
  await driver.execAsync(CREATE_MIGRATIONS_TABLE);

  const appliedRows = await driver.getAllAsync<MigrationRow>('SELECT version FROM _migrations');
  const appliedVersions = new Set(appliedRows.map((row) => row.version));

  const pending = [...MIGRATIONS]
    .filter((migration) => !appliedVersions.has(migration.version))
    .sort((a, b) => a.version - b.version);

  for (const migration of pending) {
    await driver.withTransactionAsync(async () => {
      for (const statement of migration.statements) {
        await driver.execAsync(statement);
      }
      await driver.runAsync('INSERT INTO _migrations (version, applied_at) VALUES (?, ?)', [
        migration.version,
        new Date().toISOString(),
      ]);
    });
  }
}
