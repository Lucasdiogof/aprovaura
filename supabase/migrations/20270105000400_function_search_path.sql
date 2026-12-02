-- Etapa 02 / C: search_path fixo (public, pg_temp) nas funcoes que o Advisor apontou como mutaveis.
-- Todas sao SECURITY INVOKER, nenhuma usa objetos de extensoes; assinaturas e corpo nao mudam.
do $$ declare r record; begin
  for r in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.proname in (
  '_essay_ai_day',
  'catalog_children',
  'catalog_children_with_difficulty',
  'catalog_node_progress',
  'catalog_node_progress_by_category',
  'content_category_subjects',
  'essay_award_amount',
  'essay_evaluation_stale_after',
  'essay_min_word_count',
  'essay_word_count',
  'get_active_mock_exam',
  'get_catalog_questions',
  'get_daily_question_count',
  'get_dossier_questions',
  'get_dossiers',
  'get_essay_quota',
  'get_essay_submission',
  'get_essay_theme',
  'get_favorite_questions_for_node',
  'get_mock_exam_availability',
  'get_mock_exam_items',
  'get_mock_exam_result',
  'get_mock_exam_summary',
  'get_profile_stats',
  'get_quick_practice_questions',
  'get_wrong_questions_for_node',
  'list_essay_attempts',
  'list_essay_themes_for_user',
  'list_favorite_topics',
  'list_pending_error_topics',
  'my_subject_activity',
  'question_in_category',
  'set_profiles_updated_at',
  'set_user_streaks_updated_at') and p.proconfig is null loop
    execute format('alter function %s set search_path = public, pg_temp', r.sig);
  end loop;
end $$;
