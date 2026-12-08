-- Desfaz o agendamento da conciliação (as extensões ficam instaladas; não afetam mais nada).
select cron.unschedule('payments-reconcile');
-- Opcional: delete from vault.secrets where name = 'cron_secret';
