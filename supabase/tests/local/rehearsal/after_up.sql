-- Verificações DEPOIS de aplicar 20270101000100 + 0200 + 20270102000100 sobre a representação sanitizada da produção.
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;
create or replace function fxtok(p_name text) returns text language sql as $$ select token from fx.tok where name = p_name $$;

-- 1. Links antigos continuam válidos (mesmo sha256) ------------------------------------------------------------------------------
select t_ok((select count(*) from guardian_requests where text_version = 'legacy-consent-v1') = (select count(*) from guardian_consent_requests),
  '1a todos os pedidos antigos foram migrados (mesma contagem)');
select t_ok(not exists (select 1 from guardian_consent_requests o where not exists (select 1 from guardian_requests r where r.token_hash = o.token_hash and r.id = o.id)),
  '1b mesmo id e MESMO token_hash (sha256) para cada pedido antigo');
select t_ok(guardian_status(fxtok('confirmed'))->>'state' = 'granted' and (guardian_status(fxtok('confirmed'))->>'share_granted')::boolean, '1c confirmado: link abre como autorizado, compartilhamento concedido');
select t_ok(guardian_status(fxtok('confirmed_b'))->>'state' = 'granted', '1d outro confirmado também');
select t_ok(guardian_status(fxtok('pending_valid'))->>'state' = 'pending' and guardian_status(fxtok('pending_valid'))->>'child_name' = 'Aluno', '1e pendente válido segue pendente e mostra o primeiro nome');
select t_ok(guardian_status(fxtok('pending_after_superseded'))->>'state' = 'pending', '1f pendente após superseded segue pendente');
select t_ok(guardian_status(fxtok('pending_expired'))->>'state' = 'expired', '1g pendente vencido = expirado');
select t_ok(guardian_status(fxtok('expired'))->>'state' = 'expired' and guardian_status(fxtok('declined'))->>'state' = 'expired', '1h expirado/recusado = expirado');
select t_ok(guardian_status(fxtok('superseded'))->>'state' = 'invalid', '1i substituído = inválido');
select t_ok(guardian_status(fxtok('revoked'))->>'state' = 'granted' and not (guardian_status(fxtok('revoked'))->>'share_granted')::boolean, '1j revogado: abre, sem compartilhamento');
select t_ok((select count(*) from guardian_requests where guardian_email is not null) = 2, '1k e-mail do responsável só nos 2 pedidos pendentes vigentes (minimização)');
select t_ok(guardian_public_check(null, fxtok('confirmed')) = 'ok', '1l verificação de abuso aceita o link antigo');

-- 2. Vínculos, aceites e autorizações preservados --------------------------------------------------------------------------------
select t_ok((select count(*) from partner_links) = 2, '2a vínculos aluno-professor intactos');
select t_ok((select count(*) from study_sharing_consents) = 2 + 3, '2b consentimentos intactos (2 reais + 3 sintéticos)');
select t_ok(not exists (select 1 from fx.shares_before b where _student_shares(b.user_id) is distinct from b.shares),
  '2c _student_shares idêntico ao de antes da migração para as 18 contas');
select t_ok(_student_shares('11111111-0000-0000-0000-000000000005') and _student_shares('11111111-0000-0000-0000-000000000012'), '2d alunos com autorização antiga seguem compartilhando');
select t_ok(not _student_shares('11111111-0000-0000-0000-000000000008'), '2e revogado segue sem compartilhar');
select t_ok((select count(*) from guardian_grants where scope = 'share' and granted) = 2 and (select count(*) from guardian_grants where scope = 'share' and not granted) = 1,
  '2f grants migrados: 2 concedidos + 1 revogado');
select t_ok((select count(*) from guardian_consent_requests) = 9, '2g tabela do portal anterior preservada (somente leitura)');

-- 3. Ninguém é barrado na transição; política NÃO ativada ----------------------------------------------------------------------
select t_ok((select unknown_blocked_since is null from age_policy), '3a unknown_blocked_since permanece NULL');
select t_ok((select count(*) from auth.users where _age_blocked(id) is not null) = 0, '3b nenhuma das 18 contas fica bloqueada por idade');
select t_ok((select count(*) from user_age_declarations) = 9, '3c declarações de faixa preservadas');
select t_ok((select use_guardian_below = 16 and share_guardian_below = 18 and ai_guardian_below = 18 and request_ttl_days = 7 from age_policy), '3d limiares provisórios (16/18/18) e 7 dias');

-- 4. IA: idade desconhecida NÃO libera ------------------------------------------------------------------------------------------
select t_ok((select count(*) from auth.users where essay_ai_allowed_for_user(id)) = 0, '4a nenhuma conta sem idade informada usa IA (inclui faixa de menor sem data)');
select t_ok(essay_ai_gate('11111111-0000-0000-0000-000000000003')->>'code' = 'age_required', '4b faixa 16_17 sem data => age_required');

