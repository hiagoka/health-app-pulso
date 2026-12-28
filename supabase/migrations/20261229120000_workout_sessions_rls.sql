-- Tranca o acesso direto a workout_sessions. Sem RLS, a chave pública do app
-- bastava para ler, alterar ou apagar os treinos de todo mundo pela API.
-- Igual a entitlements: RLS ligado sem nenhuma política. As Edge Functions
-- usam a service role e continuam funcionando.
alter table public.workout_sessions enable row level security;

-- Segunda barreira: mesmo que uma política errada apareça no futuro, estes
-- papéis não têm permissão na tabela até alguém conceder de propósito.
revoke all on table public.workout_sessions from anon, authenticated;
