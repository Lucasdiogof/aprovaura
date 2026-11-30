-- Professor parceiro — método de recebimento (Pix OU conta bancária). ADITIVA e retrocompatível.
-- NÃO aplicar sem autorização do dono. Rollback: supabase/rollbacks/20261212000100_partner_payout_method.down.sql
--  * partners.payout_method ('pix'|'bank'); Pix legado vira 'pix'. O tipo da chave Pix é DETECTADO no servidor.
--  * Conta bancária em tabela própria (partner_payout_accounts): RLS ligada sem policy, sem trigger de auditoria
--    (a auditoria de partners registra a linha inteira; por isso banco/documento NÃO ficam em partners).
--    O titular pode ser outra pessoa. Auditoria registra só "quem mudou e o método", nunca valores.
--  * Leitura completa só por RPC de admin (auditada) ou, mascarada, pelo próprio professor.
--  * Códigos: P0054 chave Pix inválida; P0055 dados bancários inválidos; P0056 CPF/CNPJ do titular inválido;
--    P0057 código de indicação inválido (4 a 12 letras/números).
--  * Ordem de deploy: aplicar esta migration e publicar a Edge Function admin-provision-partner juntas
--    (a assinatura de admin_promote_partner mudou: p_pix_key_type/p_pix_key -> p_payout).

alter table partners add column if not exists payout_method text check (payout_method in ('pix', 'bank'));
update partners set payout_method = 'pix' where pix_key is not null and payout_method is null;
alter table partners drop constraint if exists partners_bank_no_pix;
alter table partners add constraint partners_bank_no_pix check (payout_method is distinct from 'bank' or pix_key is null);

alter table payouts add column if not exists payout_method text check (payout_method in ('pix', 'bank')),
  add column if not exists payout_masked text;                       -- só texto mascarado; nunca o documento
update payouts set payout_method = 'pix' where pix_key is not null and payout_method is null;

create table if not exists partner_payout_accounts (
  partner_id uuid primary key references partners (id) on delete cascade,
  bank text not null check (char_length(btrim(bank)) between 2 and 80),
  agency text not null check (agency ~ '^[0-9]{1,6}(-?[0-9X])?$'),
  account text not null check (account ~ '^[0-9]{1,12}$'),
  account_digit text not null check (account_digit ~ '^[0-9X]{1,2}$'),
  account_type text not null check (account_type in ('checking', 'savings', 'payment')),
  holder_name text not null check (char_length(btrim(holder_name)) between 2 and 120),
  holder_doc text not null check (holder_doc ~ '^([0-9]{11}|[0-9]{14})$'),
  updated_at timestamptz not null default now()
);
select app_lock_tables(array['partner_payout_accounts']);

-- Chave legada sem método vira 'pix'; sem chave (anonimização) o método 'pix' some.
create or replace function partners_sync_payout_method() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if new.pix_key is not null and new.payout_method is null then new.payout_method := 'pix'; end if;
  if new.pix_key is null and new.payout_method = 'pix' then new.payout_method := null; end if;
  return new;
end $$;
drop trigger if exists partners_sync_payout_trg on partners;
create trigger partners_sync_payout_trg before insert or update on partners
  for each row execute function partners_sync_payout_method();

-- CPF/CNPJ com dígitos verificadores (só dígitos na entrada).
create or replace function _doc_valid(p text) returns boolean
language plpgsql immutable set search_path = public, pg_temp as $$
declare s integer; r integer; k integer; i integer;
begin
  if p ~ '^[0-9]{11}$' then
    if p ~ '^(.)\1{10}$' then return false; end if;
    for k in 9..10 loop
      s := 0;
      for i in 1..k loop s := s + substr(p, i, 1)::integer * (k + 2 - i); end loop;
      r := (s * 10) % 11 % 10;
      if r <> substr(p, k + 1, 1)::integer then return false; end if;
    end loop;
    return true;
  elsif p ~ '^[0-9]{14}$' then
    if p ~ '^(.)\1{13}$' then return false; end if;
    for k in 12..13 loop
      s := 0;
      for i in 1..k loop s := s + substr(p, i, 1)::integer * (((k - i) % 8) + 2); end loop;
      r := case when s % 11 < 2 then 0 else 11 - s % 11 end;
      if r <> substr(p, k + 1, 1)::integer then return false; end if;
    end loop;
    return true;
  end if;
  return false;
