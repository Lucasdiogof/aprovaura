-- Testes LOCAIS da migration 20261211000100_social_login.sql (Postgres descartável; nunca remoto).
-- Simulam o que o GoTrue grava (auth.users + auth.identities). NÃO provam o comportamento do GoTrue real nem dos
-- provedores: isso é homologação (docs/AUTH_SOCIAL.md). Cada bloco falha com exception se a regra for violada.
\set ON_ERROR_STOP on
set client_min_messages = notice;

update commercial_config set launch_marker = now() - interval '2 days', trial_hours = 72;

-- ---- helpers que imitam o GoTrue -------------------------------------------------------------------------------
create or replace function t_email_user(p_email text, p_confirmed boolean default true) returns uuid language plpgsql as $$
declare u uuid := gen_random_uuid();
begin
  insert into auth.users (id, email, encrypted_password, email_confirmed_at, raw_app_meta_data)
  values (u, p_email, 'x', case when p_confirmed then now() end, '{"provider":"email"}');
  insert into auth.identities (provider_id, user_id, provider, identity_data)
  values (u::text, u, 'email', jsonb_build_object('email', p_email, 'email_verified', false));
  return u;
end $$;

-- Conta social NOVA: o GoTrue insere o usuário já confirmado e depois a identidade.
create or replace function t_social_user(p_provider text, p_sub text, p_email text, p_verified boolean default true) returns uuid language plpgsql as $$
declare u uuid := gen_random_uuid();
begin
  insert into auth.users (id, email, email_confirmed_at, raw_app_meta_data)
  values (u, p_email, case when p_verified then now() end, jsonb_build_object('provider', p_provider));
  insert into auth.identities (provider_id, user_id, provider, identity_data)
  values (p_sub, u, p_provider, jsonb_build_object('email', p_email, 'email_verified', p_verified, 'sub', p_sub));
  -- Os testes desta suíte tratam a conta como cadastro CONCLUÍDO (a pendência é testada em test_social_signup.sql).
  update social_signups set completed_at = now() where user_id = u;
  perform maybe_grant_trial(u);
  return u;
end $$;

create or replace function t_link(p_user uuid, p_provider text, p_sub text, p_email text, p_verified boolean default true) returns void language plpgsql as $$
begin
  insert into auth.identities (provider_id, user_id, provider, identity_data)
  values (p_sub, p_user, p_provider, jsonb_build_object('email', p_email, 'email_verified', p_verified, 'sub', p_sub));
end $$;

