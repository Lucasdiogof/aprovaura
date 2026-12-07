-- Testes LOCAIS da migration 20270107000100 (questões com 4 ou 5 alternativas + proteção de clientes antigos).
-- docker exec -i <c> psql -U postgres -v ON_ERROR_STOP=1 < test_five_options.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_rejeita(p_sql text, p_msg text) returns void language plpgsql as $$
begin execute p_sql; raise exception 'FALHOU - aceitou: %', p_msg;
exception when check_violation then raise notice 'ok - rejeita %', p_msg; end $$;

insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000b1', 'f@t.test', now());
insert into email_verifications (user_id, verified_at, method) select id, now(), 'otp' from auth.users on conflict do nothing;
insert into catalog_nodes (id, subject, parent_id, title) values ('00000000-0000-0000-0000-00000000b001', 'matematica', null, 'Algebra');

-- válidas: 4 alternativas (gabarito A e D) e 5 alternativas (gabarito A, D e E)
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-00000000b001', 'q4a', '{a,b,c,d}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-00000000b001', 'q4d', '{a,b,c,d}', 3, 'facil'),
  ('00000000-0000-0000-0000-0000000000c3', '00000000-0000-0000-0000-00000000b001', 'q5a', '{a,b,c,d,e}', 0, 'facil'),
  ('00000000-0000-0000-0000-0000000000c4', '00000000-0000-0000-0000-00000000b001', 'q5d', '{a,b,c,d,e}', 3, 'facil'),
  ('00000000-0000-0000-0000-0000000000c5', '00000000-0000-0000-0000-00000000b001', 'q5e', '{a,b,c,d,e}', 4, 'facil');
insert into question_categories (question_id, category) select id, 'enem' from questions;
select t_ok((select count(*) from questions) = 5, 'aceita 4 e 5 alternativas com gabarito A, D e E');

select t_rejeita($$insert into questions (catalog_node_id, prompt, options, correct_index, difficulty) values ('00000000-0000-0000-0000-00000000b001','x','{a,b,c,d}',4,'facil')$$, '4 alternativas com correct_index=4');
select t_rejeita($$insert into questions (catalog_node_id, prompt, options, correct_index, difficulty) values ('00000000-0000-0000-0000-00000000b001','x','{a,b,c,d,e}',5,'facil')$$, '5 alternativas com correct_index=5');
select t_rejeita($$insert into questions (catalog_node_id, prompt, options, correct_index, difficulty) values ('00000000-0000-0000-0000-00000000b001','x','{a,b,c,d}',-1,'facil')$$, 'correct_index negativo');
select t_rejeita($$insert into questions (catalog_node_id, prompt, options, correct_index, difficulty) values ('00000000-0000-0000-0000-00000000b001','x','{a,b}',0,'facil')$$, '2 alternativas');
select t_rejeita($$insert into questions (catalog_node_id, prompt, options, correct_index, difficulty) values ('00000000-0000-0000-0000-00000000b001','x','{a,b,c}',0,'facil')$$, '3 alternativas');
select t_rejeita($$insert into questions (catalog_node_id, prompt, options, correct_index, difficulty) values ('00000000-0000-0000-0000-00000000b001','x','{a,b,c,d,e,f}',0,'facil')$$, '6 alternativas');
select t_rejeita($$update questions set correct_index = 4 where id = '00000000-0000-0000-0000-0000000000c1'$$, 'update de 4 alternativas para gabarito 4');

-- staging
insert into content_batches (id, code, version) values ('00000000-0000-0000-0000-0000000000d1', 'lote-5', '1') on conflict do nothing;
insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, prompt, options, correct_index, explanation, difficulty) values
  ('00000000-0000-0000-0000-0000000000d1', 's4', 'matematica', 't', '{enem}', 'p', '{a,b,c,d}', 3, 'e', 'facil'),
  ('00000000-0000-0000-0000-0000000000d1', 's5', 'matematica', 't', '{enem}', 'p', '{a,b,c,d,e}', 4, 'e', 'facil');
