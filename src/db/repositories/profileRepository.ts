import { OnboardingSchema, type OnboardingData } from '../../domain/onboarding';
import type { SqliteDriver } from '../driver';

/**
 * Repositório do perfil. Linha única no v1 (sem autenticação, ver a note de
 * arquitetura), por isso o id fixo 1 e o upsert em `save`. Traduz entre
 * OnboardingData (camelCase, src/domain/onboarding.ts) e a tabela `profile`
 * (snake_case, src/db/schema.ts).
 *
 * `equipamento` é um array no domínio e o SQLite não tem tipo array nativo,
 * então a coluna guarda um JSON serializado. `save` faz `JSON.stringify`,
 * `get` faz `JSON.parse` de volta.
 */
export interface ProfileRepository {
  save(onboarding: OnboardingData): Promise<void>;
  get(): Promise<OnboardingData | null>;
}

interface ProfileRow {
  objetivo: string;
  nivel: string;
  dias_disponiveis: number;
  equipamento: string;
}

export function createProfileRepository(driver: SqliteDriver): ProfileRepository {
  return {
    async save(onboarding) {
      await driver.runAsync(
        `INSERT INTO profile (id, objetivo, nivel, dias_disponiveis, equipamento, updated_at)
         VALUES (1, ?, ?, ?, ?, ?)
         ON CONFLICT (id) DO UPDATE SET
           objetivo = excluded.objetivo,
           nivel = excluded.nivel,
           dias_disponiveis = excluded.dias_disponiveis,
           equipamento = excluded.equipamento,
           updated_at = excluded.updated_at`,
        [
          onboarding.objetivo,
          onboarding.nivel,
          onboarding.diasDisponiveis,
          JSON.stringify(onboarding.equipamento),
          new Date().toISOString(),
        ],
      );
    },

    async get() {
      const row = await driver.getFirstAsync<ProfileRow>(
        'SELECT objetivo, nivel, dias_disponiveis, equipamento FROM profile WHERE id = 1',
      );
      if (!row) {
        return null;
      }

      // Valida a reconstrução contra OnboardingSchema. Uma falha aqui é uma
      // violação de invariante do banco (não entrada de usuário), por isso
      // parse (que lança) em vez de parseWithResult.
      return OnboardingSchema.parse({
        objetivo: row.objetivo,
        nivel: row.nivel,
        diasDisponiveis: row.dias_disponiveis,
        equipamento: JSON.parse(row.equipamento),
      });
    },
  };
}
