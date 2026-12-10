-- Testes LOCAIS da migration 20270110000100 (fontes licenciadas). Somente Postgres descartável; nunca remoto.
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
-- espera que p_sql falhe com o SQLSTATE dado (23514 check, 23505 unique, 23503 fk, 42501 privilégio)
create or replace function t_falha(p_sql text, p_state text, p_msg text) returns void language plpgsql as $$
begin
  begin execute p_sql; exception when others then
    if sqlstate = p_state then raise notice 'ok - %', p_msg; return; end if;
    raise exception 'FALHOU - % (sqlstate % : %)', p_msg, sqlstate, sqlerrm;
  end;
  raise exception 'FALHOU - % (não falhou)', p_msg;
end $$;

grant usage on schema public to anon, authenticated, service_role;

-- registro da fonte
select t_ok((select count(*) = 1 from content_sources where id = 'openai_mmmlu' and not is_official_exam and not commercial_use_authorized),
            'fonte MMMLU registrada, não oficial e sem uso comercial autorizado');
select t_ok((select row_count = 14042 and locale = 'pt-BR' from content_source_releases where source_id = 'openai_mmmlu'), 'release PT-BR registrada');
select t_falha($$insert into content_sources (id, name, publisher, license, attribution, is_official_exam) values ('x_oficial','x','x','MIT','x',true)$$,
               '23514', 'fonte licenciada não pode ser marcada como oficial');
select t_falha($$insert into content_sources (id, name, publisher, license, attribution, commercial_use_authorized) values ('x_aut','x','x','MIT','x',true)$$,
               '23514', 'uso comercial exige authorization_ref');
select t_falha($$insert into content_source_releases values ('openai_mmmlu','v2','pt-BR','f','abc',1,'2026-12-10')$$,
               '23514', 'sha256 inválido recusado');

-- base mínima
insert into catalog_nodes (id, subject, title, order_index) values ('aaaaaaaa-0000-0000-0000-000000000001', 'biologia', 'Citologia', 1);
insert into content_batches (code, description) values ('mmmlu-teste', 'teste'), ('mmmlu-teste-2', 'teste 2');

create or replace function t_prov(p_extra jsonb) returns jsonb language sql as $$
  select jsonb_build_object('origin','licenciada_aberta','source_id','openai_mmmlu','source_version','325a01dc3e173cac1578df94120499aaca2e2504',
                            'source_locale','pt-BR','source_item_id','college_biology#1','license','MIT','is_official_exam',false) || p_extra $$;
create or replace function t_stage(p_batch text, p_key text, p_prov jsonb, p_locale text default 'pt-BR') returns void language sql as $$
  insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, locale, prompt, options, correct_index, explanation, difficulty, provenance, validation_state)
  select id, p_key, 'biologia', 'bio.cito', array['vestibular'], p_locale, 'Enunciado de teste suficientemente longo para o staging?',
         array['a','b','c','d'], 1, repeat('explicação ', 30), 'medio', p_prov, 'publicavel' from content_batches where code = p_batch $$;

-- staging: exigências de proveniência
select t_falha($$select t_stage('mmmlu-teste','k0', t_prov('{}') - 'source_item_id')$$, '23514', 'staging licenciado sem identificador original recusado');
select t_falha($$select t_stage('mmmlu-teste','k0', t_prov('{"banca":"FGV"}'))$$, '23514', 'staging licenciado com banca recusado');
select t_falha($$select t_stage('mmmlu-teste','k0', t_prov('{"is_official_exam":true}'))$$, '23514', 'staging licenciado marcado como oficial recusado');
select t_falha($$select t_stage('mmmlu-teste','k0', t_prov('{}'), 'en')$$, '23514', 'idioma do staging divergente da fonte recusado');
select t_stage('mmmlu-teste', 'k1', t_prov('{}'));
select t_ok(true, 'staging licenciado completo aceito');
select t_falha($$select t_stage('mmmlu-teste-2','k9', t_prov('{}'))$$, '23505', 'mesmo item da fonte em outro lote recusado (dedupe)');
update content_question_staging set validation_state = 'rejeitada' where source_key = 'k1';
select t_stage('mmmlu-teste-2', 'k9', t_prov('{}'));
select t_ok(true, 'item rejeitado pode reentrar em lote novo');
update content_question_staging set validation_state = 'rejeitada' where source_key = 'k9';
update content_question_staging set validation_state = 'publicavel' where source_key = 'k1';
select t_stage('mmmlu-teste', 'k2', t_prov('{"source_item_id":"college_biology#2"}'));
select t_stage('mmmlu-teste', 'k3', jsonb_build_object('origin','autoral'));
select t_ok(true, 'staging autoral continua aceito sem campos de fonte');

