-- Rollback NAO destrutivo de 20270110000100 (Teoria e Trilhas).
-- Remove so o comportamento (RPCs, auxiliares, policies, triggers) e ARQUIVA as 13 tabelas no schema learning_archive
-- (alter table ... set schema): fichas, trilhas, traducoes e progresso/favoritos/matriculas dos alunos ficam intactos e
-- inacessiveis a anon/authenticated. Nada de questoes ou de progresso de questoes e tocado.
-- Restaurar: reaplicar supabase/migrations/20270110000100_learning_theory_tracks.sql (o bloco 0 devolve as tabelas ao public).
-- Apagar de vez (irreversivel): supabase/rollbacks/20270110000100_learning_theory_tracks.destroy.sql (exige confirmacao explicita).
-- Observacao: as FKs continuam valendo no arquivo (excluir usuario apaga o progresso dele; no de catalogo com ficha nao pode
-- ser apagado). Transacao unica: ou arquiva tudo ou nada.
begin;
drop function if exists admin_set_theory_review(uuid[], text, text, boolean);
drop function if exists admin_set_learning_track_status(uuid, text, text);
drop function if exists app_private.assert_learning_track_complete(uuid);
drop function if exists content_upsert_learning_track(text, text, text, text[], text, text, boolean, int, jsonb, int, int, jsonb, jsonb);
drop function if exists content_upsert_theory_sheet(text, text, uuid, text, text, text, text, jsonb, int, int, text, date, date, text, boolean, boolean, text[], jsonb, text);
drop function if exists next_practice_node(uuid, text);
drop function if exists content_upsert_theory_translation(text, text, text, text, int);
drop function if exists record_track_step_progress(uuid, text, text, text);
drop function if exists set_theory_favorite(uuid, boolean);
drop function if exists touch_theory_sheet(uuid, numeric);
drop function if exists mark_theory_read(uuid);
drop function if exists start_learning_track(uuid);
drop function if exists get_learning_availability(text);
drop function if exists get_continue_learning(text, text);
drop function if exists get_learning_track(text, text, text);
drop function if exists list_learning_tracks(text, text, text);
drop function if exists get_theory_sheet(text, text, text);
drop function if exists list_theory_sheets(uuid, text, text, text, text);
drop function if exists app_private.touch_enrollments_for_sheet(uuid, uuid);
drop function if exists app_private.track_completion(uuid[]);
drop function if exists app_private.learning_steps(uuid, text, text, uuid);
drop function if exists app_private.learning_step_practice(uuid[], text);
drop function if exists app_private.catalog_subtree(uuid[]);

do $$
declare
  v_tables text[] := array['theory_sheets', 'theory_sheet_categories', 'theory_sheet_translations', 'learning_tracks',
    'learning_track_translations', 'learning_track_steps', 'learning_track_step_nodes', 'learning_track_step_sheets',
    'learning_track_step_translations', 'user_theory_progress', 'user_theory_favorites', 'user_track_enrollments',
    'user_track_step_progress'];
  t text; p text;
begin
  create schema if not exists learning_archive;
  revoke all on schema learning_archive from public, anon, authenticated;
  foreach t in array v_tables loop
    continue when to_regclass('public.' || t) is null;
    if to_regclass('learning_archive.' || t) is not null then
      raise exception 'learning_archive.% ja existe; nada foi alterado (resolva o arquivo anterior antes)', t;
    end if;
    for p in select policyname from pg_policies where schemaname = 'public' and tablename = t loop
      execute format('drop policy %I on public.%I', p, t);
    end loop;
    execute format('alter table public.%I set schema learning_archive', t);
    execute format('revoke all on table learning_archive.%I from public, anon, authenticated', t);
  end loop;
end $$;
drop trigger if exists theory_sheets_set_updated_at on learning_archive.theory_sheets;
drop trigger if exists learning_tracks_set_updated_at on learning_archive.learning_tracks;
drop trigger if exists user_track_step_progress_set_updated_at on learning_archive.user_track_step_progress;
commit;
notify pgrst, 'reload schema';