end $$;

-- Detecta o tipo da chave Pix pelo formato e normaliza. Devolve {tipo, chave} ou NULL se inválida.
-- 11 dígitos que formam um CPF válido são CPF; senão, telefone com DDD (use +55 para forçar telefone).
create or replace function _pix_normalize(p_key text) returns text[]
language plpgsql immutable set search_path = public, pg_temp as $$
declare k text := btrim(coalesce(p_key, '')); d text;
begin
  if k ~ '^[^@\s]{1,64}@[^@\s]+\.[^@\s]+$' and char_length(k) <= 140 then return array['email', lower(k)]; end if;
  if k ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return array['random', lower(k)]; end if;
  if k ~ '^\+' then
    d := regexp_replace(k, '\D', '', 'g');
    if d ~ '^55[1-9][0-9][0-9]{8,9}$' then return array['phone', '+' || d]; end if;
    return null;
  end if;
  if k ~ '^[0-9.()/ -]+$' then
    d := regexp_replace(k, '\D', '', 'g');
    if char_length(d) = 14 and _doc_valid(d) then return array['cnpj', d]; end if;
    if char_length(d) = 11 and _doc_valid(d) then return array['cpf', d]; end if;
    if d ~ '^[1-9][0-9][0-9]{8,9}$' then return array['phone', '+55' || d]; end if;
  end if;
  return null;
end $$;

create or replace function _payout_masked(p_partner uuid) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select case p.payout_method
    when 'pix' then 'Pix ' || _mask_pix(p.pix_key)
    when 'bank' then (select b.bank || ' · ag ' || b.agency || ' · cc ' || repeat('•', 4) ||
                             right(b.account || b.account_digit, 2) from partner_payout_accounts b where b.partner_id = p.id)
    end
  from partners p where p.id = p_partner;
$$;

-- Valida e grava o método de recebimento. p_payout: {"method":"pix","pix_key":".."} |
-- {"method":"bank","bank","agency","account","account_digit","account_type","holder_name","holder_doc"} | {"method":"none"}.
-- NULL = não mexe. Mensagens de erro citam só o NOME do campo, nunca valores.
create or replace function _apply_payout(p_partner uuid, p_payout jsonb) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare m text; n text[]; v_bank text; v_ag text; v_acc text; v_dg text; v_type text; v_holder text; v_doc text;
begin
  if p_payout is null or jsonb_typeof(p_payout) <> 'object' then return; end if;
  m := coalesce(nullif(btrim(p_payout->>'method'), ''), 'none');
  if m = 'none' then
    update partners set payout_method = null, pix_key = null, pix_key_type = null where id = p_partner;
    delete from partner_payout_accounts where partner_id = p_partner;
  elsif m = 'pix' then
    n := _pix_normalize(p_payout->>'pix_key');
    if n is null then raise exception 'invalid pix key' using errcode = 'P0054'; end if;
    update partners set payout_method = 'pix', pix_key_type = n[1], pix_key = n[2] where id = p_partner;
    delete from partner_payout_accounts where partner_id = p_partner;
  elsif m = 'bank' then
    v_bank := btrim(coalesce(p_payout->>'bank', ''));
    v_ag := upper(regexp_replace(coalesce(p_payout->>'agency', ''), '[^0-9xX-]', '', 'g'));
    v_acc := regexp_replace(coalesce(p_payout->>'account', ''), '\D', '', 'g');
    v_dg := upper(regexp_replace(coalesce(p_payout->>'account_digit', ''), '[^0-9xX]', '', 'g'));
    v_type := coalesce(p_payout->>'account_type', '');
    v_holder := btrim(coalesce(p_payout->>'holder_name', ''));
    v_doc := regexp_replace(coalesce(p_payout->>'holder_doc', ''), '\D', '', 'g');
    if char_length(v_bank) not between 2 and 80 then raise exception 'invalid bank data: bank' using errcode = 'P0055'; end if;
    if v_ag !~ '^[0-9]{1,6}(-?[0-9X])?$' then raise exception 'invalid bank data: agency' using errcode = 'P0055'; end if;
    if v_acc !~ '^[0-9]{1,12}$' then raise exception 'invalid bank data: account' using errcode = 'P0055'; end if;
    if v_dg !~ '^[0-9X]{1,2}$' then raise exception 'invalid bank data: account_digit' using errcode = 'P0055'; end if;
    if v_type not in ('checking', 'savings', 'payment') then raise exception 'invalid bank data: account_type' using errcode = 'P0055'; end if;
    if char_length(v_holder) not between 2 and 120 then raise exception 'invalid bank data: holder_name' using errcode = 'P0055'; end if;
    if not _doc_valid(v_doc) then raise exception 'invalid holder document' using errcode = 'P0056'; end if;
    insert into partner_payout_accounts (partner_id, bank, agency, account, account_digit, account_type, holder_name, holder_doc)
    values (p_partner, v_bank, v_ag, v_acc, v_dg, v_type, v_holder, v_doc)
    on conflict (partner_id) do update set bank = excluded.bank, agency = excluded.agency, account = excluded.account,
      account_digit = excluded.account_digit, account_type = excluded.account_type, holder_name = excluded.holder_name,
      holder_doc = excluded.holder_doc, updated_at = now();
    update partners set payout_method = 'bank', pix_key = null, pix_key_type = null where id = p_partner;
  else
    raise exception 'invalid payout method' using errcode = 'P0055';
  end if;
  -- Auditoria SEM valores: a trilha de partners cobre o Pix; banco/documento nunca entram em log.
  perform audit_event('partner.payout_set', 'partner', p_partner::text, null, jsonb_build_object('method', m), null);
