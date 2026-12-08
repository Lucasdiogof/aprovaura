-- Retencao de 180 dias dos tokens de campanha com garantia diaria (a limpeza oportunista de record_campaign_install so roda com trafego).
-- Eventos saem em cascata. Nao toca em nenhuma outra tabela.
create extension if not exists pg_cron;
select cron.schedule('campaign-retention', '23 6 * * *', $$
  delete from public.campaign_installs where install_day < (now() at time zone 'America/Sao_Paulo')::date - 180 $$);
