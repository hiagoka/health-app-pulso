/// <reference types="node" />
import { DatabaseSync, type SQLInputValue } from 'node:sqlite';

import type { SqliteDriver } from '../driver';

/**
 * Os repositórios só passam string, number ou null pelo SqliteDriver (que
 * usa `unknown[]` de propósito, para não vazar um tipo de driver específico).
 * Esse cast é o mesmo tipo de ponte que expoSqliteDriver.ts faz para
 * SQLiteBindParams.
 */
function toSqlParams(params: unknown[]): SQLInputValue[] {
  return params as SQLInputValue[];
}

/**
 * Double de SqliteDriver para teste, sem depender de módulo nativo.
 *
 * expo-sqlite é um módulo nativo (Android/iOS/web via wasm) e não roda direto
 * sob jest-expo em Node puro. Em vez de simular SQL com um fake escrito à
 * mão, este double abre um banco SQLite de verdade em memória usando
 * `node:sqlite` (embutido no Node, estável desde a v22), o que dá a mesma
 * semântica de SQL real (constraints, foreign keys, transações) que o schema
 * e os repositórios do Bloco B esperam, sem instalar dependência nova nem
 * compilar binário nativo. A API de `node:sqlite` é síncrona
 * (`DatabaseSync`), então cada método aqui só embrulha a chamada síncrona
 * numa Promise resolvida, para casar com o formato assíncrono de
 * SqliteDriver que expo-sqlite usa em produção.
 *
 * schema.ts, migrations.ts e os repositórios não sabem que estão falando com
 * node:sqlite em vez de expo-sqlite, eles só enxergam SqliteDriver.
 */
export function createInMemoryTestDriver(): SqliteDriver {
  const db = new DatabaseSync(':memory:');
  db.exec('PRAGMA foreign_keys = ON;');

  return {
    async execAsync(source) {
      db.exec(source);
    },

    async runAsync(source, params = []) {
      const result = db.prepare(source).run(...toSqlParams(params));
      return {
        lastInsertRowId: Number(result.lastInsertRowid),
        changes: Number(result.changes),
      };
    },

    async getAllAsync<T>(source: string, params: unknown[] = []) {
      const rows = db.prepare(source).all(...toSqlParams(params));
      return rows.map((row: Record<string, unknown>) => ({ ...row }) as T);
    },

    async getFirstAsync<T>(source: string, params: unknown[] = []) {
      const row = db.prepare(source).get(...toSqlParams(params));
      return row ? ({ ...row } as T) : null;
    },

    async withTransactionAsync(task) {
      db.exec('BEGIN');
      try {
        await task();
        db.exec('COMMIT');
      } catch (err) {
        db.exec('ROLLBACK');
        throw err;
      }
    },
  };
}
