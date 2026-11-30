-- Desfaz 20261212000100: volta ao Pix único (tipo+chave). ATENÇÃO: apaga as contas bancárias cadastradas;
-- parceiros com método 'bank' ficam sem dados de recebimento (precisam cadastrar Pix de novo).
-- Publique a versão anterior da Edge Function admin-provision-partner junto.
drop function if exists admin_get_partner_payout(uuid, boolean);
drop function if exists admin_promote_partner(uuid, text, text, integer, jsonb);
drop function if exists _validate_partner_fields(text, text, integer);
create or replace function _validate_partner_fields(p_name text, p_code text, p_bps integer,
  p_pix_type text, p_pix_key text) returns void
language plpgsql immutable set search_path = public, pg_temp as $$
begin
  if p_name is not null and char_length(btrim(p_name)) not between 2 and 80 then
    raise exception 'invalid display name' using errcode = 'P0050';
  end if;
  if p_code is not null and upper(p_code) !~ '^[A-Z0-9]{4,12}$' then
    raise exception 'invalid referral code' using errcode = 'P0050';
  end if;
  if p_bps is not null and p_bps not between 0 and 10000 then
    raise exception 'invalid commission' using errcode = 'P0050';
  end if;
  if (p_pix_type is null) <> (p_pix_key is null) then
    raise exception 'pix type and key go together' using errcode = 'P0050';
  end if;
  if p_pix_type is not null and (p_pix_type not in ('cpf', 'cnpj', 'email', 'phone', 'random')
     or char_length(p_pix_key) not between 5 and 140) then
    raise exception 'invalid pix key' using errcode = 'P0050';
  end if;
end $$;

create or replace function admin_promote_partner(
  p_user uuid, p_display_name text, p_referral_code text default null, p_commission_bps integer default null,
  p_pix_key_type text default null, p_pix_key text default null
) returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare v_id uuid; v_bps integer; v_code text; v_existing partners%rowtype;
begin
  perform require_admin();
  v_code := nullif(upper(btrim(coalesce(p_referral_code, ''))), '');
  perform _validate_partner_fields(p_display_name, v_code, p_commission_bps,
    nullif(btrim(p_pix_key_type), ''), nullif(btrim(p_pix_key), ''));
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
      referral_code = coalesce(v_code, referral_code),
      pix_key_type = coalesce(nullif(btrim(p_pix_key_type), ''), pix_key_type),
      pix_key = coalesce(nullif(btrim(p_pix_key), ''), pix_key)
    where id = v_existing.id;
    return v_existing.id;
  end if;
  insert into partners (user_id, display_name, referral_code, commission_bps, pix_key_type, pix_key, created_by)
  values (p_user, btrim(p_display_name), coalesce(v_code, _new_referral_code()), v_bps,
          nullif(btrim(p_pix_key_type), ''), nullif(btrim(p_pix_key), ''), auth.uid())
  returning id into v_id;
  return v_id;
exception when unique_violation then
  raise exception 'referral code already in use' using errcode = 'P0052';
end $$;

create or replace function admin_update_partner(p_partner uuid, p_patch jsonb) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_status text; v_has_pix boolean := p_patch ? 'pix_key_type' or p_patch ? 'pix_key';
        v_pt text; v_pk text; v_name text; v_code text; v_bps integer;
begin
  perform require_admin();
  v_status := p_patch->>'status';
  if v_status is not null and v_status not in ('pending', 'active', 'suspended', 'ended') then
    raise exception 'invalid status' using errcode = 'P0050';
  end if;
  v_name := p_patch->>'display_name'; v_code := nullif(upper(btrim(coalesce(p_patch->>'referral_code', ''))), '');
  v_bps := (p_patch->>'commission_bps')::integer;
  if v_has_pix then
    v_pt := nullif(btrim(coalesce(p_patch->>'pix_key_type', '')), '');
    v_pk := nullif(btrim(coalesce(p_patch->>'pix_key', '')), '');
  end if;
  perform _validate_partner_fields(v_name, v_code, v_bps, v_pt, v_pk);
  update partners set
    display_name = coalesce(btrim(v_name), display_name),
    referral_code = coalesce(v_code, referral_code),
    commission_bps = coalesce(v_bps, commission_bps),
    status = coalesce(v_status, status),
    ended_at = case when v_status = 'ended' then coalesce(ended_at, now())
                    when v_status = 'active' then null else ended_at end,
    pix_key_type = case when v_has_pix then v_pt else pix_key_type end,
    pix_key = case when v_has_pix then v_pk else pix_key end
  where id = p_partner;
  if not found then raise exception 'partner not found' using errcode = 'P0013'; end if;
exception when unique_violation then
  raise exception 'referral code already in use' using errcode = 'P0052';
