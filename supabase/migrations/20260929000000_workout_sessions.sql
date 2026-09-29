-- Sessões de treino sincronizadas do app. Sem Auth ainda (v1 é local-first
-- de usuário único no cliente), então não há user_id nem RLS por enquanto;
-- isso entra quando Auth existir de verdade. `id` é o mesmo UUID gerado no
-- app (SessaoTreino.id), o upsert é sempre idempotente por ele.
create table if not exists public.workout_sessions (
  id uuid primary key,
  dia_index integer not null,
  iniciada_em timestamptz not null,
  concluida_em timestamptz,
  registros jsonb not null default '[]'::jsonb,
  synced_at timestamptz not null default now()
);

comment on table public.workout_sessions is
  'Espelho no servidor da SessaoTreino do app iOS. Upsert idempotente por id, enviado pelo SyncService via a Edge Function sync-workout-logs.';
