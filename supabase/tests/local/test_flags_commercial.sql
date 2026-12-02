-- Testes LOCAIS das flags remotas do modelo comercial (sem migration nova). Rode depois de:
--   PGTEST_CONTAINER=<c> python run_migrations.py ; docker exec -i <c> psql -U postgres -v ON_ERROR_STOP=1 < test_flags_commercial.sql
-- Cobre: modelo DESLIGADO (hoje em producao) nao bloqueia ninguem; ao LIGAR (so no banco de teste) vale
-- trial 72h, paywall (402), usuario existente sem teste, assinatura, cancelamento, emergency_disable, min_version e limite de redacao.
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
-- app_pre_request como o PostgREST chama: papel authenticated + path da requisicao. Devolve o sqlstate ('' = passou).
create or replace function t_gate(p_uid uuid, p_path text) returns text language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true);
  perform set_config('request.path', p_path, true);
  set local role authenticated;
  begin perform public.app_pre_request(); reset role; return '';
  exception when others then reset role; return sqlstate; end;
end $$;

-- Usuarios: ANTIGO (criado antes do marco), NOVO (apos o marco, e-mail provado), NOVO2 sem prova de e-mail.
insert into auth.users (id, email, email_confirmed_at, created_at) values
  ('00000000-0000-0000-0000-0000000000b1', 'old@t.test', now() - interval '60 days', now() - interval '60 days'),
  ('00000000-0000-0000-0000-0000000000b2', 'new@t.test', now(), now()),
  ('00000000-0000-0000-0000-0000000000b3', 'noproof@t.test', now(), now());
insert into profiles (id, name, username) values
  ('00000000-0000-0000-0000-0000000000b1', 'Antigo', 'antigo_b1'),
  ('00000000-0000-0000-0000-0000000000b2', 'Novo', 'novo_b2'),
  ('00000000-0000-0000-0000-0000000000b3', 'Sem prova', 'semprova_b3') on conflict do nothing;
insert into email_verifications (user_id, verified_at, method) values
  ('00000000-0000-0000-0000-0000000000b1', now() - interval '59 days', 'otp'),
  ('00000000-0000-0000-0000-0000000000b2', now(), 'otp') on conflict do nothing;

-- 1. ESTADO ATUAL DE PRODUCAO: tudo desligado ---------------------------------------------------------------------
select t_ok(not commercial_enforced(), 'padrao: modelo desligado');
select t_ok((select enforcement_enabled = false and emergency_disable = false and launch_marker is null
             and email_verification_required = false and trial_hours = 72 and essay_min_interval_seconds = 20
             and min_version_android is null and min_version_ios is null and min_version_web is null
             from commercial_config), 'config padrao: sem flags ligadas, trial 72h, redacao intervalo 20s, sem min_version');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1'; set role authenticated;
select t_ok((get_my_access()->>'enforced')::boolean = false and (get_my_access()->>'allowed')::boolean, 'desligado: usuario antigo sem assinatura = allowed');
select t_ok(get_my_access()->'min_version' = '{"android":null,"ios":null,"web":null}'::jsonb, 'desligado: min_version nulos');
reset role;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2'; set role authenticated;
select t_ok((get_my_access()->>'allowed')::boolean, 'desligado: usuario novo allowed');
reset role;
select t_ok((select count(*) from entitlements) = 0, 'desligado: nenhum trial/entitlement criado (launch_marker nulo)');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/questions') = '', 'desligado: gate libera conteudo (/questions)');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = '', 'desligado: gate libera RPC de conteudo');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b3', '/rpc/get_catalog_questions') = '', 'desligado: usuario sem prova de e-mail NAO e barrado (email_verification_required=false)');
select t_ok(essay_daily_evaluation_limit() is null, 'redacao: sem limite diario (NULL = ilimitado)');
-- paywall/precos: provedores desligados em producao => get_purchase_config nao habilita nenhum
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1'; set role authenticated;
select t_ok(not exists (select 1 from jsonb_each(get_purchase_config()->'enabled') e where e.value = 'true'::jsonb), 'desligado: nenhum provedor habilitado (UI mostra indisponivel, nao preco enganoso)');
select t_ok(jsonb_array_length(get_purchase_config()->'catalog') = 6, 'catalogo vem do BACKEND (6 produtos: 2 planos x 3 provedores)');
select t_ok((select bool_and(c->>'product_id' is not null) from jsonb_array_elements(get_purchase_config()->'catalog') c), 'catalogo: product_id remoto em todos');
reset role;
select t_ok((select count(*) from jsonb_array_elements(get_purchase_config()->'catalog') c
              where c->>'provider' = 'google' and c->>'product_id' = 'aprovaura_premium' and c->>'base_plan_id' in ('monthly','annual')) = 2,
            'catalogo Google: aprovaura_premium + base plans monthly/annual');
