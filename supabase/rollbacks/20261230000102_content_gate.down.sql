-- Rollback de 20261230000102 (um comando: psql -f). Restaura policies publicas, view anterior e hook com a excecao original.
create or replace function app_pre_request() returns void
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_path text; v_role text := current_setting('role', true); v_uid uuid;
begin
  if v_role is null or v_role not in ('anon', 'authenticated') then return; end if;
  v_path := coalesce(current_setting('request.path', true), '');
  v_uid := auth.uid();
  if v_uid is not null and v_path not in ('', '/', '/profiles', '/rpc/is_username_available', '/rpc/get_my_access',
      '/rpc/get_public_app_config', '/rpc/list_active_partners', '/rpc/search_active_partners',
      '/rpc/resolve_referral_code', '/rpc/link_partner', '/rpc/get_my_partner',
      '/rpc/get_legal_status', '/rpc/record_legal_acceptance',
      '/rpc/get_social_signup', '/rpc/complete_social_signup', '/rpc/get_my_access_context', '/rpc/touch_activity')
     and social_signup_pending(v_uid) then
    raise sqlstate 'PT403' using message = 'signup_incomplete',
      hint = 'Finish the sign-up: name, username and terms.';
  end if;
  if not commercial_enforced()
     and not coalesce((select email_verification_required from commercial_config), false) then
    return;
  end if;
  if v_path in ('', '/', '/profiles', '/rpc/is_username_available', '/rpc/get_my_access',
      '/rpc/get_public_app_config', '/rpc/list_active_partners', '/rpc/search_active_partners',
      '/rpc/link_partner', '/rpc/get_my_partner', '/rpc/request_partner_change',
      '/rpc/get_my_partner_profile', '/rpc/get_legal_status', '/rpc/record_legal_acceptance',
      '/rpc/get_study_sharing', '/rpc/set_study_sharing', '/rpc/discard_unconfirmed_signup',
      '/rpc/resolve_referral_code', '/rpc/touch_activity',
      '/rpc/get_purchase_config', '/rpc/get_my_subscription',
      '/rpc/get_my_access_context', '/rpc/get_my_payment_history',
      '/rpc/get_my_legal_history', '/rpc/get_my_age_band', '/rpc/set_my_age_band',
      '/rpc/get_social_signup', '/rpc/complete_social_signup')
     or v_path like '/rpc/admin\_%' or v_path like '/rpc/partner\_%' then
    return;
  end if;
  if v_uid is not null and must_verify_email(v_uid) then
    raise sqlstate 'PT403' using message = 'email_unverified',
      hint = 'Confirm your e-mail with the 6-digit code.';
  end if;
  if v_path = '/rpc/get_purchase_account_token' then return; end if;
  if not commercial_enforced() then return; end if;
  if v_uid is not null and access_allowed(v_uid) then return; end if;
  -- Apps anteriores à 1.3.0 não enviam x-aura-client e não têm paywall: com a política 'allow' seguem abertos.
  if coalesce(current_setting('request.headers', true), '') <> ''
     and coalesce(current_setting('request.headers', true)::json->>'x-aura-client', '') = ''
     and (select legacy_client_policy from commercial_config) = 'allow' then
    return;
  end if;
  raise sqlstate 'PT402' using message = 'premium_required',
    hint = 'An active Premium entitlement is required.';
end $$;

select app_grant_functions(array['app_pre_request'], array['anon', 'authenticated']);
do $$ declare r record; begin
  for r in select * from (values
    ('questions','questions are publicly readable'),('question_translations','question translations are publicly readable'),
    ('question_categories','question categories are publicly readable'),('dossiers','dossiers are publicly readable'),
    ('dossier_translations','dossier translations are publicly readable'),('dossier_questions','dossier questions are publicly readable'),
    ('dossier_question_translations','dossier question translations are publicly readable'),
    ('essay_themes','essay themes are publicly readable'),('essay_theme_translations','essay theme translations are publicly readable')) v(t, p) loop
    execute format('drop policy if exists %I on public.%I', r.t || '_premium_read', r.t);
    execute format('drop policy if exists %I on public.%I', r.p, r.t);
    execute format('create policy %I on public.%I for select using (true)', r.p, r.t);
  end loop;
end $$;
create or replace view servable_questions as
select q.* from questions q
where not exists (select 1 from question_provenance p where p.question_id = q.id
    and (p.review_state in ('em_revisao', 'aposentada') or (p.expires_at is not null and p.expires_at < current_date)))
and not exists (select 1 from question_quality_flags f where f.question_id = q.id and f.estado = 'quarentena');
grant select on servable_questions to anon, authenticated, service_role;
drop function if exists content_access_ok();
notify pgrst, 'reload schema';
