-- Testes LOCAIS: next_practice_node, traducao avulsa com source_version, order_index nulo, grants.
-- Banco descartavel montado por run_migrations.py. docker exec -i <c> psql -U postgres -v ON_ERROR_STOP=1 < test_learning_importer_infra.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
grant select on all tables in schema public to authenticated;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_err(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return ''; exception when others then return sqlstate; end $$;
create or replace function t_errm(p_sql text) returns text language plpgsql as $$
declare v_m text; v_d text;
begin execute p_sql; return '';
exception when others then get stacked diagnostics v_m = message_text, v_d = pg_exception_detail; return sqlstate || '|' || v_m || '|' || coalesce(v_d, ''); end $$;
create or replace function t_as(p_uid uuid, p_role text) returns void language plpgsql as $$
begin
  reset role;
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), false);
  execute format('set role %I', p_role);
end $$;

-- Fixtures --------------------------------------------------------------------------------------------------------
insert into auth.users (id, email, email_confirmed_at, created_at) values
  ('2e000000-0000-0000-0000-000000000001', 'u1@t.test', now(), now()),
  ('2e000000-0000-0000-0000-000000000003', 'old@t.test', now() - interval '60 days', now() - interval '60 days');
insert into email_verifications (user_id, verified_at, method) select id, now() - interval '59 days', 'otp' from auth.users on conflict do nothing;
insert into catalog_nodes (id, subject, parent_id, title) values
  ('2e000000-0000-0000-0000-00000000a001', 'testmat', null, 'Topico A'),
  ('2e000000-0000-0000-0000-00000000a002', 'testmat', null, 'Topico B'),
  ('2e000000-0000-0000-0000-00000000a003', 'testmat', null, 'Topico C sem questoes'),
  ('2e000000-0000-0000-0000-00000000a004', 'testmat', '2e000000-0000-0000-0000-00000000a001', 'Filho de A');
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('2e000000-0000-0000-0000-0000000000a1', '2e000000-0000-0000-0000-00000000a001', 'a1', '{a,b,c,d}', 0, 'facil'),
  ('2e000000-0000-0000-0000-0000000000a2', '2e000000-0000-0000-0000-00000000a001', 'a2', '{a,b,c,d}', 0, 'facil'),
  ('2e000000-0000-0000-0000-0000000000a3', '2e000000-0000-0000-0000-00000000a004', 'a3 (filho)', '{a,b,c,d}', 0, 'facil'),
  ('2e000000-0000-0000-0000-0000000000a4', '2e000000-0000-0000-0000-00000000a004', 'a4 (filho)', '{a,b,c,d}', 0, 'facil'),
  ('2e000000-0000-0000-0000-0000000000b1', '2e000000-0000-0000-0000-00000000a002', 'b1', '{a,b,c,d}', 0, 'medio'),
  ('2e000000-0000-0000-0000-0000000000b2', '2e000000-0000-0000-0000-00000000a002', 'b2', '{a,b,c,d}', 0, 'medio');

select t_as(null, 'service_role');
select content_upsert_learning_track('multi', 'Multi', null, array['testmat'], null, 'publicada', true, 10, null, 1, 7, null,
  jsonb_build_array(jsonb_build_object('position', 1, 'kind', 'practice', 'title', 'Varios topicos', 'practice_target', 3,
    'node_ids', jsonb_build_array('2e000000-0000-0000-0000-00000000a001', '2e000000-0000-0000-0000-00000000a002', '2e000000-0000-0000-0000-00000000a003')),
  jsonb_build_object('position', 2, 'kind', 'practice', 'title', 'So medio', 'practice_difficulty', 'medio',
    'node_ids', jsonb_build_array('2e000000-0000-0000-0000-00000000a001', '2e000000-0000-0000-0000-00000000a002')))) as tr \gset
select content_upsert_learning_track('rasc', 'Rascunho', null, array['testmat'], null, null, null, null, null, null, null, null,
  jsonb_build_array(jsonb_build_object('position', 1, 'kind', 'practice', 'title', 'x', 'node_ids', jsonb_build_array('2e000000-0000-0000-0000-00000000a001')))) as tr2 \gset
