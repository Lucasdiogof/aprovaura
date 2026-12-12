-- Testes LOCAIS da migration 20270110000100 (Teoria e Trilhas). Rode depois de: PGTEST_CONTAINER=<c> python run_migrations.py
-- docker exec -i <c> psql -U postgres -v ON_ERROR_STOP=1 < test_learning_theory_tracks.sql
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
-- o esqueleto do teste nao tem os default privileges do Supabase: leitura (a RLS filtra) para authenticated; anon continua sem nada
grant select on all tables in schema public to authenticated;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
-- executa SQL e devolve o sqlstate do erro ('' = sem erro); erros de negocio: PT402/PT409/PT422 (CONTRATOS.md)
create or replace function t_err(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return ''; exception when others then return sqlstate; end $$;
-- idem, com 'sqlstate|message|detail' (contrato de erro que o PostgREST repassa como code/message/details)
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
  ('1e000000-0000-0000-0000-000000000001', 'u1@t.test', now(), now()),
  ('1e000000-0000-0000-0000-000000000002', 'u2@t.test', now(), now()),
  ('1e000000-0000-0000-0000-000000000003', 'old@t.test', now() - interval '60 days', now() - interval '60 days'),
  ('1e000000-0000-0000-0000-000000000009', 'adm@t.test', now(), now());
insert into email_verifications (user_id, verified_at, method) select id, now() - interval '59 days', 'otp' from auth.users on conflict do nothing;
insert into app_admins (user_id) values ('1e000000-0000-0000-0000-000000000009');
insert into catalog_nodes (id, subject, parent_id, title) values
  ('1e000000-0000-0000-0000-00000000a001', 'testmat', null, 'Raiz'),
  ('1e000000-0000-0000-0000-00000000a002', 'testmat', '1e000000-0000-0000-0000-00000000a001', 'Filho'),
  ('1e000000-0000-0000-0000-00000000a003', 'testmat', null, 'Vazio'),
  ('1e000000-0000-0000-0000-00000000a004', 'outramat', null, 'Outra materia');
insert into catalog_node_translations (catalog_node_id, locale, title) values ('1e000000-0000-0000-0000-00000000a001', 'en', 'Root');
insert into questions (id, catalog_node_id, prompt, options, correct_index, difficulty) values
  ('1e000000-0000-0000-0000-0000000000b1', '1e000000-0000-0000-0000-00000000a001', 'q1', '{a,b,c,d}', 0, 'facil'),
  ('1e000000-0000-0000-0000-0000000000b2', '1e000000-0000-0000-0000-00000000a001', 'q2', '{a,b,c,d}', 0, 'facil'),
  ('1e000000-0000-0000-0000-0000000000b3', '1e000000-0000-0000-0000-00000000a002', 'q3', '{a,b,c,d}', 0, 'medio'),
  ('1e000000-0000-0000-0000-0000000000b4', '1e000000-0000-0000-0000-00000000a002', 'q4', '{a,b,c,d}', 0, 'medio');
insert into question_categories (question_id, category) values
  ('1e000000-0000-0000-0000-0000000000b1', 'enem'), ('1e000000-0000-0000-0000-0000000000b2', 'enem'),
  ('1e000000-0000-0000-0000-0000000000b3', 'concurso');  -- q4 sem categoria = legado (enem/vestibular)

-- Importacao (service_role) ---------------------------------------------------------------------------------------
select t_as(null, 'authenticated');
select t_ok(t_err($$select content_upsert_theory_sheet('x','x','1e000000-0000-0000-0000-00000000a001','t','b')$$) = '42501', 'authenticated nao importa ficha');
select t_ok(t_err($$select content_upsert_learning_track('x','t')$$) = '42501', 'authenticated nao importa trilha');
select t_as(null, 'anon');
select t_ok(t_err($$select count(*) from theory_sheets$$) = '42501', 'anon sem acesso a tabela de fichas');
select t_ok(t_err($$select * from list_theory_sheets()$$) = '42501', 'anon sem EXECUTE em list_theory_sheets');
select t_ok(t_err($$select get_learning_track('x')$$) = '42501', 'anon sem EXECUTE em get_learning_track');
select t_ok(t_err($$select get_continue_learning()$$) = '42501', 'anon sem EXECUTE em get_continue_learning');
select t_as(null, 'service_role');
select content_upsert_theory_sheet('S1', 'ficha-raiz-1', '1e000000-0000-0000-0000-00000000a001', 'Ficha 1', 'corpo 1', p_order_index => 1, p_review_state => 'aprovada',
  p_published => true, p_categories => array['enem'], p_translations => '{"en":{"title":"Sheet 1","body_md":"body 1"}}', p_read_minutes => 5) as s1 \gset
select content_upsert_theory_sheet('S2', 'ficha-raiz-2', '1e000000-0000-0000-0000-00000000a001', 'Ficha 2', 'corpo 2', p_order_index => 2, p_review_state => 'aprovada', p_published => true) as s2 \gset
select content_upsert_theory_sheet('S3', 'ficha-filho', '1e000000-0000-0000-0000-00000000a002', 'Ficha 3', 'corpo 3', p_kind => 'resumo', p_review_state => 'aprovada', p_published => true) as s3 \gset
select content_upsert_theory_sheet('S4', 'ficha-rascunho', '1e000000-0000-0000-0000-00000000a001', 'Rascunho', 'corpo 4', p_order_index => 3) as s4 \gset
select content_upsert_theory_sheet('S5', 'ficha-aposentada', '1e000000-0000-0000-0000-00000000a001', 'Aposentada', 'corpo 5', p_order_index => 4, p_review_state => 'aprovada', p_published => true) as s5 \gset
select content_upsert_theory_sheet('S6', 'ficha-humana', '1e000000-0000-0000-0000-00000000a001', 'Humana', 'corpo 6', p_order_index => 5, p_review_state => 'revisao_humana_pendente', p_requires_human_review => true) as s6 \gset
select t_ok(t_err($$select content_upsert_theory_sheet('S7','s7','1e000000-0000-0000-0000-00000000a001','t','b', p_review_state=>'revisao_humana_pendente', p_requires_human_review=>true, p_published=>true)$$) = '23514',
  'publicar ficha que exige revisao humana viola o check');
select t_ok(t_errm($$select content_upsert_theory_sheet('S8','s8','1e000000-0000-0000-0000-0000000fffff','t','b')$$) = 'PT422|catalog_node_not_found|catalog_node_id=1e000000-0000-0000-0000-0000000fffff', 'importacao com no inexistente falha (PT422)');
-- idempotencia: mesmo source_id = mesma linha; republicar sem p_published nao despublica; corpo novo sobe a versao
select content_upsert_theory_sheet('S1', 'ficha-raiz-1', '1e000000-0000-0000-0000-00000000a001', 'Ficha 1', 'corpo 1', p_order_index => 1, p_read_minutes => 5) as s1b \gset
select t_ok(:'s1' = :'s1b', 'upsert idempotente: mesmo id');
select t_ok((select count(*) from theory_sheets where source_id = 'S1') = 1 and (select published and content_version = 1 and review_state = 'aprovada' from theory_sheets where source_id = 'S1'),
  'reimportar nao despublica nem muda estado/versao; categorias preservadas (nulo = manter)');
select content_upsert_theory_sheet('S1', 'ficha-raiz-1', '1e000000-0000-0000-0000-00000000a001', 'Ficha 1', 'corpo 1 v2', p_order_index => 1, p_read_minutes => 5);
select t_ok((select content_version from theory_sheets where source_id = 'S1') = 2, 'corpo alterado sobe content_version');
select content_upsert_theory_sheet('S1', 'ficha-raiz-1', '1e000000-0000-0000-0000-00000000a001', 'Ficha 1', 'corpo 1', p_order_index => 1, p_read_minutes => 5);

-- Trilhas
select content_upsert_learning_track('trilha-teste', 'Trilha de teste', 'desc', array['testmat'], null, 'publicada', true, null, '["obj 1"]'::jsonb, 1, 1,
  '{"en":{"title":"Test track","description":"d","objectives":["obj en"]}}',
  jsonb_build_array(
    jsonb_build_object('position', 1, 'kind', 'mixed', 'title', 'Etapa 1', 'practice_target', 3, 'est_minutes', 10,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a001'), 'sheet_slugs', jsonb_build_array('ficha-raiz-1', 'ficha-raiz-2', 'ficha-rascunho', 'nao-existe'),
      'translations', '{"en":{"title":"Step 1 en"}}'::jsonb),
    jsonb_build_object('position', 2, 'kind', 'practice', 'title', 'Etapa 2', 'practice_target', 5, 'est_minutes', 10,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a002'), 'prerequisite_positions', jsonb_build_array(1)),
    jsonb_build_object('position', 3, 'kind', 'practice', 'title', 'Etapa 3 sem questoes', 'practice_target', 2,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a003')))) as t1 \gset
select t_ok((select count(*) from learning_track_steps where track_id = :'t1') = 3, 'trilha importada com 3 etapas');
select t_ok((select count(*) from learning_track_step_sheets ss join learning_track_steps s on s.id = ss.step_id where s.track_id = :'t1') = 3,
  'slug de ficha inexistente ignorado; ficha em rascunho vinculada (mas invisivel ao aluno)');
select array_agg(id order by position)::text as ids_before from learning_track_steps where track_id = :'t1' \gset
select content_upsert_learning_track('trilha-teste', 'Trilha de teste', 'desc', array['testmat'], null, null, null, null, null, null, 1, null,
  jsonb_build_array(
    jsonb_build_object('position', 1, 'kind', 'mixed', 'title', 'Etapa 1', 'practice_target', 3, 'est_minutes', 10,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a001'), 'sheet_slugs', jsonb_build_array('ficha-raiz-1', 'ficha-raiz-2', 'ficha-rascunho')),
    jsonb_build_object('position', 2, 'kind', 'practice', 'title', 'Etapa 2', 'practice_target', 5, 'est_minutes', 10,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a002'), 'prerequisite_positions', jsonb_build_array(1)),
    jsonb_build_object('position', 3, 'kind', 'practice', 'title', 'Etapa 3 sem questoes', 'practice_target', 2,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a003')))) as t1b \gset
select t_ok(:'t1' = :'t1b' and (select array_agg(id order by position)::text from learning_track_steps where track_id = :'t1') = :'ids_before'
  and (select published from learning_tracks where id = :'t1'), 'reimportar trilha: ids de trilha/etapas estaveis e continua publicada');
select t_ok(t_errm($$select content_upsert_learning_track('bad','t', p_steps => '[{"position":1,"title":"a","prerequisite_positions":[1]}]'::jsonb)$$) = 'PT422|invalid_prerequisite|position=1;prerequisites={1}', 'pre-requisito deve apontar para posicao anterior (PT422)');
select content_upsert_learning_track('trilha-rascunho', 'Rascunho', p_steps => jsonb_build_array(jsonb_build_object('position', 1, 'title', 'e', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a001')))) as t2 \gset
select content_upsert_learning_track('trilha-enem', 'Trilha ENEM', null, array['testmat'], 'enem', 'publicada', true, 30, null, 1, 2,
  null, jsonb_build_array(jsonb_build_object('position', 1, 'kind', 'practice', 'title', 'e', 'practice_target', 2, 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a001')))) as t3 \gset
select t_ok(t_err($$select content_upsert_learning_track('bad2','t', p_status=>'rascunho', p_published=>true)$$) = '23514', 'trilha em rascunho nao pode ser publicada (check)');
select step_id_1 from (select id as step_id_1 from learning_track_steps where track_id = :'t1' and position = 1) x \gset
select id as step2 from learning_track_steps where track_id = :'t1' and position = 2 \gset
select id as step3 from learning_track_steps where track_id = :'t1' and position = 3 \gset
select id as step_draft from learning_track_steps where track_id = :'t2' \gset

-- Integridade referencial e checks (superuser) ---------------------------------------------------------------------
reset role;
select t_ok(t_err($$delete from catalog_nodes where id = '1e000000-0000-0000-0000-00000000a001'$$) = '23503', 'no com ficha nao pode ser apagado (restrict)');
select t_ok(t_err($$insert into theory_sheet_translations values ((select id from theory_sheets limit 1), 'pt-BR', 't', 'b')$$) = '23514', 'traducao so en/es');
select t_ok(t_err($$insert into learning_track_steps (track_id, position, title, practice_target) values ((select id from learning_tracks limit 1), 99, 'x', 101)$$) = '23514', 'practice_target limitado');
select t_ok(t_err($$insert into learning_track_steps (track_id, position, kind, title) values ((select id from learning_tracks limit 1), 98, 'xx', 'x')$$) = '23514', 'kind invalido');
select t_ok((select pg_get_constraintdef(oid) like '%''flashcards''%' and pg_get_constraintdef(oid) like '%''error_review''%' from pg_constraint where conname = 'learning_track_steps_kind_check'), 'kind aceita flashcards e error_review (migration de flashcards)');
select t_ok(t_err($$insert into learning_track_steps (track_id, position, title) values ((select id from learning_tracks limit 1), 1, 'dup')$$) in ('23505', '23514') , 'posicao unica por trilha');
select t_ok(t_err($$insert into user_theory_progress (user_id, sheet_id) values ('1e000000-0000-0000-0000-0000000fffff', (select id from theory_sheets limit 1))$$) = '23503', 'progresso exige usuario existente');
select t_ok(t_err($$insert into learning_track_step_nodes values ((select id from learning_track_steps limit 1), '1e000000-0000-0000-0000-0000000fffff')$$) = '23503', 'etapa exige no existente');
-- cascata: ficha descartavel leva progresso/favorito/vinculo junto
insert into theory_sheets (id, slug, source_id, catalog_node_id, subject, title, body_md) values ('1e000000-0000-0000-0000-0000000000f1', 'tmp', 'TMP', '1e000000-0000-0000-0000-00000000a001', 'testmat', 't', 'b');
insert into user_theory_progress (user_id, sheet_id) values ('1e000000-0000-0000-0000-000000000002', '1e000000-0000-0000-0000-0000000000f1');
insert into user_theory_favorites (user_id, sheet_id) values ('1e000000-0000-0000-0000-000000000002', '1e000000-0000-0000-0000-0000000000f1');
insert into learning_track_step_sheets (step_id, sheet_id) values (:'step3', '1e000000-0000-0000-0000-0000000000f1');
delete from theory_sheets where id = '1e000000-0000-0000-0000-0000000000f1';
select t_ok(not exists (select 1 from user_theory_progress where sheet_id = '1e000000-0000-0000-0000-0000000000f1')
  and not exists (select 1 from user_theory_favorites where sheet_id = '1e000000-0000-0000-0000-0000000000f1')
  and not exists (select 1 from learning_track_step_sheets where sheet_id = '1e000000-0000-0000-0000-0000000000f1'), 'apagar ficha limpa progresso, favorito e vinculo');

-- Leitura: fichas (U1) --------------------------------------------------------------------------------------------
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((select count(*) from theory_sheets) = 4, 'RLS direta: so as 4 publicadas (rascunho/humana invisiveis)');
select t_ok((select count(*) from list_theory_sheets()) = 4, 'list: rascunho e fichas que exigem humano nao aparecem');
select t_ok((select count(*) from learning_tracks) = 2 and (select count(*) from learning_track_steps where track_id = :'t2') = 0
  and (select count(*) from learning_track_step_nodes sn where sn.step_id = :'step_draft') = 0
  and (select count(*) from learning_track_step_sheets where step_id = :'step_id_1') = 2
  and (select count(*) from theory_sheet_categories) = 1 and (select count(*) from theory_sheet_translations) = 1,
  'RLS direta: trilha/etapas em rascunho invisiveis; vinculos/categorias/traducoes so de conteudo publicado');
select t_ok((select count(*) from list_theory_sheets(p_catalog_node_id => '1e000000-0000-0000-0000-00000000a001')) = 4, 'list por no raiz inclui descendentes');
select t_ok((select count(*) from list_theory_sheets(p_catalog_node_id => '1e000000-0000-0000-0000-00000000a002')) = 1, 'list por no filho');
select t_ok((select count(*) from list_theory_sheets(p_kind => 'resumo')) = 1 and (select count(*) from list_theory_sheets(p_subject => 'outra')) = 0, 'filtros kind/subject');
select t_ok((select count(*) from list_theory_sheets(p_category => 'concurso')) = 3 and (select count(*) from list_theory_sheets(p_category => 'enem')) = 4,
  'categoria: ficha so-enem some em concurso; sem categoria e neutra');
-- a ficha foi para v3: a traducao v1 esta desatualizada e NAO e servida (cai no portugues vigente)
select t_ok((select title from list_theory_sheets(p_locale => 'en') where slug = 'ficha-raiz-1') = 'Ficha 1', 'list: traducao desatualizada cai no portugues');
select t_as(null, 'service_role');
select content_upsert_theory_translation('S1', 'en', 'Sheet 1', 'body 1', 3);
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((select title from list_theory_sheets(p_locale => 'en') where slug = 'ficha-raiz-1') = 'Sheet 1'
  and (select title from list_theory_sheets(p_locale => 'en') where slug = 'ficha-raiz-2') = 'Ficha 2', 'list: traducao en com fallback pt-BR por ficha');
select t_ok((select node_title from list_theory_sheets() where slug = 'ficha-raiz-1') = 'Raiz' and (select node_title from list_theory_sheets(p_locale => 'en') where slug = 'ficha-raiz-1') = 'Root'
  and (select node_title from list_theory_sheets(p_locale => 'en') where slug = 'ficha-filho') = 'Filho', 'list: node_title traduzido com fallback');
select t_ok(get_theory_sheet('ficha-rascunho') is null and get_theory_sheet('ficha-humana') is null and get_theory_sheet('nao-existe') is null, 'get: nao publicada/inexistente = null');
select t_ok((get_theory_sheet('ficha-raiz-1')->>'title') = 'Ficha 1' and (get_theory_sheet('ficha-raiz-1')->>'requested_locale_served')::boolean
  and (get_theory_sheet('ficha-raiz-1')->>'question_count')::int = 4 and get_theory_sheet('ficha-raiz-1')->>'next_slug' = 'ficha-raiz-2'
  and get_theory_sheet('ficha-raiz-1')->>'previous_slug' is null and get_theory_sheet('ficha-raiz-2')->>'previous_slug' = 'ficha-raiz-1'
  and get_theory_sheet('ficha-raiz-1')->>'node_title' = 'Raiz' and get_theory_sheet('ficha-raiz-1')->'references' = '[]'::jsonb, 'get: shape, vizinhas, question_count com descendentes');
select t_ok(get_theory_sheet('ficha-raiz-1', 'en')->>'title' = 'Sheet 1' and get_theory_sheet('ficha-raiz-1', 'en')->>'body_md' = 'body 1'
  and (get_theory_sheet('ficha-raiz-1', 'en')->>'requested_locale_served')::boolean and get_theory_sheet('ficha-raiz-1', 'en')->>'node_title' = 'Root', 'get: traducao en');
select t_ok(get_theory_sheet('ficha-raiz-2', 'es')->>'title' = 'Ficha 2' and not (get_theory_sheet('ficha-raiz-2', 'es')->>'requested_locale_served')::boolean, 'get: es ausente cai em pt-BR com requested_locale_served=false');
select t_ok((get_theory_sheet('ficha-raiz-1', p_category => 'concurso')->>'question_count')::int = 1
  and (get_theory_sheet('ficha-raiz-1', p_category => 'enem')->>'question_count')::int = 3, 'question_count por categoria sem fallback (concurso=q3; enem=q1,q2 + legado q4)');

-- Progresso/favoritos: escrita so por RPC, idempotente, isolado --------------------------------------------------
select t_ok(t_err($$insert into user_theory_progress (user_id, sheet_id) select auth.uid(), id from theory_sheets limit 1$$) = '42501', 'escrita direta em progresso negada');
select t_ok(t_err($$insert into user_theory_favorites (user_id, sheet_id) select auth.uid(), id from theory_sheets limit 1$$) = '42501', 'escrita direta em favoritos negada');
select t_ok(t_errm($$select mark_theory_read('1e000000-0000-0000-0000-0000000fffff')$$) = 'PT409|sheet_unavailable|', 'mark_theory_read: ficha inexistente (PT409 sheet_unavailable)');
select t_ok(t_err(format('select mark_theory_read(%L)', :'s4')) = 'PT409', 'mark_theory_read: ficha nao publicada');
select t_ok(t_errm(format('select set_theory_favorite(%L, true)', :'s4')) = 'PT409|sheet_unavailable|', 'favoritar ficha nao publicada falha (PT409)');
select mark_theory_read(:'s1'::uuid);
select read_at as read1 from user_theory_progress where sheet_id = :'s1' \gset
select mark_theory_read(:'s1'::uuid);
select t_ok((select count(*) from user_theory_progress) = 1 and (select read_at from user_theory_progress) = :'read1'::timestamptz, 'mark_theory_read idempotente (1 linha, read_at preservado)');
select t_ok((select is_read from list_theory_sheets() where slug = 'ficha-raiz-1') and not (select is_read from list_theory_sheets() where slug = 'ficha-raiz-2')
  and (get_theory_sheet('ficha-raiz-1')->>'is_read')::boolean, 'is_read na lista e na ficha');
select set_theory_favorite(:'s3'::uuid, true); select set_theory_favorite(:'s3'::uuid, true);
select t_ok((select count(*) from user_theory_favorites) = 1 and (select is_favorite from list_theory_sheets() where slug = 'ficha-filho'), 'favorito idempotente');
select set_theory_favorite(:'s3'::uuid, false);
select t_ok((select count(*) from user_theory_favorites) = 0 and t_err('select set_theory_favorite(gen_random_uuid(), false)') = '', 'desfavoritar remove (e e inofensivo se nao existe)');
select set_theory_favorite(:'s3'::uuid, true);
select t_as('1e000000-0000-0000-0000-000000000002', 'authenticated');
select t_ok((select count(*) from user_theory_progress) = 0 and (select count(*) from user_theory_favorites) = 0, 'U2 nao ve progresso/favoritos de U1 (RLS)');
select t_ok(not (select bool_or(is_read or is_favorite) from list_theory_sheets()), 'U2: lista sem is_read/is_favorite de U1');
select t_ok(t_err($$select mark_theory_read(id) from theory_sheets limit 0$$) = '' and t_errm('select start_learning_track(null)') = 'PT409|track_unavailable|', 'start_learning_track(null) = PT409 track_unavailable');
select t_as(null, 'authenticated');
select t_ok(t_err(format('select mark_theory_read(%L)', :'s1')) = 'P0001', 'sem auth.uid(): not authenticated');
select t_ok((select count(*) from list_theory_sheets()) = 4 and (select count(*) from user_theory_progress) = 0, 'sem uid: lista ok mas sem progresso de ninguem');

-- Trilhas (U1) ----------------------------------------------------------------------------------------------------
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((select count(*) from list_learning_tracks()) = 2 and not exists (select 1 from list_learning_tracks() where slug = 'trilha-rascunho'), 'list_learning_tracks: so publicadas');
select t_ok((select count(*) from list_learning_tracks(p_category => 'concurso')) = 1 and (select count(*) from list_learning_tracks(p_category => 'enem')) = 2
  and (select count(*) from list_learning_tracks(p_subject => 'testmat')) = 2 and (select count(*) from list_learning_tracks(p_subject => 'x')) = 0, 'list_learning_tracks: filtros categoria (sem categoria = vale em todas) e materia');
select t_ok((select step_count = 3 and est_minutes = 20 and completed_steps = 0 and not enrolled and not completed and pending_new_steps = 0 from list_learning_tracks() where slug = 'trilha-teste'), 'list: contagens iniciais');
select t_ok(get_learning_track('trilha-rascunho') is null and get_learning_track('nao-existe') is null, 'get_learning_track: rascunho/inexistente = null');
select t_ok(t_err(format('select start_learning_track(%L)', :'t2')) = 'PT409', 'start em trilha nao publicada falha (PT409)');
select get_learning_track('trilha-teste') as g \gset
select t_ok(jsonb_array_length(:'g'::jsonb->'steps') = 3 and (:'g'::jsonb#>>'{summary,step_count}')::int = 3 and (:'g'::jsonb#>>'{summary,enrolled}') = 'false'
  and :'g'::jsonb->'objectives' = '["obj 1"]'::jsonb and (:'g'::jsonb->>'requested_locale_served')::boolean, 'get_learning_track: shape do resumo');
select t_ok((:'g'::jsonb#>>'{steps,0,state}') = 'in_progress' and (:'g'::jsonb#>>'{steps,1,state}') = 'locked' and (:'g'::jsonb#>>'{steps,2,state}') = 'not_started'
  and (:'g'::jsonb#>>'{steps,1,unlocked}') = 'false' and (:'g'::jsonb#>>'{steps,0,unlocked}') = 'true', 'estados: ficha lida=in_progress; pre-requisito=locked; sem pre-requisito=liberada');
select t_ok((:'g'::jsonb#>'{steps,0,sheet_slugs}') = '["ficha-raiz-1","ficha-raiz-2"]'::jsonb and jsonb_array_length(:'g'::jsonb#>'{steps,0,node_ids}') = 1, 'etapa: so fichas publicadas e node_ids');
select t_ok((:'g'::jsonb#>>'{steps,0,practice_available}')::int = 4 and (:'g'::jsonb#>>'{steps,1,practice_available}')::int = 2 and (:'g'::jsonb#>>'{steps,2,practice_available}')::int = 0
  and (:'g'::jsonb#>>'{steps,0,practice_target}')::int = 3 and (:'g'::jsonb#>>'{steps,0,practice_answered}')::int = 0, 'pratica: disponiveis calculadas no servidor incluindo descendentes; etapa sem questoes = 0 sem erro');
select t_ok((get_learning_track('trilha-teste', p_category => 'concurso')#>>'{steps,0,practice_available}')::int = 1
  and (get_learning_track('trilha-teste', p_category => 'enem')#>>'{steps,0,practice_available}')::int = 3, 'pratica por categoria sem fallback');
select t_ok(get_learning_track('trilha-teste', 'en')#>>'{summary,title}' = 'Test track' and get_learning_track('trilha-teste', 'en')->'objectives' = '["obj en"]'::jsonb
  and get_learning_track('trilha-teste', 'en')#>>'{steps,0,title}' = 'Step 1 en' and get_learning_track('trilha-teste', 'en')#>>'{steps,1,title}' = 'Etapa 2'
  and (get_learning_track('trilha-teste', 'en')->>'requested_locale_served')::boolean and not (get_learning_track('trilha-teste', 'es')->>'requested_locale_served')::boolean
  and get_learning_track('trilha-teste', 'es')#>>'{summary,title}' = 'Trilha de teste', 'traducao de trilha/etapa com fallback');
select t_ok(get_continue_learning() is null, 'continue: sem matricula = null');
select start_learning_track(:'t1'::uuid); select start_learning_track(:'t1'::uuid);
select t_ok((select count(*) from user_track_enrollments) = 1 and (select enrolled from list_learning_tracks() where slug = 'trilha-teste'), 'start_learning_track idempotente');
select t_ok(get_continue_learning()->>'track_slug' = 'trilha-teste' and get_continue_learning()->>'step_title' = 'Etapa 1' and get_continue_learning()->>'sheet_slug' = 'ficha-raiz-2'
  and (get_continue_learning()->>'step_count')::int = 3 and (get_continue_learning()->>'completed_steps')::int = 0, 'continue: etapa 1, primeira ficha nao lida');
select t_ok(get_continue_learning(p_category => 'concurso') is not null and get_continue_learning('pt-BR', 'enem') is not null, 'continue aceita p_category (trilha sem categoria vale em todas)');
select mark_theory_read(:'s2'::uuid);
select t_ok((select last_sheet_id = :'s2'::uuid and last_step_id = :'step_id_1'::uuid from user_track_enrollments), 'mark_theory_read atualiza last_* da matricula');
select t_ok(get_continue_learning()->>'sheet_slug' = 'ficha-raiz-2', 'continue: ultima ficha tocada');

-- record_track_step_progress --------------------------------------------------------------------------------------
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step2', 'theory_done')) = 'PT409|step_locked|missing_positions=1', 'etapa bloqueada: PT409 step_locked com posicoes pendentes');
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step_id_1', 'bogus')) = 'PT422|invalid_event|event=bogus;allowed=theory_done,practice_done', 'evento invalido: PT422');
select t_ok(t_errm(format('select record_track_step_progress(%L, null)', :'step_id_1')) = 'PT422|invalid_event|event=;allowed=theory_done,practice_done', 'evento nulo: PT422');
select t_ok(t_errm('select record_track_step_progress(gen_random_uuid(), ''theory_done'')') = 'PT409|step_unavailable|', 'etapa inexistente: PT409 step_unavailable');
select t_ok(t_err(format('select record_track_step_progress(%L, %L)', :'step_draft', 'theory_done')) = 'PT409', 'etapa de trilha nao publicada: PT409');
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step_id_1', 'practice_done')) = 'PT422|practice_not_reached|answered=0;required=3;target=3;available=4',
  'practice_done sem respostas: PT422 practice_not_reached com numeros');
select record_track_step_progress(:'step_id_1'::uuid, 'theory_done') as r \gset
select t_ok((:'r'::jsonb->>'theory_done')::boolean and :'r'::jsonb->>'state' = 'in_progress' and :'r'::jsonb ? 'sheet_slugs', 'theory_done com fichas lidas; etapa segue em andamento (falta pratica)');
select t_ok(record_track_step_progress(:'step_id_1'::uuid, 'theory_done') = :'r'::jsonb, 'theory_done idempotente');
select register_question_answered('1e000000-0000-0000-0000-0000000000b1', true);
select register_question_answered('1e000000-0000-0000-0000-0000000000b2', false);
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step_id_1', 'practice_done')) = 'PT422|practice_not_reached|answered=2;required=3;target=3;available=4', '2 de 3 respondidas: practice_done recusado');
select t_ok((get_learning_track('trilha-teste')#>>'{steps,0,practice_answered}')::int = 2, 'practice_answered vem de user_question_progress');
select register_question_answered('1e000000-0000-0000-0000-0000000000b3', true);  -- q3 esta no filho: conta (descendentes)
select record_track_step_progress(:'step_id_1'::uuid, 'practice_done') as r \gset
select t_ok(:'r'::jsonb->>'state' = 'completed' and (:'r'::jsonb->>'practice_answered')::int = 3, 'practice_done com 3 respondidas (incl. descendente): etapa concluida');
select t_ok((select completed_at is not null from user_track_step_progress where step_id = :'step_id_1') and (select count(*) from user_streaks where user_id = auth.uid()) = 1, 'marco gravado e ofensiva registrada');
select t_ok(record_track_step_progress(:'step_id_1'::uuid, 'practice_done') = :'r'::jsonb, 'practice_done idempotente');
select t_ok(get_learning_track('trilha-teste')#>>'{steps,1,state}' = 'in_progress' and (get_learning_track('trilha-teste')#>>'{steps,1,unlocked}') = 'true' and (get_learning_track('trilha-teste')#>>'{summary,completed_steps}')::int = 1
  and (select completed_steps = 1 from list_learning_tracks() where slug = 'trilha-teste'), 'concluir a etapa 1 libera a 2 e atualiza contagens');
select t_ok(get_continue_learning()->>'step_title' = 'Etapa 2' and (get_continue_learning()->>'completed_steps')::int = 1, 'continue avanca para a etapa 2');
-- etapa 2: q3 respondida, q4 nao; alvo 5 limitado ao disponivel (2)
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step2', 'practice_done')) = 'PT422|practice_not_reached|answered=1;required=2;target=5;available=2', 'etapa 2: 1 de min(5,2) respondidas');
-- q4 sai de circulacao (quarentena): disponiveis 1, respondidas 1 => nao quebra, conclui
reset role;
insert into question_quality_flags (question_id, tipo, severidade, evidencia, estado) values ('1e000000-0000-0000-0000-0000000000b4', 'dependente_de_texto', 'media', 'x', 'quarentena');
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((get_learning_track('trilha-teste')#>>'{steps,1,practice_available}')::int = 1 and (get_learning_track('trilha-teste')#>>'{steps,0,practice_available}')::int = 3, 'questao em quarentena sai do disponivel (selecao respeita servable_questions)');
select record_track_step_progress(:'step2'::uuid, 'practice_done') as r \gset
select t_ok(:'r'::jsonb->>'state' = 'completed', 'etapa 2 conclui com o que ha de servivel');
-- q3 tambem deixa de ser servivel DEPOIS da conclusao: trilha nao quebra, marco permanece
reset role;
insert into question_quality_flags (question_id, tipo, severidade, evidencia, estado) values ('1e000000-0000-0000-0000-0000000000b3', 'dependente_de_texto', 'media', 'x', 'quarentena');
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(get_learning_track('trilha-teste')#>>'{steps,1,state}' = 'completed' and (get_learning_track('trilha-teste')#>>'{steps,1,practice_available}')::int = 0
  and record_track_step_progress(:'step2'::uuid, 'practice_done')->>'state' = 'completed', 'questao que deixa de ser servivel nao desfaz nem quebra etapa concluida');
-- etapa 3: sem questoes, nao bloqueia
select t_ok(get_learning_track('trilha-teste')#>>'{steps,2,state}' = 'not_started' and (get_learning_track('trilha-teste')#>>'{steps,2,unlocked}') = 'true', 'etapa sem questoes liberada');
select t_ok((select not completed from list_learning_tracks() where slug = 'trilha-teste'), 'trilha ainda nao concluida');
select record_track_step_progress(:'step3'::uuid, 'practice_done') as r \gset
select t_ok(:'r'::jsonb->>'state' = 'completed' and (:'r'::jsonb->>'practice_available')::int = 0, 'etapa sem questoes conclui (nao bloqueia)');
select t_ok((select completed and completed_steps = 3 from list_learning_tracks() where slug = 'trilha-teste') and get_continue_learning() is null
  and (select completed_at is not null from user_track_enrollments where track_id = :'t1'), 'todas as etapas concluidas: matricula concluida e continue = null');

-- Trilha concluida que ganha/perde etapas (servidor = fonte de verdade de completed/pending_new_steps) ------------------
select completed_at as t1_done from user_track_enrollments where track_id = :'t1' \gset
reset role;
create temp table t_steps3 as select jsonb_build_array(
    jsonb_build_object('position', 1, 'kind', 'mixed', 'title', 'Etapa 1', 'practice_target', 3, 'est_minutes', 10,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a001'), 'sheet_slugs', jsonb_build_array('ficha-raiz-1', 'ficha-raiz-2', 'ficha-rascunho')),
    jsonb_build_object('position', 2, 'kind', 'practice', 'title', 'Etapa 2', 'practice_target', 5, 'est_minutes', 10,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a002'), 'prerequisite_positions', jsonb_build_array(1)),
    jsonb_build_object('position', 3, 'kind', 'practice', 'title', 'Etapa 3 sem questoes', 'practice_target', 2,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a003'))) as j;
create temp table t_steps5 as select j || jsonb_build_array(
    jsonb_build_object('position', 4, 'kind', 'theory', 'title', 'Etapa 4 nova', 'practice_target', 0,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a001'), 'sheet_slugs', jsonb_build_array('ficha-raiz-1')),
    jsonb_build_object('position', 5, 'kind', 'practice', 'title', 'Etapa 5 nova', 'practice_target', 2,
      'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a003'), 'prerequisite_positions', jsonb_build_array(4))) as j from t_steps3;
select (select j::text from t_steps3) as steps3, (select j::text from t_steps5) as steps5 \gset
select t_as(null, 'service_role');
-- ganha 2 etapas (e passa a ser da categoria enem)
select content_upsert_learning_track('trilha-teste', 'Trilha de teste', 'desc', array['testmat'], 'enem', null, null, null, null, null, 1, null, :'steps5'::jsonb);
select t_ok((select array_agg(id order by position)::text from (select id, position from learning_track_steps where track_id = :'t1' and position <= 3) x) = :'ids_before'
  and (select count(*) from user_track_step_progress p join learning_track_steps s on s.id = p.step_id where s.track_id = :'t1' and p.completed_at is not null) = 3
  and (select completed_at from user_track_enrollments where track_id = :'t1' and user_id = '1e000000-0000-0000-0000-000000000001') = :'t1_done'::timestamptz,
  'ganhar etapas: ids das etapas existentes estaveis, progresso e marco historico da matricula intactos');
select id as step4 from learning_track_steps where track_id = :'t1' and position = 4 \gset
select id as step5 from learning_track_steps where track_id = :'t1' and position = 5 \gset
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((select completed and completed_steps = 3 and step_count = 5 and pending_new_steps = 2 from list_learning_tracks() where slug = 'trilha-teste'),
  'list: concluida com 2 etapas novas = completed true, 3/5, pending_new_steps 2');
select get_learning_track('trilha-teste') as g5 \gset
select t_ok((:'g5'::jsonb#>>'{summary,completed}')::boolean and (:'g5'::jsonb#>>'{summary,completed_steps}')::int = 3 and (:'g5'::jsonb#>>'{summary,step_count}')::int = 5
  and (:'g5'::jsonb#>>'{summary,pending_new_steps}')::int = 2, 'get_learning_track: mesmos campos de conclusao');
select t_ok(:'g5'::jsonb#>>'{steps,2,state}' = 'completed' and :'g5'::jsonb#>>'{steps,3,state}' = 'in_progress' and :'g5'::jsonb#>>'{steps,4,state}' = 'locked'
  and (:'g5'::jsonb#>>'{steps,3,unlocked}')::boolean, 'etapas novas com estado calculado normalmente (ficha ja lida = in_progress; pre-requisito = locked)');
select get_continue_learning() as c5 \gset
select t_ok(:'c5'::jsonb->>'kind' = 'track' and :'c5'::jsonb->>'track_slug' = 'trilha-teste' and :'c5'::jsonb->>'step_title' = 'Etapa 4 nova'
  and (:'c5'::jsonb->>'completed')::boolean and (:'c5'::jsonb->>'pending_new_steps')::int = 2 and (:'c5'::jsonb->>'step_count')::int = 5
  and (:'c5'::jsonb->>'completed_steps')::int = 3, 'trilha concluida com etapas novas volta ao continuar (completed=true, pending_new_steps=2)');
select t_ok(get_continue_learning(p_category => 'concurso') is null and get_continue_learning(p_category => 'enem')->>'track_slug' = 'trilha-teste'
  and not exists (select 1 from list_learning_tracks(p_category => 'concurso') where slug = 'trilha-teste')
  and (select pending_new_steps = 2 from list_learning_tracks(p_category => 'enem') where slug = 'trilha-teste'), 'categoria: trilha enem fora de concurso (lista e continuar)');
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step5', 'theory_done')) = 'PT409|step_locked|missing_positions=4', 'etapa nova bloqueada: PT409 com a etapa nova pendente');
select record_track_step_progress(:'step4'::uuid, 'theory_done') as r4 \gset
select t_ok(:'r4'::jsonb->>'state' = 'completed' and (select completed and completed_steps = 4 and pending_new_steps = 1 from list_learning_tracks() where slug = 'trilha-teste')
  and get_continue_learning()->>'step_title' = 'Etapa 5 nova' and (get_continue_learning()->>'pending_new_steps')::int = 1, 'concluir etapa nova: pending 1, continuar avanca');
-- reimportacao identica: idempotente
select t_as(null, 'service_role');
select content_upsert_learning_track('trilha-teste', 'Trilha de teste', 'desc', array['testmat'], 'enem', null, null, null, null, null, 1, null, :'steps5'::jsonb);
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((select completed and completed_steps = 4 and step_count = 5 and pending_new_steps = 1 from list_learning_tracks() where slug = 'trilha-teste')
  and (select id from learning_track_steps where track_id = :'t1' and position = 4) = :'step4'::uuid
  and get_learning_track('trilha-teste')#>>'{steps,3,state}' = 'completed', 'reimportacao identica: ids, marcos e contagens iguais');
select record_track_step_progress(:'step5'::uuid, 'practice_done') as r5 \gset
select t_ok(:'r5'::jsonb->>'state' = 'completed' and (select completed and completed_steps = 5 and pending_new_steps = 0 from list_learning_tracks() where slug = 'trilha-teste')
  and get_continue_learning() is null and (select completed_at from user_track_enrollments where track_id = :'t1') = :'t1_done'::timestamptz,
  'concluir todas as pendentes: pending 0, sai do continuar, completed_at original mantido');
-- perde etapas (volta as 3 originais, sem categoria): marcos das removidas saem, conclusao permanece
select t_as(null, 'service_role');
select content_upsert_learning_track('trilha-teste', 'Trilha de teste', 'desc', array['testmat'], null, null, null, null, null, null, 1, null, :'steps3'::jsonb);
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((select completed and completed_steps = 3 and step_count = 3 and pending_new_steps = 0 from list_learning_tracks() where slug = 'trilha-teste')
  and (select count(*) from user_track_step_progress p join learning_track_steps s on s.id = p.step_id where s.track_id = :'t1') = 3
  and (select completed_at from user_track_enrollments where track_id = :'t1') = :'t1_done'::timestamptz and get_continue_learning() is null
  and (select array_agg(id order by position)::text from learning_track_steps where track_id = :'t1') = :'ids_before',
  'perder etapas: marcos das removidas apagados, das mantidas intactos; concluida continua concluida');
-- matricula NAO concluida que perde a unica etapa pendente passa a concluida
select t_as(null, 'service_role');
select content_upsert_learning_track('trilha-reducao', 'Reducao', null, array['redmat'], 'concurso', 'publicada', true, null, null, null, 9, null, jsonb_build_array(
  jsonb_build_object('position', 1, 'kind', 'practice', 'title', 'R1', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a003')),
  jsonb_build_object('position', 2, 'kind', 'practice', 'title', 'R2', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a003')))) as tr \gset
select id as rstep1 from learning_track_steps where track_id = :'tr' and position = 1 \gset
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select record_track_step_progress(:'rstep1'::uuid, 'practice_done');
select t_ok((select not completed and completed_steps = 1 and step_count = 2 and pending_new_steps = 0 from list_learning_tracks() where slug = 'trilha-reducao')
  and get_continue_learning()->>'track_slug' = 'trilha-reducao' and not (get_continue_learning()->>'completed')::boolean, 'trilha em andamento: 1/2, no continuar');
select t_as(null, 'service_role');
select content_upsert_learning_track('trilha-reducao', 'Reducao', null, array['redmat'], 'concurso', null, null, null, null, null, 9, null, jsonb_build_array(
  jsonb_build_object('position', 1, 'kind', 'practice', 'title', 'R1', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a003'))));
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok((select completed and completed_steps = 1 and step_count = 1 and pending_new_steps = 0 from list_learning_tracks() where slug = 'trilha-reducao')
  and (select completed_at is not null from user_track_enrollments where track_id = :'tr') and get_continue_learning() is null,
  'perder a unica etapa pendente: matricula passa a concluida e sai do continuar');

-- get_learning_availability ---------------------------------------------------------------------------------------
select t_as(null, 'service_role');
select content_upsert_theory_sheet('S9', 'ficha-outra', '1e000000-0000-0000-0000-00000000a004', 'Outra', 'corpo 9', p_review_state => 'aprovada',
  p_published => true, p_categories => array['concurso']) as s9 \gset
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(get_learning_availability() = '{"theory_subjects":["outramat","testmat"],"track_subjects":["redmat","testmat"],"has_theory":true,"has_tracks":true}'::jsonb,
  'disponibilidade sem categoria: materias com ficha publicada e com trilha publicada');
select t_ok(get_learning_availability('enem') = '{"theory_subjects":["testmat"],"track_subjects":["testmat"],"has_theory":true,"has_tracks":true}'::jsonb,
  'enem: ficha so-concurso e trilha concurso fora');
select t_ok(get_learning_availability('concurso') = '{"theory_subjects":["outramat","testmat"],"track_subjects":["redmat","testmat"],"has_theory":true,"has_tracks":true}'::jsonb,
  'concurso: ficha so-enem fora (testmat segue por fichas neutras); trilha enem fora, sem categoria dentro');
reset role;
update theory_sheets set review_state = 'aposentada', published = false where id = :'s9';  -- aposentada/despublicada
update learning_tracks set published = false where id = :'tr';                             -- trilha despublicada
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(get_learning_availability('concurso') = '{"theory_subjects":["testmat"],"track_subjects":["testmat"],"has_theory":true,"has_tracks":true}'::jsonb,
  'ficha aposentada e trilha despublicada saem da disponibilidade');
reset role;
update theory_sheets set published = false where id in (:'s1', :'s2', :'s3', :'s5');
update learning_tracks set status = 'aposentada', published = false where id in (:'t1', :'t3');
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(get_learning_availability() = '{"theory_subjects":[],"track_subjects":[],"has_theory":false,"has_tracks":false}'::jsonb, 'nada publicado: listas vazias e false');
reset role;
update theory_sheets set published = true where id in (:'s1', :'s2', :'s3', :'s5');
update learning_tracks set status = 'publicada', published = true where id in (:'t1', :'t3');
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');

-- Isolamento (U2) -------------------------------------------------------------------------------------------------
select t_as('1e000000-0000-0000-0000-000000000002', 'authenticated');
select get_learning_track('trilha-teste') as g2 \gset
select t_ok((select count(*) from user_track_step_progress) = 0 and (select count(*) from user_track_enrollments) = 0, 'U2 nao enxerga marcos/matricula de U1');
select t_ok((:'g2'::jsonb#>>'{summary,enrolled}') = 'false' and (:'g2'::jsonb#>>'{summary,completed_steps}') = '0' and (:'g2'::jsonb#>>'{steps,0,state}') = 'not_started'
  and (:'g2'::jsonb#>>'{steps,0,practice_answered}') = '0' and (:'g2'::jsonb#>>'{steps,1,state}') = 'locked', 'U2: progresso de trilha e respostas isolados');
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step2', 'theory_done')) = 'PT409|step_locked|missing_positions=1', 'U2: etapa 2 segue bloqueada');
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step_id_1', 'theory_done')) = 'PT422|theory_not_read|read=0;required=2', 'U2: theory_done exige ler as fichas (PT422 theory_not_read)');
select t_ok(t_err(format('update user_track_step_progress set completed_at = null where step_id = %L', :'step_id_1')) = '42501', 'escrita direta em marcos negada');
select t_ok(t_err(format('insert into user_track_enrollments (user_id, track_id) values (auth.uid(), %L)', :'t1')) = '42501'
  and t_err('delete from user_theory_progress') = '42501' and t_err('update user_theory_favorites set created_at = now()') = '42501'
  and t_err(format('insert into theory_sheets (slug, source_id, catalog_node_id, subject, title, body_md) values (%L, %L, %L, %L, %L, %L)',
      'x', 'x', '1e000000-0000-0000-0000-00000000a001', 'testmat', 't', 'b')) = '42501'
  and t_err('update learning_tracks set published = true') = '42501' and t_err('delete from learning_track_steps') = '42501',
  'authenticated sem INSERT/UPDATE/DELETE direto em tabelas de usuario e de conteudo');
select t_ok(t_err(format('select app_private.touch_enrollments_for_sheet(auth.uid(), %L)', :'s1')) = '42501', 'authenticated sem EXECUTE no auxiliar de escrita');
-- U2 desfavoritar a ficha que U1 favoritou so mexe no proprio registro
select set_theory_favorite(:'s3'::uuid, false);
reset role;
select t_ok(exists (select 1 from user_theory_favorites where user_id = '1e000000-0000-0000-0000-000000000001' and sheet_id = :'s3'), 'U2 nao apaga favorito de U1');

-- Continuar estudando sem trilha (touch_theory_sheet) ----------------------------------------------------------------
select t_as('1e000000-0000-0000-0000-000000000002', 'authenticated');
select t_ok(get_continue_learning() is null, 'continue U2: sem matricula nem ficha aberta = null');
select t_ok(t_errm(format('select touch_theory_sheet(%L, 1.5)', :'s3')) = 'PT422|invalid_progress|progress=1.5;min=0;max=1' and t_err(format('select touch_theory_sheet(%L, -0.1)', :'s3')) = 'PT422'
  and t_err(format('select touch_theory_sheet(%L)', :'s4')) = 'PT409' and t_err('select touch_theory_sheet(gen_random_uuid())') = 'PT409',
  'touch: progresso fora de 0..1 = PT422; ficha nao publicada ou inexistente = PT409');
select touch_theory_sheet(:'s3'::uuid, 0.4);
select get_continue_learning() as c \gset
select t_ok(:'c'::jsonb->>'kind' = 'sheet' and :'c'::jsonb->>'sheet_slug' = 'ficha-filho' and :'c'::jsonb->>'sheet_title' = 'Ficha 3'
  and :'c'::jsonb->>'node_title' = 'Filho' and :'c'::jsonb->>'subject' = 'testmat' and (:'c'::jsonb->>'read_progress')::numeric = 0.4
  and :'c'::jsonb ? 'last_opened_at' and not :'c'::jsonb ? 'track_slug', 'continue kind=sheet: ficha aberta sem trilha, shape completo');
select touch_theory_sheet(:'s3'::uuid, 0.2); select touch_theory_sheet(:'s3'::uuid);
select t_ok((select count(*) from user_theory_progress where sheet_id = :'s3') = 1 and (select read_progress from user_theory_progress where sheet_id = :'s3') = 0.4
  and (select read_at is null from user_theory_progress where sheet_id = :'s3'), 'touch idempotente: 1 linha, read_progress so aumenta, nao marca lida');
select t_ok(not (select is_read from list_theory_sheets() where slug = 'ficha-filho') and not (get_theory_sheet('ficha-filho')->>'is_read')::boolean,
  'ficha aberta nao conta como lida (lista e detalhe)');
select touch_theory_sheet(:'s1'::uuid, 0.9);
select t_ok(t_errm(format('select record_track_step_progress(%L, %L)', :'step_id_1', 'theory_done')) = 'PT422|theory_not_read|read=0;required=2', 'ficha so aberta nao libera theory_done');
reset role;
update user_theory_progress set last_opened_at = now() - interval '2 hours' where user_id = '1e000000-0000-0000-0000-000000000002' and sheet_id = :'s3';
update user_theory_progress set last_opened_at = now() - interval '1 hour' where user_id = '1e000000-0000-0000-0000-000000000002' and sheet_id = :'s1';
select t_as('1e000000-0000-0000-0000-000000000002', 'authenticated');
select t_ok(get_continue_learning()->>'sheet_slug' = 'ficha-raiz-1' and get_continue_learning('en')->>'sheet_title' = 'Sheet 1'
  and get_continue_learning('en')->>'node_title' = 'Root' and get_continue_learning('es')->>'sheet_title' = 'Ficha 1', 'continue sheet: mais recente vence; locale com fallback');
select t_ok(get_continue_learning(p_category => 'concurso')->>'sheet_slug' = 'ficha-filho', 'continue sheet respeita p_category (ficha so-enem fora de concurso)');
select mark_theory_read(:'s1'::uuid);
select t_ok(get_continue_learning()->>'sheet_slug' = 'ficha-filho' and (select read_progress = 1 and read_at is not null from user_theory_progress where sheet_id = :'s1'),
  'ficha marcada como lida sai do continue; read_progress = 1');
select start_learning_track(:'t1'::uuid);
select t_ok(get_continue_learning()->>'kind' = 'track' and get_continue_learning()->>'track_slug' = 'trilha-teste' and get_continue_learning() ? 'last_activity_at',
  'matricula mais recente que a ficha aberta: kind=track');
reset role;
update user_theory_progress set last_opened_at = now() + interval '1 minute' where user_id = '1e000000-0000-0000-0000-000000000002' and sheet_id = :'s3';
select t_as('1e000000-0000-0000-0000-000000000002', 'authenticated');
select t_ok(get_continue_learning()->>'kind' = 'sheet' and get_continue_learning()->>'sheet_slug' = 'ficha-filho', 'ficha aberta depois da trilha: kind=sheet');
reset role;
update theory_sheets set published = false where id = :'s3';
select t_as('1e000000-0000-0000-0000-000000000002', 'authenticated');
select t_ok(get_continue_learning()->>'kind' = 'track', 'ficha despublicada sai do continue (volta a trilha)');
reset role;
update theory_sheets set published = true where id = :'s3';
delete from user_track_enrollments where user_id = '1e000000-0000-0000-0000-000000000002';
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(get_continue_learning() is null and (select count(*) from user_theory_progress where read_at is null) = 0, 'U1 nao enxerga fichas abertas de U2 (continue e RLS)');
select t_as(null, 'authenticated');
select t_ok(t_err(format('select touch_theory_sheet(%L)', :'s3')) = 'P0001' and get_continue_learning() is null, 'touch sem uid = not authenticated; continue sem uid = null');

-- Admin / revisao -------------------------------------------------------------------------------------------------
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(t_err(format('select admin_set_theory_review(array[%L::uuid], %L)', :'s5', 'aposentada')) = '42501', 'nao-admin nao revisa fichas');
select t_as('1e000000-0000-0000-0000-000000000009', 'authenticated');
select t_ok(admin_set_theory_review(array[:'s5'::uuid], 'aposentada', 'obsoleta') = 1, 'admin aposenta ficha');
select t_ok(t_errm(format('select admin_set_theory_review(array[%L::uuid], %L, null, true)', :'s6', 'revisada_ia')) = 'PT409|sheet_not_publishable|slug=ficha-humana;state=revisada_ia;requires_human_review=t', 'nao publica ficha que ainda exige humano (PT409)');
select t_ok(t_errm(format('select admin_set_theory_review(array[%L::uuid], %L)', :'s6', 'xx')) = 'PT422|invalid_state|state=xx' and t_errm('select admin_set_theory_review(array[]::uuid[], ''aprovada'')') = 'PT422|invalid_ids|count=0;min=1;max=500', 'estado/ids invalidos (PT422)');
select t_ok(admin_set_theory_review(array[:'s6'::uuid], 'aprovada', 'ok humano', true) = 1, 'revisao humana aprova e publica');
reset role;
select t_ok((select published and not requires_human_review and reviewed_by is not null from theory_sheets where id = :'s6') and not (select published from theory_sheets where id = :'s5')
  and (select count(*) from admin_audit_log where target_type = 'theory_sheet') = 2, 'estado gravado e auditado (2 entradas)');
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(not exists (select 1 from list_theory_sheets() where slug = 'ficha-aposentada') and exists (select 1 from list_theory_sheets() where slug = 'ficha-humana')
  and get_theory_sheet('ficha-aposentada') is null, 'aposentada invisivel; aprovada por humano visivel');
select t_as('1e000000-0000-0000-0000-000000000009', 'authenticated');
select admin_set_theory_review(array[:'s6'::uuid], 'revisao_humana_pendente');
reset role;
select t_ok((select not published and requires_human_review from theory_sheets where id = :'s6'), 'voltar a revisao humana despublica');

-- Sem acesso (content_access_ok = false) e anon ---------------------------------------------------------------------
update commercial_config set enforcement_enabled = true, launch_marker = now() - interval '1 day';
select t_as('1e000000-0000-0000-0000-000000000003', 'authenticated');
select t_ok(not content_access_ok(), 'usuario antigo sem assinatura: content_access_ok = false');
select t_ok((select count(*) from theory_sheets) = 0 and (select count(*) from list_theory_sheets()) = 0 and get_theory_sheet('ficha-raiz-1') is null
  and (select count(*) from learning_tracks) = 0 and (select count(*) from learning_track_steps) = 0 and (select count(*) from list_learning_tracks()) = 0
  and get_learning_track('trilha-teste') is null and get_continue_learning() is null, 'sem acesso: leituras vazias (RLS)');
select t_ok(t_errm(format('select mark_theory_read(%L)', :'s1')) = 'PT402|premium_required|' and t_err(format('select set_theory_favorite(%L, true)', :'s1')) = 'PT402'
  and t_err(format('select start_learning_track(%L)', :'t1')) = 'PT402' and t_err(format('select record_track_step_progress(%L, %L)', :'step_id_1', 'theory_done')) = 'PT402'
  and t_err(format('select touch_theory_sheet(%L, 0.5)', :'s1')) = 'PT402', 'sem acesso: escritas recusadas com PT402 premium_required (inclui touch)');
select t_ok(get_learning_availability() = '{"theory_subjects":[],"track_subjects":[],"has_theory":false,"has_tracks":false}'::jsonb, 'sem acesso: disponibilidade vazia');
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(t_err(format('select mark_theory_read(%L)', :'s1')) = 'PT402' or content_access_ok(), 'usuario novo (trial) segue o gate normal');
select t_as(null, 'anon');
select t_ok(t_err($$select count(*) from learning_tracks$$) = '42501' and t_err($$select count(*) from user_track_enrollments$$) = '42501' and t_err($$select count(*) from user_theory_progress$$) = '42501', 'anon sem acesso as tabelas');
select t_ok(t_err(format('select mark_theory_read(%L)', :'s1')) = '42501' and t_err(format('select record_track_step_progress(%L, %L)', :'step_id_1', 'theory_done')) = '42501'
  and t_err(format('select touch_theory_sheet(%L)', :'s1')) = '42501' and t_err('select get_learning_availability()') = '42501', 'anon sem EXECUTE nas escritas nem em get_learning_availability');
reset role;

-- D3: so publica trilha completa (admin_set_learning_track_status e content_upsert_learning_track) ---------------------
insert into catalog_nodes (id, subject, parent_id, title) values ('1e000000-0000-0000-0000-00000000a0d3', 'd3mat', null, 'D3');
select t_as(null, 'service_role');
select content_upsert_theory_sheet('D3A', 'd3-aprovada', '1e000000-0000-0000-0000-00000000a0d3', 'A', 'corpo', p_review_state => 'aprovada', p_published => true) as d3a \gset
select content_upsert_theory_sheet('D3B', 'd3-ia', '1e000000-0000-0000-0000-00000000a0d3', 'B', 'corpo', p_review_state => 'revisada_ia', p_published => false) as d3b \gset
select content_upsert_theory_sheet('D3C', 'd3-aprovada-oculta', '1e000000-0000-0000-0000-00000000a0d3', 'C', 'corpo', p_review_state => 'aprovada') as d3c \gset
select content_upsert_learning_track('d3-trilha', 'D3', null, array['d3mat'], null, 'revisada_ia', null, null, null, null, 20, null, jsonb_build_array(
  jsonb_build_object('position', 1, 'kind', 'mixed', 'title', 'ok', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-ia', 'd3-aprovada')),
  jsonb_build_object('position', 2, 'kind', 'mixed', 'title', 'so revisada_ia', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-ia')),
  jsonb_build_object('position', 3, 'kind', 'practice', 'title', 'pratica sem ficha', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3')),
  jsonb_build_object('position', 4, 'kind', 'mixed', 'title', 'aprovada nao publicada', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-aprovada-oculta', 'nao-existe')),
  jsonb_build_object('position', 5, 'kind', 'mixed', 'title', 'sem ficha', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3')))) as d3t \gset
select t_ok(t_errm($$select content_upsert_learning_track('d3-trilha', 'D3', null, array['d3mat'], null, 'publicada', true, null, null, null, 20)$$)
  = 'PT409|track_incomplete|slug=d3-trilha;missing_theory_positions=2,4,5', 'servico: publicar trilha incompleta recusado (PT409, etapas mixed sem ficha aprovada publicada)');
select t_ok(t_errm($$select content_upsert_learning_track('d3-vazia', 'V', p_status => 'publicada', p_published => true)$$) = 'PT409|track_incomplete|slug=d3-vazia;steps=0'
  and not exists (select 1 from learning_tracks where slug = 'd3-vazia'), 'servico: trilha sem etapas nao publica e nada fica gravado');
select t_as('1e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(t_err(format('select admin_set_learning_track_status(%L, %L)', :'d3t', 'publicada')) = '42501', 'nao-admin nao muda status de trilha');
select t_as('1e000000-0000-0000-0000-000000000009', 'authenticated');
select t_ok(t_errm(format('select admin_set_learning_track_status(%L, %L)', :'d3t', 'publicada')) = 'PT409|track_incomplete|slug=d3-trilha;missing_theory_positions=2,4,5',
  'admin: publicar trilha incompleta recusado (PT409, details com as etapas)');
select t_ok(t_errm(format('select admin_set_learning_track_status(%L, %L)', :'d3t', 'xx')) = 'PT422|invalid_status|status=xx;allowed=rascunho,revisada_ia,publicada,aposentada'
  and t_errm(format('select admin_set_learning_track_status(%L, %L)', '00000000-0000-0000-0000-000000000000', 'rascunho')) = 'PT409|track_unavailable|', 'admin: status invalido (PT422) e trilha inexistente (PT409)');
select admin_set_theory_review(array[:'d3b'::uuid, :'d3c'::uuid], 'aprovada', 'ok', true);
reset role;
select t_ok((select not published and status = 'revisada_ia' from learning_tracks where id = :'d3t'), 'admin: recusa nao alterou a trilha');
insert into learning_track_step_sheets (step_id, sheet_id) select id, :'d3a' from learning_track_steps where track_id = :'d3t' and position = 5;
select t_as('1e000000-0000-0000-0000-000000000009', 'authenticated');
select t_ok(admin_set_learning_track_status(:'d3t', 'publicada', 'completa') = 1 and admin_set_learning_track_status(:'d3t', 'publicada') = 0,
  'admin: trilha completa publica; repetir e no-op');
reset role;
select t_ok((select published and status = 'publicada' from learning_tracks where id = :'d3t')
  and exists (select 1 from admin_audit_log where action = 'track.status.publicada' and target_id = :'d3t'), 'admin: trilha publicada e mudanca auditada');
select t_as(null, 'service_role');
select t_ok(t_errm($$select content_upsert_learning_track('d3-trilha', 'D3', null, array['d3mat'], null, null, null, null, null, null, 20, null, jsonb_build_array(
  jsonb_build_object('position', 1, 'kind', 'mixed', 'title', 'ok', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'))))$$)
  = 'PT409|track_incomplete|slug=d3-trilha;missing_theory_positions=1', 'reimportar trilha publicada tirando a teoria: PT409');
reset role;
select t_ok((select count(*) from learning_track_steps where track_id = :'d3t') = 5 and (select count(*) from learning_track_step_sheets x
  join learning_track_steps s on s.id = x.step_id where s.track_id = :'d3t') = 5, 'reimportacao recusada nao mudou etapas nem vinculos');
select t_as('1e000000-0000-0000-0000-000000000009', 'authenticated');
select t_ok(admin_set_learning_track_status(:'d3t', 'aposentada') = 1, 'admin: aposentar (sem checar D3)');
reset role;
select t_ok((select not published and status = 'aposentada' from learning_tracks where id = :'d3t'), 'admin: aposentar despublica');

-- updated_at: reimportacao identica nao grava; alteracao real grava (progresso preservado) ------------------------
insert into user_theory_progress (user_id, sheet_id, read_at, read_progress) values ('1e000000-0000-0000-0000-000000000002', :'d3a', now(), 1);
select t_as(null, 'service_role');
select content_upsert_theory_sheet('D3A', 'd3-aprovada', '1e000000-0000-0000-0000-00000000a0d3', 'A', 'corpo', p_categories => array['enem'],
  p_translations => '{"en":{"title":"A en","body_md":"body"}}');
select content_upsert_learning_track('d3-trilha', 'D3', null, array['d3mat'], null, null, null, null, null, null, 20, '{"en":{"title":"D3 en"}}', jsonb_build_array(
  jsonb_build_object('position', 1, 'kind', 'mixed', 'title', 'ok', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-ia', 'd3-aprovada'),
    'translations', '{"en":{"title":"ok en"}}'::jsonb),
  jsonb_build_object('position', 2, 'kind', 'mixed', 'title', 'so revisada_ia', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-ia')),
  jsonb_build_object('position', 3, 'kind', 'practice', 'title', 'pratica sem ficha', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3')),
  jsonb_build_object('position', 4, 'kind', 'mixed', 'title', 'aprovada nao publicada', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-aprovada-oculta', 'nao-existe')),
  jsonb_build_object('position', 5, 'kind', 'mixed', 'title', 'sem ficha', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'))));
reset role;
-- 1a importacao com traducao/categoria grava (mudou); a 2a, identica, nao pode gravar nada
create temp table t_snap as select
  (select updated_at from theory_sheets where source_id = 'D3A') as sheet_upd, (select updated_at from learning_tracks where id = :'d3t') as track_upd,
  (select row(t.*)::text from theory_sheets t where source_id = 'D3A') as sheet,
  (select string_agg(row(x.*)::text, '|' order by locale) from theory_sheet_translations x where sheet_id = :'d3a') as sheet_tr,
  (select string_agg(row(x.*)::text, '|' order by category) from theory_sheet_categories x where sheet_id = :'d3a') as sheet_cat,
  (select row(t.*)::text from learning_tracks t where id = :'d3t') as track,
  (select string_agg(row(s.*)::text, '|' order by position) from learning_track_steps s where track_id = :'d3t') as steps,
  (select string_agg(row(x.*)::text || x.xmin::text, '|' order by s.position, x.sheet_id) from learning_track_step_sheets x join learning_track_steps s on s.id = x.step_id where s.track_id = :'d3t') as step_sheets,
  (select string_agg(row(x.*)::text || x.xmin::text, '|' order by s.position, x.locale) from learning_track_step_translations x join learning_track_steps s on s.id = x.step_id where s.track_id = :'d3t') as step_tr,
  (select string_agg(row(x.*)::text || x.xmin::text, '|' order by locale) from learning_track_translations x where track_id = :'d3t') as track_tr,
  (select string_agg(x.xmin::text, '|' order by locale) from theory_sheet_translations x where sheet_id = :'d3a') as sheet_tr_xmin,
  (select xmin::text from theory_sheets where source_id = 'D3A') || '/' || (select xmin::text from learning_tracks where id = :'d3t')
    || '/' || (select string_agg(s.xmin::text, ',' order by position) from learning_track_steps s where track_id = :'d3t') as xmins;
select t_as(null, 'service_role');
select content_upsert_theory_sheet('D3A', 'd3-aprovada', '1e000000-0000-0000-0000-00000000a0d3', 'A', 'corpo', p_categories => array['enem'],
  p_translations => '{"en":{"title":"A en","body_md":"body"}}');
select content_upsert_learning_track('d3-trilha', 'D3', null, array['d3mat'], null, null, null, null, null, null, 20, '{"en":{"title":"D3 en"}}', jsonb_build_array(
  jsonb_build_object('position', 1, 'kind', 'mixed', 'title', 'ok', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-ia', 'd3-aprovada'),
    'translations', '{"en":{"title":"ok en"}}'::jsonb),
  jsonb_build_object('position', 2, 'kind', 'mixed', 'title', 'so revisada_ia', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-ia')),
  jsonb_build_object('position', 3, 'kind', 'practice', 'title', 'pratica sem ficha', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3')),
  jsonb_build_object('position', 4, 'kind', 'mixed', 'title', 'aprovada nao publicada', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-aprovada-oculta', 'nao-existe')),
  jsonb_build_object('position', 5, 'kind', 'mixed', 'title', 'sem ficha', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'))));
reset role;
select t_ok((select sheet = (select row(t.*)::text from theory_sheets t where source_id = 'D3A') and track = (select row(t.*)::text from learning_tracks t where id = :'d3t') from t_snap)
  and (select content_version = 1 from theory_sheets where source_id = 'D3A'), 'reimportacao identica: updated_at e content_version da ficha e da trilha nao avancam');
select t_ok((select xmins = (select xmin::text from theory_sheets where source_id = 'D3A') || '/' || (select xmin::text from learning_tracks where id = :'d3t')
    || '/' || (select string_agg(s.xmin::text, ',' order by position) from learning_track_steps s where track_id = :'d3t')
  and sheet_tr_xmin = (select string_agg(x.xmin::text, '|' order by locale) from theory_sheet_translations x where sheet_id = :'d3a')
  and step_sheets = (select string_agg(row(x.*)::text || x.xmin::text, '|' order by s.position, x.sheet_id) from learning_track_step_sheets x join learning_track_steps s on s.id = x.step_id where s.track_id = :'d3t')
  and step_tr = (select string_agg(row(x.*)::text || x.xmin::text, '|' order by s.position, x.locale) from learning_track_step_translations x join learning_track_steps s on s.id = x.step_id where s.track_id = :'d3t')
  and track_tr = (select string_agg(row(x.*)::text || x.xmin::text, '|' order by locale) from learning_track_translations x where track_id = :'d3t')
  and sheet_cat = (select string_agg(row(x.*)::text, '|' order by category) from theory_sheet_categories x where sheet_id = :'d3a') from t_snap),
  'reimportacao identica: nenhuma linha regravada (xmin igual em ficha, traducoes, trilha, etapas, vinculos)');
select t_as(null, 'service_role');
select content_upsert_theory_sheet('D3A', 'd3-aprovada', '1e000000-0000-0000-0000-00000000a0d3', 'A', 'corpo v2', p_categories => array['enem'],
  p_translations => '{"en":{"title":"A en","body_md":"body"}}');
select content_upsert_learning_track('d3-trilha', 'D3 v2', null, array['d3mat'], null, null, null, null, null, null, 20, '{"en":{"title":"D3 en"}}', jsonb_build_array(
  jsonb_build_object('position', 1, 'kind', 'mixed', 'title', 'ok', 'node_ids', jsonb_build_array('1e000000-0000-0000-0000-00000000a0d3'), 'sheet_slugs', jsonb_build_array('d3-aprovada', 'd3-ia'),
    'translations', '{"en":{"title":"ok en"}}'::jsonb)));
reset role;
select t_ok((select updated_at > (select sheet_upd from t_snap) and content_version = 2 from theory_sheets where source_id = 'D3A')
  and (select updated_at > (select track_upd from t_snap) and title = 'D3 v2' from learning_tracks where id = :'d3t')
  and (select source_version = 2 from theory_sheet_translations where sheet_id = :'d3a' and locale = 'en')
  and (select array_agg(t.slug order by x.position)::text from learning_track_step_sheets x join theory_sheets t on t.id = x.sheet_id
        join learning_track_steps s on s.id = x.step_id where s.track_id = :'d3t' and s.position = 1) = '{d3-aprovada,d3-ia}',
  'alteracao real: updated_at avanca, content_version sobe, traducao acompanha, ordem dos vinculos atualizada');
select t_ok((select read_at is not null and read_progress = 1 from user_theory_progress where user_id = '1e000000-0000-0000-0000-000000000002' and sheet_id = :'d3a'),
  'progresso do aluno preservado nas reimportacoes');

-- Auditoria de catalogo (RLS, policies, grants, definer) ------------------------------------------------------------
create temp table t_tabs(t) as select unnest(array['theory_sheets', 'theory_sheet_categories', 'theory_sheet_translations', 'learning_tracks',
  'learning_track_translations', 'learning_track_steps', 'learning_track_step_nodes', 'learning_track_step_sheets',
  'learning_track_step_translations', 'user_theory_progress', 'user_theory_favorites', 'user_track_enrollments', 'user_track_step_progress']);
create temp table t_fns(f) as select p.oid::regprocedure from pg_proc p where (p.pronamespace = 'public'::regnamespace and p.proname in (
  'list_theory_sheets', 'get_theory_sheet', 'list_learning_tracks', 'get_learning_track', 'get_continue_learning', 'get_learning_availability', 'start_learning_track',
  'mark_theory_read', 'touch_theory_sheet', 'set_theory_favorite', 'record_track_step_progress', 'content_upsert_theory_sheet',
  'content_upsert_learning_track', 'content_upsert_theory_translation', 'next_practice_node', 'admin_set_theory_review', 'admin_set_learning_track_status'))
  or (p.pronamespace = 'app_private'::regnamespace and p.proname in ('catalog_subtree', 'learning_step_practice', 'learning_steps', 'touch_enrollments_for_sheet', 'track_completion',
    'assert_learning_track_complete'));
select t_ok((select count(*) from t_tabs) = 13 and (select count(*) from t_fns) = 23, 'auditoria cobre 13 tabelas e 23 funcoes');
select t_ok(not exists (select 1 from t_tabs join pg_class c on c.oid = ('public.' || t)::regclass where not c.relrowsecurity), 'RLS habilitada nas 13 tabelas');
select t_ok(not exists (select 1 from pg_policies p join t_tabs on t = p.tablename where p.schemaname = 'public' and (p.cmd <> 'SELECT' or p.roles <> '{authenticated}'))
  and (select count(distinct tablename) from pg_policies p join t_tabs on t = p.tablename where p.schemaname = 'public') = 13,
  'uma policy so de SELECT, so para authenticated, em cada tabela (nenhuma policy de escrita)');
select t_ok(not exists (select 1 from t_tabs, unnest(array['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER']) pr
  where has_table_privilege('anon', 'public.' || t, pr)), 'anon sem nenhum privilegio nas 13 tabelas');
select t_ok(not exists (select 1 from t_tabs, unnest(array['INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER']) pr
  where has_table_privilege('authenticated', 'public.' || t, pr)) and not exists (select 1 from t_tabs where not has_table_privilege('authenticated', 'public.' || t, 'SELECT')),
  'authenticated so SELECT nas 13 tabelas');
select t_ok(not exists (select 1 from t_fns where has_function_privilege('anon', f, 'EXECUTE')), 'anon sem EXECUTE em todas as 23 funcoes');
select t_ok(not exists (select 1 from t_fns where has_function_privilege('authenticated', f, 'EXECUTE') and f::text ~ '^(content_upsert_|app_private\.touch_enrollments|app_private\.assert_learning_track_complete)'),
  'authenticated sem EXECUTE nas funcoes de servico/importacao');
select t_ok(not exists (select 1 from t_fns join pg_proc p on p.oid = f where p.prosecdef and not exists (
  select 1 from unnest(p.proconfig) c where c like 'search_path=%' and c not like '%$user%')), 'todo SECURITY DEFINER com search_path fixo');
select t_ok(not exists (select 1 from t_fns join pg_proc p on p.oid = f where not exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%')),
  'toda funcao da feature com search_path fixo (inclusive invoker)');
select t_ok((select array_agg(p.proname::text order by p.proname) from t_fns join pg_proc p on p.oid = f where p.prosecdef)
  = array['admin_set_learning_track_status', 'admin_set_theory_review', 'content_upsert_learning_track', 'content_upsert_theory_sheet', 'content_upsert_theory_translation', 'mark_theory_read', 'record_track_step_progress',
          'set_theory_favorite', 'start_learning_track', 'touch_theory_sheet'], 'definer so nas escritas; leituras sao invoker (RLS vale)');
select t_ok((select bool_and(prosrc ~ 'require_admin\(\)') from pg_proc where proname in ('admin_set_theory_review', 'admin_set_learning_track_status')),
  'admin_set_theory_review e admin_set_learning_track_status chamam require_admin()');
do $$ begin raise notice 'TESTES DE TEORIA E TRILHAS PASSARAM'; end $$;
