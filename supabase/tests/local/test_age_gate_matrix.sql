-- MATRIZ gate de idade x comercial (app_pre_request) + compatibilidade de contas antigas. Postgres descartável.
-- Regra provada: nenhuma regra de idade reabre conteúdo Premium; só o Premium/teste/cortesia dá acesso; idade só ACRESCENTA bloqueio.
\set ON_ERROR_STOP on
set client_min_messages = notice;
grant usage on schema public to anon, authenticated, service_role;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_gate(p_uid uuid, p_path text) returns text language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true); perform set_config('request.path', p_path, true);
  if p_uid is null then set local role anon; else set local role authenticated; end if;
  begin perform public.app_pre_request(); reset role; return '';
  exception when others then reset role; return sqlstate || ':' || sqlerrm; end;
end $$;

-- u(n): uuid fixo por papel
create or replace function u(n int) returns uuid language sql immutable as $$ select ('00000000-0000-0000-0000-0000000001' || lpad(n::text, 2, '0'))::uuid $$;
insert into auth.users (id, email, email_confirmed_at, created_at) values
  (u(1), 'adulto_prem@t.test', now(), now()), (u(2), 'adulto_free@t.test', now(), now()), (u(3), 'adulto_trial@t.test', now(), now()),
  (u(4), 'crianca_no@t.test', now(), now()), (u(5), 'crianca_ok@t.test', now(), now()), (u(6), 'teen_no@t.test', now(), now()),
  (u(7), 'teen_ok@t.test', now(), now()), (u(8), 'antigo_sem_data@t.test', now() - interval '60 days', now() - interval '60 days'),
  (u(9), 'novo_sem_data@t.test', now(), now()), (u(10), 'parceiro@t.test', now(), now()), (u(11), 'admin@t.test', now(), now());
insert into email_verifications (user_id, verified_at, method) select id, now(), 'otp' from auth.users on conflict do nothing;
insert into profiles (id, name, username) select id, 'P' || right(id::text, 3), 'p' || right(id::text, 3) from auth.users on conflict do nothing;
insert into app_admins (user_id) values (u(11)) on conflict do nothing;
insert into partners (user_id, display_name, referral_code, status) values (u(10), 'Parceiro', 'PARTM001', 'active');
insert into user_birth (user_id, birth_date) values
  (u(1), current_date - interval '30 years'), (u(2), current_date - interval '30 years'), (u(3), current_date - interval '30 years'),
  (u(4), current_date - interval '10 years'), (u(5), current_date - interval '10 years'), (u(6), current_date - interval '14 years'),
  (u(7), current_date - interval '14 years');
insert into guardian_grants (user_id, scope, granted, text_version) values (u(5), 'use', true, 'g1'), (u(7), 'use', true, 'g1');
update commercial_config set enforcement_enabled = true, emergency_disable = false, launch_marker = now() - interval '1 day', legacy_grace_until = null,
  email_verification_required = true;
select service_upsert_entitlement(u(1), 'apple', 'sandbox:m1', 'active', 'annual', now(), now() + interval '30 days', true);
insert into payment_test_users (user_id) values (u(1)) on conflict do nothing;
insert into entitlements (user_id, source, state, starts_at, ends_at, note) values (u(3), 'trial', 'active', now() - interval '1 hour', now() + interval '2 days', 't');
-- crianças/adolescentes autorizados NÃO têm Premium nem teste ativo aqui (prova de que idade não reabre conteúdo)
delete from entitlements where user_id in (u(5), u(7));

\set NEW '{"x-aura-client":"1"}'
\set OLD '{"user-agent":"curl"}'
select set_config('request.headers', :'NEW', false);

