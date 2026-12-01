-- Testes LOCAIS da migration 20270101000100 (idade neutra, cadastro assistido, portão de menores). Postgres descartável.
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function t_err(p_sql text, p_code text, p_msg text) returns void language plpgsql as $$
begin
  execute p_sql; raise exception 'FALHOU - % (não falhou)', p_msg;
exception when others then
  if sqlstate = 'P0001' and sqlerrm like 'FALHOU%' then raise; end if;
  if sqlstate <> p_code then raise exception 'FALHOU - % (veio % %)', p_msg, sqlstate, sqlerrm; end if;
  raise notice 'ok - %', p_msg;
end $$;
grant usage on schema public to authenticated, anon;

insert into auth.users (id, email, email_confirmed_at) values
 ('00000000-0000-0000-0000-0000000000a1','adm@t.test',now()),
 ('00000000-0000-0000-0000-0000000000d1','adulto@t.test',now()),
 ('00000000-0000-0000-0000-0000000000d2','crianca@t.test',now()),
 ('00000000-0000-0000-0000-0000000000d3','teen14@t.test',now()),
 ('00000000-0000-0000-0000-0000000000d4','teen17@t.test',now()),
 ('00000000-0000-0000-0000-0000000000d5','legado@t.test',now());
insert into email_verifications (user_id, verified_at, method) select id, now(), 'otp' from auth.users on conflict do nothing;
insert into app_admins (user_id) values ('00000000-0000-0000-0000-0000000000a1') on conflict do nothing;
insert into profiles (id, name, username) values
 ('00000000-0000-0000-0000-0000000000d1','Ana Adulta','ana.ad'),('00000000-0000-0000-0000-0000000000d2','Pedro Crianca','pedro.cr'),
 ('00000000-0000-0000-0000-0000000000d3','Bia Teen','bia.teen'),('00000000-0000-0000-0000-0000000000d4','Leo Teen','leo.teen'),
 ('00000000-0000-0000-0000-0000000000d5','Lia Legado','lia.leg') on conflict (id) do update set name = excluded.name, username = excluded.username;
update commercial_config set launch_marker = now() - interval '1 day';

-- 1. sem política de corte: quem não informou a data NÃO é bloqueado (transição)
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000d5') is null, '1a conta sem data não é bloqueada (transição)');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d5';
set role authenticated;
select t_ok((get_my_age_status()->>'known')::boolean = false and get_my_age_status()->>'blocked' is null, '1b status: desconhecida, sem bloqueio (app pede a data)');
select t_err($$select set_my_birth_date(current_date + 1)$$, 'P0053', '1c data futura recusada');
select t_err($$select set_my_birth_date(date '1850-01-01')$$, 'P0053', '1d data absurda recusada');
reset role;

-- 2. adulto: nada muda; não há o que pedir ao responsável
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d1';
set role authenticated;
select set_my_birth_date((current_date - interval '30 years')::date);
select t_ok(get_my_age_status()->>'blocked' is null and not (get_my_age_status()->>'minor')::boolean, '2a adulto livre');
reset role;
select t_err($$select guardian_create_request('00000000-0000-0000-0000-0000000000d1', 'resp@t.test', false)$$, 'P0072', '2b adulto não gera pedido de responsável');

-- 3. criança (10 anos): bloqueada no SERVIDOR; só o mínimo acessível
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d2';
set role authenticated;
select set_my_birth_date((current_date - interval '10 years')::date);
select t_ok(get_my_age_status()->>'blocked' = 'guardian_required' and (get_my_age_status()->>'needs_use')::boolean, '3a criança: guardian_required');
set request.path = '/rpc/get_questions';
select t_err($$select app_pre_request()$$, 'PT403', '3b conteúdo recusado com PT403 mesmo com modelo comercial desligado');
set request.path = '/rpc/get_my_age_status';
select app_pre_request();
set request.path = '/rpc/set_my_birth_date';
select app_pre_request();
select t_ok(true, '3c status/data de nascimento seguem acessíveis');
set request.path = '/rpc/get_purchase_account_token';
select t_err($$select app_pre_request()$$, 'PT403', '3d compra recusada para menor sem autorização');
reset request.path;
select t_ok(get_my_access()->>'age_block' = 'guardian_required' and (get_my_access()->>'allowed')::boolean = false
  and get_my_access()->>'offline_grant' is null, '3e get_my_access: sem acesso e sem autorização offline');
