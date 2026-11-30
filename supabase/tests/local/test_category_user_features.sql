-- Testes LOCAIS da migration 20261217000100. Rode depois de run_migrations.py e test_category_rpcs.sql (reaproveita os dados):
-- docker exec -i pgtest psql -U postgres -v ON_ERROR_STOP=1 < test_category_user_features.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
-- q1 legada (matematica facil, sem categoria); q2 enem+concurso; q3 só concurso (matematica); q4 só concurso (direito)
insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000e3', 'uf@t.test', now()) on conflict do nothing;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e3';

-- helper
select t_ok(question_in_category('00000000-0000-0000-0000-0000000000a1', null), 'helper: nulo = tudo');
select t_ok(question_in_category('00000000-0000-0000-0000-0000000000a1', 'enem'), 'helper: legada vale enem');
select t_ok(not question_in_category('00000000-0000-0000-0000-0000000000a1', 'concurso'), 'helper: legada nunca concurso');
select t_ok(not question_in_category('00000000-0000-0000-0000-0000000000a3', 'enem'), 'helper: q3 só concurso fora do enem');

-- simulados: disponibilidade
select t_ok((select available_count from get_mock_exam_availability() where subject = 'matematica' and difficulty = 'misto') = 3, 'disp. sem categoria: 3 matemática');
select t_ok((select available_count from get_mock_exam_availability('enem') where subject = 'matematica' and difficulty = 'misto') = 2, 'disp. enem: q1+q2');
select t_ok((select count(*) from get_mock_exam_availability('enem') where subject = 'direito_constitucional') = 0, 'disp. enem: sem direito');
select t_ok((select available_count from get_mock_exam_availability('concurso') where subject = 'direito_constitucional' and difficulty = 'misto') = 1, 'disp. concurso: direito 1');

-- simulados: criação respeita categoria
do $$ begin
  begin
    perform create_mock_exam('[{"subject":"matematica","difficulty":"misto","question_count":3}]'::jsonb, 'enem');
    raise exception 'FALHOU - enem deveria ter só 2';
  exception when others then
    if sqlerrm <> 'mock_exam_insufficient_questions' then raise; end if;
    raise notice 'ok - enem pedindo 3 de matemática: insuficiente';
  end;
