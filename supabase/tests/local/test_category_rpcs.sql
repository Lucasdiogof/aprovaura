-- Testes LOCAIS da migration 20261214000100 (RPCs com p_category). Postgres descartável (pgtest).
-- Rode depois de: python run_migrations.py  ;  docker exec -i pgtest psql -U postgres -v ON_ERROR_STOP=1 < test_category_rpcs.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;

insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000e1', 'cat@t.test', now());
insert into catalog_nodes (id, subject, parent_id, title) values
  ('00000000-0000-0000-0000-00000000c001', 'matematica', null, 'Álgebra'),
  ('00000000-0000-0000-0000-00000000c002', 'matematica', null, 'Só concurso'),
  ('00000000-0000-0000-0000-00000000c003', 'direito_constitucional', null, 'Princípios');
-- q1: legada sem categoria; q2: enem+concurso (compartilhada); q3: só concurso; q4: só concurso em outra matéria
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-00000000c001', 'q1', '{a,b,c,d}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-00000000c001', 'q2', '{a,b,c,d}', 1, 'medio'),
  ('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-00000000c002', 'q3', '{a,b,c,d}', 2, 'medio'),
  ('00000000-0000-0000-0000-0000000000a4', '00000000-0000-0000-0000-00000000c003', 'q4', '{a,b,c,d}', 3, 'medio');
insert into question_categories (question_id, category) values
  ('00000000-0000-0000-0000-0000000000a2', 'enem'), ('00000000-0000-0000-0000-0000000000a2', 'concurso'),
  ('00000000-0000-0000-0000-0000000000a3', 'concurso'), ('00000000-0000-0000-0000-0000000000a4', 'concurso');

-- matérias por categoria
select t_ok((select array_agg(subject order by subject) from content_category_subjects('enem')) = array['matematica'], 'enem: só matemática (legada + compartilhada)');
select t_ok((select array_agg(subject order by subject) from content_category_subjects('vestibular')) = array['matematica'], 'vestibular: fallback da legada sem categoria');
select t_ok((select array_agg(subject order by subject) from content_category_subjects('concurso')) = array['direito_constitucional','matematica'], 'concurso: sem legada, com matérias novas');
select t_ok((select question_count from content_category_subjects('enem') where subject = 'matematica') = 2, 'enem conta q1 e q2 uma vez cada');
select t_ok((select question_count from content_category_subjects('concurso') where subject = 'matematica') = 2, 'concurso conta q2 e q3');

-- p_category nulo = comportamento anterior
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000c001')) = 2, 'questões sem categoria: todas');
select t_ok((select count(*) from catalog_children('matematica', null)) = 2, 'nós sem categoria: todos');
select t_ok((select count(*) from catalog_children_with_difficulty('matematica', null, 'medio')) = 2, 'nós por dificuldade sem categoria');

-- com categoria
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000c001', null, 'pt-BR', 'concurso')) = 1, 'concurso: só q2 no nó 1');
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000c001', null, 'pt-BR', 'enem')) = 2, 'enem: q1 (fallback) + q2');
select t_ok((select count(*) from catalog_children('matematica', null, 'pt-BR', 'enem')) = 1, 'enem: nó "só concurso" não aparece');
select t_ok((select count(*) from catalog_children('matematica', null, 'pt-BR', 'concurso')) = 2, 'concurso: ambos os nós');
select t_ok((select count(*) from catalog_children_with_difficulty('matematica', null, 'facil', 'pt-BR', 'concurso')) = 0, 'concurso: q1 (fácil) é legada e não entra');
select t_ok((select count(*) from catalog_children_with_difficulty('matematica', null, 'facil', 'pt-BR', 'enem')) = 1, 'enem: q1 fácil entra');

-- prática rápida
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
select t_ok((select count(*) from get_quick_practice_questions(10)) = 4, 'prática rápida sem categoria: 4');
select t_ok((select count(*) from get_quick_practice_questions(10, 'pt-BR', 'enem')) = 2, 'prática rápida enem: 2');
select t_ok((select count(*) from get_quick_practice_questions(10, 'pt-BR', 'concurso')) = 3, 'prática rápida concurso: 3');
-- questão compartilhada respondida some nas duas categorias (progresso único)
insert into user_question_progress (user_id, question_id, is_correct) values ('00000000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a2', true);
select t_ok((select count(*) from get_quick_practice_questions(10, 'pt-BR', 'enem')) = 1, 'q2 respondida some do enem');
select t_ok((select count(*) from get_quick_practice_questions(10, 'pt-BR', 'concurso')) = 2, 'q2 respondida some do concurso');
select t_ok((select count(*) from user_question_progress) = 1, 'progresso continua com 1 linha');
do $$ begin raise notice 'TESTES DE CATEGORIA PASSARAM'; end $$;
