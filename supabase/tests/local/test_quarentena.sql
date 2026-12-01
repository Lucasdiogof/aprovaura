-- Testes LOCAIS da migration 20261224000100 (quarentena em servable_questions). Rode depois de: PGTEST_CONTAINER=<c> python run_migrations.py
-- docker exec -i <c> psql -U postgres -v ON_ERROR_STOP=1 < test_quarentena.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;

insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000a1', 'q@t.test', now());
insert into email_verifications (user_id, verified_at, method) select id, now(), 'otp' from auth.users on conflict do nothing;
insert into catalog_nodes (id, subject, parent_id, title) values ('00000000-0000-0000-0000-00000000a001', 'matematica', null, 'Algebra');
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-00000000a001', 'ok1', '{a,b,c,d}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-00000000a001', 'quarentena1', '{a,b,c,d}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000a4', '00000000-0000-0000-0000-00000000a001', 'aberta1', '{a,b,c,d}', 0, 'facil');
insert into question_categories (question_id, category) select id, 'enem' from questions;
insert into question_quality_flags (question_id, tipo, severidade, evidencia, estado) values
  ('00000000-0000-0000-0000-0000000000a3', 'dependente_de_texto', 'media', 'x', 'quarentena'),
  ('00000000-0000-0000-0000-0000000000a4', 'dependente_de_texto', 'media', 'x', 'aberta');  -- aberta NAO tira de circulacao; so quarentena
insert into user_question_progress (user_id, question_id, is_correct) values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', false);

select t_ok((select count(*) from servable_questions) = 2, 'servable_questions exclui so a em quarentena');
select t_ok((select count(*) from questions) = 3, 'questions intacta');
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000a001')) = 2, 'get_catalog_questions sem quarentena');
select t_ok((select question_count from content_category_subjects('enem') where subject = 'matematica') = 2, 'contagem da UI sem quarentena');
select t_ok((select total from catalog_node_progress(array['00000000-0000-0000-0000-00000000a001'::uuid])) = 2, 'catalog_node_progress sem quarentena');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select t_ok((select count(*) from get_quick_practice_questions(10)) = 2, 'pratica rapida sem quarentena');
select t_ok((select available_count from get_mock_exam_availability() where subject = 'matematica' and difficulty = 'misto') = 2, 'simulado: disponibilidade sem quarentena');
select t_ok((select count(*) from user_question_progress) = 1, 'historico do usuario preservado');
-- 20261230000102: anon perde o SELECT na view (gate de conteudo); a view segue sem vazar flags a authenticated
do $$ begin set local role anon; perform 1 from servable_questions; reset role; raise exception 'FALHOU - anon ainda le servable_questions';
exception when insufficient_privilege then reset role; raise notice 'ok - anon sem SELECT em servable_questions'; end $$;
-- saiu da quarentena => volta
update question_quality_flags set estado = 'corrigida' where question_id = '00000000-0000-0000-0000-0000000000a3';
select t_ok((select count(*) from servable_questions) = 3, 'corrigida volta a ser servida');
\echo TODOS OS TESTES PASSARAM
