-- Testes LOCAIS da migration 20261218000100 (validade/revisão de questões). Postgres descartável (pgtest).
-- Rode depois de: python run_migrations.py ; docker exec -i pgtest psql -U postgres -v ON_ERROR_STOP=1 < test_question_validity.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated; -- schema recriado pelo runner nasce sem USAGE para os papéis
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;

insert into auth.users (id, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000f1', 'adm-v@t.test', now()), ('00000000-0000-0000-0000-0000000000f2', 'alu-v@t.test', now());
insert into email_verifications (user_id, verified_at, method) select id, now(), 'otp' from auth.users on conflict do nothing;
insert into app_admins (user_id) values ('00000000-0000-0000-0000-0000000000f1') on conflict do nothing;
insert into catalog_nodes (id, subject, parent_id, title) values
  ('00000000-0000-0000-0000-00000000d001', 'atualidades', null, 'ONU'), ('00000000-0000-0000-0000-00000000d002', 'matematica', null, 'Álgebra');
-- b1 vigente (+60d), b2 vence em 10d, b3 já vencida (-1d), b4 legada sem proveniência
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-00000000d001', 'v1', '{a,b,c,d}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-00000000d001', 'v2', '{a,b,c,d}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000b3', '00000000-0000-0000-0000-00000000d001', 'v3', '{a,b,c,d}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000b4', '00000000-0000-0000-0000-00000000d002', 'v4', '{a,b,c,d}', 0, 'facil');
insert into question_categories (question_id, category) select id, 'enem' from questions where id::text like '%0000b_';
insert into question_provenance (question_id, origin, expires_at) values
  ('00000000-0000-0000-0000-0000000000b1', 'autoral', current_date + 60),
  ('00000000-0000-0000-0000-0000000000b2', 'autoral', current_date + 10),
  ('00000000-0000-0000-0000-0000000000b3', 'autoral', current_date - 1);

-- histórico do usuário na vencida
insert into user_question_progress (user_id, question_id, is_correct) values ('00000000-0000-0000-0000-0000000000f2', '00000000-0000-0000-0000-0000000000b3', false);

select t_ok((select count(*) from servable_questions) = 3, 'servíveis: b1, b2, b4 (b3 vencida some)');
select t_ok((select count(*) from questions) = 4, 'questions intacta (4)');
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000d001')) = 2, 'get_catalog_questions sem vencida');
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000d001', null, 'pt-BR', 'enem')) = 2, 'idem com categoria');
select t_ok((select question_count from content_category_subjects('enem') where subject = 'atualidades') = 2, 'contagem da UI só vigentes');
select t_ok((select total from catalog_node_progress(array['00000000-0000-0000-0000-00000000d001'::uuid])) = 2, 'catalog_node_progress total só vigentes');

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f2';
select t_ok((select count(*) from get_quick_practice_questions(10)) = 3, 'prática rápida (1 arg, sem ambiguidade) sem vencida');
select t_ok((select count(*) from get_quick_practice_questions(10, 'pt-BR', 'enem')) = 3, 'prática rápida com categoria: b1, b2, b4');
select t_ok((select available_count from get_mock_exam_availability() where subject = 'matematica' and difficulty = 'misto') = 1, 'disponibilidade de simulado');
select t_ok((select available_count from get_mock_exam_availability('enem') where subject = 'matematica' and difficulty = 'misto') = 1, 'disponibilidade com p_category');
select t_ok((select count(*) from pg_proc where proname in ('get_mock_exam_availability','create_mock_exam','get_quick_practice_questions')) = 3, 'sem sobrecargas duplicadas: 1 de cada');
select t_ok((select total from catalog_node_progress_by_category(array['00000000-0000-0000-0000-00000000d001'::uuid], null, 'enem')) = 2, 'progresso por objetivo só vigentes');
select t_ok((select count(*) from user_question_progress where user_id = '00000000-0000-0000-0000-0000000000f2') = 1, 'histórico do usuário preservado');

-- gate de admin
set role authenticated;
do $$ begin
  begin perform admin_list_question_validity(); raise exception 'devia negar';
  exception when sqlstate '42501' then raise notice 'ok - aluno não lista'; end;
  begin perform admin_review_questions(array['00000000-0000-0000-0000-0000000000b1'::uuid], 'aposentar'); raise exception 'devia negar';
  exception when sqlstate '42501' then raise notice 'ok - aluno não revisa'; end;
end $$;

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f1';
select t_ok((admin_list_question_validity(30)->>'total')::int = 2, 'vencendo em 30d: b2 e b3 (vencida)');
select t_ok((admin_list_question_validity(30, 'expirada')->>'total')::int = 1, 'filtro expirada: 1');
select t_ok((admin_list_question_validity(null)->>'total')::int = 3, 'sem janela: 3 com validade');
select t_ok((admin_list_question_validity(30)->'items'->0->>'effective_state') = 'expirada', 'primeiro (mais antigo) é expirada');

-- validações
do $$ begin
  begin perform admin_review_questions(array['00000000-0000-0000-0000-0000000000b3'::uuid], 'renovar', current_date - 1); raise exception 'devia recusar';
  exception when sqlstate 'P0060' then raise notice 'ok - renovar com data passada recusado'; end;
  begin perform admin_review_questions(array['00000000-0000-0000-0000-0000000000b3'::uuid], 'apagar'); raise exception 'devia recusar';
  exception when sqlstate 'P0060' then raise notice 'ok - ação inválida recusada'; end;
end $$;

-- em revisão tira b1; renovar traz b3 de volta; aposentar tira b2
select t_ok(admin_review_questions(array['00000000-0000-0000-0000-0000000000b1'::uuid], 'em_revisao', null, 'checar') = 1, 'em_revisao b1');
select t_ok(admin_review_questions(array['00000000-0000-0000-0000-0000000000b3'::uuid], 'renovar', current_date + 180, 'revisada') = 1, 'renovar b3');
select t_ok(admin_review_questions(array['00000000-0000-0000-0000-0000000000b2'::uuid], 'aposentar', null, 'obsoleta') = 1, 'aposentar b2');
select t_ok(admin_review_questions(array['00000000-0000-0000-0000-0000000000b4'::uuid], 'aposentar') = 0, 'legada sem proveniência: 0 alterações');
reset role;
select t_ok((select array_agg(id::text order by id) from servable_questions) = array['00000000-0000-0000-0000-0000000000b3','00000000-0000-0000-0000-0000000000b4'], 'servíveis agora: b3 renovada + b4');
select t_ok((select review_state from question_provenance where question_id = '00000000-0000-0000-0000-0000000000b3') = 'renovada', 'b3 renovada');
select t_ok((select count(*) from admin_audit_log where action like 'question.review.%') = 3, 'auditoria: 3 eventos');
select t_ok((select (after_data->>'review_state') from admin_audit_log where action = 'question.review.aposentar') = 'aposentada', 'auditoria guarda antes/depois');
select t_ok((select count(*) from questions) = 4 and (select count(*) from user_question_progress) = 1, 'nada apagado');
-- reversível: aposentada volta por renovar
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f1';
select t_ok(admin_review_questions(array['00000000-0000-0000-0000-0000000000b2'::uuid], 'renovar', current_date + 30) = 1, 'renovar reativa aposentada');
reset role;
select t_ok((select count(*) from servable_questions) = 3, 'b2 reativada');
-- anon não executa
set role anon;
do $$ begin
  begin perform admin_list_question_validity(); raise exception 'devia negar';
  exception when insufficient_privilege then raise notice 'ok - anon sem execute'; end;
end $$;
reset role;
do $$ begin raise notice 'TESTES DE VALIDADE PASSARAM'; end $$;
