-- Testes LOCAIS da UNIFICAÇÃO do fluxo do responsável (20270101000200 sobre 20261231000200 + 20270101000100). Postgres descartável.
-- O fluxo de pedido/resposta é coberto em test_menores.sql; aqui: migração dos dados do portal antigo, links antigos na página
-- única, autorização do adulto e cartão do aluno ('Acompanhamento pelo professor').
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_err(p_sql text, p_code text, p_msg text) returns void language plpgsql as $$
begin
  execute p_sql;
  raise exception 'FALHOU - % (não falhou)', p_msg;
exception when others then
  if sqlstate = 'P0001' and sqlerrm like 'FALHOU%' then raise; end if;
  if sqlstate <> p_code then raise exception 'FALHOU - % (veio % %)', p_msg, sqlstate, sqlerrm; end if;
  raise notice 'ok - %', p_msg;
end $$;
grant usage on schema public to anon, authenticated, service_role;

insert into auth.users (id, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-00000000f001', 'conf@t.test', now()),
  ('00000000-0000-0000-0000-00000000f002', 'adulto@t.test', now()),
  ('00000000-0000-0000-0000-00000000f003', 'pend@t.test', now()),
  ('00000000-0000-0000-0000-00000000f004', 'rev@t.test', now()),
  ('00000000-0000-0000-0000-00000000f005', 'teen@t.test', now());
insert into profiles (id, name) values ('00000000-0000-0000-0000-00000000f001', 'Joana Menor Silva'),
  ('00000000-0000-0000-0000-00000000f003', 'Pedro Pendente') on conflict (id) do update set name = excluded.name;

-- 1. Dados do modelo antigo (como 20261231000200 gravava) -----------------------------------------------------------
insert into user_age_declarations (user_id, age_band) values
  ('00000000-0000-0000-0000-00000000f001', '13_15'), ('00000000-0000-0000-0000-00000000f003', '13_15'),
  ('00000000-0000-0000-0000-00000000f004', '16_17');
insert into guardian_consent_requests (student_id, guardian_email, token_hash, status, requested_at, expires_at, responded_at) values
  ('00000000-0000-0000-0000-00000000f001', 'mae@exemplo.com', _sha256_hex('cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc'), 'confirmed', now() - interval '3 days', now() + interval '4 days', now() - interval '2 days'),
  ('00000000-0000-0000-0000-00000000f003', 'pai@exemplo.com', _sha256_hex('dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd'), 'pending', now() - interval '1 day', now() + interval '6 days', null),
  ('00000000-0000-0000-0000-00000000f004', 'tio@exemplo.com', _sha256_hex('eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee'), 'revoked', now() - interval '3 days', now() + interval '4 days', now() - interval '1 day');
insert into study_sharing_eligibility (user_id, status, method, verified_at, note) values
  ('00000000-0000-0000-0000-00000000f001', 'verified', 'guardian_consent', now(), 'legacy'),
  ('00000000-0000-0000-0000-00000000f004', 'revoked', 'guardian_consent', now(), 'legacy');
insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent, source)
values ('00000000-0000-0000-0000-00000000f001', true, 'guardian-v1', true, true, 'app');

-- Reexecuta os dois INSERT de dados da migration (idempotentes): vale para dados que existiam antes dela.
insert into guardian_requests (id, user_id, token_hash, guardian_email, email_hash, want_share, status, created_at, expires_at, granted_at, text_version)
select o.id, o.student_id, o.token_hash,
       case when o.status = 'pending' and o.expires_at > now() then o.guardian_email end,
       _sha256_hex(lower(o.guardian_email)), true,
       case when o.status = 'pending' and o.expires_at > now() then 'pending'
            when o.status in ('confirmed', 'revoked') then 'granted'
            when o.status = 'superseded' then 'superseded' else 'expired' end,
       o.requested_at, o.expires_at, case when o.status in ('confirmed', 'revoked') then o.responded_at end, 'legacy-consent-v1'
  from guardian_consent_requests o on conflict (token_hash) do nothing;