select id as st1 from learning_track_steps where track_id = :'tr' and position = 1 \gset
select id as st2 from learning_track_steps where track_id = :'tr' and position = 2 \gset
select id as st_draft from learning_track_steps where track_id = :'tr2' \gset

-- order_index nulo: novo = 0; existente mantem ----------------------------------------------------------------------
select t_ok((select order_index from learning_tracks where slug = 'multi') = 7 and (select order_index from learning_tracks where slug = 'rasc') = 0, 'order_index: informado 7; ausente em trilha nova = 0');
select content_upsert_learning_track('multi', 'Multi', null, array['testmat'], null, null, null, 10, null, null, null, null, '[]'::jsonb);
select t_ok((select order_index from learning_tracks where slug = 'multi') = 7, 'reimportar com order_index nulo mantem 7 (nao zera)');
select content_upsert_learning_track('multi', 'Multi', null, array['testmat'], null, null, null, 10, null, null, 3, null, '[]'::jsonb);
select t_ok((select order_index from learning_tracks where slug = 'multi') = 3, 'order_index informado muda');
select content_upsert_learning_track('multi', 'Multi', null, array['testmat'], null, null, null, 10, null, null, 7, null, '[]'::jsonb);

-- next_practice_node ----------------------------------------------------------------------------------------------
select t_as(null, 'anon');
select t_ok(t_err(format('select next_practice_node(%L)', :'st1')) = '42501', 'anon sem EXECUTE');
reset role;
update commercial_config set enforcement_enabled = true, launch_marker = now() - interval '1 day';
select t_as('2e000000-0000-0000-0000-000000000003', 'authenticated');
select t_ok(t_errm(format('select next_practice_node(%L)', :'st1')) = 'PT402|premium_required|', 'sem acesso: PT402 premium_required');
reset role;
update commercial_config set enforcement_enabled = false;
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(t_errm(format('select next_practice_node(%L)', :'st_draft')) = 'PT409|step_unavailable|', 'etapa de trilha nao publicada: PT409 step_unavailable');
select t_ok(t_errm('select next_practice_node(gen_random_uuid())') = 'PT409|step_unavailable|', 'etapa inexistente: PT409');
select next_practice_node(:'st1') as n0 \gset
select t_ok((:'n0'::jsonb->>'remaining_nodes')::int = 2 and jsonb_array_length(:'n0'::jsonb->'nodes') = 3
  and (select (e->>'available')::int from jsonb_array_elements(:'n0'::jsonb->'nodes') e where e->>'node_id' = '2e000000-0000-0000-0000-00000000a001') = 4
  and (select (e->>'available')::int from jsonb_array_elements(:'n0'::jsonb->'nodes') e where e->>'node_id' = '2e000000-0000-0000-0000-00000000a002') = 2
  and (select (e->>'available')::int from jsonb_array_elements(:'n0'::jsonb->'nodes') e where e->>'node_id' = '2e000000-0000-0000-0000-00000000a003') = 0,
  'cobertura por topico: A (com filho) 4, B 2, C 0; 2 topicos com o que praticar');
select t_ok(:'n0'::jsonb->>'node_id' = '2e000000-0000-0000-0000-00000000a001', 'empate de proporcao: menos respondidas, depois id (A)');
-- responde 2 de A (metade): B (0%) passa a ser o proximo
reset role;
insert into user_question_progress (user_id, question_id, is_correct) values
  ('2e000000-0000-0000-0000-000000000001', '2e000000-0000-0000-0000-0000000000a1', true),
  ('2e000000-0000-0000-0000-000000000001', '2e000000-0000-0000-0000-0000000000a3', false);
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(next_practice_node(:'st1')->>'node_id' = '2e000000-0000-0000-0000-00000000a002', 'A 2/4 vs B 0/2: vai para B (menor proporcao respondida)');
reset role;
insert into user_question_progress (user_id, question_id, is_correct) values
  ('2e000000-0000-0000-0000-000000000001', '2e000000-0000-0000-0000-0000000000b1', true);
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(next_practice_node(:'st1')->>'node_id' = '2e000000-0000-0000-0000-00000000a002', 'A 2/4 (50%) vs B 1/2 (50%): empate de proporcao -> menos respondidas (B tem 1, A tem 2) = B');
reset role;
insert into user_question_progress (user_id, question_id, is_correct) values
  ('2e000000-0000-0000-0000-000000000001', '2e000000-0000-0000-0000-0000000000b2', true);
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(next_practice_node(:'st1')->>'node_id' = '2e000000-0000-0000-0000-00000000a001' and (next_practice_node(:'st1')->>'remaining_nodes')::int = 1,
  'B concluido: so A ainda tem questoes');
