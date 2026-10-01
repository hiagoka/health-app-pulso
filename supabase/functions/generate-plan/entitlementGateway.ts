import { createClient } from 'npm:@supabase/supabase-js@2';

import type { EntitlementGateway, EntitlementRecord } from './handler.ts';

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
        .select('is_premium, free_generation_used_at')
        .eq('user_id', userId)
        .maybeSingle();
      if (error) {
        throw new Error(error.message);
      }
      if (!data) return null;
      return {
        isPremium: data.is_premium === true,
        freeGenerationUsedAt: data.free_generation_used_at,
      };
    },

    async markFreeGenerationUsed(userId: string): Promise<void> {
      const now = new Date().toISOString();
      // Upsert que só toca user_id/free_generation_used_at/updated_at: numa
      // linha já existente, is_premium (omitido) fica como está; numa linha
      // nova, cai no default da coluna (false) — seguro, porque só chegamos
      // aqui depois de já ter confirmado isPremium === false.
      const { error } = await client()
        .from('entitlements')
        .upsert({ user_id: userId, free_generation_used_at: now, updated_at: now }, {
          onConflict: 'user_id',
        });
      if (error) {
        throw new Error(error.message);
      }
    },
  };
}