end $$;
select create_mock_exam('[{"subject":"matematica","difficulty":"misto","question_count":2}]'::jsonb, 'enem') as ex \gset
select t_ok((select count(*) from mock_exam_items where mock_exam_id = :'ex') = 2, 'simulado enem: 2 itens');
select t_ok((select bool_and(question_in_category(question_id, 'enem')) from mock_exam_items where mock_exam_id = :'ex'), 'simulado enem: só questões enem');
select t_ok((select count(distinct question_id) from mock_exam_items where mock_exam_id = :'ex') = 2, 'sem duplicar questão');
select abandon_mock_exam(:'ex');
select create_mock_exam('[{"subject":"matematica","difficulty":"misto","question_count":2}]'::jsonb, 'concurso') as ex2 \gset
select t_ok((select bool_and(question_id in ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a3')) from mock_exam_items where mock_exam_id = :'ex2'), 'simulado concurso: q2+q3 (sem legada)');
select abandon_mock_exam(:'ex2');
select create_mock_exam('[{"subject":"matematica","difficulty":"misto","question_count":3}]'::jsonb) as ex3 \gset
select t_ok((select count(*) from mock_exam_items where mock_exam_id = :'ex3') = 3, 'simulado sem categoria: comportamento antigo (3)');
select abandon_mock_exam(:'ex3');

-- respostas: q1 errada (legada), q2 errada (enem+concurso), q3 errada (concurso), q4 certa
insert into user_question_progress (user_id, question_id, is_correct) values
  ('00000000-0000-0000-0000-0000000000e3', '00000000-0000-0000-0000-0000000000a1', false),
  ('00000000-0000-0000-0000-0000000000e3', '00000000-0000-0000-0000-0000000000a2', false),
  ('00000000-0000-0000-0000-0000000000e3', '00000000-0000-0000-0000-0000000000a3', false),
  ('00000000-0000-0000-0000-0000000000e3', '00000000-0000-0000-0000-0000000000a4', true);

-- revisão de erros
select t_ok((select coalesce(sum(wrong_count), 0) from list_pending_error_topics()) = 3, 'erros sem categoria: 3');
select t_ok((select coalesce(sum(wrong_count), 0) from list_pending_error_topics('pt-BR', null, 'enem')) = 2, 'erros enem: q1+q2');
select t_ok((select coalesce(sum(wrong_count), 0) from list_pending_error_topics('pt-BR', null, 'concurso')) = 2, 'erros concurso: q2+q3');
select t_ok((select count(*) from get_wrong_questions_for_node('00000000-0000-0000-0000-00000000c001')) = 2, 'erros do nó sem categoria: 2');
select t_ok((select count(*) from get_wrong_questions_for_node('00000000-0000-0000-0000-00000000c001', 'pt-BR', 'concurso')) = 1, 'erros do nó concurso: 1');

-- favoritos
insert into user_question_favorites (user_id, question_id) select '00000000-0000-0000-0000-0000000000e3', id from questions where id in (
  '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a4');
select t_ok((select sum(favorite_count) from list_favorite_topics()) = 4, 'favoritos sem categoria: 4');
select t_ok((select sum(favorite_count) from list_favorite_topics('pt-BR', 'enem')) = 2, 'favoritos enem: 2');
select t_ok((select sum(favorite_count) from list_favorite_topics('pt-BR', 'concurso')) = 3, 'favoritos concurso: 3');
select t_ok((select count(*) from get_favorite_questions_for_node('00000000-0000-0000-0000-00000000c001', 'pt-BR', 'concurso')) = 1, 'favoritas do nó concurso: 1');
select t_ok((select count(*) from get_favorite_questions_for_node('00000000-0000-0000-0000-00000000c001')) = 2, 'favoritas do nó sem categoria: 2');

-- perfil: um registro por questão; recorte derivado
select t_ok((select total_answered from get_profile_stats()) = 4 and (select correct_answered from get_profile_stats()) = 1, 'stats global: 4/1');
select t_ok((select total_answered from get_profile_stats('enem')) = 2, 'stats enem: 2');
select t_ok((select total_answered from get_profile_stats('concurso')) = 3 and (select correct_answered from get_profile_stats('concurso')) = 1, 'stats concurso: 3/1');
select t_ok((select count(*) from user_question_progress where user_id = '00000000-0000-0000-0000-0000000000e3') = 4, 'progresso não duplicado');

-- progresso por nó
select t_ok((select total from catalog_node_progress_by_category(array['00000000-0000-0000-0000-00000000c001']::uuid[], null, 'concurso')) = 1, 'nó c001 concurso: total 1');
select t_ok((select total from catalog_node_progress_by_category(array['00000000-0000-0000-0000-00000000c001']::uuid[], null, 'enem')) = 2, 'nó c001 enem: total 2');
select t_ok((select completed from catalog_node_progress_by_category(array['00000000-0000-0000-0000-00000000c001']::uuid[], null, 'enem')) = 0, 'nó c001 enem: erradas não contam como concluídas');
select t_ok((select count(*) from catalog_node_progress_by_category(array['00000000-0000-0000-0000-00000000c002']::uuid[], null, 'enem')) = 0, 'nó só-concurso some no enem');

-- isolamento
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
select t_ok((select coalesce(sum(favorite_count), 0) from list_favorite_topics('pt-BR', 'concurso')) = 0, 'outro usuário não vê favoritos');
reset request.jwt.claim.sub;
do $$ begin raise notice 'TESTES DE FEATURES POR CATEGORIA PASSARAM'; end $$;
