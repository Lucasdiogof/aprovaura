-- Conciliação do imposto (Mercado Pago com tax_mode = 'pending'): o imposto NUNCA é inventado.
-- Antes, p_tax_cents nulo virava 0 em silêncio e a taxa ainda estimada podia ser travada como "oficial".
-- Agora: o imposto precisa ser informado (0 só se informado explicitamente), e só se concilia pagamento cuja taxa o provedor informou.
create or replace function admin_reconcile_payment_tax(p_provider text, p_external_id text, p_tax_cents bigint) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare p payments%rowtype; v jsonb;
begin
  perform require_admin();
  if p_tax_cents is null or p_tax_cents < 0 then raise exception 'tax required' using errcode = 'P0050'; end if;
  select * into p from payments where provider = p_provider and external_id = p_external_id;
  if not found then raise exception 'payment not found' using errcode = 'P0040'; end if;
  if p.fee_source <> 'reported' then raise exception 'fee not reported yet' using errcode = 'P0050'; end if;
  v := record_payment_reconciliation(p_provider, p_external_id, p.fee_cents, p_tax_cents);
  perform audit_event('payment.reconcile_tax', 'payment', p.id::text, null, jsonb_build_object('tax_cents', p_tax_cents), null);
  return v;
end $$;
