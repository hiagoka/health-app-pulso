-- Rodar com `supabase test db`. Tudo acontece numa transação desfeita no fim.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;
select plan(6);
set local role service_role;

-- O mesmo upsert que sync-workout-logs faz.
create function pg_temp.enviar(dono text, dia integer) returns void language sql as $$
  insert into public.workout_sessions (id, user_id, dia_index, iniciada_em)
  values ('00000000-0000-0000-0000-0000000000b1', dono, dia, now())
  on conflict (id) do update set user_id = excluded.user_id, dia_index = excluded.dia_index;
$$;

insert into public.workout_sessions (id, dia_index, iniciada_em)
values ('00000000-0000-0000-0000-0000000000b1', 1, now());

select lives_ok($$select pg_temp.enviar('ana', 1)$$, 'treino antigo, sem dono, ganha dono');
select lives_ok($$select pg_temp.enviar('ana', 2)$$, 'o dono atualiza o próprio treino');
select throws_ok($$select pg_temp.enviar('bia', 3)$$, 'PU403', null, 'outra pessoa não sobrescreve');
select throws_ok($$select pg_temp.enviar(null, 3)$$, 'PU403', null, 'o dono não pode ser apagado');
select is(
  (select user_id || ' ' || dia_index from public.workout_sessions where id = '00000000-0000-0000-0000-0000000000b1'),
  'ana 2', 'o treino fica intacto depois das recusas'
);
select lives_ok(
  $$update public.workout_sessions set dia_index = 4 where id = '00000000-0000-0000-0000-0000000000b1'$$,
  'atualizar sem mexer no dono continua funcionando'
);

reset role;
select * from finish();
rollback;
