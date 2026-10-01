import { createClient } from 'npm:@supabase/supabase-js@2';

import type { EntitlementUpsert, UpsertEntitlement } from './handler.ts';

/**
 * `SUPABASE_URL` e `SUPABASE_SERVICE_ROLE_KEY` são injetadas automaticamente
 * pelo runtime da Edge Function (local e em produção) — nunca vão no `.env`
 * desta função. Service role ignora a RLS de propósito: só o backend grava
 * nesta tabela (mesma convenção de sync-workout-logs/supabaseAdmin.ts).
 *
 * A checagem das env vars fica dentro do closure, não na criação da função,
 * pra `deno check`/`deno test` nunca falharem por env ausente.
 */
export function createUpsertEntitlement(): UpsertEntitlement {
  return async (row: EntitlementUpsert) => {
    const url = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!url || !serviceRoleKey) {
      throw new Error('SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY não configuradas.');
    }

    const client = createClient(url, serviceRoleKey);
    const { error } = await client.from('entitlements').upsert(row, { onConflict: 'user_id' });
    if (error) {
      throw new Error(error.message);
    }
  };
}