-- 1. CONTEÚDO (comercial LIGADO, app atualizado) --------------------------------------------------------------------------------
select t_ok(t_gate(u(1), '/questions') = '', '1a adulto Premium: passa');
select t_ok(t_gate(u(2), '/questions') like 'PT402%', '1b adulto sem Premium: 402');
select t_ok(t_gate(u(3), '/questions') = '', '1c adulto em teste ativo: passa');
select t_ok(t_gate(u(4), '/questions') like 'PT403:guardian_required%', '1d criança sem autorização: 403 guardian_required');
select t_ok(t_gate(u(5), '/questions') like 'PT402%', '1e criança COM autorização mas sem Premium: 402 (autorização não abre conteúdo Premium)');
select t_ok(t_gate(u(6), '/questions') like 'PT403:guardian_required%', '1f adolescente 14 sem autorização: 403');
select t_ok(t_gate(u(7), '/questions') like 'PT402%', '1g adolescente 14 com autorização, sem Premium: 402');
select t_ok(t_gate(u(8), '/questions') like 'PT402%', '1h conta antiga sem data, sem Premium: 402 (idade desconhecida não libera nem bloqueia)');
select t_ok(t_gate(u(9), '/questions') like 'PT402%', '1i conta nova sem data, sem Premium: 402 (política de corte desligada)');
select t_ok(t_gate(u(10), '/questions') = '', '1j professor parceiro: passa');
select t_ok(t_gate(u(11), '/questions') = '', '1k admin: passa');
select t_ok(t_gate(null, '/questions') like 'PT402%', '1l anônimo: 402');
-- 2. Premium SEM autorização do responsável: menor continua barrado (idade só acrescenta bloqueio)
insert into entitlements (user_id, source, state, starts_at, ends_at, note) values (u(4), 'trial', 'active', now() - interval '1 hour', now() + interval '2 days', 't');
select t_ok(t_gate(u(4), '/questions') like 'PT403:guardian_required%', '2a criança com teste/Premium ativo mas SEM autorização: segue 403');
insert into entitlements (user_id, source, state, starts_at, ends_at, note) values (u(5), 'trial', 'active', now() - interval '1 hour', now() + interval '2 days', 't');
select t_ok(t_gate(u(5), '/questions') = '', '2b criança autorizada + acesso: passa (sem loop)');
delete from entitlements where user_id in (u(4), u(5));

-- 3. Recursos de conta/suporte/privacidade/autorização/pagamento SEMPRE acessíveis, inclusive a bloqueado por idade e sem Premium
select t_ok((select bool_and(t_gate(u(4), p) = '') from unnest(array['/rpc/get_my_access', '/rpc/get_my_age_status', '/rpc/set_my_birth_date',
  '/rpc/get_my_legal_history', '/rpc/record_legal_acceptance', '/rpc/get_legal_status', '/rpc/get_my_sharing_authorization', '/rpc/get_study_sharing',
  '/rpc/get_my_payment_history', '/rpc/get_my_subscription', '/rpc/get_purchase_config', '/rpc/get_public_app_config', '/rpc/get_my_essay_ai_status',
  '/rpc/discard_unconfirmed_signup', '/profiles']) p), '3a criança BLOQUEADA completa a própria autorização e acessa conta/pagamento/privacidade');
select t_ok((select bool_and(t_gate(u(2), p) = '') from unnest(array['/rpc/get_my_access', '/rpc/get_my_age_status', '/rpc/get_my_payment_history',
  '/rpc/get_my_subscription', '/rpc/get_purchase_config', '/rpc/get_my_sharing_authorization', '/rpc/authorize_adult_sharing', '/rpc/get_my_essay_ai_status',
  '/rpc/get_my_legal_history']) p), '3b adulto sem Premium acessa conta/pagamento/autorização');
select t_ok(t_gate(u(4), '/rpc/get_purchase_account_token') like 'PT403%', '3c compra nova de menor sem autorização: recusada (decisão documentada)');
select t_ok(t_gate(u(4), '/rpc/get_catalog_questions') like 'PT403%' and t_gate(u(4), '/rpc/submit_answer') like 'PT403%', '3d conteúdo/progresso de quem está bloqueado: recusado');
create or replace function t_access(p_uid uuid) returns jsonb language plpgsql as $$
declare r jsonb;
begin perform set_config('request.jwt.claim.sub', p_uid::text, true); set local role authenticated; r := get_my_access(); reset role; return r; end $$;
select t_ok(t_access(u(4))->>'age_block' = 'guardian_required' and (t_access(u(4))->>'allowed')::boolean = false and t_access(u(4))->>'offline_grant' is null,
  '3e get_my_access de bloqueado: age_block, sem acesso e sem autorização offline (e sem erro)');
select t_ok(t_access(u(1))->>'age_block' is null and (t_access(u(1))->>'allowed')::boolean, '3f adulto Premium: allowed, sem age_block');

-- 4. App ANTIGO (sem x-aura-client): idade e Premium valem igual
select set_config('request.headers', :'OLD', false);
select t_ok(t_gate(u(4), '/questions') like 'PT403%', '4a app antigo, criança bloqueada: 403 mesmo sem cabeçalho');
select t_ok(t_gate(u(2), '/questions') like 'PT402%', '4b app antigo, adulto sem Premium: 402');
select t_ok(t_gate(u(1), '/questions') = '', '4c app antigo, adulto Premium: passa');
select t_ok(t_gate(u(4), '/rpc/get_my_age_status') = '', '4d app antigo consegue informar a idade');
select set_config('request.headers', :'NEW', false);

