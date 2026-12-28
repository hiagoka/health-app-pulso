-- Dono de cada treino: o mesmo app_user_id de entitlements.user_id (texto, não
-- um UUID do Supabase Auth, que ainda não existe). Fica nulo só nas linhas
-- gravadas antes desta coluna; elas ganham dono quando o app as reenvia.
alter table public.workout_sessions add column if not exists user_id text;

comment on column public.workout_sessions.user_id is
  'app_user_id de quem fez o treino, gravado por sync-workout-logs. Nulo em treinos anteriores a esta coluna. Depois de preenchido, não muda.';

-- A regra mora no banco para valer dentro do próprio upsert: conferir antes, na
-- função, deixaria uma janela entre a leitura e a gravação.
create or replace function public.workout_sessions_keep_owner()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.user_id is not null and new.user_id is distinct from old.user_id then
    -- Código próprio, que sync-workout-logs traduz para 403.
    raise exception 'workout session belongs to another user' using errcode = 'PU403';
  end if;
  return new;
end;
$$;

create or replace trigger workout_sessions_keep_owner
  before update on public.workout_sessions
  for each row execute function public.workout_sessions_keep_owner();