-- promoção
select t_ok(content_promote_batch('mmmlu-teste', '{"bio.cito":"aaaaaaaa-0000-0000-0000-000000000001"}') = 3, 'promoção leva 3 questões');
select t_ok((select count(*) = 2 from question_provenance where origin = 'licenciada_aberta' and source_id = 'openai_mmmlu'
             and source_locale = 'pt-BR' and source_item_id like 'college_biology#%' and license = 'MIT'
             and institution is null and banca is null and exam_year is null), 'proveniência licenciada copiada sem banca/ano');
select t_ok((select count(*) = 1 from question_provenance where origin = 'autoral' and source_id is null), 'autoral sem campos de fonte');
update content_batches set status = 'em_staging' where code = 'mmmlu-teste';
select t_ok(content_promote_batch('mmmlu-teste', '{"bio.cito":"aaaaaaaa-0000-0000-0000-000000000001"}') = 0, 'repromover não duplica');

-- proveniência direta
insert into questions (id, catalog_node_id, prompt, options, correct_index, explanation, difficulty, order_index)
values ('bbbbbbbb-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000001', 'Outra pergunta de teste?', array['a','b','c','d'], 0, 'x', 'medio', 0);
select t_falha($$insert into question_provenance (question_id, origin, license, source_id, source_version, source_locale, source_item_id)
  values ('bbbbbbbb-0000-0000-0000-000000000001','licenciada_aberta','MIT','openai_mmmlu','325a01dc3e173cac1578df94120499aaca2e2504','pt-BR','college_biology#1')$$,
  '23505', 'mesmo item da fonte em duas questões recusado');
select t_falha($$insert into question_provenance (question_id, origin, license, source_id, source_version, source_locale, source_item_id)
  values ('bbbbbbbb-0000-0000-0000-000000000001','licenciada_aberta','MIT','openai_mmmlu','versao-inexistente','pt-BR','x#1')$$,
  '23503', 'versão de dataset não registrada recusada');
select t_falha($$insert into question_provenance (question_id, origin, license) values ('bbbbbbbb-0000-0000-0000-000000000001','licenciada_aberta','MIT')$$,
  '23514', 'licenciada sem fonte recusada');
select t_falha($$insert into question_provenance (question_id, origin, source_id) values ('bbbbbbbb-0000-0000-0000-000000000001','autoral','openai_mmmlu')$$,
  '23514', 'autoral com campos de fonte recusada');
select t_falha($$insert into question_provenance (question_id, origin, license, banca, source_id, source_version, source_locale, source_item_id)
  values ('bbbbbbbb-0000-0000-0000-000000000001','licenciada_aberta','MIT','FGV','openai_mmmlu','325a01dc3e173cac1578df94120499aaca2e2504','pt-BR','x#2')$$,
  '23514', 'licenciada com banca recusada (nunca oficial)');

-- privilégios
set role anon;
select t_falha($$select 1 from content_sources$$, '42501', 'anon não lê content_sources');
select t_falha($$select 1 from content_source_releases$$, '42501', 'anon não lê content_source_releases');
select t_falha($$select content_promote_batch('mmmlu-teste','{}')$$, '42501', 'anon não promove lote');
reset role;
set role authenticated;
select t_falha($$select 1 from content_sources$$, '42501', 'authenticated não lê content_sources');
reset role;

do $$ begin raise notice 'PASSARAM'; end $$;