end $$;

-- ---------------------------------------------------------------------------
-- Validação de campos comuns (Pix e banco ficam em _apply_payout).
-- ---------------------------------------------------------------------------
drop function if exists _validate_partner_fields(text, text, integer, text, text);
create or replace function _validate_partner_fields(p_name text, p_code text, p_bps integer) returns void
language plpgsql immutable set search_path = public, pg_temp as $$
begin
  if p_name is not null and char_length(btrim(p_name)) not between 2 and 80 then
    raise exception 'invalid display name' using errcode = 'P0050';
  end if;
  if p_code is not null and upper(p_code) !~ '^[A-Z0-9]{4,12}$' then
    raise exception 'invalid referral code' using errcode = 'P0057';
  end if;
  if p_bps is not null and p_bps not between 0 and 10000 then
    raise exception 'invalid commission' using errcode = 'P0050';
  end if;
end $$;

create or replace function admin_promote_partner(
  p_user uuid, p_display_name text, p_referral_code text default null, p_commission_bps integer default null,
  p_payout jsonb default null
) returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare v_id uuid; v_bps integer; v_code text; v_existing partners%rowtype;
begin
  perform require_admin();
  v_code := nullif(upper(btrim(coalesce(p_referral_code, ''))), '');
  perform _validate_partner_fields(p_display_name, v_code, p_commission_bps);
  if not exists (select 1 from auth.users where id = p_user) then
    raise exception 'user not found' using errcode = 'P0013';
  end if;
  v_bps := coalesce(p_commission_bps, (select default_commission_bps from commercial_config));
  perform pg_advisory_xact_lock(hashtextextended('partner:' || p_user::text, 0));
  select * into v_existing from partners where user_id = p_user for update;
  if found then
    if v_existing.status = 'active' then
      raise exception 'user is already an active partner' using errcode = 'P0051';
    end if;
    -- Reativa a MESMA parceria (preserva histórico e financeiro).
    update partners set status = 'active', ended_at = null, started_at = now(),
      display_name = btrim(p_display_name), commission_bps = v_bps,
      referral_code = coalesce(v_code, referral_code)
    where id = v_existing.id;
    perform _apply_payout(v_existing.id, p_payout);
    return v_existing.id;
  end if;
  insert into partners (user_id, display_name, referral_code, commission_bps, created_by)
  values (p_user, btrim(p_display_name), coalesce(v_code, _new_referral_code()), v_bps, auth.uid())
  returning id into v_id;
  perform _apply_payout(v_id, p_payout);
  return v_id;
exception when unique_violation then
  raise exception 'referral code already in use' using errcode = 'P0052';
end $$;

