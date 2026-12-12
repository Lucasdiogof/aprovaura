-- Reverte 20270111000100 (aplicar ANTES o rollback de 20270111000200, que le estas tabelas).
drop trigger if exists catalog_stats_q_ins on public.questions;
drop trigger if exists catalog_stats_q_del on public.questions;
drop trigger if exists catalog_stats_q_upd on public.questions;
drop trigger if exists catalog_stats_qc_ins on public.question_categories;
drop trigger if exists catalog_stats_qc_del on public.question_categories;
drop trigger if exists catalog_stats_qc_upd on public.question_categories;
drop trigger if exists catalog_stats_pv_ins on public.question_provenance;
drop trigger if exists catalog_stats_pv_del on public.question_provenance;
drop trigger if exists catalog_stats_pv_upd on public.question_provenance;
drop trigger if exists catalog_stats_fl_ins on public.question_quality_flags;
drop trigger if exists catalog_stats_fl_del on public.question_quality_flags;
drop trigger if exists catalog_stats_fl_upd on public.question_quality_flags;
drop trigger if exists catalog_stats_trunc on public.questions;
drop trigger if exists catalog_stats_trunc on public.question_categories;
drop trigger if exists catalog_stats_trunc on public.question_provenance;
drop trigger if exists catalog_stats_trunc on public.question_quality_flags;
drop trigger if exists catalog_stats_cn_upd on public.catalog_nodes;
drop trigger if exists catalog_stats_cn_del on public.catalog_nodes;
drop function if exists app_private.catalog_stats_trunc();
drop table if exists app_private.catalog_stats_dirty cascade;
drop function if exists public.catalog_stats_verify();
drop function if exists public.catalog_stats_heal(boolean);
drop function if exists public.catalog_stats_health();
drop function if exists app_private.catalog_stats_heal(boolean);
drop function if exists app_private.catalog_stats_rebuild_all();
drop function if exists app_private.catalog_stats_deferred();
drop function if exists app_private.catalog_stats_refresh_dirty();
drop function if exists app_private.catalog_stats_rebuild_subjects(text[]);
drop function if exists app_private.catalog_stats_rebuild_nodes(uuid[]);
drop function if exists app_private.catalog_stats_expected(uuid[]);
drop function if exists app_private.catalog_stats_q_ins(), app_private.catalog_stats_q_del(), app_private.catalog_stats_q_upd(),
  app_private.catalog_stats_qc_ins(), app_private.catalog_stats_qc_del(), app_private.catalog_stats_qc_upd(),
  app_private.catalog_stats_pv_ins(), app_private.catalog_stats_pv_del(), app_private.catalog_stats_pv_upd(),
  app_private.catalog_stats_fl_ins(), app_private.catalog_stats_fl_del(), app_private.catalog_stats_fl_upd(),
  app_private.catalog_stats_cn_upd(), app_private.catalog_stats_cn_del();
drop table if exists public.catalog_subject_question_stats;
drop table if exists public.catalog_node_question_stats;
drop table if exists public.catalog_stats_meta;
