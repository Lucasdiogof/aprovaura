-- Etapa 02 / B: privilegio minimo em funcoes SECURITY DEFINER/trigger.
-- 1) Funcoes de trigger nunca sao chamadas pela API: sem EXECUTE para PUBLIC/anon/authenticated.
-- 2) Funcoes que exigem auth.uid() nao precisam de anon nem de PUBLIC: apenas authenticated + service_role.
-- Mantidos com anon (fluxo pre-login ou gate): app_pre_request, content_access_ok, get_public_app_config,
-- is_username_available, list/search_active_partners, resolve_referral_code, discard_unconfirmed_signup.
do $$ declare r record; begin
  for r in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.prorettype = 'trigger'::regtype loop
    execute format('revoke execute on function %s from public, anon, authenticated', r.sig);
  end loop;
  for r in select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.proname in ('abandon_mock_exam','answer_mock_exam_item','award_quiz_xp',
             'complete_essay_evaluation','create_mock_exam','delete_essay_draft','fail_essay_evaluation','finish_mock_exam',
             'get_or_refresh_user_streak','mark_streak_break_seen','register_activity_completion','register_question_answered',
             'register_region_found','save_essay_draft','set_mock_exam_position','start_essay_evaluation','submit_essay_draft',
             'essay_daily_evaluation_limit') loop
    execute format('revoke execute on function %s from public, anon', r.sig);
    execute format('grant execute on function %s to authenticated, service_role', r.sig);
  end loop;
end $$;
notify pgrst, 'reload schema';
