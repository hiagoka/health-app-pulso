-- Rodar com `supabase test db`. Tudo acontece numa transação desfeita no fim.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;
select plan(6);

insert into public.workout_sessions (id, dia_index, iniciada_em)
values ('00000000-0000-0000-0000-0000000000a1', 1, now());

select ok(
  (select relrowsecurity from pg_class where oid = 'public.workout_sessions'::regclass),
  'RLS está ligado'
);
select ok(
  not has_table_privilege('anon', 'public.workout_sessions', 'select, insert, update, delete, truncate'),
  'a chave pública não tem nenhuma permissão'
);
select ok(
  not has_table_privilege('authenticated', 'public.workout_sessions', 'select, insert, update, delete, truncate'),
  'um usuário logado não tem nenhuma permissão direta'
);

set local role anon;
select throws_ok('select * from public.workout_sessions', '42501', null, 'anon não lê treinos');
select throws_ok('delete from public.workout_sessions', '42501', null, 'anon não apaga treinos');
reset role;

set local role service_role;
select is((select count(*) from public.workout_sessions where id = '00000000-0000-0000-0000-0000000000a1'), 1::bigint, 'a Edge Function continua lendo');
reset role;

select * from finish();
rollback;
