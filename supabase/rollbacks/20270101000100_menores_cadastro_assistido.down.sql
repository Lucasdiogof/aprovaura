-- ROLLBACK de 20270101000100_menores_cadastro_assistido (1.3.1). Testado em container (tool/qa/migration_rehearsal.py):
-- aplica -> desfaz -> compara o catálogo com o estado anterior (funções, grants, triggers, constraints) e os dados preservados.
-- ORDEM: desfazer ANTES 20270102000100 e 20270101000200 (esta migration é a base das duas); esta guarda recusa se ainda existirem.
-- Restaura, com o corpo EXATO que estava em produção antes (20261230000102 / 20261211000300 / 20261213000100 e anteriores):
--   app_pre_request (gate de conteúdo 20261230000102, sem bloco de idade), maybe_grant_trial, get_my_access, set_study_sharing,
--   get_study_sharing, _student_shares e o trigger append-only de study_sharing_consents (forbid_mutation).
-- ATENÇÃO (perda de dados): apaga datas de nascimento, autorizações/pedidos do responsável e o limitador de abuso criados DEPOIS da
-- migration. Faça o backup lógico antes (tool/qa/backup_131.py). study_sharing_*, user_age_declarations e guardian_consent_requests
-- (modelo anterior) não são tocadas.
do $$ begin
  if to_regprocedure('essay_ai_gate(uuid)') is not null or to_regclass('public.essay_correction_reports') is not null then
    raise exception 'desfaça 20270102000100 antes de 20270101000100';
  end if;
  if exists (select 1 from pg_proc where proname = 'authorize_adult_sharing' and prosrc like '%user_birth%') then
    raise exception 'desfaça 20270101000200 antes de 20270101000100';
  end if;
end $$;

-- 1. Funções anteriores (antes de remover as que elas deixam de usar) ----------------------------------------------------------
CREATE OR REPLACE FUNCTION public.app_pre_request()
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
  -- Compatibilidade com apps antigos (sem x-aura-client), agora LIMITADA: o cabecalho continua sendo so declarativo,
  -- entao a excecao exige identidade (JWT) de conta anterior ao marco E janela legacy_grace_until ainda aberta.
  -- Anonimo e contas novas nunca sao isentos; passada a janela, omitir o cabecalho nao da mais acesso.
  if v_uid is not null
     and coalesce(current_setting('request.headers', true), '') <> ''
     and coalesce(current_setting('request.headers', true)::json->>'x-aura-client', '') = ''
     and (select legacy_client_policy = 'allow' and legacy_grace_until > now() from commercial_config)
     and exists (select 1 from auth.users u, commercial_config c where u.id = v_uid and u.created_at < c.launch_marker) then
    return;
  end if;
  -- Erro estruturado (app novo mapeia o SQLSTATE PT402; app antigo/terceiros leem details): codigo, versao minima e lojas.
  raise sqlstate 'PT402' using message = 'premium_required',
    detail = '{"code":"premium_required","action":"update_or_subscribe","min_client":"1.3.0","update_url":{"android":"https://play.google.com/store/apps/details?id=com.lucasdiogof.aprovaura","ios":"https://apps.apple.com/br/app/aprovaura/id6817047910"}}',
    hint = 'Premium required. Update the Aprovaura app to the latest version to subscribe or restore your purchase.';
end $function$;

