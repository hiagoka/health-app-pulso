import { createClient } from 'npm:@supabase/supabase-js@2';

import type { SessaoTreino, UpsertWorkoutSession } from './handler.ts';

/**
 * `SUPABASE_URL` e `SUPABASE_SERVICE_ROLE_KEY` são injetadas automaticamente
 * pelo runtime da Edge Function (local e em produção) — nunca precisam ir no
 * `.env` da função. A key de service role ignora RLS de propósito: não há
 * Auth ainda (v1 é local-first de usuário único), então não existe política
 * de linha pra aplicar.
 *
 * A checagem das env vars fica dentro do closure, não na criação da função,
 * pra `deno check`/`deno test` nunca falharem por env ausente — só falha de
 * verdade se alguém tentar sincronizar sem elas configuradas.
 */
export function createUpsertWorkoutSession(): UpsertWorkoutSession {
  return async (sessao: SessaoTreino) => {
    const url = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!url || !serviceRoleKey) {
      throw new Error('SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY não configuradas.');
    }

    const client = createClient(url, serviceRoleKey);
    const { error } = await client.from('workout_sessions').upsert({
      id: sessao.id,
      dia_index: sessao.diaIndex,
      iniciada_em: sessao.iniciadaEm,
      concluida_em: sessao.concluidaEm ?? null,
      registros: sessao.registros,
      synced_at: new Date().toISOString(),
    });
    if (error) {
      throw new Error(error.message);
    }
  };
}
