create or replace function on_auth_email_confirmed() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  begin
    if new.confirmation_sent_at is not null then
      insert into email_verifications (user_id, verified_at, method)
      values (new.id, new.email_confirmed_at, 'otp') on conflict (user_id) do nothing;
    end if;
  exception when others then
    return new;
  end;
  begin perform _apply_signup_referral(new.id); exception when others then null; end;
  begin perform _apply_signup_legal(new.id); exception when others then null; end;
  begin perform maybe_grant_trial(new.id); exception when others then null; end;
  return new;
end $$;
