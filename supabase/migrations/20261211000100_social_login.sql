-- Login social (Google/Apple) — prova de e-mail e trial para contas NOVAS.
-- NÃO APLICADA: arquivo local. Rollback: supabase/rollbacks/20261211000100_social_login.down.sql
--
-- Contexto: o GoTrue cria a conta social JÁ com email_confirmed_at preenchido (INSERT), e o gatilho
-- on_auth_email_confirmed só dispara em UPDATE. Sem isto, contas Google/Apple ficariam sem prova de e-mail
-- (e sem teste), e com email_verification_required ligado seriam barradas.
-- Regras preservadas:
--   * nada aqui concede papel/permissão: admin, professor e vínculos continuam por ID/tabelas próprias;
--   * conta existente (vinculada pelo Supabase, mesmo ID) NÃO passa por este gatilho (não é INSERT) e
--     maybe_grant_trial já recusa usuário anterior ao lançamento e repete-fingerprint (trial_grants);
--   * "Ocultar meu e-mail" da Apple (…@privaterelay.appleid.com) ganha prova de e-mail (a Apple verificou),
--     mas NÃO ganha trial automático: o endereço não identifica a pessoa e daria teste ilimitado.
--     Decisão do dono pendente (docs/AUTH_SOCIAL.md).

alter table email_verifications drop constraint if exists email_verifications_method_check;
alter table email_verifications
  add constraint email_verifications_method_check
  check (method in ('otp', 'owner_attested', 'google', 'apple', 'apple_relay'));

-- Mesmo corpo da versão 20261125000100, aceitando a prova do provedor (não a de relay) além do código.
create or replace function maybe_grant_trial(p_user uuid) returns void
language plpgsql security definer set search_path = public, extensions, pg_temp as $$
declare v_cfg commercial_config%rowtype; u record; v_ver timestamptz; v_end timestamptz;
begin
  select * into v_cfg from commercial_config;
  if v_cfg.launch_marker is null then return; end if;
  select id, email, created_at into u from auth.users where id = p_user;
  if not found or u.email is null then return; end if;
  -- Sem prova real de posse (código ou provedor social verificado) não há teste.
  select verified_at into v_ver from email_verifications
   where user_id = p_user and method in ('otp', 'google', 'apple');
  if v_ver is null then return; end if;
  if u.created_at < v_cfg.launch_marker then return; end if;        -- usuário existente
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

create or replace function on_auth_social_user_created() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_provider text := new.raw_app_meta_data ->> 'provider'; v_method text;
begin
  if new.email_confirmed_at is null or v_provider not in ('google', 'apple') then return new; end if;
  v_method := case when v_provider = 'apple' and lower(coalesce(new.email, '')) like '%@privaterelay.appleid.com'
                   then 'apple_relay' else v_provider end;
  begin
    insert into email_verifications (user_id, verified_at, method)
    values (new.id, new.email_confirmed_at, v_method) on conflict (user_id) do nothing;
  exception when others then
    return new; -- nunca derruba o login
  end;
  begin perform maybe_grant_trial(new.id); exception when others then null; end;
  return new;
end $$;

drop trigger if exists on_auth_social_user_created_trg on auth.users;
create trigger on_auth_social_user_created_trg
  after insert on auth.users
  for each row execute function on_auth_social_user_created();

-- ---------------------------------------------------------------------------
-- Guarda contra "pré-sequestro" de conta (account pre-hijacking).
-- Com mailer_autoconfirm LIGADO (estado atual de produção), qualquer pessoa cria conta por e-mail/senha
-- para um endereço que NÃO é dela e já nasce "confirmada". Se a dona do endereço entrar depois com
-- Google/Apple, a vinculação automática por e-mail grudaria a identidade social nessa conta, e quem criou
-- a senha continuaria com acesso. Aqui a vinculação de Google/Apple a uma conta que já tem identidade de
-- e-mail só é aceita quando existe PROVA real de posse do e-mail (email_verifications). Conta nova social
-- (sem identidade de e-mail) e conta com prova seguem normalmente. Sem prova: a pessoa entra por
-- e-mail/senha, confirma o e-mail e só então conecta o provedor em "Minha conta".
-- ---------------------------------------------------------------------------
create or replace function guard_social_identity_link() returns trigger
language plpgsql security definer set search_path = public, auth, pg_temp as $$
begin
  if new.provider in ('google', 'apple')
     and exists (select 1 from auth.identities i where i.user_id = new.user_id and i.provider = 'email')
     and not email_is_verified(new.user_id) then
    raise exception 'social_link_refused_unverified_email' using errcode = 'P0014';
  end if;
  return new;
end $$;

drop trigger if exists guard_social_identity_link_trg on auth.identities;
create trigger guard_social_identity_link_trg
  before insert on auth.identities
  for each row execute function guard_social_identity_link();
