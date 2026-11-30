-- Desfaz 20261211000100_social_login.sql (a função maybe_grant_trial volta a exigir só 'otp').
drop trigger if exists on_auth_social_user_created_trg on auth.users;
drop function if exists on_auth_social_user_created();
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
delete from email_verifications where method in ('google', 'apple', 'apple_relay');
alter table email_verifications drop constraint if exists email_verifications_method_check;
alter table email_verifications add constraint email_verifications_method_check check (method in ('otp', 'owner_attested'));
drop trigger if exists guard_social_identity_link_trg on auth.identities;
drop function if exists guard_social_identity_link();
