-- Testes LOCAIS do financeiro dos 3 provedores (Apple, Google, Mercado Pago) via payments_ingest_event. Postgres descartável; nunca remoto.
-- Bruto/taxa/líquido, comissão (50% do líquido, só com valores reportados), idempotência, reembolso parcial/total, chargeback,
-- isolamento sandbox (sem receita/comissão; entitlement só vale para payment_test_users). Valores fictícios.
\set ON_ERROR_STOP on
set client_min_messages = notice;
create or replace function t_ok(p_ok boolean, p_msg text) returns void language plpgsql as $$
begin if p_ok is not true then raise exception 'FALHOU - %', p_msg; end if; raise notice 'ok - %', p_msg; end $$;

insert into auth.users (id, email, email_confirmed_at) values
 ('00000000-0000-0000-0000-0000000000b1', 'prof@t.test', now()), ('00000000-0000-0000-0000-0000000000c1', 'alunop@t.test', now()),
 ('00000000-0000-0000-0000-0000000000c2', 'aluno@t.test', now()), ('00000000-0000-0000-0000-0000000000c3', 'teste@t.test', now());
insert into partners (id, user_id, display_name, referral_code, commission_bps, started_at)
 values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000b1', 'Prof Teste', 'PROFTST', 5000, now() - interval '30 days');
insert into partner_links (student_id, partner_id, source, linked_at) values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000f1', 'signup', now() - interval '20 days');
insert into purchase_account_tokens (user_id, token) values ('00000000-0000-0000-0000-0000000000c1', 'a0000000-0000-0000-0000-000000000001'),
 ('00000000-0000-0000-0000-0000000000c2', 'a0000000-0000-0000-0000-000000000002'), ('00000000-0000-0000-0000-0000000000c3', 'a0000000-0000-0000-0000-000000000003');
insert into payment_test_users (user_id) values ('00000000-0000-0000-0000-0000000000c3');

create or replace function ev(p_prov text, p_env text, p_eid text, p_type text, p_tok text, p_ref text, p_plan text, p_state text, p_pay jsonb, p_refund jsonb default null)
returns jsonb language sql as $$
  select payments_ingest_event(p_prov, p_env, p_eid, p_type, now(), p_tok::uuid, p_ref, p_plan, p_state, now(), now() + interval '30 days', true, p_pay, p_refund) $$;

-- Mercado Pago cartão anual: bruto 189,90, taxa informada 10,00 -> líquido 179,90; comissão 50% = 89,95
select ev('mercadopago', 'production', 'mp:auth:1:approved', 'card_paid', 'a0000000-0000-0000-0000-000000000001', 'pre:1', 'annual', 'active',
  '{"external_id":"900","gross_cents":18990,"fee_cents":1000,"fee_source":"reported","paid_at":"2026-12-01T10:00:00Z"}') as r1 \gset
select t_ok(:'r1'::jsonb->>'status' = 'processed', 'MP: evento processado');
select t_ok((select gross_cents = 18990 and fee_cents = 1000 and net_cents = 17990 and commission_cents = 8995 and lucksrei_cents = 8995 and commission_bps = 5000 from payments where external_id = '900'), 'MP: bruto, taxa, líquido e comissão de 50% do líquido');
select t_ok((select reconciliation_status = 'pending' and tax_source = 'estimated' from payments where external_id = '900'), 'MP: imposto segue estimado (nunca vem da API) -> pagamento pendente de conciliação');
select t_ok((select count(*) = 0 from commission_ledger where payment_id = (select id from payments where external_id = '900')), 'MP: comissão sobre valor estimado NÃO entra no razão');
-- idempotência: mesmo evento, e mesmo pagamento em outro evento
select ev('mercadopago', 'production', 'mp:auth:1:approved', 'card_paid', 'a0000000-0000-0000-0000-000000000001', 'pre:1', 'annual', 'active',
  '{"external_id":"900","gross_cents":18990,"fee_cents":1000,"fee_source":"reported"}') as r2 \gset
select t_ok((:'r2'::jsonb->>'duplicate')::boolean, 'MP: reenvio do mesmo evento é duplicado');
select ev('mercadopago', 'production', 'mp:auth:1:approved-b', 'card_paid', 'a0000000-0000-0000-0000-000000000001', 'pre:1', 'annual', 'active',
  '{"external_id":"900","gross_cents":18990,"fee_cents":1000,"fee_source":"reported"}');
select t_ok((select count(*) = 1 from payments where provider = 'mercadopago'), 'MP: mesmo pagamento em outro evento não duplica receita');
-- conciliação (imposto oficial 5,00): comissão recalculada e razão lançado
select record_payment_reconciliation('mercadopago', '900', 1000, 500);
select t_ok((select net_cents = 17490 and commission_cents = 8745 and reconciliation_status = 'reconciled' from payments where external_id = '900'), 'MP: conciliação troca estimativa pelo oficial');
select t_ok((select sum(amount_cents) = 8745 from commission_ledger), 'MP: razão = comissão conciliada');
-- reembolso parcial R$ 19,90 e depois chargeback do restante
select ev('mercadopago', 'production', 'mp:payment:900:refunded:19.9', 'refund', 'a0000000-0000-0000-0000-000000000001', 'pre:1', 'annual', 'canceled', null,
  '{"external_id":"900","refund_cents":1990,"external_ref":"mp-refund:900:19.9"}');
