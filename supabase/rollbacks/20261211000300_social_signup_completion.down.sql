-- Desfaz 20261211000300: volta ao comportamento anterior (sem pendência de cadastro social).
-- Não restaura nada de auth; contas já concluídas ou pendentes simplesmente deixam de ser tratadas como pendentes.
create or replace function on_auth_social_identity_created() returns trigger
language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare v_acct_email text; v_idn_email text; v_only boolean; v_verified boolean;
begin
  if new.provider not in ('google', 'apple') then return new; end if;
  v_only := (select count(*) from auth.identities where user_id = new.user_id) = 1;
  begin
    -- Verdade vem do GoTrue (identity_data), nunca de user_metadata. Aceita boolean ou texto.
    v_verified := lower(coalesce(new.identity_data ->> 'email_verified', 'false')) in ('true', 't', '1');
    select lower(email) into v_acct_email from auth.users where id = new.user_id;
    v_idn_email := lower(nullif(new.identity_data ->> 'email', ''));
    -- Prova de posse do e-mail DA CONTA: só se este provedor é a origem do e-mail da conta (identidade única,
    -- ou o mesmo endereço). Conectar um e-mail diferente a uma conta existente não prova o e-mail da conta.
    if v_verified and (v_only or v_idn_email = v_acct_email) then
      insert into email_verifications (user_id, verified_at, method, note)
      values (new.user_id, now(), new.provider,
              case when v_idn_email like '%@privaterelay.appleid.com' or v_idn_email like '%@private.icloud.com'
                   then 'apple private relay' end)
      on conflict (user_id) do nothing;
    end if;
  exception when others then
    return new; -- nunca derruba o login
  end;
  -- Só a conta social NOVA (esta é a única identidade) recebe o teste aqui; vincular a conta existente nunca concede.
  if v_only then
    begin perform maybe_grant_trial(new.user_id); exception when others then null; end;
  end if;
  -- Quem já consumiu teste (qualquer chave) passa a "queimar" também este identificador: vincular ou recriar não reabre o teste.
  begin
    if exists (select 1 from trial_grants where user_id = new.user_id) then
      insert into trial_identity_grants (identity_hash) values (_trial_identity_hash(new.provider, new.provider_id))
      on conflict do nothing;
    end if;
  exception when others then null;
  end;
  return new;
end $$;

create or replace function maybe_grant_trial(p_user uuid) returns void
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare v_cfg commercial_config%rowtype; u record; v_ver timestamptz; v_end timestamptz; v_hashes text[]; v_key text;
begin
  select * into v_cfg from commercial_config;
  if v_cfg.launch_marker is null then return; end if;
  select id, email, created_at into u from auth.users where id = p_user;
  if not found then return; end if;
  v_hashes := _trial_identity_hashes(p_user);
  if u.email is null and cardinality(v_hashes) = 0 then return; end if;
  -- Sem prova real de posse (código, atestado ou provedor verificado) não há teste.
  select verified_at into v_ver from email_verifications
   where user_id = p_user and method in ('otp', 'google', 'apple');
  if v_ver is null then return; end if;
  if u.created_at < v_cfg.launch_marker then return; end if;        -- usuário existente
  if is_admin(p_user) or partner_user_active(p_user) then return; end if;
  perform pg_advisory_xact_lock(hashtextextended('trial:' || p_user::text, 0));
  -- Identidade (Google/Apple) que já consumiu teste, em qualquer conta, nunca ganha outro.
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
end $$;

create or replace function app_pre_request() returns void
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_path text; v_role text := current_setting('role', true); v_uid uuid;
begin
  if v_role is null or v_role not in ('anon', 'authenticated') then return; end if;
  if not commercial_enforced()
     and not coalesce((select email_verification_required from commercial_config), false) then
    return;
  end if;
  v_path := coalesce(current_setting('request.path', true), '');
  if v_path in ('', '/', '/profiles', '/rpc/is_username_available', '/rpc/get_my_access',
      '/rpc/get_public_app_config', '/rpc/list_active_partners', '/rpc/search_active_partners',
      '/rpc/link_partner', '/rpc/get_my_partner', '/rpc/request_partner_change',
      '/rpc/get_my_partner_profile', '/rpc/get_legal_status', '/rpc/record_legal_acceptance',
      '/rpc/get_study_sharing', '/rpc/set_study_sharing', '/rpc/discard_unconfirmed_signup',
      '/rpc/resolve_referral_code', '/rpc/touch_activity',
      '/rpc/get_purchase_config', '/rpc/get_my_subscription',
      '/rpc/get_my_access_context', '/rpc/get_my_payment_history',
      '/rpc/get_my_legal_history', '/rpc/get_my_age_band', '/rpc/set_my_age_band')
     or v_path like '/rpc/admin\_%' or v_path like '/rpc/partner\_%' then
    return;
  end if;
  v_uid := auth.uid();
  if v_uid is not null and must_verify_email(v_uid) then
    raise sqlstate 'PT403' using message = 'email_unverified',
      hint = 'Confirm your e-mail with the 6-digit code.';
  end if;
  if v_path = '/rpc/get_purchase_account_token' then return; end if;
  if not commercial_enforced() then return; end if;
  if v_uid is not null and access_allowed(v_uid) then return; end if;
  raise sqlstate 'PT402' using message = 'premium_required',
    hint = 'An active Premium entitlement is required.';
end $$;

drop function if exists complete_social_signup(text, text, text, jsonb, uuid, text);
drop function if exists get_social_signup();
drop function if exists social_signup_pending(uuid);
drop table if exists social_signups;
notify pgrst, 'reload schema';
