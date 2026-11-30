-- Desfaz 20261211000100_social_login.sql. maybe_grant_trial volta ao corpo de 20261125000100 (só prova 'otp').
-- ATENÇÃO: apagar email_verifications/trial_identity_grants de provedores sociais não revoga trials já concedidos
-- (entitlements/trial_grants ficam); contas sociais sem prova passam a depender de verificação por código.
drop trigger if exists on_auth_social_identity_created_trg on auth.identities;
drop trigger if exists guard_social_identity_link_trg on auth.identities;
drop function if exists on_auth_social_identity_created();
drop function if exists guard_social_identity_link();
drop function if exists purge_trial_identity_grants(interval);
drop function if exists _trial_identity_hashes(uuid);
drop function if exists _trial_identity_hash(text, text);
create or replace function maybe_grant_trial(p_user uuid) returns void
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare v_cfg commercial_config%rowtype; u record; v_ver timestamptz; v_end timestamptz;
begin
  select * into v_cfg from commercial_config;
  if v_cfg.launch_marker is null then return; end if;
  select id, email, created_at into u from auth.users where id = p_user;
  if not found or u.email is null then return; end if;
  select verified_at into v_ver from email_verifications where user_id = p_user and method = 'otp';
  if v_ver is null then return; end if;
  if u.created_at < v_cfg.launch_marker then return; end if;
  if is_admin(p_user) or partner_user_active(p_user) then return; end if;
  perform pg_advisory_xact_lock(hashtextextended('trial:' || p_user::text, 0));
  v_end := v_ver + make_interval(hours => v_cfg.trial_hours);
  insert into trial_grants (user_id, email_fingerprint, ends_at)
  values (p_user, email_fingerprint(u.email), v_end) on conflict do nothing;
  if found then
    insert into entitlements (user_id, source, state, starts_at, ends_at, note)
    values (p_user, 'trial', 'active', v_ver, v_end, 'auto') on conflict do nothing;
  end if;
end $$;
drop table if exists trial_identity_grants;
delete from email_verifications where method in ('google', 'apple');
alter table email_verifications drop constraint if exists email_verifications_method_check;
alter table email_verifications add constraint email_verifications_method_check check (method in ('otp', 'owner_attested'));
select app_grant_functions(array['maybe_grant_trial'], array[]::text[]);

-- Restaura o gatilho de prova de 20261125000100 (volta a tratar autoconfirm como prova: só use junto com autoconfirm desligado).
create or replace function on_auth_email_confirmed() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  begin
    insert into email_verifications (user_id, verified_at, method)
    values (new.id, new.email_confirmed_at, 'otp') on conflict (user_id) do nothing;
  exception when others then
    return new;
  end;
  begin perform _apply_signup_referral(new.id); exception when others then null; end;
  begin perform _apply_signup_legal(new.id); exception when others then null; end;
  begin perform maybe_grant_trial(new.id); exception when others then null; end;
  return new;
end $$;