CREATE OR REPLACE FUNCTION public.maybe_grant_trial(p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
declare v_cfg commercial_config%rowtype; u record; v_ver timestamptz; v_end timestamptz; v_hashes text[]; v_key text;
begin
  select * into v_cfg from commercial_config;
  if v_cfg.launch_marker is null then return; end if;
  if social_signup_pending(p_user) then return; end if;   -- cadastro social incompleto não ganha teste
  select id, email, created_at into u from auth.users where id = p_user;
  if not found then return; end if;
  v_hashes := _trial_identity_hashes(p_user);
  if u.email is null and cardinality(v_hashes) = 0 then return; end if;
  select verified_at into v_ver from email_verifications
   where user_id = p_user and method in ('otp', 'google', 'apple');
  if v_ver is null then return; end if;
  if u.created_at < v_cfg.launch_marker then return; end if;
  if is_admin(p_user) or partner_user_active(p_user) then return; end if;
  perform pg_advisory_xact_lock(hashtextextended('trial:' || p_user::text, 0));
  if cardinality(v_hashes) > 0 and exists (select 1 from trial_identity_grants where identity_hash = any (v_hashes)) then
    return;
  end if;
  v_key := coalesce(u.email, v_hashes[1]);
  v_end := v_ver + make_interval(hours => v_cfg.trial_hours);
  insert into trial_grants (user_id, email_fingerprint, ends_at)
  values (p_user, email_fingerprint(v_key), v_end) on conflict do nothing;
  if found then
    insert into entitlements (user_id, source, state, starts_at, ends_at, note)
    values (p_user, 'trial', 'active', v_ver, v_end, 'auto') on conflict do nothing;
    insert into trial_identity_grants (identity_hash) select unnest(v_hashes) on conflict do nothing;
  end if;
end $function$;

CREATE OR REPLACE FUNCTION public.get_my_access()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid(); v_cfg commercial_config%rowtype; v_acc jsonb;
  v_enforced boolean; v_allowed boolean; v_staff boolean; v_until timestamptz;
  v_exp timestamptz; v_token text; v_now timestamptz := now();
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  select * into v_cfg from commercial_config;
  perform _apply_signup_referral(v_uid);
  perform _apply_signup_legal(v_uid);
  perform maybe_grant_trial(v_uid);
  v_acc := compute_access(v_uid);
  v_enforced := v_cfg.enforcement_enabled and not v_cfg.emergency_disable;
  v_allowed := (not v_enforced) or (v_acc->>'has_access')::boolean;
  v_staff := (v_acc->'roles'->>'admin')::boolean or (v_acc->'roles'->>'partner')::boolean;
  v_until := nullif(v_acc->>'access_until', '')::timestamptz;
  -- Sem o modelo ligado a autorização é curta (24h): uma permissão antiga e
  -- permissiva não sobrevive à ativação por mais que isso.
  v_exp := case
    when not v_enforced then v_now + interval '24 hours'
    else least(coalesce(v_until, 'infinity'::timestamptz),
               v_now + make_interval(hours => case when v_staff
                 then v_cfg.offline_ttl_hours_staff else v_cfg.offline_ttl_hours_user end))
  end;
  if v_allowed and not must_verify_email(v_uid) then
    v_token := sign_access_token(jsonb_build_object(
      'v', 1, 'sub', v_uid, 'iat', floor(extract(epoch from v_now))::bigint,
      'exp', floor(extract(epoch from v_exp))::bigint, 'enforced', v_enforced,
      'allowed', true, 'roles', v_acc->'roles',
      'sources', (select coalesce(jsonb_agg(s->>'source'), '[]'::jsonb) from jsonb_array_elements(v_acc->'sources') s)));
  end if;
  return jsonb_build_object(
    'server_time', v_now, 'enforced', v_enforced, 'allowed', v_allowed,
    'has_access', v_acc->'has_access', 'roles', v_acc->'roles', 'sources', v_acc->'sources',
    'access_until', v_acc->'access_until', 'indefinite', v_acc->'indefinite',
    'email_verified', email_is_verified(v_uid), 'must_verify_email', must_verify_email(v_uid),
    'min_version', jsonb_build_object('android', v_cfg.min_version_android,
      'ios', v_cfg.min_version_ios, 'web', v_cfg.min_version_web),
    'offline_grant', v_token);
end $function$;

CREATE OR REPLACE FUNCTION public._student_shares(p_student uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce((select granted from study_sharing_consents where user_id = p_student order by id desc limit 1), false)
     and coalesce((select status = 'verified' from study_sharing_eligibility where user_id = p_student), false)
     and coalesce((select age_band = 'adult' or e.method = 'guardian_consent'
                     from user_age_declarations a, study_sharing_eligibility e
                    where a.user_id = p_student and e.user_id = p_student), true);
$function$;

CREATE OR REPLACE FUNCTION public.get_study_sharing()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce((select jsonb_build_object('granted', c.granted, 'version', c.consent_version,
      'declared_minor', c.declared_minor, 'guardian_consent', c.guardian_consent, 'recorded_at', c.recorded_at,
      'eligible', coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false))
    from study_sharing_consents c where c.user_id = auth.uid() order by c.id desc limit 1),
    jsonb_build_object('granted', false,
      'eligible', coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false)))
  where auth.uid() is not null;
