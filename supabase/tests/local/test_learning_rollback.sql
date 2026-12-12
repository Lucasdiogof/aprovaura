-- Rollback NAO destrutivo de 20270110000100. run_all_tests.py concatena, na mesma sessao psql:
--   este arquivo + rollbacks/20270110000100_learning_theory_tracks.down.sql + learning_rollback_after_down.part.sql
--   + migrations/20270110000100_learning_theory_tracks.sql + learning_rollback_after_reapply.part.sql
\set ON_ERROR_STOP on
set client_min_messages = warning;
grant usage on schema public to anon, authenticated, service_role;
grant select on all tables in schema public to authenticated;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise warning 'ok - %', p_msg; end $$;
create or replace function t_err(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return ''; exception when others then return sqlstate; end $$;
create or replace function t_as(p_uid uuid, p_role text) returns void language plpgsql as $$
begin reset role; perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), false); execute format('set role %I', p_role); end $$;

insert into auth.users (id, email, email_confirmed_at) values ('2e000000-0000-0000-0000-000000000001', 'r1@t.test', now());
insert into email_verifications (user_id, verified_at, method) values ('2e000000-0000-0000-0000-000000000001', now(), 'otp') on conflict do nothing;
insert into catalog_nodes (id, subject, parent_id, title) values ('2e000000-0000-0000-0000-00000000a001', 'rbmat', null, 'No');
select t_as(null, 'service_role');
select content_upsert_theory_sheet('R1', 'rb-ficha-1', '2e000000-0000-0000-0000-00000000a001', 'Ficha R1', 'corpo', p_review_state => 'aprovada',
  p_published => true, p_categories => array['enem'], p_translations => '{"en":{"title":"R1 en","body_md":"b"}}') as r1 \gset
select content_upsert_theory_sheet('R2', 'rb-ficha-2', '2e000000-0000-0000-0000-00000000a001', 'Ficha R2', 'corpo', p_review_state => 'aprovada', p_published => true) as r2 \gset
select content_upsert_learning_track('rb-trilha', 'Trilha RB', null, array['rbmat'], null, 'publicada', true, null, null, 1, 1,
  '{"en":{"title":"RB en"}}', jsonb_build_array(
    jsonb_build_object('position', 1, 'title', 'E1', 'node_ids', jsonb_build_array('2e000000-0000-0000-0000-00000000a001'),
      'sheet_slugs', jsonb_build_array('rb-ficha-1'), 'translations', '{"en":{"title":"S1 en"}}'::jsonb),
    jsonb_build_object('position', 2, 'kind', 'practice', 'title', 'E2', 'node_ids', jsonb_build_array('2e000000-0000-0000-0000-00000000a001')))) as rt \gset
select id as rstep1 from learning_track_steps where track_id = :'rt' and position = 1 \gset
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select start_learning_track(:'rt'::uuid);
select mark_theory_read(:'r1'::uuid);
select set_theory_favorite(:'r1'::uuid, true);
select touch_theory_sheet(:'r2'::uuid, 0.3);
select record_track_step_progress(:'rstep1'::uuid, 'theory_done');
select get_continue_learning() as cont_before \gset
reset role;
select (select count(*) from theory_sheets) || '/' || (select count(*) from theory_sheet_categories) || '/' || (select count(*) from theory_sheet_translations)
  || '/' || (select count(*) from learning_tracks) || '/' || (select count(*) from learning_track_translations) || '/' || (select count(*) from learning_track_steps)
  || '/' || (select count(*) from learning_track_step_nodes) || '/' || (select count(*) from learning_track_step_sheets) || '/' || (select count(*) from learning_track_step_translations)
  || '/' || (select count(*) from user_theory_progress) || '/' || (select count(*) from user_theory_favorites) || '/' || (select count(*) from user_track_enrollments)
  || '/' || (select count(*) from user_track_step_progress) as counts_before \gset
select t_ok(:'counts_before' = '2/1/1/1/1/2/2/1/1/2/1/1/1', 'dados de todas as 13 tabelas presentes antes do rollback: ' || :'counts_before');
-- A migration de flashcards (0112) depende das tabelas da teoria: em producao o rollback segue a ordem inversa (0112 antes de 0110).
-- Aqui o down da teoria roda isolado, entao o gatilho da 0112 sai antes (senao acompanha a tabela ate o learning_archive).
drop trigger if exists user_track_step_progress_study_guard on user_track_step_progress;
-- a seguir: o .down.sql
