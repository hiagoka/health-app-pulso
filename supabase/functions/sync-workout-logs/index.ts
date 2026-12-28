import { handleSyncWorkoutLogs } from './handler.ts';
import { createUpsertWorkoutSession } from './supabaseAdmin.ts';
import { getUserId } from '../_shared/auth.ts';

/**
 * Edge Function `sync-workout-logs`.
 *
 * Recebe uma `SessaoTreino` do outbox local (ver Data/Sync no app) e grava
 * (upsert idempotente por id) na tabela `workout_sessions`.
 *
 * O dono do treino vem do JWT, igual ao `generate-plan` (ver
 * `../_shared/auth.ts`).
 */

const CORS_HEADERS: Record<string, string> = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, x-client-info, apikey, content-type',
  'access-control-allow-methods': 'POST, OPTIONS',
};

function jsonResponse(status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json', ...CORS_HEADERS },
  });
}

const upsertWorkoutSession = createUpsertWorkoutSession();

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return jsonResponse(405, { error: 'Método não suportado — use POST.' });
  }

  let rawBody: unknown;
  try {
    rawBody = await req.json();
  } catch {
    return jsonResponse(400, { error: 'Body precisa ser um JSON válido.' });
  }

  const userId = await getUserId(req);
  const result = await handleSyncWorkoutLogs(rawBody, userId, { upsert: upsertWorkoutSession });
  return jsonResponse(result.status, result.body);
});