end $$;

create or replace function partner_update_pix(p_type text, p_key text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if p_type not in ('cpf', 'cnpj', 'email', 'phone', 'random') or p_key is null then
    raise exception 'invalid pix key' using errcode = 'P0027';
  end if;
  update partners set pix_key_type = p_type, pix_key = btrim(p_key) where user_id = auth.uid();
  if not found then raise exception 'not a partner' using errcode = '42501'; end if;
end $$;

create or replace function admin_get_partner_pix(p_partner uuid) returns jsonb
language plpgsql security definer set search_path = public, pg_temp as $$
declare p partners%rowtype;
begin
  perform require_admin();
  select * into p from partners where id = p_partner;
  if not found then raise exception 'partner not found' using errcode = 'P0013'; end if;
  perform audit_event('partner.pix_view', 'partner', p_partner::text, null, null, null);
  return jsonb_build_object('type', p.pix_key_type, 'key', p.pix_key);
end $$;

create or replace function admin_register_payout(
  p_partner uuid, p_amount_cents bigint, p_competence date, p_paid_at timestamptz default now(),
  p_note text default null, p_reference text default null, p_idempotency_key text default null
) returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare v_id uuid; v_pix_type text; v_pix text; v_avail bigint; v_comp date;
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
  select pix_key_type, pix_key into v_pix_type, v_pix from partners where id = p_partner;
  if not found then raise exception 'partner not found' using errcode = 'P0013'; end if;
  v_avail := _partner_available(p_partner, v_comp);
  if p_amount_cents > v_avail then
    raise exception 'amount exceeds available balance (%)', v_avail using errcode = 'P0041';
  end if;
  insert into payouts (partner_id, competence, amount_cents, pix_key_type, pix_key, paid_at, note,
    registered_by, reference, idempotency_key)
  values (p_partner, v_comp, p_amount_cents, v_pix_type, v_pix, p_paid_at, p_note, auth.uid(),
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
    select p.id, p.display_name as name, p.status, p.commission_bps, p.pix_key_type, (p.pix_key is not null) as has_pix,
      _mask_pix(p.pix_key) as pix_masked,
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
      'pix_type', p.pix_key_type, 'pix_masked', _mask_pix(p.pix_key)),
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
        o.note, o.reference, o.created_at, o.reversed_at, o.reverse_reason,
        (select email::text from auth.users where id = o.registered_by) as registered_by
      from payouts o join partners pa on pa.id = o.partner_id
      where (p_partner is null or o.partner_id = p_partner) and (p_status is null or o.status = p_status)
      order by o.paid_at desc, o.created_at desc limit v_pg[1] offset v_pg[2]) x), '[]'::jsonb));
end $$;

create or replace function _csv_payouts(p_partner uuid, p_from date, p_to date, p_admin boolean) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select 'data_pix,competencia,valor_brl,situacao,referencia' || case when p_admin then ',professor' else '' end || E'\n' ||
    coalesce(string_agg(to_char(o.paid_at at time zone 'America/Sao_Paulo', 'YYYY-MM-DD') || ',' ||
      to_char(o.competence, 'YYYY-MM') || ',' || _money_txt(o.amount_cents) || ',' || o.status || ',' || _csv(o.reference) ||
      case when p_admin then ',' || _csv(pa.display_name) else '' end, E'\n' order by o.paid_at), '')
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
    new.updated_at := now();
  end if;
  return new;
end $$;

create or replace function partners_audit_log() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform audit_event('partner.' || lower(tg_op), 'partner', coalesce(new.id, old.id)::text,
    case when tg_op = 'INSERT' then null else to_jsonb(old) end,
    case when tg_op = 'DELETE' then null else to_jsonb(new) end, null);
  return coalesce(new, old);
end $$;

drop trigger if exists partners_sync_payout_trg on partners;
drop function if exists partners_sync_payout_method();
drop function if exists _apply_payout(uuid, jsonb);
drop function if exists _payout_masked(uuid);
drop function if exists _pix_normalize(text);
drop function if exists _doc_valid(text);
drop table if exists partner_payout_accounts;
alter table partners drop constraint if exists partners_bank_no_pix;
alter table partners drop column if exists payout_method;
alter table payouts drop column if exists payout_method, drop column if exists payout_masked;
select app_grant_functions(array['_validate_partner_fields'], array[]::text[]);
select app_grant_functions(array['admin_promote_partner', 'admin_update_partner', 'partner_update_pix', 'admin_get_partner_pix',
  'admin_register_payout', 'admin_partner_closing', 'admin_partner_commissions', 'admin_list_payouts', 'partner_portal_me'], array['authenticated']);
notify pgrst, 'reload schema';
