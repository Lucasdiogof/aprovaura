-- OPCIONAL e NAO e migration (nao roda sozinho; so aplicar com autorizacao, depois das migrations 20270111000100/200).
-- Rotina de autocorrecao dos contadores do catalogo. Requer a extensao pg_cron (Supabase: Database > Extensions).
--
-- 1) a cada 10 min: reaplica a fila de nos pendentes (barato; so trabalha se houver pendencia/erro anterior)
-- 2) 1x por dia, de madrugada: compara TODOS os agregados com a contagem ao vivo e recontagem os divergentes
--    (custo ~ 1 varredura das questoes: ~0,4 s com 17 mil e ~6 s com 1 milhao no Postgres local)
-- Monitorar: select * from public.catalog_stats_health();  -- dirty_nodes > 0 por muito tempo ou last_error nao nulo = investigar
-- Desfazer: select cron.unschedule('catalog-stats-heal-fast'); select cron.unschedule('catalog-stats-heal-full');
create extension if not exists pg_cron;
select cron.schedule('catalog-stats-heal-fast', '*/10 * * * *', $$select public.catalog_stats_heal(false)$$);
select cron.schedule('catalog-stats-heal-full', '15 6 * * *',  $$select public.catalog_stats_heal(true)$$);