create or replace function t_assert(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if not coalesce(p_ok, false) then raise exception 'FALHOU: %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;

create or replace function t_has_trial(p_user uuid) returns boolean language sql as
$$ select exists (select 1 from entitlements where user_id = p_user and source = 'trial') $$;

create or replace function t_snapshot(p_user uuid) returns jsonb language sql as $$
  select jsonb_build_object(
    'user', (select to_jsonb(u) - 'raw_user_meta_data' from auth.users u where id = p_user),
    'profile', (select to_jsonb(p) from profiles p where id = p_user),
    'ent', coalesce((select jsonb_agg(to_jsonb(e) order by e.id) from entitlements e where user_id = p_user), '[]'::jsonb),
    'trial', (select to_jsonb(t) from trial_grants t where user_id = p_user));
$$;

-- ---- 1. Conta existente com e-mail realmente provado (OTP): vincula Google, mesmo ID, tudo preservado ---------------
do $$ declare u uuid; before jsonb; after jsonb;
begin
  u := t_email_user('real@example.com');
  insert into profiles (id, name, username) values (u, 'Real', 'real_user');
  insert into email_verifications (user_id, verified_at, method) values (u, now(), 'otp');
  insert into entitlements (user_id, source, state, plan, ends_at) values (u, 'web', 'active', 'annual', now() + interval '300 days');
  before := t_snapshot(u);
  perform t_link(u, 'google', 'g-real-1', 'real@example.com');
  after := t_snapshot(u);
  perform t_assert(before = after, '1a vincular Google a conta provada preserva ID, perfil, Premium e trial');
  perform t_assert((select count(*) from auth.users where email = 'real@example.com') = 1, '1b sem conta duplicada');
  perform t_assert((select count(*) from auth.identities where user_id = u) = 2, '1c duas identidades no mesmo ID');
  perform t_assert(not t_has_trial(u), '1d usuário existente (pago) não ganha trial novo ao vincular');
end $$;

-- ---- 2. Conta existente com e-mail "confirmado" só por autoconfirm: vinculação recusada (pré-sequestro) -------------
do $$ declare u uuid; refused boolean := false;
begin
  u := t_email_user('victim@example.com');                 -- criada por um invasor, confirmada por autoconfirm, sem OTP
  begin perform t_link(u, 'google', 'g-victim', 'victim@example.com');
  exception when sqlstate 'P0014' then refused := true; end;
  perform t_assert(refused, '2a Google recusado em conta sem prova real de e-mail (autoconfirm não basta)');
  refused := false;
  begin perform t_link(u, 'apple', 'a-victim', 'victim@example.com');
  exception when sqlstate 'P0014' then refused := true; end;
  perform t_assert(refused, '2b Apple recusada em conta sem prova real de e-mail');
  perform t_assert((select count(*) from auth.identities where user_id = u and provider in ('google','apple')) = 0, '2c nenhuma identidade social ficou colada');
  perform t_assert(not exists (select 1 from email_verifications where user_id = u), '2d nenhuma prova foi fabricada');
end $$;

-- ---- 3. user_metadata forjado não vira prova nem autorização ------------------------------------------------------
do $$ declare u uuid;
begin
  u := t_email_user('forged@example.com');
  update auth.users set raw_user_meta_data = '{"provider":"google","email_verified":true,"role":"admin","referral_partner_id":"00000000-0000-0000-0000-000000000000"}' where id = u;
  perform t_assert(not email_is_verified(u), '3a metadata editável pelo usuário não gera prova de e-mail');
  perform maybe_grant_trial(u);
  perform t_assert(not t_has_trial(u), '3b metadata forjado não gera trial');
  perform t_assert(not is_admin(u), '3c metadata forjado não gera admin');
end $$;

-- ---- 4. Conta Google nova: prova + trial de 72h ----------------------------------------------------------------------
do $$ declare u uuid; ends timestamptz;
begin
  u := t_social_user('google', 'g-new-1', 'newg@example.com');
  perform t_assert(email_is_verified(u), '4a Google verificado registra prova de e-mail');
  perform t_assert((select method from email_verifications where user_id = u) = 'google', '4b método da prova = google');
  perform t_assert(t_has_trial(u), '4c conta Google nova ganha o trial');
  select ends_at into ends from entitlements where user_id = u and source = 'trial';
  perform t_assert(ends - now() between interval '71 hours' and interval '73 hours', '4d trial de 72h');
end $$;

-- ---- 5. Google com e-mail NÃO verificado: sem prova, sem trial ------------------------------------------------------
do $$ declare u uuid;
begin
  u := t_social_user('google', 'g-unv-1', 'unv@example.com', false);
  perform t_assert(not email_is_verified(u), '5a e-mail não verificado pelo provedor não gera prova');
  perform t_assert(not t_has_trial(u), '5b sem prova, sem trial');
end $$;

-- ---- 6. Apple nova (e-mail real) e Apple com "Ocultar meu e-mail" (dois domínios): trial para todos -----------------
do $$ declare a uuid; r1 uuid; r2 uuid;
begin
  a := t_social_user('apple', 'a-new-1', 'apple@example.com');
  r1 := t_social_user('apple', 'a-relay-1', 'abc123@privaterelay.appleid.com');
  r2 := t_social_user('apple', 'a-relay-2', 'xyz789@private.icloud.com');
  perform t_assert(t_has_trial(a), '6a Apple nova ganha trial');
  perform t_assert(t_has_trial(r1), '6b Apple privaterelay.appleid.com ganha trial (não penaliza privacidade)');
  perform t_assert(t_has_trial(r2), '6c Apple private.icloud.com ganha trial');
  perform t_assert((select note from email_verifications where user_id = r1) = 'apple private relay', '6d relay registrado na nota da prova');
end $$;

-- ---- 7. Prevenção de trial duplicado ---------------------------------------------------------------------------------
do $$ declare a uuid; b uuid; c uuid; d uuid; e uuid;
begin
  -- 7a/b: Apple (relay) usa o trial, exclui a conta, recria com o MESMO identificador estável (e outro e-mail de relay)
  a := t_social_user('apple', 'a-dup-1', 'first@privaterelay.appleid.com');
  perform t_assert(t_has_trial(a), '7a primeira conta Apple ganha trial');
  delete from auth.users where id = a;
  perform t_assert(not exists (select 1 from entitlements where user_id = a), '7b exclusão remove os direitos da conta');
  b := t_social_user('apple', 'a-dup-1', 'second@privaterelay.appleid.com');
  perform t_assert(not t_has_trial(b), '7c recriar com o mesmo Apple sub (e-mail de relay novo) NÃO reabre o trial');
  -- 7d: trial por e-mail, depois vincula Apple e recria a conta pelo Apple
  c := t_email_user('twice@example.com');
  insert into email_verifications (user_id, verified_at, method) values (c, now(), 'otp');
  perform maybe_grant_trial(c);
  perform t_assert(t_has_trial(c), '7d conta e-mail provada ganha trial');
  perform t_link(c, 'apple', 'a-dup-2', 'whatever@privaterelay.appleid.com');
  perform t_assert((select count(*) from entitlements where user_id = c and source = 'trial') = 1, '7e vincular Apple não duplica o trial');
  delete from auth.users where id = c;
  d := t_social_user('apple', 'a-dup-2', 'again@privaterelay.appleid.com');
  perform t_assert(not t_has_trial(d), '7f identidade Apple vinculada a conta que já usou trial não ganha outro após recriar');
  -- 7g: mesmo e-mail Gmail com pontos, via Google, depois de usar o trial por e-mail (impressão do e-mail)
  e := t_email_user('Pessoa.Teste@gmail.com');
  insert into email_verifications (user_id, verified_at, method) values (e, now(), 'otp');
  perform maybe_grant_trial(e); delete from auth.users where id = e;
  perform t_assert(not t_has_trial(t_social_user('google', 'g-dup-9', 'pessoateste@gmail.com')), '7g Google com o mesmo Gmail do trial anterior não ganha outro');
end $$;

-- ---- 8. E-mails diferentes: conta provada vincula Apple de e-mail oculto, mesmo ID, sem fabricar prova --------------
do $$ declare u uuid; before_trial boolean;
begin
  u := t_email_user('main@example.com');
  insert into email_verifications (user_id, verified_at, method) values (u, now(), 'otp');
  perform maybe_grant_trial(u);
  perform t_link(u, 'apple', 'a-diff-1', 'hidden@privaterelay.appleid.com');
  perform t_assert((select count(*) from auth.users where id = u) = 1 and (select count(*) from auth.identities where user_id = u) = 2, '8a e-mails diferentes: mesma conta, duas identidades');
  perform t_assert((select method from email_verifications where user_id = u) = 'otp', '8b a prova original (otp) não é sobrescrita');
  perform t_assert((select email from auth.users where id = u) = 'main@example.com', '8c e-mail da conta não muda');
  perform t_assert((select count(*) from entitlements where user_id = u and source = 'trial') = 1, '8d trial continua único');
end $$;

-- ---- 9. Social sem prova prévia + e-mail diferente não prova o e-mail da conta ----------------------------------------
do $$ declare u uuid; refused boolean := false;
begin
  u := t_social_user('google', 'g-multi-1', 'multi@example.com');          -- provada pelo Google
  perform t_link(u, 'apple', 'a-multi-1', 'other@privaterelay.appleid.com');  -- sem identidade de e-mail: guarda não se aplica
  perform t_assert((select count(*) from auth.identities where user_id = u) = 2, '9a conta social liga segundo provedor');
  perform t_assert((select count(*) from email_verifications where user_id = u) = 1, '9b uma única prova por conta');
end $$;

-- ---- 10. Admin e professor: login social não concede privilégio ---------------------------------------------------------
do $$ declare u uuid;
begin
  u := t_social_user('google', 'g-adm-1', 'wannabe-admin@example.com');
  perform t_assert(not is_admin(u), '10a conta Google nova não é admin');
  perform t_assert(not partner_user_active(u), '10b conta Google nova não é professor');
end $$;

-- ---- 11. Retenção ---------------------------------------------------------------------------------------------------------
do $$ declare n int;
begin
  update trial_identity_grants set granted_at = now() - interval '30 months' where identity_hash = _trial_identity_hash('apple', 'a-dup-1');
  n := purge_trial_identity_grants(interval '24 months');
  perform t_assert(n = 1, '11a purge remove só hashes fora do prazo de retenção');
  perform t_assert(exists (select 1 from trial_identity_grants), '11b hashes recentes permanecem');
end $$;

-- ---- 12. Privacidade/permissões: clientes não leem as tabelas do servidor ----------------------------------------------
do $$ begin
  perform t_assert(not has_table_privilege('authenticated', 'trial_identity_grants', 'select'), '12a authenticated não lê trial_identity_grants');
  perform t_assert(not has_table_privilege('anon', 'trial_identity_grants', 'select'), '12b anon não lê trial_identity_grants');
  perform t_assert(not has_function_privilege('authenticated', 'purge_trial_identity_grants(interval)', 'execute'), '12c authenticated não executa purge');
end $$;

-- ---- 13. Autoconfirm não vira prova (achado com o GoTrue real) -----------------------------------------------------------
do $$ declare a uuid; b uuid;
begin
  a := t_email_user('autoconf@example.com', false); b := t_email_user('codigo@example.com', false);
  update auth.users set email_confirmed_at = now() where id = a;                                  -- autoconfirm: sem e-mail enviado
  update auth.users set confirmation_sent_at = now() - interval '1 minute' where id = b;
  update auth.users set email_confirmed_at = now() where id = b;                                  -- código digitado
  perform t_assert(not email_is_verified(a), '13a confirmação sem e-mail enviado (autoconfirm) NÃO é prova');
  perform t_assert(email_is_verified(b), '13b confirmação após código enviado é prova');
end $$;

select 'TODOS OS TESTES SQL LOCAIS PASSARAM' as resultado;
