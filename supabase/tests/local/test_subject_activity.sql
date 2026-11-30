-- Testes LOCAIS da migration 20261216000100 (my_subject_activity). Rode depois de run_migrations.py e test_category_rpcs.sql
-- (reaproveita os dados dele): docker exec -i pgtest psql -U postgres -v ON_ERROR_STOP=1 < test_subject_activity.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;

insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000e2', 'act@t.test', now()) on conflict do nothing;
insert into catalog_nodes (id, subject, parent_id, title) values ('00000000-0000-0000-0000-00000000d001', 'portugues', null, 'Leitura') on conflict do nothing;
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-00000000d001', 'p1', '{a,b,c,d}', 0, 'facil') on conflict do nothing;

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e2';
select t_ok((select count(*) from my_subject_activity('enem')) = 0, 'usuário sem respostas: nada');

insert into user_question_progress (user_id, question_id, is_correct) values
  ('00000000-0000-0000-0000-0000000000e2', '00000000-0000-0000-0000-0000000000a2', true),
  ('00000000-0000-0000-0000-0000000000e2', '00000000-0000-0000-0000-0000000000a3', false),
  ('00000000-0000-0000-0000-0000000000e2', '00000000-0000-0000-0000-0000000000b1', true);
select t_ok((select answered from my_subject_activity('enem') where subject = 'matematica') = 1, 'enem: matemática conta só q2 (q3 é só concurso)');
select t_ok((select answered from my_subject_activity('concurso') where subject = 'matematica') = 2, 'concurso: matemática conta q2+q3');
select t_ok((select count(*) from my_subject_activity('concurso') where subject = 'portugues') = 0, 'concurso: questão legada sem categoria não entra');
select t_ok((select count(*) from my_subject_activity('vestibular') where subject = 'portugues') = 1, 'vestibular: legada entra');
select t_ok((select last_answered_at from my_subject_activity('enem') where subject = 'portugues') is not null, 'last_answered_at preenchido');

-- isolamento: outro usuário não vê as respostas do e2
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
select t_ok((select count(*) from my_subject_activity('concurso') where subject = 'matematica') = 1, 'e1 só vê a própria (q2 do teste anterior)');
reset request.jwt.claim.sub;
select t_ok((select count(*) from my_subject_activity('concurso')) = 0, 'sem auth.uid(): zero linhas');
do $$ begin raise notice 'TESTES DE ATIVIDADE PASSARAM'; end $$;