-- Compatibilidade na janela de deploy: a Edge Function ANTIGA (e qualquer cliente antigo) chama a assinatura de 6
-- argumentos. Ela continua existindo como adaptador: o tipo é ignorado (detectado) e o resto vai para a nova função.
drop function if exists admin_promote_partner(uuid, text, text, integer, text, text);  -- a original tinha DEFAULTs
create or replace function admin_promote_partner(
  p_user uuid, p_display_name text, p_referral_code text, p_commission_bps integer,
  p_pix_key_type text, p_pix_key text
) returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
begin
  return admin_promote_partner(p_user, p_display_name, p_referral_code, p_commission_bps,
    case when nullif(btrim(p_pix_key), '') is null then null
         else jsonb_build_object('method', 'pix', 'pix_key', p_pix_key) end);
end $$;

-- p_patch aceita "payout" (objeto de _apply_payout) e, por compatibilidade, o par legado pix_key_type/pix_key
-- (o tipo é ignorado e detectado; chave vazia = limpar).
create or replace function admin_update_partner(p_partner uuid, p_patch jsonb) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_status text; v_name text; v_code text; v_bps integer; v_payout jsonb;
begin
  perform require_admin();
  v_status := p_patch->>'status';
  if v_status is not null and v_status not in ('pending', 'active', 'suspended', 'ended') then
    raise exception 'invalid status' using errcode = 'P0050';
  end if;
  v_name := p_patch->>'display_name'; v_code := nullif(upper(btrim(coalesce(p_patch->>'referral_code', ''))), '');
  v_bps := (p_patch->>'commission_bps')::integer;
  perform _validate_partner_fields(v_name, v_code, v_bps);
  update partners set
    display_name = coalesce(btrim(v_name), display_name),
    referral_code = coalesce(v_code, referral_code),
    commission_bps = coalesce(v_bps, commission_bps),
    status = coalesce(v_status, status),
    ended_at = case when v_status = 'ended' then coalesce(ended_at, now())
                    when v_status = 'active' then null else ended_at end
  where id = p_partner;
  if not found then raise exception 'partner not found' using errcode = 'P0013'; end if;
  if p_patch ? 'payout' then v_payout := p_patch->'payout';
  elsif p_patch ? 'pix_key' then
    v_payout := case when nullif(btrim(p_patch->>'pix_key'), '') is null then '{"method":"none"}'::jsonb
                     else jsonb_build_object('method', 'pix', 'pix_key', p_patch->>'pix_key') end;
  end if;
  perform _apply_payout(p_partner, v_payout);
exception when unique_violation then
  raise exception 'referral code already in use' using errcode = 'P0052';
end $$;

