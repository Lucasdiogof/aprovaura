-- Restaura os grants anteriores (PUBLIC execute nas funcoes listadas; triggers voltam a PUBLIC).
do $$ declare r record; begin
  for r in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and (p.prorettype = 'trigger'::regtype or p.proname in ('abandon_mock_exam','answer_mock_exam_item','award_quiz_xp',
             'complete_essay_evaluation','create_mock_exam','delete_essay_draft','fail_essay_evaluation','finish_mock_exam',
             'get_or_refresh_user_streak','mark_streak_break_seen','register_activity_completion','register_question_answered',
             'register_region_found','save_essay_draft','set_mock_exam_position','start_essay_evaluation','submit_essay_draft',
             'essay_daily_evaluation_limit')) loop
    execute format('grant execute on function %s to public, anon, authenticated', r.sig);
  end loop;
end $$;