reset role;
select t_ok(not exists (select 1 from trial_grants where user_id = '00000000-0000-0000-0000-0000000000d2'), '3f teste de 72h NÃO começou');
select t_err($$select guardian_create_request('00000000-0000-0000-0000-0000000000d2', 'crianca@t.test', false)$$, 'P0073', '3g e-mail do responsável igual ao da conta recusado');
select t_err($$select guardian_create_request('00000000-0000-0000-0000-0000000000d2', 'invalido', false)$$, 'P0073', '3h e-mail inválido recusado');
select guardian_create_request('00000000-0000-0000-0000-0000000000d2', 'Mae@T.test', false, 'iphash') as tok \gset
select t_ok(length(:'tok') = 64, '3i token de 256 bits devolvido só à função de serviço');
select t_ok(not exists (select 1 from guardian_requests where token_hash = :'tok'), '3j o banco guarda só o hash do token');
select t_err($$select guardian_create_request('00000000-0000-0000-0000-0000000000d2', 'outro@t.test', false)$$, 'P0074', '3k novo pedido em menos de 5 min recusado');
select t_ok(guardian_status(:'tok')->>'state' = 'pending' and guardian_status(:'tok')->>'child_name' = 'Pedro'
  and guardian_status(:'tok')->>'child_email_masked' like 'c***@%', '3l página do responsável: primeiro nome e e-mail mascarado');
select t_ok(guardian_status('x')->>'state' = 'invalid', '3m token inválido');
-- sem autorização nada muda
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000d2') = 'guardian_required', '3n continua bloqueada até autorizar');

-- 4. autorização do responsável (uso único)
select t_err(format($$select guardian_decide(%L, true, false, false)$$, :'tok'), 'P0078', '4a sem declaração de maior de 18/responsável: recusa');
select t_err(format($$select guardian_decide(%L, false, true, true)$$, :'tok'), 'P0078', '4b criança exige autorizar o USO');
select guardian_decide(:'tok', true, false, true, 'iphash');
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000d2') is null, '4c autorizada: acesso liberado');
select t_err(format($$select guardian_decide(%L, true, false, true)$$, :'tok'), 'P0076', '4d token de uso único não autoriza duas vezes');
select t_ok((select count(*) from guardian_grants where user_id = '00000000-0000-0000-0000-0000000000d2' and scope = 'use' and granted and text_version = 'g1') = 1, '4e registro com versão do texto');
select t_ok(not _guardian_scope_ok('00000000-0000-0000-0000-0000000000d2', 'share'), '4f compartilhar NÃO foi autorizado junto (escopo separado)');
select t_ok(exists (select 1 from trial_grants where user_id = '00000000-0000-0000-0000-0000000000d2'
   and ends_at > now() + interval '71 hours'), '4g as 72h começam só após a autorização');
-- revogação individual
select guardian_set_scope(:'tok', 'use', false);
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000d2') = 'guardian_required', '4h revogar o uso bloqueia de novo');
select guardian_set_scope(:'tok', 'use', true);
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000d2') is null, '4i reautorizar pelo mesmo link');
select t_err($$update guardian_grants set granted = true$$, 'P0011', '4j histórico de autorizações é append-only');

-- 5. compartilhamento com professor = autorização SEPARADA
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d2';
set role authenticated;
select t_ok((get_study_sharing()->>'needs_guardian')::boolean and not (get_study_sharing()->>'eligible')::boolean, '5a criança: compartilhar depende do responsável');
select t_err($$select set_study_sharing(true, 'v1')$$, 'P0051', '5b criança não liga compartilhamento sem autorização do responsável');
reset role;
select guardian_set_scope(:'tok', 'share', true);
set role authenticated;
select set_study_sharing(true, 'v1');
reset role;
select t_ok(_student_shares('00000000-0000-0000-0000-0000000000d2'), '5c com as duas autorizações (responsável + aluno) compartilha');
select guardian_set_scope(:'tok', 'share', false);
select t_ok(not _student_shares('00000000-0000-0000-0000-0000000000d2'), '5d responsável revoga só o compartilhamento');
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000d2') is null, '5e revogar compartilhamento não tira o uso do app');
select t_ok(coalesce((select granted from study_sharing_consents where user_id = '00000000-0000-0000-0000-0000000000d2' order by id desc limit 1), false) = false, '5f consentimento do aluno também volta a desligado');

