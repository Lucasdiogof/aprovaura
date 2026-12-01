-- Defeito achado na homologação pela UI (01/12/2026): professor convidado pelo admin (admin-provision-partner) criava a senha
-- pelo botão do e-mail e entrava, mas NUNCA mais conseguia entrar com e-mail/senha: com email_verification_required = true o
-- servidor responde 'email_unverified' (PT403), o app sai da conta e volta ao /login, em ciclo. Causa: a conta nasce com
-- email_confirm=false e é confirmada pelo link de RECUPERAÇÃO (recovery_sent_at preenchido, confirmation_sent_at nulo), e o
-- gatilho on_auth_email_confirmed só gravava a prova de posse do e-mail quando confirmation_sent_at não era nulo.
-- Correção: clicar no link enviado ao e-mail (recuperação) também é prova real de posse. O autoconfirm continua sem prova
-- (ele não envia nenhum e-mail: nem confirmation_sent_at nem recovery_sent_at). Não altera dados existentes.
-- Rollback: supabase/rollbacks/20261231000300_invite_email_proof.down.sql
create or replace function on_auth_email_confirmed() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  begin
    if new.confirmation_sent_at is not null or new.recovery_sent_at is not null then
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
