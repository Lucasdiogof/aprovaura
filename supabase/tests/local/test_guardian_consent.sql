-- Testes LOCAIS da migration 20261231000200_guardian_consent.sql (Postgres descartável; nunca remoto).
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
  ('00000000-0000-0000-0000-00000000f001', 'menor@t.test', now()),
  ('00000000-0000-0000-0000-00000000f002', 'adulto@t.test', now());
insert into profiles (id, name) values ('00000000-0000-0000-0000-00000000f001', 'Joana Menor Silva') on conflict (id) do update set name = excluded.name;

-- 1. pedido para menor
select service_create_guardian_request('00000000-0000-0000-0000-00000000f001', '13_15', ' Mae@Exemplo.com ') as tok \gset
select t_ok(length(:'tok') = 64, 'token com 256 bits (64 hex)');
select t_ok((select token_hash <> :'tok' and token_hash = _sha256_hex(:'tok') and guardian_email = 'mae@exemplo.com' from guardian_consent_requests), 'só o hash é gravado; e-mail normalizado');
select t_ok((select age_band = '13_15' from user_age_declarations where user_id = '00000000-0000-0000-0000-00000000f001'), 'faixa do menor registrada');
select t_ok(not _student_shares('00000000-0000-0000-0000-00000000f001'), 'pendente: NÃO compartilha');
select t_ok(peek_guardian_consent(:'tok')->>'status' = 'pending' and peek_guardian_consent(:'tok')->>'student_name' = 'Joana', 'peek mostra só o primeiro nome');
select t_ok(peek_guardian_consent('lixo')->>'status' = 'invalid', 'token inválido');

-- 2. o menor (authenticated) não consegue fabricar a autorização nem o token
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f001';
set role authenticated;
select t_err($$select service_create_guardian_request('00000000-0000-0000-0000-00000000f001','13_15','x@y.com')$$, '42501', 'menor não chama a função de serviço');
select t_err($$select set_study_sharing(true,'v1')$$, 'P0051', 'menor sem elegibilidade não autoriza sozinho');
select t_err($$select authorize_adult_sharing()$$, 'P0053', 'menor não usa o caminho de adulto');
select t_err($$select * from guardian_consent_requests$$, '42501', 'tabela de pedidos inacessível ao cliente');
select t_ok(get_my_sharing_authorization()->'pending'->>'email_masked' = 'ma***@exemplo.com', 'tela do aluno vê e-mail mascarado');
reset role;

-- 3. e-mail do próprio aluno é recusado; pedido novo substitui o pendente
select t_err($$select service_create_guardian_request('00000000-0000-0000-0000-00000000f001','13_15','menor@t.test')$$, 'P0058', 'e-mail do responsável não pode ser o do aluno');
select t_err($$select service_create_guardian_request('00000000-0000-0000-0000-00000000f001','adult','a@b.com')$$, 'P0053', 'faixa adulta não usa o fluxo do responsável');
select service_create_guardian_request('00000000-0000-0000-0000-00000000f001', '13_15', 'mae@exemplo.com') as tok2 \gset
select t_ok(respond_guardian_consent(:'tok', true)->>'status' = 'superseded', 'link antigo substituído não vale');
select t_ok((select count(*) from guardian_consent_requests where status = 'pending') = 1, 'um único pedido pendente');

-- 4. anônimo (responsável) confirma
set role anon;
select t_ok(respond_guardian_consent(:'tok2', true)->>'status' = 'confirmed', 'responsável confirma sem login');
select t_ok(respond_guardian_consent(:'tok2', true)->>'status' = 'already', 'confirmar de novo é idempotente');
reset role;
select t_ok(_student_shares('00000000-0000-0000-0000-00000000f001'), 'menor com autorização do responsável passa a compartilhar');
select t_ok((select method = 'guardian_consent' and status = 'verified' from study_sharing_eligibility where user_id = '00000000-0000-0000-0000-00000000f001'), 'elegibilidade method=guardian_consent');
select t_ok((select granted and guardian_consent and declared_minor from study_sharing_consents where user_id = '00000000-0000-0000-0000-00000000f001' order by id desc limit 1), 'consentimento do menor gravado com guardian_consent');
select t_ok(exists (select 1 from admin_audit_log where action = 'guardian_consent.confirm'), 'auditado');

-- 5. o aluno pode desligar e religar (elegibilidade vale); o responsável pode revogar
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f001';
set role authenticated;
select set_study_sharing(false, 'v1');
select set_study_sharing(true, 'v1');
reset role;
select t_ok(_student_shares('00000000-0000-0000-0000-00000000f001'), 'aluno menor religa com elegibilidade do responsável');
set role anon;
select t_ok(respond_guardian_consent(:'tok2', false)->>'status' = 'revoked', 'responsável revoga pelo mesmo link');
reset role;
select t_ok(not _student_shares('00000000-0000-0000-0000-00000000f001'), 'revogado: não compartilha');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f001';
set role authenticated;
select t_err($$select set_study_sharing(true,'v1')$$, 'P0051', 'revogado: aluno não religa sozinho');
reset role;

-- 6. expiração, recusa e limite
select service_create_guardian_request('00000000-0000-0000-0000-00000000f001', '16_17', 'pai@exemplo.com') as tok3 \gset
update guardian_consent_requests set expires_at = now() - interval '1 minute' where status = 'pending';
select t_ok(respond_guardian_consent(:'tok3', true)->>'status' = 'expired', 'link expirado não confirma');
select t_ok(not _student_shares('00000000-0000-0000-0000-00000000f001'), 'expirado: segue sem compartilhar');
select service_create_guardian_request('00000000-0000-0000-0000-00000000f001', '16_17', 'pai@exemplo.com') as tok4 \gset
select t_ok(respond_guardian_consent(:'tok4', false)->>'status' = 'declined', 'responsável pode recusar');
select t_ok(respond_guardian_consent(:'tok4', true)->>'status' = 'declined', 'recusado não vira confirmado');
select service_create_guardian_request('00000000-0000-0000-0000-00000000f001', '16_17', 'pai@exemplo.com');
select t_err($$select service_create_guardian_request('00000000-0000-0000-0000-00000000f001','16_17','pai@exemplo.com')$$, 'P0059', 'limite de 5 pedidos em 24 h');

-- 7. adulto: autorização própria
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f002';
set role authenticated;
select t_err($$select authorize_adult_sharing()$$, 'P0053', 'sem declarar faixa adulta não autoriza');
select set_my_age_band('adult');
select authorize_adult_sharing('v1');
reset role;
select t_ok(_student_shares('00000000-0000-0000-0000-00000000f002'), 'adulto autoriza por si e passa a compartilhar');
select t_ok((select method = 'self_declared_adult' from study_sharing_eligibility where user_id = '00000000-0000-0000-0000-00000000f002'), 'método registrado');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000f002';
set role authenticated;
select set_study_sharing(false, 'v1');
reset role;
select t_ok(not _student_shares('00000000-0000-0000-0000-00000000f002'), 'adulto revoga quando quiser');
select '== PASSARAM os testes do consentimento do responsável ==' as resultado;
