-- Restaura o teto diário (config essay_daily_limit, padrão 3) e o P0006. Reaplique também:
-- admin_get_config / admin_update_commercial_config de 20261231000400 / 20261226000100 (campo essay_daily_limit).
create or replace function essay_daily_evaluation_limit()
returns integer language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  return coalesce((select essay_daily_limit from commercial_config), 3);
end $$;
-- Reaplique start_essay_evaluation de supabase/essays.sql do commit anterior (com o teto P0006).
alter table commercial_config drop column if exists essay_min_interval_seconds;
