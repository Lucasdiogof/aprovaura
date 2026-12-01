drop function if exists record_legal_acceptance(text, text, text, text);
create or replace function record_legal_acceptance(p_kind text, p_version text, p_platform text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if not exists (select 1 from legal_documents where kind = p_kind and version = p_version and is_current) then
    raise exception 'unknown or outdated document' using errcode = 'P0050';
  end if;
  insert into legal_acceptances (user_id, kind, version, source, platform)
  values (auth.uid(), p_kind, p_version, 'app', left(p_platform, 20)) on conflict do nothing;
end $$;
alter table legal_acceptances drop column if exists language;
notify pgrst, 'reload schema';
