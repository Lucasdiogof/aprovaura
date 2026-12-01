drop trigger if exists payouts_guard on payouts;
drop trigger if exists payouts_no_truncate on payouts;
drop trigger if exists commission_ledger_no_truncate on commission_ledger;
drop function if exists payouts_guard();
drop function if exists payouts_no_truncate();
alter table payouts drop constraint if exists payouts_reversed_has_reason;
