-- Endurecimento de payouts (homologação dos portais, 01/12/2026): rastreabilidade financeira.
-- Hoje a tabela só tem RLS ligado e nenhum GRANT para anon/authenticated, mas NADA impede que service_role,
-- um erro de SQL manual ou uma RPC futura apague/edite um repasse (o par com commission_ledger perderia o sentido).
-- Regras (linha a linha e TRUNCATE):
--  * INSERT: só status 'paid' e sem campos de estorno (o estorno é sempre um UPDATE posterior, por admin_reverse_payout);
--  * DELETE e TRUNCATE: proibidos sempre;
--  * UPDATE: só a transição paid -> reversed preenchendo reversed_at/reversed_by/reverse_reason; todo o resto é imutável;
--  * reversed é terminal.
-- Não altera dados. Rollback: supabase/rollbacks/20261231000100_payouts_hardening.down.sql

create or replace function payouts_guard() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin
  if tg_op = 'INSERT' then
    if new.status <> 'paid' or new.reversed_at is not null or new.reverse_reason is not null or new.reversed_by is not null then
      raise exception 'payout must be inserted as paid' using errcode = 'P0042';
    end if;
    return new;
  elsif tg_op = 'DELETE' then
    raise exception 'payouts are append-only (reverse instead of delete)' using errcode = 'P0042';
  end if;
  -- UPDATE
  if old.status <> 'paid' or new.status <> 'reversed'
     or new.reversed_at is null or new.reverse_reason is null or btrim(new.reverse_reason) = '' then
    raise exception 'payout can only move from paid to reversed with a reason' using errcode = 'P0042';
  end if;
  if (new.id, new.partner_id, new.competence, new.amount_cents, new.pix_key_type, new.pix_key, new.paid_at, new.note,
      new.registered_by, new.created_at, new.reference, new.idempotency_key, new.payout_method, new.payout_masked)
     is distinct from
     (old.id, old.partner_id, old.competence, old.amount_cents, old.pix_key_type, old.pix_key, old.paid_at, old.note,
      old.registered_by, old.created_at, old.reference, old.idempotency_key, old.payout_method, old.payout_masked) then
    raise exception 'payout fields are immutable' using errcode = 'P0042';
  end if;
  return new;
end $$;

create or replace function payouts_no_truncate() returns trigger
language plpgsql set search_path = public, pg_temp as $$
begin raise exception 'payouts cannot be truncated' using errcode = 'P0042'; end $$;

drop trigger if exists payouts_guard on payouts;
create trigger payouts_guard before insert or update or delete on payouts
  for each row execute function payouts_guard();
drop trigger if exists payouts_no_truncate on payouts;
create trigger payouts_no_truncate before truncate on payouts
  for each statement execute function payouts_no_truncate();
drop trigger if exists commission_ledger_no_truncate on commission_ledger;
create trigger commission_ledger_no_truncate before truncate on commission_ledger
  for each statement execute function payouts_no_truncate();

-- Coerência: estornado sempre carrega data e motivo.
alter table payouts drop constraint if exists payouts_reversed_has_reason;
alter table payouts add constraint payouts_reversed_has_reason
  check (status = 'paid' or (reversed_at is not null and reverse_reason is not null)) not valid;
alter table payouts validate constraint payouts_reversed_has_reason;

select app_grant_functions(array['payouts_guard', 'payouts_no_truncate'], array[]::text[]);
