-- Endurecimento pós-auditoria de 01/12/2026.
-- A3: dados acadêmicos de menores nunca são compartilhados com professor (regra: somente adultos).
create or replace function _student_shares(p_student uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select granted from study_sharing_consents where user_id = p_student order by id desc limit 1), false)
     and coalesce((select status = 'verified' from study_sharing_eligibility where user_id = p_student), false)
     and coalesce((select age_band = 'adult' from user_age_declarations where user_id = p_student), true);
$$;
create or replace function set_study_sharing(p_granted boolean, p_version text, p_declared_minor boolean default false, p_guardian_consent boolean default false)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_granted and not coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false) then
    raise exception 'sharing requires verified eligibility' using errcode = 'P0051';
  end if;
  if p_granted and exists (select 1 from user_age_declarations a where a.user_id = auth.uid() and a.age_band <> 'adult') then
    raise exception 'sharing not available for a declared minor' using errcode = 'P0051';
  end if;
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
  values (auth.uid(), p_granted, left(p_version, 40),
          coalesce((select age_band <> 'adult' from user_age_declarations where user_id = auth.uid()), false), false);
end $$;

-- A2: entitlement de ambiente sandbox só vale para usuários de teste autorizados.
create or replace function compute_access(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  v_now timestamptz := now(); v_cfg commercial_config%rowtype;
  v_admin boolean := is_admin(p_user); v_partner boolean := partner_user_active(p_user);
  v_sources jsonb; v_open boolean; v_until timestamptz; v_legacy boolean := false;
begin
  select * into v_cfg from commercial_config;
  select u.created_at < v_cfg.launch_marker into v_legacy from auth.users u where u.id = p_user;
  with src as (
    select 'admin'::text as source, 'active'::text as state, null::timestamptz as until where v_admin
    union all
    select 'partner', 'active', p.ended_at from partners p where v_partner and p.user_id = p_user
    union all
    select e.source, e.state, e.ends_at from entitlements e
      where e.user_id = p_user and e.state in ('active', 'grace', 'canceled')
        and e.starts_at <= v_now and (e.ends_at is null or e.ends_at > v_now)
        and (coalesce(e.external_ref, '') not like 'sandbox:%'
             or exists (select 1 from payment_test_users t where t.user_id = e.user_id))
    union all
    select 'transition', 'active', v_cfg.legacy_grace_until
      where coalesce(v_legacy, false) and v_cfg.legacy_grace_until > v_now
  )
  select coalesce(jsonb_agg(jsonb_build_object('source', source, 'state', state, 'until', until)), '[]'::jsonb),
         coalesce(bool_or(until is null), false), max(until)
  into v_sources, v_open, v_until from src;
  return jsonb_build_object(
    'has_access', jsonb_array_length(v_sources) > 0,
    'sources', v_sources,
    'access_until', case when v_open then null else v_until end,
    'indefinite', v_open and jsonb_array_length(v_sources) > 0,
    'roles', jsonb_build_object('admin', v_admin, 'partner', v_partner,
                                'student', not v_admin and not v_partner));
end $$;

-- M4: entitlement de loja sem fim de período não pode virar acesso indefinido.
create or replace function service_upsert_entitlement(p_user uuid, p_source text, p_external_ref text, p_state text, p_plan text,
  p_starts_at timestamptz, p_ends_at timestamptz, p_auto_renew boolean default null) returns uuid
language plpgsql security definer set search_path = public, pg_temp as $$
declare v_id uuid;
begin
  if p_source not in ('apple', 'google', 'web') or p_external_ref is null then
    raise exception 'invalid provider entitlement' using errcode = 'P0031';
  end if;
  if p_state in ('active', 'grace', 'canceled') and p_ends_at is null then
    raise exception 'missing period end' using errcode = 'P0031';
  end if;
  insert into entitlements (user_id, source, state, plan, starts_at, ends_at, auto_renew, external_ref)
  values (p_user, p_source, p_state, p_plan, coalesce(p_starts_at, now()), p_ends_at, p_auto_renew, p_external_ref)
  on conflict (source, external_ref) where external_ref is not null do update
    set state = excluded.state, plan = excluded.plan, ends_at = excluded.ends_at, auto_renew = excluded.auto_renew
    where entitlements.user_id = excluded.user_id
  returning id into v_id;
  return v_id;
end $$;

-- B1: defesa em profundidade (RLS já nega; remove os grants redundantes).
revoke all on essay_ai_providers, essay_ai_usage, payment_test_users, content_review_registry from anon, authenticated;
notify pgrst, 'reload schema';