-- 6. adolescente 14: uso depende do responsável (limiar 16, ajustável); 17: uso livre, compartilhamento depende
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d3';
set role authenticated;
select set_my_birth_date((current_date - interval '14 years')::date);
select t_ok(get_my_age_status()->>'blocked' = 'guardian_required', '6a 14 anos: autorização do responsável');
select t_err($$select set_my_birth_date((current_date - interval '30 years')::date)$$, 'P0054', '6b menor não "envelhece" a data sozinho');
select set_my_birth_date((current_date - interval '13 years')::date);
select t_ok(true, '6c corrigir para mais novo é livre');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d4';
select set_my_birth_date((current_date - interval '17 years')::date);
select t_ok(get_my_age_status()->>'blocked' is null and (get_my_age_status()->>'needs_share')::boolean and not (get_my_age_status()->>'needs_use')::boolean,
  '6d 17 anos: uso livre; compartilhar exige responsável');
select t_err($$select set_study_sharing(true, 'v1')$$, 'P0051', '6e 17 anos não compartilha sem responsável');
reset role;

-- 7. pedido vencido não autoriza e perde o e-mail
select guardian_create_request('00000000-0000-0000-0000-0000000000d3', 'pai@t.test', false) as tok2 \gset
update guardian_requests set expires_at = now() - interval '1 minute', created_at = now() - interval '2 days' where token_hash = encode(digest(:'tok2', 'sha256'), 'hex');
select t_err(format($$select guardian_decide(%L, true, false, true)$$, :'tok2'), 'P0077', '7a pedido vencido recusado');
select t_ok(guardian_status(:'tok2')->>'state' = 'expired', '7b status expirado');
select guardian_create_request('00000000-0000-0000-0000-0000000000d3', 'pai2@t.test', false) as tok3 \gset
select t_ok((select count(*) from guardian_requests where user_id = '00000000-0000-0000-0000-0000000000d3' and status = 'expired' and guardian_email is null) = 1, '7c vencido perde o e-mail do responsável');
select t_ok((select count(*) from guardian_requests where user_id = '00000000-0000-0000-0000-0000000000d3' and status = 'pending') = 1, '7d só um pedido pendente por conta');
select guardian_cancel_request(:'tok3');
select t_ok(guardian_status(:'tok3')->>'state' = 'invalid', '7e pedido cancelado (e-mail não saiu) deixa de valer');

-- 8. política de corte: contas novas sem data ficam em age_required; antigas e administradores não
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;
select admin_set_age_policy('{"unknown_blocked_since":"2020-01-01T00:00:00Z"}'::jsonb);
reset role;
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000d5') = 'age_required', '8a conta nova sem data: age_required');
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000a1') is null, '8b administrador isento');
update age_policy set unknown_blocked_since = now() + interval '1 day';
select t_ok(_age_blocked('00000000-0000-0000-0000-0000000000d5') is null, '8c conta anterior ao corte segue como estava');
update age_policy set unknown_blocked_since = '2020-01-01';
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d5';
set role authenticated;
set request.path = '/rpc/get_questions';
select t_err($$select app_pre_request()$$, 'PT403', '8d age_required barra conteúdo');
set request.path = '/rpc/set_my_birth_date';
select app_pre_request();
select set_my_birth_date((current_date - interval '25 years')::date);
select t_ok(get_my_age_status()->>'blocked' is null, '8e informar a data libera (adulto)');
reset request.path;
reset role;

-- 9. exclusão pelo responsável: token vale; a conta e os dados somem em cascata
select guardian_account_for_delete(:'tok') as victim \gset
select t_ok(:'victim' = '00000000-0000-0000-0000-0000000000d2', '9a token devolve a conta certa');
delete from auth.users where id = :'victim';
select t_ok(not exists (select 1 from user_birth where user_id = :'victim') and not exists (select 1 from guardian_requests where user_id = :'victim')
  and not exists (select 1 from guardian_grants where user_id = :'victim'), '9b exclusão em cascata (data, pedidos, autorizações)');
select t_err(format($$select guardian_account_for_delete(%L)$$, :'tok'), 'P0075', '9c token deixa de valer');

-- 10. funções de serviço não são acessíveis ao app
set role authenticated;
select t_err($$select guardian_create_request('00000000-0000-0000-0000-0000000000d3', 'x@t.test', false)$$, '42501', '10a guardian_create_request não é chamável pelo cliente');
select t_err($$select guardian_decide('x', true, true, true)$$, '42501', '10b guardian_decide não é chamável pelo cliente');
select t_err($$select count(*) from guardian_requests$$, '42501', '10c tabelas fechadas ao cliente');
reset role;
select 'TESTES PASSARAM';
