-- Testes LOCAIS da migration 20261219000100 (question_quality_flags). Rode depois de: python run_migrations.py
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
insert into catalog_nodes (id, subject, parent_id, title) values ('00000000-0000-0000-0000-00000000e001', 'matematica', null, 'Álgebra');
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-00000000e001', 'q1', '{a,a,c,d}', 0, 'facil');
insert into question_quality_flags (question_id, tipo, severidade, evidencia, estado) values ('00000000-0000-0000-0000-0000000000c1', 'alternativas_repetidas', 'alta', 'A e B idênticas', 'quarentena');
select t_ok((select count(*) from question_quality_flags) = 1, 'flag gravada');
insert into question_quality_flags (question_id, tipo, severidade, evidencia) values ('00000000-0000-0000-0000-0000000000c1', 'alternativas_repetidas', 'alta', 'dup') on conflict (question_id, tipo) do nothing;
select t_ok((select count(*) from question_quality_flags) = 1, 'recarga idempotente (unique questão+tipo)');
do $$ begin begin insert into question_quality_flags (question_id, tipo, severidade, evidencia) values ('00000000-0000-0000-0000-0000000000c1', 'inventado', 'alta', 'x'); raise exception 'deveria falhar'; exception when check_violation then null; end; end $$;
select t_ok(true, 'tipo inválido rejeitado');
do $$ begin begin insert into question_quality_flags (question_id, tipo, severidade, evidencia, opcao_sugerida) values ('00000000-0000-0000-0000-0000000000c1', 'gabarito_suspeito', 'alta', 'x', 7); raise exception 'deveria falhar'; exception when check_violation then null; end; end $$;
select t_ok(true, 'opcao_sugerida fora de 0-3 rejeitada');
set role anon;
do $$ begin begin perform 1 from question_quality_flags; raise exception 'anon leu'; exception when insufficient_privilege then null; end; end $$;
reset role; select t_ok(true, 'anon sem acesso');
set role authenticated;
do $$ begin begin perform 1 from question_quality_flags; raise exception 'authenticated leu'; exception when insufficient_privilege then null; end; end $$;
do $$ begin begin insert into question_quality_flags (question_id, tipo, severidade, evidencia) values ('00000000-0000-0000-0000-0000000000c1', 'placeholder', 'alta', 'x'); raise exception 'authenticated escreveu'; exception when insufficient_privilege then null; end; end $$;
reset role; select t_ok(true, 'authenticated sem leitura nem escrita');
set role service_role;
select t_ok((select count(*) from public.question_quality_flags) = 1, 'service_role lê');
reset role;
delete from questions where id = '00000000-0000-0000-0000-0000000000c1';
select t_ok((select count(*) from question_quality_flags) = 0, 'cascade ao apagar a questão');
select t_ok((select prompt from questions limit 1) is null, 'questions intocada pela migration (vazia aqui)');
\echo TODOS OS TESTES PASSARAM
