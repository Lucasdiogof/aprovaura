-- !!! DESTRUTIVO E IRREVERSIVEL !!! Apaga o ARQUIVO de Teoria e Trilhas (schema learning_archive, criado pelo .down.sql):
-- fichas, trilhas, traducoes e todo o progresso/favoritos/matriculas dos alunos. NAO e rollback; o rollback e o .down.sql.
-- Use so depois de exportar/backup e com decisao explicita do dono. Nao toca no schema public (se a feature estiver ativa,
-- rode o .down.sql antes; este script recusa rodar se as tabelas ainda estiverem no public).
-- Para executar, na MESMA sessao/execucao, rode antes (de proposito nao esta neste arquivo):
--   set learning.confirm_destroy = 'APAGAR_TEORIA_E_TRILHAS';
-- Um unico bloco DO: sem a confirmacao nada e apagado, mesmo em editor que nao roda em transacao.
do $$
declare
  v_tables text[] := array['user_track_step_progress', 'user_track_enrollments', 'user_theory_favorites', 'user_theory_progress',
    'learning_track_step_translations', 'learning_track_step_sheets', 'learning_track_step_nodes', 'learning_track_steps',
    'learning_track_translations', 'learning_tracks', 'theory_sheet_translations', 'theory_sheet_categories', 'theory_sheets'];
  t text;
begin
  if current_setting('learning.confirm_destroy', true) is distinct from 'APAGAR_TEORIA_E_TRILHAS' then
    raise exception 'destroy recusado: falta set learning.confirm_destroy = ''APAGAR_TEORIA_E_TRILHAS'' (nada foi apagado)';
  end if;
  if exists (select 1 from unnest(v_tables) x where to_regclass('public.' || x) is not null) then
    raise exception 'destroy recusado: tabelas de Teoria/Trilhas ainda estao no public; rode o .down.sql antes (nada foi apagado)';
  end if;
  foreach t in array v_tables loop
    execute format('drop table if exists learning_archive.%I', t);
  end loop;
  drop schema if exists learning_archive;
  raise notice 'learning_archive apagado';
end $$;