select t_ok((select count(*) from jsonb_array_elements(get_purchase_config()->'catalog') c
              where c->>'provider' = 'apple' and c->>'product_id' in ('aprovaura_premium_monthly','aprovaura_premium_annual')) = 2,
            'catalogo Apple: aprovaura_premium_monthly/_annual');

-- 2. LIGAR (apenas banco de teste) --------------------------------------------------------------------------------
-- Marco no passado: NOVO (criado agora) e posterior ao marco; ANTIGO (60 dias) e anterior.
update commercial_config set enforcement_enabled = true, launch_marker = now() - interval '1 day';
select t_ok(commercial_enforced(), 'ligado: enforced');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2'; set role authenticated;
select t_ok((get_my_access()->>'enforced')::boolean and (get_my_access()->>'allowed')::boolean, 'ligado: usuario novo com e-mail provado recebe trial e entra');
select t_ok(get_my_access()->'sources' @> '[{"source":"trial"}]'::jsonb, 'ligado: fonte = trial');
reset role;
select t_ok((select ends_at - starts_at = interval '72 hours' from entitlements where user_id = '00000000-0000-0000-0000-0000000000b2' and source = 'trial'), 'ligado: trial dura 72h');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1'; set role authenticated;
select t_ok(not (get_my_access()->>'allowed')::boolean, 'ligado: usuario ANTIGO sem assinatura = bloqueado (paywall)');
select t_ok(get_my_access()->>'offline_grant' is null, 'ligado: bloqueado nao recebe autorizacao offline');
select t_ok(get_my_access_context()->>'reason' = 'existing_user', 'ligado: antigo = existing_user');
reset role;
select t_ok(not exists (select 1 from entitlements where user_id = '00000000-0000-0000-0000-0000000000b1'), 'ligado: usuario antigo SEM trial');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = 'PT402', 'ligado: gate devolve 402 ao usuario sem acesso');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_my_access') = '', 'ligado: get_my_access sempre liberado (app descobre o bloqueio)');
-- Cliente antigo (sem x-aura-client, sem paywall) x novo, pela politica legacy_client_policy
select set_config('request.headers', '{"user-agent":"dart"}', false);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = 'PT402', 'ligado + app ANTIGO sem janela (legacy_grace_until nulo): omitir o cabecalho nao da acesso (20261230000102)');
update commercial_config set legacy_grace_until = now() + interval '7 days';
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = '', 'ligado + app ANTIGO + politica allow + janela aberta: segue com acesso');
update commercial_config set legacy_grace_until = null;
select set_config('request.headers', '{"x-aura-client":"1"}', false);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = 'PT402', 'ligado + app NOVO (x-aura-client): 402 e paywall');
update commercial_config set legacy_client_policy = 'block';
select set_config('request.headers', '{"user-agent":"dart"}', false);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = 'PT402', 'politica block: app antigo tambem recebe 402');
update commercial_config set legacy_client_policy = 'allow';
select set_config('request.headers', '', false);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_purchase_config') = '', 'ligado: get_purchase_config liberado ao bloqueado (paywall carrega precos)');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_my_subscription') = '', 'ligado: get_my_subscription liberado');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_purchase_account_token') = '', 'ligado: token de conta de compra liberado ao bloqueado');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b2', '/rpc/get_catalog_questions') = '', 'ligado: usuario em trial passa no gate');
-- trial vencido
update entitlements set state = 'expired' where user_id = '00000000-0000-0000-0000-0000000000b2' and source = 'trial';
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b2', '/rpc/get_catalog_questions') = 'PT402', 'ligado: trial vencido => 402');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2'; set role authenticated;
select t_ok(get_my_access_context()->>'reason' = 'trial_expired', 'ligado: motivo trial_expired');
reset role;
-- causa do antigo falso-negativo: entitlement sandbox:* so vale para payment_test_users (20261228 A2); usuario comum nao ganha acesso por ele
select service_upsert_entitlement('00000000-0000-0000-0000-0000000000b1', 'google', 'sandbox:neg1', 'active', 'monthly', now(), now() + interval '30 days', true);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = 'PT402', 'entitlement sandbox de usuario fora de payment_test_users NAO libera');
delete from entitlements where external_ref = 'sandbox:neg1';
-- compra (conciliada pelo servidor) libera; cancelar renovacao mantem ate o fim; expirar bloqueia
select service_upsert_entitlement('00000000-0000-0000-0000-0000000000b1', 'google', 'tok1', 'active', 'monthly', now(), now() + interval '30 days', true);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = '', 'compra Google ativa => liberado');
select service_upsert_entitlement('00000000-0000-0000-0000-0000000000b1', 'google', 'tok1', 'canceled', 'monthly', now(), now() + interval '10 days', false);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = '', 'cancelamento (sem renovar) mantem acesso ate o fim do periodo');
select service_upsert_entitlement('00000000-0000-0000-0000-0000000000b1', 'google', 'tok1', 'grace', 'monthly', now(), now() + interval '3 days', true);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = '', 'carencia (grace) mantem acesso');
select service_upsert_entitlement('00000000-0000-0000-0000-0000000000b1', 'google', 'tok1', 'expired', 'monthly', now(), now() + interval '3 days', false);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = 'PT402', 'expirada => bloqueia de novo');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1'; set role authenticated;
select t_ok(get_my_access_context()->>'reason' = 'subscription_expired', 'motivo subscription_expired');
reset role;
select service_upsert_entitlement('00000000-0000-0000-0000-0000000000b1', 'apple', 'orig1', 'active', 'annual', now(), now() + interval '365 days', true);
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = '', 'restauracao/renovacao Apple reativa o acesso');
-- carencia de usuarios existentes (legacy_grace_until)
update entitlements set state = 'revoked' where user_id = '00000000-0000-0000-0000-0000000000b1';
update commercial_config set legacy_grace_until = now() + interval '7 days';
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = '', 'legacy_grace_until: usuario antigo passa durante a carencia');
update commercial_config set legacy_grace_until = null;
-- min_version so e informado; nunca bloqueia no servidor
update commercial_config set min_version_android = '9.9.9';
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2'; set role authenticated;
select t_ok(get_my_access()->'min_version'->>'android' = '9.9.9', 'min_version e devolvido ao app (orienta /atualizar)');
reset role;
-- emergency_disable vence enforcement_enabled
update commercial_config set emergency_disable = true;
select t_ok(not commercial_enforced() and t_gate('00000000-0000-0000-0000-0000000000b2', '/rpc/get_catalog_questions') = '', 'emergency_disable reabre o acesso a todos');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2'; set role authenticated;
select t_ok((get_my_access()->>'enforced')::boolean = false and (get_my_access()->>'allowed')::boolean, 'emergency_disable: app ve enforced=false (paywall some)');
reset role;
update commercial_config set emergency_disable = false, min_version_android = null;

