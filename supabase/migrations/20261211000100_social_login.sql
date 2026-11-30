-- Login social (Google/Apple): prova de e-mail, trial por identidade estável e guarda contra sequestro de conta.
-- Estado: aplicada SOMENTE em Postgres local descartável (supabase/tests/local). NÃO aplicar em produção/QA sem autorização.
-- Rollback: supabase/rollbacks/20261211000100_social_login.down.sql   Testes: supabase/tests/local/test_social_login.sql
--
-- Princípios
--  * Autorização NUNCA vem de raw_user_meta_data (o próprio usuário edita). A fonte é auth.identities
--    (escrita pelo GoTrue depois de validar o token do provedor) e as tabelas do servidor.
--  * email_confirmed_at NÃO é prova de posse do e-mail (mailer_autoconfirm esteve/está ligado): a prova é
--    email_verifications (código OTP real, atestado do dono ou e-mail verificado por Google/Apple).
--  * Trial: uma vez por pessoa. Chaves: impressão do e-mail (já existia) + hash do identificador ESTÁVEL do
--    provedor (Apple `sub`/Google `sub`), que sobrevive a "Ocultar meu e-mail", a trocar de endereço, a vincular
--    provedores e a excluir/recriar a conta. Só se guarda o hash (sem user_id, sem e-mail).
--  * Nada aqui concede papel: admin/professor continuam por user.id em tabelas próprias.

-- 0. CORREÇÃO da prova por código (achada ao testar com o GoTrue REAL, v2.198) ------------------------------------
-- Com mailer_autoconfirm ligado o GoTrue cria o usuário e, ~6 ms depois, ATUALIZA email_confirmed_at (nulo -> preenchido):
-- o gatilho on_auth_email_confirmed gravava prova 'otp' sem nenhum código ter sido digitado. Isso derrubava toda a defesa
-- baseada em email_verifications (qualquer cadastro com e-mail alheio nascia "provado"). Código real = o GoTrue enviou o
-- e-mail de confirmação (confirmation_sent_at preenchido); autoconfirm nunca envia. Referral/legal/trial seguem como antes.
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

-- 1. Métodos de prova de e-mail aceitos --------------------------------------------------------------------
alter table email_verifications drop constraint if exists email_verifications_method_check;
alter table email_verifications
  add constraint email_verifications_method_check check (method in ('otp', 'owner_attested', 'google', 'apple'));

-- 2. Trial por identidade estável ---------------------------------------------------------------------------
-- Sem FK: sobrevive à exclusão da conta (como trial_grants). Retenção: purge_trial_identity_grants().
create table if not exists trial_identity_grants (
  identity_hash text primary key,
  granted_at timestamptz not null default now()
);
select app_lock_tables(array['trial_identity_grants']);

create or replace function _trial_identity_hash(p_provider text, p_sub text) returns text
language sql immutable set search_path = public, extensions, pg_temp as $$
  select encode(digest('aprovaura:trial:v1:' || lower(p_provider) || ':' || p_sub, 'sha256'), 'hex');
$$;

create or replace function _trial_identity_hashes(p_user uuid) returns text[]
language sql stable security definer set search_path = public, auth, extensions, pg_temp as $$
  select coalesce(array_agg(_trial_identity_hash(i.provider, i.provider_id)), '{}')
  from auth.identities i where i.user_id = p_user and i.provider in ('google', 'apple') and i.provider_id is not null;
$$;

-- Política de retenção: apaga hashes mais antigos que o prazo. Quem reaparece depois disso volta a poder ganhar
-- o teste. Agendar (pg_cron/rotina do dono) conforme a política de privacidade; padrão 24 meses.
create or replace function purge_trial_identity_grants(p_keep interval default interval '24 months') returns integer
language plpgsql security definer set search_path = public, pg_temp as $$
declare n integer;
begin
  delete from trial_identity_grants where granted_at < now() - p_keep;
  get diagnostics n = row_count;
  return n;
end $$;

-- Mesmo corpo de 20261125000100, com: prova otp/google/apple; hashes de identidade; e-mail ausente tolerado
-- quando há identidade social (Apple pode não devolver e-mail).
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

-- 3. Guarda contra pré-sequestro de conta -------------------------------------------------------------------
-- Com autoconfirm ligado, qualquer um cria conta e-mail/senha para um endereço alheio e ela nasce "confirmada".
-- Se a dona do endereço entrar depois com Google/Apple, a vinculação automática por e-mail colaria a identidade
-- social nessa conta e quem definiu a senha manteria acesso. Vincular Google/Apple a conta que JÁ tem identidade de
-- e-mail só é aceito com prova real de posse do e-mail (email_verifications). Conta social nova e conta com prova
-- seguem normalmente. Sem prova: entrar por e-mail/senha, confirmar o e-mail e só então conectar o provedor.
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

-- 4. Prova do provedor + trial (depois que a identidade existe) ----------------------------------------------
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

drop trigger if exists on_auth_social_identity_created_trg on auth.identities;
create trigger on_auth_social_identity_created_trg
  after insert on auth.identities
  for each row execute function on_auth_social_identity_created();

select app_grant_functions(array['purge_trial_identity_grants', '_trial_identity_hash', '_trial_identity_hashes',
  'guard_social_identity_link', 'on_auth_social_identity_created'], array[]::text[]);
