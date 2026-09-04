/**
 * Porta mínima de acesso ao SQLite usada por schema.ts, migrations.ts e pelos
 * repositórios em src/db/repositories. Nenhum desses módulos importa
 * expo-sqlite diretamente, eles recebem um SqliteDriver por parâmetro.
 *
 * A forma do tipo é o subconjunto assíncrono que expo-sqlite expõe em
 * SQLiteDatabase (execAsync, runAsync, getAllAsync, getFirstAsync,
 * withTransactionAsync). Em produção, ./expoSqliteDriver.ts embrulha uma
 * SQLiteDatabase real nesse formato. Em teste, o driver injetado é
 * src/db/__fixtures__/testDriver.ts, que embrulha node:sqlite (SQLite de
 * verdade rodando em memória, sem módulo nativo). Ver o comentário no topo de
 * testDriver.ts para a justificativa dessa escolha.
 */

/** Resultado de um INSERT/UPDATE/DELETE, mesmo formato de SQLiteRunResult. */
export interface SqliteRunResult {
  lastInsertRowId: number;
  changes: number;
}

export interface SqliteDriver {
  /** Executa uma ou mais instruções SQL sem parâmetros (tipicamente DDL). */
  execAsync(source: string): Promise<void>;
  /** Executa um INSERT/UPDATE/DELETE parametrizado. */
  runAsync(source: string, params?: unknown[]): Promise<SqliteRunResult>;
  /** Lê todas as linhas de um SELECT parametrizado. */
  getAllAsync<T>(source: string, params?: unknown[]): Promise<T[]>;
  /** Lê a primeira linha de um SELECT parametrizado, ou null se não houver nenhuma. */
  getFirstAsync<T>(source: string, params?: unknown[]): Promise<T | null>;
  /** Roda `task` dentro de uma transação, com commit no sucesso e rollback na exceção. */
  withTransactionAsync(task: () => Promise<void>): Promise<void>;
}
