import { createClient } from 'npm:@supabase/supabase-js@2';

import { TrainingPlanSchema } from './domain/plan.ts';
import { isPremiumActive } from './premium.ts';

import type { TrainingPlan } from './domain/plan.ts';
import type { EntitlementGateway, EntitlementRecord } from './handler.ts';

/** Código do PostgREST para uma coluna que ele não conhece. */
const COLUNA_INEXISTENTE = 'PGRST204';

/**
 * Implementação real de `EntitlementGateway`, sobre a tabela `entitlements`
 * no Postgres. Usa a service role de propósito, pra ignorar a RLS da
 * tabela — só o backend lê/escreve ali, nunca o client.
 *
 * `SUPABASE_URL`/`SUPABASE_SERVICE_ROLE_KEY` são injetadas automaticamente
 * pelo runtime da Edge Function (local e em produção), nunca vão no `.env`
 * desta função — mesma convenção de
 * `sync-workout-logs/supabaseAdmin.ts`. A checagem fica dentro das funções,
 * não na criação do gateway, pra `deno check`/`deno test` nunca falharem por
 * env ausente.
 */
export function createSupabaseEntitlementGateway(): EntitlementGateway {
  function client() {
    const url = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!url || !serviceRoleKey) {
      throw new Error('SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY não configuradas.');
    }
    return createClient(url, serviceRoleKey);
  }

  return {
    async get(userId: string): Promise<EntitlementRecord | null> {
      const { data, error } = await client()
        .from('entitlements')
        .select('is_premium, expires_at, free_generation_used_at')
        .eq('user_id', userId)
        .maybeSingle();
      if (error) {
        throw new Error(error.message);
      }
      if (!data) return null;
      return {
        isPremium: isPremiumActive(data, new Date()),
        freeGenerationUsedAt: data.free_generation_used_at,
      };
    },

    // Consulta separada de `get`, que adjust-plan e substitute-exercise também
    // usam e não precisa carregar o plano.
    async getFreePlan(userId: string): Promise<TrainingPlan | null> {
      const { data, error } = await client()
        .from('entitlements')
        .select('free_plan')
        .eq('user_id', userId)
        .maybeSingle();
      if (error) {
        throw new Error(error.message);
      }
      const parsed = TrainingPlanSchema.safeParse(data?.free_plan);
      return parsed.success ? parsed.data : null;
    },

    async saveFreePlan(userId: string, plan: TrainingPlan): Promise<void> {
      const now = new Date().toISOString();
      // Um único upsert, para o plano e a marca de uso serem gravados juntos.
      // is_premium fica de fora: numa linha já existente continua como está;
      // numa linha nova, cai no default da coluna (false), seguro porque só
      // chegamos aqui depois de já ter confirmado isPremium === false.
      const marca = { user_id: userId, free_generation_used_at: now, updated_at: now };
      let { error } = await client()
        .from('entitlements')
        .upsert({ ...marca, free_plan: plan }, { onConflict: 'user_id' });
      // Banco ainda sem a coluna free_plan: grava ao menos a marca de uso.
      // Sem ela, um usuário free chamaria a IA sem limite.
      if (error?.code === COLUNA_INEXISTENTE) {
        ({ error } = await client().from('entitlements').upsert(marca, { onConflict: 'user_id' }));
      }
      if (error) {
        throw new Error(error.message);
      }
    },
  };
}
