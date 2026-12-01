-- Preço definitivo BR (decisão do dono, 01/12/2026): mensal R$ 19,90 e anual R$ 189,90 em TODAS as lojas e na Web.
-- 1) Catálogo vigente (production) de Google e Mercado Pago: anual 19000 -> 18990 (Apple já está em 18990 desde 20261206000100).
--    Só o catálogo de referência; o valor financeiro real vem de cada transação (payments.gross_cents), nunca alterado aqui.
update payment_catalog
   set price_cents = 18990
 where provider in ('google', 'mercadopago') and plan = 'annual' and environment = 'production' and price_cents = 19000;
-- 2) O portal lia o anual fixo (19000) em admin_get_config: passa a ler o catálogo (Mercado Pago/Web como referência única).
create or replace function admin_get_config() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare c commercial_config%rowtype;
begin
  perform require_admin();
  select * into c from commercial_config;
  return jsonb_build_object(
    'enforcement_enabled', c.enforcement_enabled, 'emergency_disable', c.emergency_disable,
    'enforced', c.enforcement_enabled and not c.emergency_disable,
    'launch_marker', c.launch_marker, 'legacy_grace_until', c.legacy_grace_until,
    'trial_hours', c.trial_hours, 'essay_daily_limit', c.essay_daily_limit,
    'offline_ttl_hours_user', c.offline_ttl_hours_user, 'offline_ttl_hours_staff', c.offline_ttl_hours_staff,
    'min_version_android', c.min_version_android, 'min_version_ios', c.min_version_ios,
    'min_version_web', c.min_version_web, 'default_commission_bps', c.default_commission_bps,
    'email_verification_required', c.email_verification_required,
    'email_verification_since', c.email_verification_since,
    'legacy_verification_deadline', c.legacy_verification_deadline,
    'updated_at', c.updated_at,
    'prices', jsonb_build_object('currency', 'BRL',
      'monthly_cents', coalesce((select price_cents from payment_catalog where provider = 'mercadopago' and plan = 'monthly' and environment = 'production'), 1990),
      'annual_cents', coalesce((select price_cents from payment_catalog where provider = 'mercadopago' and plan = 'annual' and environment = 'production'), 18990)),
    'payout_day', 1);
end $$;
