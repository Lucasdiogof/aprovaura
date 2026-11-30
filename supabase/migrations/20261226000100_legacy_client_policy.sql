-- Apps antigos (sem paywall) x modelo comercial ligado.
-- O app 1.3.0+ envia o cabeçalho x-aura-client em toda chamada REST. Chamadas sem ele vêm de versões anteriores,
-- que não sabem mostrar o paywall e só exibiriam erros genéricos ao receber 402.
-- commercial_config.legacy_client_policy:
--   'allow' (padrão): versões antigas continuam com acesso enquanto o modelo estiver ligado (transição segura).
--   'block': versões antigas recebem 402 como as novas sem Premium (usar quando a base tiver migrado).
-- O cabeçalho é declarativo: omiti-lo de propósito só cai na política acima; enviá-lo nunca dá acesso.
alter table commercial_config add column if not exists legacy_client_policy text not null default 'allow';
do $$ begin
  alter table commercial_config add constraint commercial_config_legacy_client_policy_chk
    check (legacy_client_policy in ('allow', 'block'));
exception when duplicate_object then null; end $$;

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

create or replace function admin_update_commercial_config(p_patch jsonb) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_before jsonb; k text;
begin
  perform require_admin();
  for k in select jsonb_object_keys(p_patch) loop
    if k in ('min_version_android', 'min_version_ios', 'min_version_web')
       and nullif(p_patch->>k, '') is not null and (p_patch->>k) !~ '^\d+(\.\d+){0,2}$' then
      raise exception 'invalid version' using errcode = 'P0060';
    end if;
    if k = 'legacy_client_policy' and (p_patch->>k) not in ('allow', 'block') then
      raise exception 'invalid legacy_client_policy' using errcode = 'P0060';
    end if;
  end loop;
  select to_jsonb(c) into v_before from commercial_config c;
  update commercial_config set
    emergency_disable = coalesce((p_patch->>'emergency_disable')::boolean, emergency_disable),
    legacy_grace_until = case when p_patch ? 'legacy_grace_until'
      then nullif(p_patch->>'legacy_grace_until', '')::timestamptz else legacy_grace_until end,
    trial_hours = coalesce((p_patch->>'trial_hours')::integer, trial_hours),
    min_version_android = case when p_patch ? 'min_version_android'
      then nullif(p_patch->>'min_version_android', '') else min_version_android end,
    min_version_ios = case when p_patch ? 'min_version_ios'
      then nullif(p_patch->>'min_version_ios', '') else min_version_ios end,
    min_version_web = case when p_patch ? 'min_version_web'
      then nullif(p_patch->>'min_version_web', '') else min_version_web end,
    essay_daily_limit = coalesce((p_patch->>'essay_daily_limit')::integer, essay_daily_limit),
    offline_ttl_hours_user = coalesce((p_patch->>'offline_ttl_hours_user')::integer, offline_ttl_hours_user),
    offline_ttl_hours_staff = coalesce((p_patch->>'offline_ttl_hours_staff')::integer, offline_ttl_hours_staff),
    default_commission_bps = coalesce((p_patch->>'default_commission_bps')::integer, default_commission_bps),
    email_verification_required = coalesce((p_patch->>'email_verification_required')::boolean, email_verification_required),
    email_verification_since = case
      when coalesce((p_patch->>'email_verification_required')::boolean, false) then coalesce(email_verification_since, now())
      else email_verification_since end,
    legacy_verification_deadline = case when p_patch ? 'legacy_verification_deadline'
      then nullif(p_patch->>'legacy_verification_deadline', '')::timestamptz else legacy_verification_deadline end,
    legacy_client_policy = coalesce(p_patch->>'legacy_client_policy', legacy_client_policy),
    updated_at = now(), updated_by = auth.uid();
  perform audit_event('config.update', 'commercial_config', 'singleton', v_before,
    (select to_jsonb(c) from commercial_config c), null);
end $$;

notify pgrst, 'reload schema';