-- 3. E-mail obrigatorio (flag independente) -----------------------------------------------------------------------
update commercial_config set enforcement_enabled = false, email_verification_required = true, email_verification_since = now() - interval '1 hour';
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b3', '/rpc/get_catalog_questions') = 'PT403', 'email_verification_required: conta nova SEM prova => 403 email_unverified (app antigo nao tem a tela)');
select t_ok(t_gate('00000000-0000-0000-0000-0000000000b1', '/rpc/get_catalog_questions') = '', 'email_verification_required: conta ANTIGA nao e barrada (sem deadline)');
update commercial_config set email_verification_required = false;

-- 4. Redacao: sem limite diario; intervalo minimo configuravel por flag remota -----------------------------------------
update commercial_config set essay_min_interval_seconds = 5;
select t_ok((select essay_min_interval_seconds = 5 from commercial_config), 'redacao: essay_min_interval_seconds remoto vale sem novo app');
update commercial_config set essay_min_interval_seconds = 20;
-- Provedores de IA desligados por padrao: plano vazio (a Edge Function responde not_configured, a UI mostra "em breve")
select t_ok((select count(*) from essay_ai_plan()) = 0, 'redacao IA: nenhum provedor habilitado => plano vazio (indisponibilidade planejada)');
update essay_ai_providers set enabled = true where provider = 'groq';
select t_ok((select count(*) from essay_ai_plan()) = 1, 'redacao IA: habilitar provedor no banco ativa sem novo app');
update essay_ai_providers set enabled = false where provider = 'groq';
\echo TODOS OS TESTES PASSARAM
