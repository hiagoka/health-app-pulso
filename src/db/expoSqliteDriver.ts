import type { SQLiteBindParams, SQLiteDatabase } from 'expo-sqlite';

import type { SqliteDriver } from './driver';

/**
 * Adapter de produção: embrulha uma SQLiteDatabase real do expo-sqlite no
 * formato SqliteDriver. Uso esperado no boot do app (Bloco E):
 *
 *   const db = await openDatabaseAsync('pulso.db');
 *   const driver = createExpoSqliteDriver(db);
 *   await runMigrations(driver);
 *
 * Este arquivo é o único ponto do Bloco B que importa expo-sqlite. schema.ts,
 * migrations.ts e os repositórios só conhecem o SqliteDriver, que usa
 * `unknown[]` para os parâmetros propositalmente, para não vazar o tipo
 * SQLiteBindValue do expo-sqlite pra fora deste adapter. O cast abaixo é
 * seguro porque os repositórios só passam string, number ou null.
 *
 * @param params os parâmetros do SqliteDriver, tratados como SQLiteBindParams.
 */
function toBindParams(params: unknown[]): SQLiteBindParams {
  return params as SQLiteBindParams;
}

export function createExpoSqliteDriver(db: SQLiteDatabase): SqliteDriver {
  return {
    execAsync: (source) => db.execAsync(source),
    async runAsync(source, params = []) {
      const result = await db.runAsync(source, toBindParams(params));
      return { lastInsertRowId: result.lastInsertRowId, changes: result.changes };
    },
    getAllAsync: (source, params = []) => db.getAllAsync(source, toBindParams(params)),
    getFirstAsync: (source, params = []) => db.getFirstAsync(source, toBindParams(params)),
    withTransactionAsync: (task) => db.withTransactionAsync(task),
  };
}