select t_ok((select count(*) from content_question_staging) = 2, 'staging aceita 4 e 5 alternativas');
select t_rejeita($$insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, prompt, options, correct_index, explanation, difficulty) values ('00000000-0000-0000-0000-0000000000d1','x4','m','t','{enem}','p','{a,b,c,d}',4,'e','facil')$$, 'staging 4 alternativas com gabarito 4');
select t_rejeita($$insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, prompt, options, correct_index, explanation, difficulty) values ('00000000-0000-0000-0000-0000000000d1','x3','m','t','{enem}','p','{a,b,c}',0,'e','facil')$$, 'staging 3 alternativas');
select t_rejeita($$insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, prompt, options, correct_index, explanation, difficulty) values ('00000000-0000-0000-0000-0000000000d1','x6','m','t','{enem}','p','{a,b,c,d,e,f}',0,'e','facil')$$, 'staging 6 alternativas');

-- traduções: mesmo número de alternativas da original
insert into question_translations (question_id, locale, prompt, options, explanation) values
  ('00000000-0000-0000-0000-0000000000c4', 'en', 'q5d', '{a,b,c,d,e}', 'x'),
  ('00000000-0000-0000-0000-0000000000c2', 'en', 'q4d', '{a,b,c,d}', 'x');
select t_ok((select count(*) from question_translations) = 2, 'tradução com a mesma contagem entra');
select t_rejeita($$insert into question_translations (question_id, locale, prompt, options, explanation) values ('00000000-0000-0000-0000-0000000000c5','en','x','{a,b,c,d}','x')$$, 'tradução de 5 alternativas com 4');
select t_rejeita($$insert into question_translations (question_id, locale, prompt, options, explanation) values ('00000000-0000-0000-0000-0000000000c1','en','x','{a,b,c,d,e}','x')$$, 'tradução de 4 alternativas com 5');
select t_rejeita($$update question_translations set options = '{a,b,c,d}' where question_id = '00000000-0000-0000-0000-0000000000c4'$$, 'update de tradução para contagem divergente');

-- proteção: cliente sem o cabeçalho (apps antigos) NÃO recebe questão de 5 alternativas, em nenhuma porta de leitura
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
select set_config('request.jwt.claim.role', 'authenticated', false);
select set_config('request.headers', '{"x-aura-client":"1"}', false);
select t_ok((select count(*) from servable_questions) = 2, 'cliente antigo (x-aura-client=1): só as 2 de 4 alternativas');
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000b001')) = 2, 'cliente antigo: get_catalog_questions sem 5 alternativas');
select t_ok((select question_count from content_category_subjects('enem') where subject = 'matematica') = 2, 'cliente antigo: contador da UI sem 5 alternativas');
select t_ok((select count(*) from get_quick_practice_questions(10)) = 2, 'cliente antigo: pratica rapida sem 5 alternativas');
select t_ok((select available_count from get_mock_exam_availability() where subject = 'matematica' and difficulty = 'misto') = 2, 'cliente antigo: simulado sem 5 alternativas');
select set_config('request.headers', '{}', false);
select t_ok((select count(*) from servable_questions) = 2, 'sem cabeçalho nenhum: só 4 alternativas');
select set_config('request.headers', '{"x-aura-options-max":"4"}', false);
select t_ok((select count(*) from servable_questions) = 2, 'cliente que declara max 4: só 4 alternativas');
select set_config('request.headers', '{"x-aura-options-max":"lixo"}', false);
select t_ok((select count(*) from servable_questions) = 2, 'cabeçalho inválido: tratado como legado');

-- cliente novo (declara 5): vê tudo, inclusive gabarito E, e simulado misto 4/5
select set_config('request.headers', '{"x-aura-client":"1","x-aura-options-max":"5"}', false);
select t_ok((select count(*) from servable_questions) = 5, 'cliente novo: vê 4 e 5 alternativas');
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000b001')) = 5, 'cliente novo: get_catalog_questions com 5 alternativas');
select t_ok((select max(cardinality(options)) from get_quick_practice_questions(10)) = 5, 'cliente novo: pratica rapida traz 5 alternativas');
select t_ok((select count(*) from get_catalog_questions('00000000-0000-0000-0000-00000000b001') where correct_index = 4 and cardinality(options) = 5) = 1, 'cliente novo: gabarito E preservado');
select t_ok((select available_count from get_mock_exam_availability() where subject = 'matematica' and difficulty = 'misto') = 5, 'cliente novo: simulado enxerga 4 e 5');

-- service_role / postgres (importação, admin) não são afetados
select set_config('request.headers', '{}', false);
select set_config('request.jwt.claim.role', 'service_role', false);
select t_ok((select count(*) from servable_questions) = 5, 'service_role vê tudo mesmo sem cabeçalho');
select t_ok((select count(*) from questions) = 5, 'questoes intactas');
\echo TODOS OS TESTES PASSARAM
