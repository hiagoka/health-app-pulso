import { createInMemoryTestDriver } from './__fixtures__/testDriver';
import { MIGRATIONS, runMigrations } from './migrations';

describe('runMigrations', () => {
  it('cria a tabela _migrations e registra a v1 como aplicada', async () => {
    const driver = createInMemoryTestDriver();

    await runMigrations(driver);

    const rows = await driver.getAllAsync<{ version: number }>('SELECT version FROM _migrations');
    expect(rows).toEqual([{ version: 1 }]);
  });

  it('cria todas as tabelas do schema v1', async () => {
    const driver = createInMemoryTestDriver();

    await runMigrations(driver);

    const tables = await driver.getAllAsync<{ name: string }>(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
    );
    const names = tables.map((t) => t.name);
    expect(names).toEqual(
      expect.arrayContaining([
        '_migrations',
        'exercises',
        'plan_days',
        'profile',
        'sync_queue',
        'training_plans',
        'workout_logs',
      ]),
    );
  });

  it('é idempotente: rodar duas vezes não reaplica nem quebra', async () => {
    const driver = createInMemoryTestDriver();

    await runMigrations(driver);
    await expect(runMigrations(driver)).resolves.not.toThrow();

    const rows = await driver.getAllAsync<{ version: number }>('SELECT version FROM _migrations');
    expect(rows).toEqual([{ version: 1 }]);
  });

  it('sobrevive a dados já inseridos ao rodar de novo (não derruba as tabelas)', async () => {
    const driver = createInMemoryTestDriver();
    await runMigrations(driver);

    await driver.runAsync(
      'INSERT INTO profile (id, objetivo, nivel, dias_disponiveis, equipamento, updated_at) VALUES (1, ?, ?, ?, ?, ?)',
      ['ganho_massa', 'intermediario', 4, '["halteres"]', '2026-09-04T00:00:00.000Z'],
    );

    await runMigrations(driver);

    const row = await driver.getFirstAsync<{ objetivo: string }>(
      'SELECT objetivo FROM profile WHERE id = 1',
    );
    expect(row).toEqual({ objetivo: 'ganho_massa' });
  });

  it('MIGRATIONS está ordenado por version, sem duplicatas', () => {
    const versions = MIGRATIONS.map((m) => m.version);
    const sorted = [...versions].sort((a, b) => a - b);
    expect(versions).toEqual(sorted);
    expect(new Set(versions).size).toBe(versions.length);
  });
});
