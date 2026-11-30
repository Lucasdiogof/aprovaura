-- Login social: AUTENTICAR não é CADASTRAR. Conta criada só por Google/Apple nasce "pendente" no servidor e só deixa
-- de ser pendente depois de nome, usuário, faixa etária, aceite dos termos/privacidade vigentes (e, opcional, professor).
-- A verdade fica no banco (sobrevive a refresh, fechar o app, trocar de aparelho ou novo login); o app só mostra a tela.
-- Contas existentes e contas e-mail/senha não têm linha aqui: nada muda para elas.

create table if not exists social_signups (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  completed_at timestamptz
);
select app_lock_tables(array['social_signups']);

create or replace function social_signup_pending(p_user uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (select 1 from social_signups where user_id = p_user and completed_at is null);
$$;

-- 1. Conta social NOVA (identidade única) nasce pendente; o teste grátis só vem depois de concluir -----------------
create or replace function on_auth_social_identity_created() returns trigger
language plpgsql security definer set search_path = public, auth, pg_temp as $$
declare v_acct_email text; v_idn_email text; v_only boolean; v_verified boolean;
begin
  if new.provider not in ('google', 'apple') then return new; end if;
  v_only := (select count(*) from auth.identities where user_id = new.user_id) = 1;
  if v_only then
    begin
      insert into social_signups (user_id) values (new.user_id) on conflict do nothing;
    exception when others then null;
    end;
  end if;
  begin
    v_verified := lower(coalesce(new.identity_data ->> 'email_verified', 'false')) in ('true', 't', '1');
    select lower(email) into v_acct_email from auth.users where id = new.user_id;
    v_idn_email := lower(nullif(new.identity_data ->> 'email', ''));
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
  if v_only then
    begin perform maybe_grant_trial(new.user_id); exception when others then null; end;
  end if;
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
end $$;

-- 2. O que falta para concluir (leitura) ----------------------------------------------------------------------------
create or replace function get_social_signup() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_p record; v_missing text[] := '{}';
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if not social_signup_pending(v_uid) then
    return jsonb_build_object('pending', false, 'missing', '[]'::jsonb);
  end if;
  select name, username into v_p from profiles where id = v_uid;
  if coalesce(btrim(v_p.name), '') = '' then v_missing := array_append(v_missing, 'name'); end if;
  if coalesce(v_p.username, '') = '' then v_missing := array_append(v_missing, 'username'); end if;
  if not exists (select 1 from user_age_declarations where user_id = v_uid) then v_missing := array_append(v_missing, 'age_band'); end if;
  if exists (select 1 from legal_documents d where d.is_current and not exists (
      select 1 from legal_acceptances a where a.user_id = v_uid and a.kind = d.kind and a.version = d.version)) then
    v_missing := array_append(v_missing, 'legal');
  end if;
  return jsonb_build_object('pending', true, 'missing', to_jsonb(v_missing));
end $$;

-- 3. Concluir (tudo ou nada; o servidor revalida tudo, a interface não é a proteção) --------------------------------
create or replace function complete_social_signup(
  p_name text, p_username text, p_age_band text, p_legal jsonb default '{}'::jsonb,
  p_referral_partner uuid default null, p_referral_code text default null
) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_name text := btrim(coalesce(p_name, '')); v_user text := btrim(coalesce(p_username, '')); dd record; v_pid uuid;
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if not social_signup_pending(v_uid) then return; end if;   -- idempotente
  if v_name = '' or length(v_name) > 80 then raise exception 'name required' using errcode = 'P0060'; end if;
  if v_user = '' then raise exception 'username required' using errcode = 'P0061'; end if;
  if p_age_band is null or p_age_band not in ('under_13', '13_15', '16_17', 'adult') then
    raise exception 'age band required' using errcode = 'P0053';
  end if;
  if p_legal is null or jsonb_typeof(p_legal) <> 'object' then p_legal := '{}'::jsonb; end if;
  -- Aceite só da versão VIGENTE (como no cadastro por e-mail); falta de qualquer documento recusa tudo.
  for dd in select kind, version from legal_documents where is_current loop
    if p_legal ->> dd.kind = dd.version then
      insert into legal_acceptances (user_id, kind, version, source) values (v_uid, dd.kind, dd.version, 'signup')
      on conflict do nothing;
    end if;
  end loop;
  if exists (select 1 from legal_documents d where d.is_current and not exists (
      select 1 from legal_acceptances a where a.user_id = v_uid and a.kind = d.kind and a.version = d.version)) then
    raise exception 'legal acceptance required' using errcode = 'P0062';
  end if;
  -- Usuário duplicado estoura 23505 no índice de profiles (a transação inteira volta).
  update profiles set name = v_name, username = v_user where id = v_uid;
  insert into user_age_declarations (user_id, age_band, source) values (v_uid, p_age_band, 'signup')
  on conflict (user_id) do update set age_band = excluded.age_band, declared_at = now();
  -- Professor é opcional; inválido/inativo nunca bloqueia (mesma regra do cadastro por e-mail).
  v_pid := p_referral_partner;
  if v_pid is null and nullif(btrim(p_referral_code), '') is not null then
    select id into v_pid from partners where referral_code = upper(btrim(p_referral_code));
  end if;
  if v_pid is not null then
    begin perform _link_once(v_uid, v_pid, 'signup'); exception when others then null; end;
  end if;
  update social_signups set completed_at = now() where user_id = v_uid;
  begin perform maybe_grant_trial(v_uid); exception when others then null; end;
end $$;

-- 4. Portão do servidor: conta social pendente só alcança o que o cadastro precisa -----------------------------------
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
      '/rpc/get_legal_status', '/rpc/record_legal_acceptance', '/rpc/get_my_age_band', '/rpc/set_my_age_band',
      '/rpc/get_social_signup', '/rpc/complete_social_signup', '/rpc/get_my_access_context', '/rpc/touch_activity')
     and social_signup_pending(v_uid) then
    raise sqlstate 'PT403' using message = 'signup_incomplete',
      hint = 'Finish the sign-up: name, username, age range and terms.';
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
  raise sqlstate 'PT402' using message = 'premium_required',
    hint = 'An active Premium entitlement is required.';
end $$;

-- 5. Contas sociais que já existem sem cadastro concluído (nome e usuário vazios) ficam pendentes ---------------------
insert into social_signups (user_id)
select p.id from profiles p
 where (coalesce(btrim(p.name), '') = '' or p.username is null)
   and exists (select 1 from auth.identities i where i.user_id = p.id and i.provider in ('google', 'apple'))
   and not exists (select 1 from auth.identities i where i.user_id = p.id and i.provider = 'email')
on conflict do nothing;

select app_grant_functions(array['social_signup_pending', 'on_auth_social_identity_created', 'maybe_grant_trial'], array[]::text[]);
select app_grant_functions(array['get_social_signup', 'complete_social_signup'], array['authenticated']);
select app_grant_functions(array['app_pre_request'], array['anon', 'authenticated']);
notify pgrst, 'reload schema';
