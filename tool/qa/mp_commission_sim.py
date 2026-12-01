"""SIMULADO (banco real, rollback garantido): comissao de parceiro sem duplicar, em ambiente production.
Roda tudo num DO que termina em RAISE EXCEPTION (nada e gravado). Uso: python tool/qa/mp_commission_sim.py"""
import sys,re,json
sys.path.insert(0,r"C:\Users\lucas\AndroidStudioProjects\aura\scripts\i18n")
from _db import run
SQL = r"""
do $$
declare s uuid; p uuid; tok uuid; r jsonb := '{}'::jsonb; x jsonb; pid uuid; ext text := 'QA-SIM-'||gen_random_uuid();
  pay jsonb;
begin
  select student_id, partner_id into s, p from partner_links pl
    where _partner_bps_at(pl.partner_id, now()) is not null limit 1;
  if s is null then raise exception 'RESULT:%', '{"skip":"sem parceiro com vinculo ativo"}'; end if;
  select token into tok from purchase_account_tokens where user_id = s;
  if tok is null then insert into purchase_account_tokens(user_id) values (s) returning token into tok; end if;
  pay := jsonb_build_object('external_id', ext, 'gross_cents', 1990, 'fee_cents', 12, 'fee_source','reported','tax_source','reported','paid_at', now());
  x := payments_ingest_event('mercadopago','production','ev-a-'||ext,'pix_paid',now(),tok,'pix:'||ext,'monthly','active',null,null,null,pay,null);
  r := r || jsonb_build_object('1_primeiro_aprovado', x->>'status');
  x := payments_ingest_event('mercadopago','production','ev-b-'||ext,'pix_paid',now(),tok,'pix:'||ext,'monthly','active',null,null,null,pay,null);
  r := r || jsonb_build_object('2_mesmo_pagamento_outro_evento', x->>'status');
  x := payments_ingest_event('mercadopago','production','ev-a-'||ext,'pix_paid',now(),tok,'pix:'||ext,'monthly','active',null,null,null,pay,null);
  r := r || jsonb_build_object('3_evento_repetido_duplicate', x->'duplicate');
  select id into pid from payments where provider='mercadopago' and external_id=ext;
  r := r || jsonb_build_object('payments_rows', (select count(*) from payments where provider='mercadopago' and external_id=ext),
    'partner_com_cents', (select commission_cents from payments where id=pid),
    'ledger_rows_apos_aprovacao', (select count(*) from commission_ledger where payment_id=pid),
    'ledger_sum', (select coalesce(sum(amount_cents),0) from commission_ledger where payment_id=pid));
  -- reembolso parcial (500) enviado 2x com o mesmo external_ref
  perform payments_ingest_event('mercadopago','production','ev-r1-'||ext,'refund',now(),tok,'pix:'||ext,'monthly','canceled',null,now()+interval '10 days',null,null,
    jsonb_build_object('external_id',ext,'refund_cents',500,'external_ref','mp-refund:'||ext||':5'));
  perform payments_ingest_event('mercadopago','production','ev-r2-'||ext,'refund',now(),tok,'pix:'||ext,'monthly','canceled',null,now()+interval '10 days',null,null,
    jsonb_build_object('external_id',ext,'refund_cents',500,'external_ref','mp-refund:'||ext||':5'));
  r := r || jsonb_build_object('refunds_apos_parcial_x2', (select count(*) from payment_refunds where payment_id=pid),
    'ledger_sum_apos_parcial', (select coalesce(sum(amount_cents),0) from commission_ledger where payment_id=pid));
  -- chargeback do restante
  perform payments_ingest_event('mercadopago','production','ev-c-'||ext,'refund',now(),tok,'pix:'||ext,'monthly','refunded',null,null,null,null,
    jsonb_build_object('external_id',ext,'charged_back',true,'external_ref','mp-refund:'||ext||':cb'));
  perform payments_ingest_event('mercadopago','production','ev-c2-'||ext,'refund',now(),tok,'pix:'||ext,'monthly','refunded',null,null,null,null,
    jsonb_build_object('external_id',ext,'charged_back',true,'external_ref','mp-refund:'||ext||':cb'));
  r := r || jsonb_build_object('refunds_apos_chargeback_x2', (select count(*) from payment_refunds where payment_id=pid),
    'ledger_sum_final_deve_ser_0', (select coalesce(sum(amount_cents),0) from commission_ledger where payment_id=pid),
    'status_pagamento', (select status from payments where id=pid));
  raise exception 'RESULT:%', r::text;
end $$;
"""
try: run(SQL, write=True)
except SystemExit as e:
    m = re.search(r'RESULT:(\{.*?\})', str(e).replace('\\"','"'))
    print(json.dumps(json.loads(m.group(1)), indent=1, ensure_ascii=False) if m else e)
