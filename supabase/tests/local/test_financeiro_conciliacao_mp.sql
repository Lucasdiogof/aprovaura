-- Testes LOCAIS: conciliação do Mercado Pago com tax_mode = 'pending' feita pelo admin (sem inventar imposto). Postgres descartável.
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

grant usage on schema public to authenticated;
insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-0000000000a1', 'adm@t.test', now()),
  ('00000000-0000-0000-0000-0000000000b1', 'prof@t.test', now()), ('00000000-0000-0000-0000-0000000000c1', 'aluno@t.test', now());
insert into email_verifications (user_id, verified_at, method) values ('00000000-0000-0000-0000-0000000000a1', now(), 'otp') on conflict do nothing;
insert into app_admins (user_id) values ('00000000-0000-0000-0000-0000000000a1') on conflict do nothing;
insert into partners (id, user_id, display_name, referral_code, commission_bps, started_at)
 values ('00000000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000b1', 'Prof', 'PROFTST', 5000, now() - interval '30 days');
insert into partner_links (student_id, partner_id, source, linked_at) values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000f1', 'signup', now() - interval '20 days');
insert into purchase_account_tokens (user_id, token) values ('00000000-0000-0000-0000-0000000000c1', 'a0000000-0000-0000-0000-000000000001');
select tax_mode from payment_providers_config where provider = 'mercadopago' and environment = 'production' \gset
select t_ok(:'tax_mode' = 'pending', 'MP em producao nasce com tax_mode pending');

-- pagamento MP de cartão anual: taxa informada 10,00; imposto ainda estimado
select payments_ingest_event('mercadopago', 'production', 'e1', 'card_paid', now(), 'a0000000-0000-0000-0000-000000000001'::uuid, 'pre:1', 'annual', 'active',
  now(), now() + interval '365 days', true, '{"external_id":"900","gross_cents":18990,"fee_cents":1000,"fee_source":"reported"}', null);
select t_ok((select reconciliation_status = 'pending' and net_cents = 17990 from payments where external_id = '900'), 'MP: pagamento nasce pendente (imposto estimado)');

set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
set role authenticated;
-- caminho do relatório do MP: sem imposto na linha, NÃO concilia (não inventa)
select (admin_import_report('mercadopago', 'mp_release', current_date, 'mp.csv', repeat('a', 64),
  '[{"ref":"900","gross_cents":18990,"fee_cents":1000,"net_cents":17990}]'::jsonb)->>'unmatched')::int as um \gset
select t_ok(:um = 1, 'relatório MP sem imposto: linha fica sem par (nada é inventado)');
-- caminho do admin: imposto digitado
select t_err($$select admin_reconcile_payment_tax('mercadopago', '900', null)$$, 'P0050', 'imposto nulo é recusado (nunca vira 0 em silêncio)');
select t_err($$select admin_reconcile_payment_tax('mercadopago', '900', -1)$$, 'P0050', 'imposto negativo recusado');
select t_err($$select admin_reconcile_payment_tax('mercadopago', '900', 18000)$$, 'P0050', 'taxa + imposto acima do bruto recusado');
select admin_reconcile_payment_tax('mercadopago', '900', 500) as r1 \gset
reset role;
select t_ok((:'r1'::jsonb->>'changed')::boolean, 'admin concilia informando o imposto');
select t_ok((select reconciliation_status = 'reconciled' and tax_cents = 500 and net_cents = 17490 and commission_cents = 8745 and tax_source = 'reported' from payments where external_id = '900'), 'MP: líquido e comissão recalculados com o imposto informado');
select t_ok((select sum(amount_cents) = 8745 from commission_ledger), 'MP: comissão lançada no razão só após conciliar');
set role authenticated;
select (admin_reconcile_payment_tax('mercadopago', '900', 999)->>'changed')::boolean as again \gset
reset role;
select t_ok(not :'again'::boolean and (select tax_cents = 500 from payments where external_id = '900'), 'conciliar de novo não altera (idempotente)');
-- taxa ainda estimada não pode ser travada como oficial
select payments_ingest_event('mercadopago', 'production', 'e2', 'card_paid', now(), 'a0000000-0000-0000-0000-000000000001'::uuid, 'pre:1', 'annual', 'active',
  now(), now() + interval '365 days', true, '{"external_id":"901","gross_cents":18990}', null);
set role authenticated;
select t_err($$select admin_reconcile_payment_tax('mercadopago', '901', 500)$$, 'P0050', 'taxa estimada: não concilia');
reset role;
-- não-admin não concilia
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
set role authenticated;
select t_err($$select admin_reconcile_payment_tax('mercadopago', '901', 500)$$, '42501', 'aluno não concilia');
reset role;
do $$ begin raise notice 'PASSARAM: conciliação MP pelo admin'; end $$;