-- 5. Comercial DESLIGADO: Premium não é exigido, mas a idade continua valendo
update commercial_config set enforcement_enabled = false;
select t_ok(t_gate(u(2), '/questions') = '', '5a comercial desligado: adulto livre');
select t_ok(t_gate(u(4), '/questions') like 'PT403%', '5b comercial desligado: criança sem autorização segue barrada');
select t_ok(t_gate(u(5), '/questions') = '', '5c comercial desligado: criança autorizada livre');
update commercial_config set enforcement_enabled = true;

-- 6. Transição: contas antigas/novas sem data; política de corte NÃO ativa
select t_ok((select unknown_blocked_since is null from age_policy), '6a unknown_blocked_since nulo por padrão');
select t_ok(_age_blocked(u(8)) is null and _age_blocked(u(9)) is null, '6b sem data: ninguém bloqueado por falta de data');
create or replace function t_age(p_uid uuid) returns jsonb language plpgsql as $$
declare r jsonb;
begin perform set_config('request.jwt.claim.sub', p_uid::text, true); set local role authenticated; r := get_my_age_status(); reset role; return r; end $$;
select t_ok((t_age(u(8))->>'known')::boolean = false and t_age(u(8))->>'blocked' is null, '6c conta antiga sem data: status "desconhecida", sem bloqueio (app só pede a informação)');
-- informar a data libera/bloqueia conforme a idade, sem perder dados anteriores
insert into user_age_declarations (user_id, age_band) values (u(8), 'adult');
insert into study_sharing_eligibility (user_id, status, method, verified_at) values (u(8), 'verified', 'self_declared_adult', now());
insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent) values (u(8), true, 'v1', false, false);
create or replace function t_setbirth(p_uid uuid, p_d date) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', p_uid::text, true); set local role authenticated; perform set_my_birth_date(p_d); reset role; end $$;
select t_setbirth(u(8), (current_date - interval '40 years')::date);
select t_ok((select age_band = 'adult' from user_age_declarations where user_id = u(8)) and (select count(*) from study_sharing_consents where user_id = u(8)) = 1,
  '6d informar a data de conta antiga preserva declaração e consentimentos');
-- app 1.3.1 exige idade só para IA/compartilhamento
select t_ok(not essay_ai_allowed_for_user(u(9)) and essay_ai_gate(u(9))->>'code' = 'age_required', '6e conta nova sem data: IA pede a idade (app segue utilizável)');
select t_ok(not _share_eligible(u(9)), '6f compartilhamento exige informação/autorização');
select t_ok(t_gate(u(9), '/rpc/get_catalog_questions') like 'PT402%', '6g mas o app não é bloqueado por idade (só Premium vale)');

-- 7. Maioridade: faixa antiga não prende; autorizar compartilhamento como adulto usa a data
insert into user_birth (user_id, birth_date) values (u(6) , current_date - interval '14 years') on conflict do nothing;
update user_birth set birth_date = current_date - interval '18 years' where user_id = u(6);
insert into user_age_declarations (user_id, age_band) values (u(6), '16_17') on conflict (user_id) do update set age_band = '16_17';
select t_ok(_age_blocked(u(6)) is null, '7a quem completou 18 anos sai do bloqueio sozinho');
create or replace function t_auth_adult(p_uid uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', p_uid::text, true); set local role authenticated; perform authorize_adult_sharing('v1'); reset role; end $$;
select t_auth_adult(u(6));
select t_ok((select age_band = 'adult' from user_age_declarations where user_id = u(6)) and _share_eligible(u(6)), '7b autorizar como adulto funciona com faixa velha (a data prevalece)');
select t_ok(essay_ai_allowed_for_user(u(6)), '7c e a IA libera por idade conhecida >= 18');

-- 8. set_study_sharing: menor autorizado pelo fluxo antigo (sem data) consegue ligar/desligar (CHECK minor_needs_guardian)
insert into user_age_declarations (user_id, age_band) values (u(7), '13_15') on conflict (user_id) do update set age_band = '13_15';
delete from user_birth where user_id = u(7);
insert into study_sharing_eligibility (user_id, status, method, verified_at) values (u(7), 'verified', 'guardian_consent', now());
create or replace function t_share(p_uid uuid, p_on boolean) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', p_uid::text, true); set local role authenticated; perform set_study_sharing(p_on, 'v1'); reset role; end $$;
select t_share(u(7), true);
select t_ok(_student_shares(u(7)), '8a menor sem data com autorização do fluxo antigo liga o compartilhamento (sem violar o CHECK)');
select t_share(u(7), false);
select t_ok(not _student_shares(u(7)), '8b e desliga');
select 'TESTES MATRIZ IDADE x COMERCIAL PASSARAM';
