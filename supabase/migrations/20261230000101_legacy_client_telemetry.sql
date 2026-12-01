-- APLICADA em producao em 01/12/2026. Telemetria de clientes antigos: so mede, nao muda nenhum acesso. Rollback: rollbacks/20261230000101_legacy_client_telemetry.down.sql
-- touch_activity (ja na lista liberada do gate, chamada pelo app a cada abertura/10 min) passa a registrar se a requisicao trouxe x-aura-client.
-- Sem dado pessoal novo: so dois timestamps por conta (user_activity ja existe, 1 linha/conta, sem RLS publica).
-- Mede por conta; o que o cabecalho omitido pode ou nao fazer segue igual (ver 20261230000102).
alter table user_activity add column if not exists last_header_at timestamptz;
alter table user_activity add column if not exists last_headerless_at timestamptz;

create or replace function touch_activity(p_platform text default null) returns void
language plpgsql volatile security definer set search_path = public, pg_temp as $$
declare v_h text := coalesce(current_setting('request.headers', true), ''); v_has boolean;
begin
  if auth.uid() is null then return; end if;
  v_has := v_h <> '' and coalesce(v_h::json->>'x-aura-client', '') <> '';
  insert into user_activity (user_id, platform, last_header_at, last_headerless_at)
  values (auth.uid(), case when p_platform in ('android', 'ios', 'web') then p_platform end,
          case when v_has then now() end, case when not v_has then now() end)
  on conflict (user_id) do update
    set last_seen_at = now(),
        platform = coalesce(case when p_platform in ('android', 'ios', 'web') then p_platform end, user_activity.platform),
        last_header_at = case when v_has then now() else user_activity.last_header_at end,
        last_headerless_at = case when not v_has then now() else user_activity.last_headerless_at end
    where user_activity.last_seen_at < now() - interval '10 minutes';
end $$;
select app_grant_functions(array['touch_activity'], array['authenticated']);
notify pgrst, 'reload schema';