$function$;

CREATE OR REPLACE FUNCTION public.set_study_sharing(p_granted boolean, p_version text, p_declared_minor boolean DEFAULT false, p_guardian_consent boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_granted and not coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false) then
    raise exception 'sharing requires verified eligibility' using errcode = 'P0051';
  end if;
  if p_granted and exists (select 1 from user_age_declarations a join study_sharing_eligibility e on e.user_id = a.user_id
      where a.user_id = auth.uid() and a.age_band <> 'adult' and e.method <> 'guardian_consent') then
    raise exception 'sharing for a declared minor requires verified guardian authorization' using errcode = 'P0051';
  end if;
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
  values (auth.uid(), p_granted, left(p_version, 40),
          coalesce((select age_band <> 'adult' from user_age_declarations where user_id = auth.uid()), false),
          -- Menor: a autorização do responsável é a elegibilidade verificada com método guardian_consent (validada acima);
          -- sem registrá-la o CHECK minor_needs_guardian recusava todo consentimento de menor (23514).
          coalesce((select e.method = 'guardian_consent' from study_sharing_eligibility e where e.user_id = auth.uid()), false)
            and coalesce((select age_band <> 'adult' from user_age_declarations where user_id = auth.uid()), false));
end $function$;

select app_grant_functions(array['maybe_grant_trial'], array[]::text[]);
select app_grant_functions(array['get_my_access', 'set_study_sharing', 'get_study_sharing'], array['authenticated']);
select app_grant_functions(array['app_pre_request'], array['anon', 'authenticated']);

-- 2. Trigger append-only original ------------------------------------------------------------------------------------------------
drop trigger if exists study_sharing_consents_immutable on study_sharing_consents;
create trigger study_sharing_consents_immutable before update or delete on study_sharing_consents
  for each row execute function forbid_mutation();
drop function if exists _sharing_consents_guard();

-- 3. Objetos novos ----------------------------------------------------------------------------------------------------------------
drop function if exists guardian_public_check(text, text);
drop function if exists guardian_cancel_request(text);
drop function if exists guardian_email_for(text);
drop function if exists guardian_account_for_delete(text);
drop function if exists guardian_set_scope(text, text, boolean, text);
drop function if exists guardian_decide(text, boolean, boolean, boolean, text, boolean);
drop function if exists guardian_status(text);
drop function if exists guardian_create_request(uuid, text, boolean, text);
drop function if exists get_my_age_status();
drop function if exists set_my_birth_date(date);
drop function if exists admin_set_age_policy(jsonb);
drop function if exists _guardian_req(text);
drop function if exists _guardian_rate_hit(text, text, integer, interval);
drop function if exists _guardian_hash(text);
drop function if exists _age_blocked(uuid);
drop function if exists _share_eligible(uuid);
drop function if exists _guardian_scope_ok(uuid, text);
drop function if exists _age_years(date);
drop table if exists guardian_rate_events;
drop table if exists guardian_grants;
drop function if exists _guardian_grants_no_update();
drop table if exists guardian_requests;
drop table if exists user_birth;
drop table if exists age_policy;
notify pgrst, 'reload schema';