select t_ok((select status = 'partially_refunded' from payments where external_id = '900') and (select sum(amount_cents) < 8745 from commission_ledger), 'MP: reembolso parcial reverte comissão proporcional');
select ev('mercadopago', 'production', 'mp:payment:900:charged_back', 'refund', 'a0000000-0000-0000-0000-000000000001', 'pre:1', 'annual', 'refunded', null,
  '{"external_id":"900","charged_back":true,"external_ref":"mp-refund:900:cb"}');
select t_ok((select status = 'charged_back' from payments where external_id = '900') and (select sum(amount_cents) = 0 from commission_ledger), 'MP: chargeback total zera a comissão');
select ev('mercadopago', 'production', 'mp:payment:900:charged_back-2', 'refund', 'a0000000-0000-0000-0000-000000000001', 'pre:1', 'annual', 'refunded', null,
  '{"external_id":"900","charged_back":true,"external_ref":"mp-refund:900:cb"}');
select t_ok((select count(*) = 2 from payment_refunds), 'MP: refund reenviado (mesma referência) não duplica');

-- Google: taxa NÃO informada -> estimada (fee_estimate_bps nulo = 0); aluno sem professor não gera comissão
select ev('google', 'production', 'g:1', 'purchase', 'a0000000-0000-0000-0000-000000000002', 'gtok1', 'monthly', 'active',
  '{"external_id":"GPA.1","gross_cents":1990,"paid_at":"2026-12-01T10:00:00Z"}');
select t_ok((select gross_cents = 1990 and commission_cents = 0 and partner_id is null and fee_source = 'estimated' from payments where external_id = 'GPA.1'), 'Google: aluno sem professor não gera comissão; taxa estimada');
-- Apple: valor vem da transação (189,90), não do catálogo
select ev('apple', 'production', 'a:1', 'purchase', 'a0000000-0000-0000-0000-000000000001', '2000000000001', 'annual', 'active',
  '{"external_id":"tx1","gross_cents":18990,"fee_cents":2850,"tax_cents":0,"fee_source":"reported","tax_source":"reported","paid_at":"2026-12-02T10:00:00Z"}');
select t_ok((select net_cents = 16140 and commission_cents = 8070 and reconciliation_status = 'reconciled' from payments where external_id = 'tx1')
  and (select amount_cents = 8070 from commission_ledger where payment_id = (select id from payments where external_id = 'tx1')), 'Apple: líquido 161,40 e comissão de 50% reconciliados vão ao razão');
select record_payment_refund('apple', 'tx1', now(), false, null, 0, 0, 'apple-refund-1');
select t_ok((select status = 'refunded' from payments where external_id = 'tx1') and (select coalesce(sum(amount_cents), 0) = 0 from commission_ledger where payment_id = (select id from payments where external_id = 'tx1')), 'Apple: reembolso total reverte a comissão');

-- Isolamento sandbox: sem pagamento, sem receita, sem comissão; entitlement só conta para payment_test_users
select ev('mercadopago', 'sandbox', 'mp:sbx:1', 'card_paid', 'a0000000-0000-0000-0000-000000000001', 'pre:sbx', 'monthly', 'active',
  '{"external_id":"sbx-1","gross_cents":1990,"fee_cents":120,"fee_source":"reported"}');
select ev('google', 'sandbox', 'g:sbx:1', 'purchase', 'a0000000-0000-0000-0000-000000000003', 'gsbx', 'monthly', 'active',
  '{"external_id":"GPA.SBX","gross_cents":1990}');
select t_ok((select count(*) = 0 from payments where external_id in ('sbx-1', 'GPA.SBX')), 'sandbox: nunca grava pagamento/receita');
select t_ok((select count(*) = 2 from entitlements where external_ref like 'sandbox:%'), 'sandbox: entitlement criado com prefixo sandbox:');
select t_ok(not exists (select 1 from jsonb_array_elements(compute_access('00000000-0000-0000-0000-0000000000c1')->'sources') s where s->>'source' = 'web'), 'sandbox: usuário comum NÃO recebe acesso do entitlement sandbox');
select t_ok(exists (select 1 from jsonb_array_elements(compute_access('00000000-0000-0000-0000-0000000000c3')->'sources') s where s->>'source' = 'google'), 'sandbox: payment_test_user recebe acesso do entitlement sandbox');

-- Evento não vinculado a uma conta nossa (outro app/token) não concede nada; valores inválidos rejeitados
select t_ok(ev('mercadopago', 'production', 'mp:x', 'card_paid', 'ffffffff-0000-0000-0000-000000000000', 'pre:x', 'monthly', 'active', '{"external_id":"x1","gross_cents":1990}')->>'status' = 'failed', 'token desconhecido: falha fechada');
select t_ok((select count(*) = 0 from payments where external_id = 'x1'), 'token desconhecido: sem receita');
select t_ok(ev('google', 'production', 'g:bad', 'purchase', 'a0000000-0000-0000-0000-000000000002', 'gtok2', 'monthly', 'active', '{"external_id":"bad","gross_cents":1990,"fee_cents":2000,"fee_source":"reported"}')->>'status' = 'failed', 'taxa maior que o bruto é rejeitada');
do $$ begin raise notice 'PASSARAM: financeiro dos provedores'; end $$;
