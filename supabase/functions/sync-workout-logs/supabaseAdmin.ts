import { createClient } from 'npm:@supabase/supabase-js@2';

import type { SessaoTreino, UpsertWorkoutSession } from './handler.ts';

/** Erro do trigger `workout_sessions_keep_owner` (ver supabase/migrations). */
const OWNED_BY_ANOTHER_USER = 'PU403';

/**
 * `SUPABASE_URL` e `SUPABASE_SERVICE_ROLE_KEY` são injetadas automaticamente
 * pelo runtime da Edge Function (local e em produção) — nunca precisam ir no
 * `.env` da função. A key de service role ignora RLS de propósito: a tabela é
 * trancada para o client, e só esta função grava nela. Quem impede um usuário
 * de sobrescrever o treino de outro é o trigger do banco.
 *
 * A checagem das env vars fica dentro do closure, não na criação da função,
 * pra `deno check`/`deno test` nunca falharem por env ausente — só falha de
 * verdade se alguém tentar sincronizar sem elas configuradas.
 */
export function createUpsertWorkoutSession(): UpsertWorkoutSession {
  return async (sessao: SessaoTreino, userId: string) => {
    const url = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!url || !serviceRoleKey) {
      throw new Error('SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY não configuradas.');
    }

    const client = createClient(url, serviceRoleKey);
    const { error } = await client.from('workout_sessions').upsert({
      id: sessao.id,
      user_id: userId,
      dia_index: sessao.diaIndex,
      iniciada_em: sessao.iniciadaEm,
      concluida_em: sessao.concluidaEm ?? null,
      registros: sessao.registros,
      synced_at: new Date().toISOString(),
    });
    if (error?.code === OWNED_BY_ANOTHER_USER) {
      return 'owned_by_another_user';
    }
    if (error) {
      throw new Error(error.message);
    }
    return 'saved';
  };
}