reset role;
insert into user_question_progress (user_id, question_id, is_correct) values
  ('2e000000-0000-0000-0000-000000000001', '2e000000-0000-0000-0000-0000000000a2', true),
  ('2e000000-0000-0000-0000-000000000001', '2e000000-0000-0000-0000-0000000000a4', true);
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select next_practice_node(:'st1') as nend \gset
select t_ok((:'nend'::jsonb->'node_id') = 'null'::jsonb and (:'nend'::jsonb->>'remaining_nodes')::int = 0, 'tudo respondido: node_id nulo e remaining_nodes 0');
select next_practice_node(:'st2') as n2 \gset
select t_ok(jsonb_array_length(:'n2'::jsonb->'nodes') = 2 and (select sum((e->>'available')::int) from jsonb_array_elements(:'n2'::jsonb->'nodes') e) = 2
  and (:'n2'::jsonb->'node_id') = 'null'::jsonb, 'dificuldade da etapa filtra: so as 2 medias de B, ja respondidas');
select t_ok(next_practice_node(:'st1', 'enem') is not null and (next_practice_node(:'st1', 'concurso')->>'remaining_nodes')::int = 0,
  'categoria: sem categoria na questao = legado enem/vestibular (mesma regra de learning_step_practice)');
select t_ok(not exists (select 1 from pg_proc where proname = 'next_practice_node' and prosecdef) and has_function_privilege('authenticated', 'next_practice_node(uuid,text)', 'EXECUTE')
  and not has_function_privilege('anon', 'next_practice_node(uuid,text)', 'EXECUTE'), 'next_practice_node: invoker (RLS vale), authenticated sim, anon nao');

-- traducao avulsa + source_version ---------------------------------------------------------------------------------
select t_as(null, 'authenticated');
select t_ok(t_err($$select content_upsert_theory_translation('T1','en','t','b',1)$$) = '42501', 'authenticated nao importa traducao');
select t_as(null, 'service_role');
select content_upsert_theory_sheet('T1', 'ficha-t1', '2e000000-0000-0000-0000-00000000a001', 'Ficha T1', 'corpo v1', p_review_state => 'aprovada', p_published => true) as t1 \gset
select t_ok(t_errm($$select content_upsert_theory_translation('NAO','en','t','b',1)$$) = 'PT422|sheet_not_found|source_id=NAO', 'ficha inexistente: PT422 sheet_not_found');
select t_ok(t_errm($$select content_upsert_theory_translation('T1','fr','t','b',1)$$) like 'PT422|invalid_locale|%', 'locale fora de en/es: PT422');
select t_ok(t_errm($$select content_upsert_theory_translation('T1','en','t','b',2)$$) = 'PT422|invalid_source_version|source_id=T1;locale=en;source_version=2;content_version=1', 'source_version maior que a vigente: PT422');
select t_ok(t_err($$select content_upsert_theory_translation('T1','en','t','b',0)$$) = 'P0001' or t_err($$select content_upsert_theory_translation('T1','en','t','b',0)$$) = 'PT422', 'source_version 0: recusada');
select t_ok(t_err($$select content_upsert_theory_translation('T1','en','t','b',null)$$) = 'PT422', 'source_version nula: recusada');
select t_ok(t_err($$select content_upsert_theory_translation('T1','en','','b',1)$$) = '23514', 'titulo vazio: check da tabela (ficha traduzida pela metade nao existe)');
select content_upsert_theory_translation('T1', 'en', 'Sheet T1', 'body v1', 1) as r1 \gset
select t_ok(:'r1' = :'t1' and (select source_version from theory_sheet_translations where sheet_id = :'t1' and locale = 'en') = 1, 'traducao gravada com source_version 1');
select xmin::text as x1 from theory_sheet_translations where sheet_id = :'t1' and locale = 'en' \gset
select content_upsert_theory_translation('T1', 'en', 'Sheet T1', 'body v1', 1);
select t_ok((select xmin::text from theory_sheet_translations where sheet_id = :'t1' and locale = 'en') = :'x1', 'reenviar a mesma traducao nao regrava (idempotente)');
select t_ok((select content_version from theory_sheets where id = :'t1') = 1 and (select review_state from theory_sheets where id = :'t1') = 'aprovada' and (select published from theory_sheets where id = :'t1'),
  'traduzir nao muda versao, estado nem publicacao da ficha');
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((get_theory_sheet('ficha-t1', 'en')->>'translation_stale')::boolean is false and get_theory_sheet('ficha-t1', 'en')->>'title' = 'Sheet T1', 'traducao em dia: translation_stale = false');
select t_as(null, 'service_role');
select content_upsert_theory_sheet('T1', 'ficha-t1', '2e000000-0000-0000-0000-00000000a001', 'Ficha T1', 'corpo v2', p_review_state => 'aprovada', p_published => true);
select t_ok((select content_version from theory_sheets where id = :'t1') = 2, 'corpo mudou: content_version 2');
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((get_theory_sheet('ficha-t1', 'en')->>'translation_stale')::boolean and get_theory_sheet('ficha-t1', 'en')->>'title' = 'Ficha T1'
  and get_theory_sheet('ficha-t1', 'en')->>'body_md' = 'corpo v2'
  and not (get_theory_sheet('ficha-t1', 'en')->>'requested_locale_served')::boolean
  and (select title from list_theory_sheets(null, null, null, 'en', null) where slug = 'ficha-t1') = 'Ficha T1',
  'traducao da v1 sobre ficha v2: translation_stale = true e serve o portugues vigente (requested_locale_served = false)');
