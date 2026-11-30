-- Cadastro social: complete_social_signup grava o perfil com UPSERT (a linha de profiles pode não existir ainda;
-- o UPDATE antigo não achava nada e nome/usuário se perdiam). Só substitui a função; sem mudança de tabela/grants.
-- Rollback: supabase/rollbacks/20261212000200_social_signup_profile_upsert.down.sql

create or replace function complete_social_signup(
  p_name text, p_username text, p_legal jsonb default '{}'::jsonb,
  p_referral_partner uuid default null, p_referral_code text default null
) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_uid uuid := auth.uid(); v_name text := btrim(coalesce(p_name, '')); v_user text := btrim(coalesce(p_username, '')); dd record; v_pid uuid;
begin
  if v_uid is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if not social_signup_pending(v_uid) then return; end if;   -- idempotente
  if v_name = '' or length(v_name) > 80 then raise exception 'name required' using errcode = 'P0060'; end if;
  if v_user = '' then raise exception 'username required' using errcode = 'P0061'; end if;
  if p_legal is null or jsonb_typeof(p_legal) <> 'object' then p_legal := '{}'::jsonb; end if;
  -- Aceite só da versão VIGENTE (como no cadastro por e-mail); falta de qualquer documento recusa tudo.
  for dd in select kind, version from legal_documents where is_current loop
    if p_legal ->> dd.kind = dd.version then
      insert into legal_acceptances (user_id, kind, version, source) values (v_uid, dd.kind, dd.version, 'signup')
      on conflict do nothing;
    end if;
  end loop;
  if exists (select 1 from legal_documents d where d.is_current and not exists (
      select 1 from legal_acceptances a where a.user_id = v_uid and a.kind = d.kind and a.version = d.version)) then
    raise exception 'legal acceptance required' using errcode = 'P0062';
  end if;
  -- Usuário duplicado estoura 23505 no índice de profiles (a transação inteira volta).
  -- A linha de perfil pode ainda não existir (o app a cria sob demanda): upsert, nunca UPDATE que não acha nada.
  insert into profiles (id, name, username) values (v_uid, v_name, v_user)
  on conflict (id) do update set name = excluded.name, username = excluded.username;
  -- Professor é opcional; inválido/inativo nunca bloqueia (mesma regra do cadastro por e-mail).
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
select app_grant_functions(array['complete_social_signup'], array['authenticated']);
notify pgrst, 'reload schema';
