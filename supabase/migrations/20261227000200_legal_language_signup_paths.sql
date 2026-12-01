-- Aceite legal: os caminhos de CADASTRO também registram o idioma exibido (complementa 20261227000100).
-- 1) e-mail: _apply_signup_legal lê user_metadata.lang (o app já envia pt/en/es no signUp);
-- 2) social: complete_social_signup ganha p_language opcional (apps antigos chamam sem ele e continuam válidos).
-- Requer 20261227000100 (coluna legal_acceptances.language). Rollback: supabase/rollbacks/20261227000200_legal_language_signup_paths.down.sql

create or replace function _apply_signup_legal(p_user uuid) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_meta jsonb; v_lang text; d record;
begin
  select raw_user_meta_data->'legal_accept', raw_user_meta_data->>'lang' into v_meta, v_lang from auth.users where id = p_user;
  if v_meta is null or jsonb_typeof(v_meta) <> 'object' then return; end if;
  if v_lang not in ('pt', 'en', 'es') then v_lang := null; end if;
  for d in select kind, version from legal_documents where is_current loop
    if v_meta->>d.kind = d.version then
      insert into legal_acceptances (user_id, kind, version, source, accepted_at, language)
      select p_user, d.kind, d.version, 'signup', u.created_at, v_lang from auth.users u where u.id = p_user
      on conflict do nothing;
    end if;
  end loop;
end $$;

drop function if exists complete_social_signup(text, text, jsonb, uuid, text);
create or replace function complete_social_signup(
  p_name text, p_username text, p_legal jsonb default '{}'::jsonb,
  p_referral_partner uuid default null, p_referral_code text default null,
  p_language text default null
) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_name text := btrim(coalesce(p_name, '')); v_user text := btrim(coalesce(p_username, '')); dd record; v_pid uuid;
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if not social_signup_pending(v_uid) then return; end if;   -- idempotente
  if v_name = '' or length(v_name) > 80 then raise exception 'name required' using errcode = 'P0060'; end if;
  if v_user = '' then raise exception 'username required' using errcode = 'P0061'; end if;
  if p_legal is null or jsonb_typeof(p_legal) <> 'object' then p_legal := '{}'::jsonb; end if;
  for dd in select kind, version from legal_documents where is_current loop
    if p_legal ->> dd.kind = dd.version then
      insert into legal_acceptances (user_id, kind, version, source, language)
      values (v_uid, dd.kind, dd.version, 'signup', case when p_language in ('pt', 'en', 'es') then p_language end)
      on conflict do nothing;
    end if;
  end loop;
  if exists (select 1 from legal_documents d where d.is_current and not exists (
      select 1 from legal_acceptances a where a.user_id = v_uid and a.kind = d.kind and a.version = d.version)) then
    raise exception 'legal acceptance required' using errcode = 'P0062';
  end if;
  insert into profiles (id, name, username) values (v_uid, v_name, v_user)
  on conflict (id) do update set name = excluded.name, username = excluded.username;
  v_pid := p_referral_partner;
  if v_pid is null and nullif(btrim(p_referral_code), '') is not null then
    select id into v_pid from partners where referral_code = upper(btrim(p_referral_code));
  end if;
  if v_pid is not null then
    begin perform _link_once(v_uid, v_pid, 'signup'); exception when others then null; end;
  end if;
  update social_signups set completed_at = now() where user_id = v_uid;
  begin perform maybe_grant_trial(v_uid); exception when others then null; end;
end $$;
select app_grant_functions(array['complete_social_signup', 'record_legal_acceptance'], array['authenticated']);  -- record_...: 20261227000100 recriou a função sem reaplicar grants
notify pgrst, 'reload schema';