-- Legado (sem UI): o professor só pode gravar Pix; o tipo informado é ignorado (detectado).
create or replace function partner_update_pix(p_type text, p_key text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_id uuid;
begin
  select id into v_id from partners where user_id = auth.uid();
  if not found then raise exception 'not a partner' using errcode = '42501'; end if;
  perform _apply_payout(v_id, jsonb_build_object('method', 'pix', 'pix_key', p_key));
end $$;

-- Dados de recebimento para o admin: mascarado por padrão; p_full = true devolve tudo e fica auditado (sem valores).
create or replace function admin_get_partner_payout(p_partner uuid, p_full boolean default false) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare p partners%rowtype; b partner_payout_accounts%rowtype;
begin
  perform require_admin();
  select * into p from partners where id = p_partner;
  if not found then raise exception 'partner not found' using errcode = 'P0013'; end if;
  if p_full then perform audit_event('partner.payout_view', 'partner', p_partner::text, null, null, null); end if;
  select * into b from partner_payout_accounts where partner_id = p_partner;
  return jsonb_build_object('method', p.payout_method, 'masked', _payout_masked(p_partner),
    'pix_key_type', p.pix_key_type,
    'pix_key', case when p_full then p.pix_key end,
    'bank', case when b.partner_id is null then null when p_full then jsonb_build_object(
      'bank', b.bank, 'agency', b.agency, 'account', b.account, 'account_digit', b.account_digit,
      'account_type', b.account_type, 'holder_name', b.holder_name, 'holder_doc', b.holder_doc)
      else jsonb_build_object('bank', b.bank, 'account_type', b.account_type) end);
end $$;

-- Copiar para pagar: devolve também um texto pronto (chave Pix ou dados da conta). Auditado.
create or replace function admin_get_partner_pix(p_partner uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare d jsonb; b jsonb;
begin
  perform require_admin();
  d := admin_get_partner_payout(p_partner, true);
  b := d->'bank';
  return jsonb_build_object('method', d->>'method', 'type', d->>'pix_key_type', 'key', d->>'pix_key',
    'text', case when b is not null then
      (b->>'bank') || E'\nAg ' || (b->>'agency') || E'\nConta ' || (b->>'account') || '-' || (b->>'account_digit') ||
      ' (' || case b->>'account_type' when 'checking' then 'corrente' when 'savings' then 'poupança' else 'pagamento' end ||
      E')\nTitular ' || (b->>'holder_name') || E'\nCPF/CNPJ ' || (b->>'holder_doc')
      else d->>'pix_key' end);
end $$;

-- Funções abaixo: cópia das vigentes com a troca do trecho de Pix pelo método de recebimento.

create or replace function admin_register_payout(
  p_partner uuid, p_amount_cents bigint, p_competence date, p_paid_at timestamptz default now(),
  p_note text default null, p_reference text default null, p_idempotency_key text default null
) returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare v_id uuid; v_pix_type text; v_pix text; v_method text; v_masked text; v_avail bigint; v_comp date;
begin
  perform require_admin();
  if p_competence is null or p_amount_cents is null or p_amount_cents <= 0
     or char_length(coalesce(p_note, '')) > 500 or char_length(coalesce(p_reference, '')) > 120
     or p_paid_at is null or p_paid_at > now() + interval '1 day' then
    raise exception 'invalid payout' using errcode = 'P0050';
  end if;
  v_comp := date_trunc('month', p_competence)::date;
  perform pg_advisory_xact_lock(hashtextextended('payout:' || p_partner::text, 0));
  if p_idempotency_key is not null then
    select id into v_id from payouts where idempotency_key = p_idempotency_key and partner_id = p_partner;
    if v_id is not null then return v_id; end if;
  end if;
  select pix_key_type, pix_key, payout_method into v_pix_type, v_pix, v_method from partners where id = p_partner;
  if not found then raise exception 'partner not found' using errcode = 'P0013'; end if;
  v_masked := _payout_masked(p_partner);
  v_avail := _partner_available(p_partner, v_comp);
  if p_amount_cents > v_avail then
    raise exception 'amount exceeds available balance (%)', v_avail using errcode = 'P0041';
  end if;
  insert into payouts (partner_id, competence, amount_cents, pix_key_type, pix_key, payout_method, payout_masked, paid_at, note,
    registered_by, reference, idempotency_key)
  values (p_partner, v_comp, p_amount_cents, v_pix_type, v_pix, v_method, v_masked, p_paid_at, p_note, auth.uid(),
    nullif(btrim(p_reference), ''), p_idempotency_key) returning id into v_id;
  insert into commission_ledger (partner_id, kind, amount_cents, competence, payout_id, note, created_by)
  values (p_partner, 'payout', -p_amount_cents, v_comp, v_id, p_note, auth.uid());
  perform audit_event('payout.register', 'payout', v_id::text, null,
    jsonb_build_object('partner_id', p_partner, 'amount_cents', p_amount_cents, 'competence', v_comp,
      'reference', p_reference), p_note);
  return v_id;
end $$;

create or replace function admin_partner_closing(p_competence date, p_search text default null,
  p_limit integer default 50, p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_pg integer[] := _page(p_limit, p_offset); v_c date; v_q text;
begin
  perform require_admin();
  if p_competence is null then raise exception 'invalid period' using errcode = 'P0060'; end if;
  v_c := date_trunc('month', p_competence)::date;
  v_q := case when p_search is null or btrim(p_search) = '' then null else _like_escape(lower(btrim(p_search))) end;
  return (select jsonb_build_object('competence', v_c, 'total', coalesce(max(t.total), 0),
    'sum_available_cents', coalesce(sum(t.available) filter (where t.available > 0), 0),
    'rows', coalesce(jsonb_agg(to_jsonb(t) - 'total' order by t.available desc, t.name), '[]'::jsonb))
  from (
    select p.id, p.display_name as name, p.status, p.commission_bps, p.pix_key_type, (p.payout_method is not null) as has_pix, p.payout_method,
      _payout_masked(p.id) as pix_masked,
      coalesce(sum(l.amount_cents) filter (where l.competence < v_c), 0) as carry_cents,
      coalesce(sum(l.amount_cents) filter (where l.kind = 'commission' and l.competence = v_c), 0) as commissions_cents,
      coalesce(sum(l.amount_cents) filter (where l.kind in ('refund_adjustment', 'manual_adjustment', 'fee_adjustment') and l.competence = v_c), 0) as adjustments_cents,
      -coalesce(sum(l.amount_cents) filter (where l.kind in ('payout', 'payout_reversal') and l.competence = v_c), 0) as paid_cents,
      coalesce(sum(l.amount_cents) filter (where l.competence <= v_c), 0) as available,
      coalesce((select sum(pm.commission_cents) from payments pm where pm.partner_id = p.id
        and pm.reconciliation_status = 'pending' and pm.competence <= v_c and pm.status in ('confirmed', 'partially_refunded')), 0) as pending_reconciliation_cents,
      count(*) over () as total
    from partners p join commission_ledger l on l.partner_id = p.id
    where (v_q is null or lower(p.display_name) like '%' || v_q || '%' escape '\')
    group by p.id order by 1 limit v_pg[1] offset v_pg[2]) t
  ) || '{}'::jsonb;
end $$;

create or replace function admin_partner_commissions(p_partner uuid, p_limit integer default 25, p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_pg integer[] := _page(p_limit, p_offset); p partners%rowtype;
begin
  perform require_admin();
  select * into p from partners where id = p_partner;
  if not found then raise exception 'partner not found' using errcode = 'P0013'; end if;
  return jsonb_build_object(
    'partner', jsonb_build_object('id', p.id, 'name', p.display_name, 'status', p.status, 'commission_bps', p.commission_bps,
      'pix_type', p.pix_key_type, 'payout_method', p.payout_method, 'pix_masked', _payout_masked(p.id)),
    'summary', _partner_finance_summary(p_partner) || jsonb_build_object(
      'pending_reconciliation_cents', coalesce((select sum(commission_cents) from payments where partner_id = p_partner
        and reconciliation_status = 'pending' and status in ('confirmed', 'partially_refunded')), 0),
      'payments_count', (select count(*) from payments where partner_id = p_partner)),
    'bps_history', coalesce((select jsonb_agg(jsonb_build_object('commission_bps', commission_bps, 'status', status,
        'from', effective_from) order by id desc) from partner_commission_history where partner_id = p_partner), '[]'::jsonb),
    'by_competence', coalesce((select jsonb_agg(jsonb_build_object('competence', t.c, 'commissions_cents', t.com,
        'adjustments_cents', t.adj, 'payouts_cents', t.pay, 'balance_cents', t.com + t.adj + t.pay) order by t.c desc)
        from (select competence c,
          coalesce(sum(amount_cents) filter (where kind = 'commission'), 0) com,
          coalesce(sum(amount_cents) filter (where kind in ('refund_adjustment', 'manual_adjustment', 'fee_adjustment')), 0) adj,
          coalesce(sum(amount_cents) filter (where kind in ('payout', 'payout_reversal')), 0) pay
          from commission_ledger where partner_id = p_partner group by competence order by competence desc limit 60) t), '[]'::jsonb),
    'ledger_total', (select count(*) from commission_ledger where partner_id = p_partner),
    'ledger', coalesce((select jsonb_agg(jsonb_build_object('id', y.id, 'kind', y.kind, 'amount_cents', y.amount_cents,
        'competence', y.competence, 'at', y.created_at, 'payment_id', y.payment_id, 'note', y.note) order by y.id desc)
        from (select * from commission_ledger where partner_id = p_partner order by id desc limit v_pg[1] offset v_pg[2]) y), '[]'::jsonb));
end $$;

create or replace function admin_list_payouts(p_partner uuid default null, p_status text default null,
  p_limit integer default 25, p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_pg integer[] := _page(p_limit, p_offset);
begin
  perform require_admin();
  if p_status is not null and p_status not in ('paid', 'reversed') then raise exception 'invalid filter' using errcode = 'P0060'; end if;
  return jsonb_build_object(
    'total', (select count(*) from payouts where (p_partner is null or partner_id = p_partner) and (p_status is null or status = p_status)),
    'rows', coalesce((select jsonb_agg(to_jsonb(x) order by x.paid_at desc) from (
      select o.id, o.partner_id, pa.display_name as partner_name, o.competence, o.amount_cents, o.status, o.paid_at,
        o.note, o.reference, o.payout_method, o.payout_masked, o.created_at, o.reversed_at, o.reverse_reason,
        (select email::text from auth.users where id = o.registered_by) as registered_by
      from payouts o join partners pa on pa.id = o.partner_id
      where (p_partner is null or o.partner_id = p_partner) and (p_status is null or o.status = p_status)
      order by o.paid_at desc, o.created_at desc limit v_pg[1] offset v_pg[2]) x), '[]'::jsonb));
end $$;

create or replace function _csv_payouts(p_partner uuid, p_from date, p_to date, p_admin boolean) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select 'data_pix,competencia,valor_brl,situacao,referencia' || case when p_admin then ',professor' else '' end || ',metodo' || E'\n' ||
    coalesce(string_agg(to_char(o.paid_at at time zone 'America/Sao_Paulo', 'YYYY-MM-DD') || ',' ||
      to_char(o.competence, 'YYYY-MM') || ',' || _money_txt(o.amount_cents) || ',' || o.status || ',' || _csv(o.reference) ||
      case when p_admin then ',' || _csv(pa.display_name) else '' end || ',' || _csv(coalesce(o.payout_method, 'pix')), E'\n' order by o.paid_at), '')
  from (select * from payouts where (p_partner is null or partner_id = p_partner)
        and (p_from is null or paid_at >= _tz_day_start(p_from)) and (p_to is null or paid_at < _tz_day_start(p_to + 1))
        order by paid_at limit 20000) o join partners pa on pa.id = o.partner_id;
$$;

create or replace function partner_portal_me() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare p partners%rowtype;
begin
  select * into p from partners where user_id = auth.uid();
  if not found then raise exception 'forbidden' using errcode = '42501'; end if;
  return jsonb_build_object(
    'id', p.id, 'display_name', p.display_name, 'referral_code', p.referral_code,
    'status', p.status, 'active', partner_active_at(p.id, now()),
    'commission_bps', p.commission_bps, 'started_at', p.started_at, 'ended_at', p.ended_at,
    'payout_method', p.payout_method, 'payout_masked', _payout_masked(p.id),
    'pix_key_type', p.pix_key_type,
    -- chave mascarada: só o final
    'pix_key_masked', case when p.pix_key is null then null
      else repeat('•', 6) || right(p.pix_key, least(4, char_length(p.pix_key))) end,
    'link', 'https://aprovaura.lucksrei.com/?ref=' || p.referral_code,
    'next_payout_date', _next_payout_date(),
    'min_cohort', 5);
end $$;

create or replace function partners_anonymize_on_account_delete() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  -- Só reage à perda da conta (FK ON DELETE SET NULL), nunca a edições comuns.
  if old.user_id is not null and new.user_id is null then
    new.status := 'ended';
    new.ended_at := coalesce(new.ended_at, now());
    new.display_name := 'Professor removido';
    new.pix_key := null;
    new.pix_key_type := null;
    new.payout_method := null;
    delete from public.partner_payout_accounts where partner_id = old.id;
    new.updated_at := now();
  end if;
  return new;
end $$;

-- Endurecimento: a chave Pix (pode ser CPF/telefone) nao vai mais para o log de auditoria.
create or replace function partners_audit_log() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform audit_event('partner.' || lower(tg_op), 'partner', coalesce(new.id, old.id)::text,
    case when tg_op = 'INSERT' then null else to_jsonb(old) - 'pix_key' end,
    case when tg_op = 'DELETE' then null else to_jsonb(new) - 'pix_key' end, null);
  return coalesce(new, old);
end $$;

select app_grant_functions(array['partners_sync_payout_method', '_doc_valid', '_pix_normalize', '_payout_masked',
  '_apply_payout', '_validate_partner_fields'], array[]::text[]);
select app_grant_functions(array['admin_promote_partner', 'admin_update_partner', 'partner_update_pix',
  'admin_get_partner_payout', 'admin_get_partner_pix', 'admin_register_payout', 'admin_partner_closing',
  'admin_partner_commissions', 'admin_list_payouts', 'partner_portal_me'], array['authenticated']);
notify pgrst, 'reload schema';
