-- Parte 3 de test_learning_rollback.sql (roda depois de reaplicar a migration na mesma sessao).
reset role;
select t_ok(to_regnamespace('learning_archive') is null, 'reaplicar: schema learning_archive esvaziado e removido');
select (select count(*) from theory_sheets) || '/' || (select count(*) from theory_sheet_categories) || '/' || (select count(*) from theory_sheet_translations)
  || '/' || (select count(*) from learning_tracks) || '/' || (select count(*) from learning_track_translations) || '/' || (select count(*) from learning_track_steps)
  || '/' || (select count(*) from learning_track_step_nodes) || '/' || (select count(*) from learning_track_step_sheets) || '/' || (select count(*) from learning_track_step_translations)
  || '/' || (select count(*) from user_theory_progress) || '/' || (select count(*) from user_theory_favorites) || '/' || (select count(*) from user_track_enrollments)
  || '/' || (select count(*) from user_track_step_progress) as counts_after \gset
select t_ok(:'counts_after' = :'counts_before', 'reaplicar: todos os dados voltaram ao public (' || :'counts_after' || ')');
select t_ok((select count(*) from pg_policies where schemaname = 'public' and tablename in ('theory_sheets', 'user_theory_progress', 'user_track_step_progress')) = 3
  and (select count(*) from pg_trigger where tgname in ('theory_sheets_set_updated_at', 'learning_tracks_set_updated_at', 'user_track_step_progress_set_updated_at')) = 3
  and not has_table_privilege('anon', 'public.theory_sheets', 'SELECT') and has_table_privilege('authenticated', 'public.user_theory_progress', 'SELECT')
  and not has_table_privilege('authenticated', 'public.user_theory_progress', 'INSERT'), 'reaplicar: policies, triggers e grants recriados');
select t_as('2e000000-0000-0000-0000-000000000001', 'authenticated');
select t_ok(get_continue_learning() = :'cont_before'::jsonb, 'reaplicar: continuar estudando identico ao de antes do rollback');
select t_ok((select is_read and is_favorite from list_theory_sheets() where slug = 'rb-ficha-1') and get_learning_track('rb-trilha')#>>'{steps,0,theory_done}' = 'true'
  and get_learning_track('rb-trilha', 'en')#>>'{steps,0,title}' = 'S1 en' and (get_learning_track('rb-trilha')#>>'{summary,enrolled}')::boolean,
  'reaplicar: leitura, favorito, matricula, marco de etapa e traducoes do aluno intactos');
select t_ok(get_learning_availability() = '{"theory_subjects":["rbmat"],"track_subjects":["rbmat"],"has_theory":true,"has_tracks":true}'::jsonb,
  'reaplicar: get_learning_availability recriada e com grant');
select t_ok((select completed_steps = 1 and not completed and pending_new_steps = 0 from list_learning_tracks() where slug = 'rb-trilha'),
  'reaplicar: campos de conclusao (track_completion) intactos');
select touch_theory_sheet(:'r2'::uuid, 0.6);
select t_ok((select read_progress from user_theory_progress where sheet_id = :'r2') = 0.6, 'reaplicar: escritas voltam a funcionar');
reset role;
do $$ begin raise warning 'TESTES DE ROLLBACK DE TEORIA E TRILHAS PASSARAM'; end $$;
