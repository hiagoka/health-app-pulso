import type { EntitlementGateway, EntitlementRecord } from './handler.ts';

/**
 * Gateway de entitlement fake, em memória — para os testes de contrato
 * (handler.test.ts). Nunca toca o Postgres.
 */
export class FakeEntitlementGateway implements EntitlementGateway {
  private readonly records = new Map<string, EntitlementRecord>();
  private readonly marcados: string[] = [];

  constructor(seed: Record<string, EntitlementRecord> = {}) {
    for (const [userId, record] of Object.entries(seed)) {
      this.records.set(userId, record);
    }
  }

  /** Usuários para os quais `markFreeGenerationUsed` foi chamado, em ordem. */
  get markedUsers(): readonly string[] {
    return this.marcados;
  }

  get(userId: string): Promise<EntitlementRecord | null> {
    return Promise.resolve(this.records.get(userId) ?? null);
  }

  markFreeGenerationUsed(userId: string): Promise<void> {
    this.marcados.push(userId);
    const existente = this.records.get(userId) ?? { isPremium: false, freeGenerationUsedAt: null };
    this.records.set(userId, { ...existente, freeGenerationUsedAt: new Date().toISOString() });
    return Promise.resolve();
  }
}