select t_ok((get_theory_sheet('ficha-t1', 'pt-BR')->>'translation_stale')::boolean is false, 'pt-BR nunca e stale');
select t_as(null, 'service_role');
select content_upsert_theory_translation('T1', 'en', 'Sheet T1', 'body v2', 2);
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((get_theory_sheet('ficha-t1', 'en')->>'translation_stale')::boolean is false, 'retraduzida com source_version 2: em dia');
select t_as(null, 'service_role');
-- traducao embutida no upsert da ficha: source_version informado e validado, omitido = vigente
select content_upsert_theory_sheet('T2', 'ficha-t2', '2e000000-0000-0000-0000-00000000a001', 'Ficha T2', 'c2', p_translations => '{"es":{"title":"Ficha","body_md":"cuerpo"}}');
select t_ok((select source_version from theory_sheet_translations tr join theory_sheets s on s.id = tr.sheet_id where s.source_id = 'T2' and tr.locale = 'es') = 1, 'embutida sem source_version: grava a vigente');
select t_ok(t_errm($$select content_upsert_theory_sheet('T2','ficha-t2','2e000000-0000-0000-0000-00000000a001','Ficha T2','c2', p_translations => '{"en":{"title":"x","body_md":"y","source_version":5}}')$$) like 'PT422|invalid_source_version|%',
  'embutida com source_version maior que a vigente: PT422 e nada gravado');
select t_ok(not exists (select 1 from theory_sheet_translations tr join theory_sheets s on s.id = tr.sheet_id where s.source_id = 'T2' and tr.locale = 'en'), 'a chamada recusada nao deixou a traducao en');
-- ordem das permissoes: nada de escrita para authenticated
select t_ok(not has_function_privilege('authenticated', 'content_upsert_theory_translation(text,text,text,text,int)', 'EXECUTE')
  and has_function_privilege('service_role', 'content_upsert_theory_translation(text,text,text,text,int)', 'EXECUTE')
  and not has_function_privilege('anon', 'content_upsert_theory_translation(text,text,text,text,int)', 'EXECUTE'), 'content_upsert_theory_translation: so service_role');
do $$ begin raise notice 'TESTES DE INFRA DO IMPORTADOR PASSARAM'; end $$;