insert into guardian_grants (user_id, scope, granted, request_id, text_version, method, recorded_at)
select o.student_id, 'share', o.status = 'confirmed', o.id, 'legacy-consent-v1', 'guardian_email_link', coalesce(o.responded_at, o.requested_at)
  from guardian_consent_requests o where o.status in ('confirmed', 'revoked')
   and not exists (select 1 from guardian_grants g where g.request_id = o.id);

select t_ok((select count(*) from guardian_requests where text_version = 'legacy-consent-v1') = 3, '1a pedidos antigos migrados para o modelo único');
select t_ok(guardian_status('cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc')->>'state' = 'granted' and guardian_status('cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc')->>'child_name' = 'Joana', '1b link antigo (confirmado) abre na página única');
select t_ok(guardian_status('dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd')->>'state' = 'pending', '1c link antigo pendente segue pendente');
select t_ok(guardian_status('eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee')->>'state' = 'granted' and not (guardian_status('eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee')->>'share_granted')::boolean, '1d revogado: escopo de compartilhamento desligado');
select t_ok(_guardian_scope_ok('00000000-0000-0000-0000-00000000f001', 'share'), '1e autorização confirmada virou escopo share');
select t_ok(_student_shares('00000000-0000-0000-0000-00000000f001'), '1f aluno com consentimento + autorização antiga continua compartilhando (sem data)');
select t_ok(not _student_shares('00000000-0000-0000-0000-00000000f004'), '1g revogado não compartilha');
select t_ok(not exists (select 1 from pg_proc where proname in ('service_create_guardian_request', 'peek_guardian_consent', 'respond_guardian_consent', '_guardian_sharing_state')),
  '1h RPCs duplicadas do portal antigo removidas');

-- 2. Responsável revoga pelo link antigo: derruba também a elegibilidade antiga ---------------------------------------
select guardian_set_scope('cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc', 'share', false);
select t_ok(not _student_shares('00000000-0000-0000-0000-00000000f001'), '2a revogar o escopo desliga o compartilhamento');
select t_ok((select status = 'revoked' from study_sharing_eligibility where user_id = '00000000-0000-0000-0000-00000000f001'), '2b elegibilidade guardian_consent revogada junto');
select t_ok(coalesce((select granted from study_sharing_consents where user_id = '00000000-0000-0000-0000-00000000f001' order by id desc limit 1), false) = false, '2c consentimento do aluno desligado');

-- 3. Cartão do aluno: pedido pendente vem do modelo único ------------------------------------------------------------
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f003';
set role authenticated;
select t_ok(get_my_sharing_authorization()->'pending'->>'email_masked' = 'pa***@exemplo.com', '3a aluno vê e-mail mascarado do pedido pendente');
select t_err($$select authorize_adult_sharing()$$, 'P0053', '3b menor (faixa) não usa o caminho de adulto');
reset role;

-- 4. Menor com data conhecida não burla pela faixa 'adult' ----------------------------------------------------------
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f005';
set role authenticated;
select set_my_birth_date((current_date - interval '15 years')::date);
select t_err($$select set_my_age_band('adult')$$, 'P0054', '4a menor com data não vira adulto pela declaração de faixa');
select t_err($$select authorize_adult_sharing()$$, 'P0053', '4b e não usa o caminho de autorização de adulto');
reset role;

-- 5. Adulto: autorização própria -----------------------------------------------------------------------------------
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f002';
set role authenticated;
select t_err($$select authorize_adult_sharing()$$, 'P0053', '5a sem declarar faixa adulta não autoriza');
select set_my_birth_date((current_date - interval '30 years')::date);
select authorize_adult_sharing('v1');
reset role;
select t_ok(_student_shares('00000000-0000-0000-0000-00000000f002'), '5b adulto autoriza por si e passa a compartilhar');
select t_ok((select method = 'self_declared_adult' from study_sharing_eligibility where user_id = '00000000-0000-0000-0000-00000000f002'), '5c método registrado');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f002';
set role authenticated;
select set_study_sharing(false, 'v1');
reset role;
select t_ok(not _student_shares('00000000-0000-0000-0000-00000000f002'), '5d adulto revoga quando quiser');
select '== PASSARAM os testes da unificação do responsável ==' as resultado;
