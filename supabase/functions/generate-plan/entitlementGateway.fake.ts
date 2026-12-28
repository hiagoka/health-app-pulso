import type { TrainingPlan } from './domain/plan.ts';
import type { EntitlementGateway, EntitlementRecord } from './handler.ts';

/**
 * Gateway de entitlement fake, em memória — para os testes de contrato
 * (handler.test.ts). Nunca toca o Postgres.
 */
export class FakeEntitlementGateway implements EntitlementGateway {
  private readonly records = new Map<string, EntitlementRecord>();
  private readonly plans = new Map<string, TrainingPlan>();
  private readonly marcados: string[] = [];
  /** Quando `true`, `saveFreePlan` rejeita sem gravar nada. */
  failOnSave = false;
  /** Quando `true`, `getFreePlan` rejeita. */
  failOnRead = false;

  constructor(seed: Record<string, EntitlementRecord> = {}) {
    for (const [userId, record] of Object.entries(seed)) {
      this.records.set(userId, record);
    }
  }

  /** Usuários para os quais `saveFreePlan` gravou, em ordem. */
  get markedUsers(): readonly string[] {
    return this.marcados;
  }

  get(userId: string): Promise<EntitlementRecord | null> {
    return Promise.resolve(this.records.get(userId) ?? null);
  }

  getFreePlan(userId: string): Promise<TrainingPlan | null> {
    if (this.failOnRead) return Promise.reject(new Error('banco fora do ar'));
    return Promise.resolve(this.plans.get(userId) ?? null);
  }

  saveFreePlan(userId: string, plan: TrainingPlan): Promise<void> {
    if (this.failOnSave) return Promise.reject(new Error('banco fora do ar'));
    this.marcados.push(userId);
    this.plans.set(userId, plan);
    const existente = this.records.get(userId) ?? { isPremium: false, freeGenerationUsedAt: null };
    this.records.set(userId, { ...existente, freeGenerationUsedAt: new Date().toISOString() });
    return Promise.resolve();
  }
}
