-- Conciliação periódica das assinaturas (Apple/Google/Mercado Pago): a cada 6 h chama a Edge Function
-- payments-reconcile, que relê o estado OFICIAL de cada assinatura e cobre notificações perdidas.
-- A própria função só reconfere cada assinatura a cada 12 h (service_subscriptions_to_check), então 6 h só reduz o atraso.
--
-- PRÉ-REQUISITO FORA DESTE ARQUIVO (o valor do segredo nunca vai para o repositório):
--   1. `supabase secrets set CRON_SECRET=<aleatório>` (Secret da função); e
--   2. o MESMO valor no Vault: select vault.create_secret('<aleatório>', 'cron_secret');
-- Sem o Vault, o agendamento envia cabeçalho vazio e a função responde 401 (falha fechada).
-- Procedimento e motivo: docs/qa/SUPABASE_AUDITORIA.md §6.
create extension if not exists pg_cron;
create extension if not exists pg_net;

select cron.schedule('payments-reconcile', '17 */6 * * *', $$
  select net.http_post(
    url := 'https://cesuqfgrtcitatxvokez.supabase.co/functions/v1/payments-reconcile',
    headers := jsonb_build_object('x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret'),
                                  'content-type', 'application/json'),
    body := '{}'::jsonb, timeout_milliseconds := 20000) $$);
