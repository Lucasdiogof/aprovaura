-- Retencao de 180 dias dos tokens de campanha com garantia diaria (a limpeza oportunista de record_campaign_install so roda com trafego).
-- Eventos saem em cascata. Nao toca em nenhuma outra tabela. Sem pg_cron (ex.: banco de teste local) nao faz nada.
do $$ begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('campaign-retention', '23 6 * * *',
      'delete from public.campaign_installs where install_day < (now() at time zone ''America/Sao_Paulo'')::date - 180');
  end if;
end $$;
