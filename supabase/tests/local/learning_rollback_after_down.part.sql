-- Parte 2 de test_learning_rollback.sql (roda depois do .down na mesma sessao; nao e test_*.sql de proposito).
reset role;
select t_ok(to_regclass('public.theory_sheets') is null and to_regclass('public.user_theory_progress') is null and to_regclass('public.user_track_step_progress') is null,
  'down: tabelas sairam do public');
select t_ok(to_regprocedure('get_continue_learning(text,text)') is null and to_regprocedure('touch_theory_sheet(uuid,numeric)') is null
  and to_regprocedure('content_upsert_theory_sheet(text,text,uuid,text,text,text,text,jsonb,int,int,text,date,date,text,boolean,boolean,text[],jsonb,text)') is null
  and to_regprocedure('app_private.learning_steps(uuid,text,text,uuid)') is null and to_regprocedure('get_learning_availability(text)') is null
  and to_regprocedure('app_private.track_completion(uuid[])') is null
  and to_regprocedure('admin_set_learning_track_status(uuid,text,text)') is null and to_regprocedure('app_private.assert_learning_track_complete(uuid)') is null
  and not exists (select 1 from pg_proc where proname in ('get_learning_availability', 'track_completion', 'list_learning_tracks', 'record_track_step_progress', 'next_practice_node', 'content_upsert_theory_translation')),
  'down: RPCs e auxiliares removidas (inclui get_learning_availability e track_completion)');
select (select count(*) from learning_archive.theory_sheets) || '/' || (select count(*) from learning_archive.theory_sheet_categories) || '/' || (select count(*) from learning_archive.theory_sheet_translations)
  || '/' || (select count(*) from learning_archive.learning_tracks) || '/' || (select count(*) from learning_archive.learning_track_translations) || '/' || (select count(*) from learning_archive.learning_track_steps)
  || '/' || (select count(*) from learning_archive.learning_track_step_nodes) || '/' || (select count(*) from learning_archive.learning_track_step_sheets) || '/' || (select count(*) from learning_archive.learning_track_step_translations)
  || '/' || (select count(*) from learning_archive.user_theory_progress) || '/' || (select count(*) from learning_archive.user_theory_favorites) || '/' || (select count(*) from learning_archive.user_track_enrollments)
  || '/' || (select count(*) from learning_archive.user_track_step_progress) as counts_archived \gset
select t_ok(:'counts_archived' = :'counts_before', 'down: fichas, trilhas e progresso preservados no learning_archive (' || :'counts_archived' || ')');
select t_ok(not exists (select 1 from pg_policies where schemaname = 'learning_archive')
  and not exists (select 1 from pg_trigger g join pg_class c on c.oid = g.tgrelid where c.relnamespace = 'learning_archive'::regnamespace and not g.tgisinternal),
  'down: policies e triggers removidos');
select t_ok(not has_schema_privilege('authenticated', 'learning_archive', 'USAGE') and not has_schema_privilege('anon', 'learning_archive', 'USAGE')
  and not has_table_privilege('authenticated', 'learning_archive.user_theory_progress', 'SELECT')
  and not has_table_privilege('anon', 'learning_archive.theory_sheets', 'SELECT'), 'down: arquivo inacessivel a anon/authenticated');
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(t_err('select count(*) from learning_archive.user_theory_progress') = '42501', 'down: aluno nao le o arquivo');
reset role;
-- a seguir: a migration reaplicada
