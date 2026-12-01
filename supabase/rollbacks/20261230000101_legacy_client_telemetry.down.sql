-- Rollback de 20261230000101: restaura touch_activity original (20261126000100) e remove as colunas.
create or replace function touch_activity(p_platform text default null) returns void
language plpgsql volatile security definer set search_path = public, pg_temp as $$
begin
  if auth.uid() is null then return; end if;
  insert into user_activity (user_id, platform)
  values (auth.uid(), case when p_platform in ('android', 'ios', 'web') then p_platform end)
  on conflict (user_id) do update
    set last_seen_at = now(),
        platform = coalesce(case when p_platform in ('android', 'ios', 'web') then p_platform end,
                            user_activity.platform)
    where user_activity.last_seen_at < now() - interval '10 minutes';
end $$;
alter table user_activity drop column if exists last_header_at, drop column if exists last_headerless_at;
