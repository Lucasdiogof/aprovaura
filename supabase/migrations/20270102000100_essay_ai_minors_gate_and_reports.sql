-- IA de redação x menores: (1) gate de elegibilidade no BACKEND; (2) denúncia de correção inadequada.
-- Decisão do dono: correção automática NÃO é removida de menores de forma indiscriminada, mas nenhum dado
-- de menor segue a provedor externo sem compatibilidade comprovada (docs/release/IA_REDACAO_MENORES.md).
-- Rollback: supabase/rollbacks/20270102000100_essay_ai_minors_gate_and_reports.down.sql

-- 1. Gate ----------------------------------------------------------------------------------------------
-- INTEGRADO ao cadastro assistido (20270101*): lê user_birth, age_policy e guardian_grants (mesma assinatura do stub original).
--   is_minor              null = idade desconhecida; true/false = menor / adulto
--   guardian_authorized   true = autorização do responsável válida para o uso desta IA
-- Política (documentada em docs/release/IA_REDACAO_MENORES.md):
--   * data de nascimento conhecida: menor se < 18; autorizado se o responsável concedeu o escopo 'use' OU a idade já passou de
--     age_policy.use_guardian_below (limiar em que o app deixa de exigir responsável para o uso);
--   * sem data, mas com faixa declarada (user_age_declarations): faixa de menor => menor sem autorização; 'adult' => adulto;
--   * sem nenhum dado: conta ANTIGA (ou política ainda não ativada) => desconhecida (null, tratada como permitida pelo gate);
--     conta que a política de idade barraria por falta de data (age_policy.unknown_blocked_since) => menor sem autorização (fail-closed).
create or replace function _essay_ai_age_info(p_user uuid)
returns table (is_minor boolean, guardian_authorized boolean)
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_birth date; v_band text; v_age integer; v_pol age_policy%rowtype;
begin
  select * into v_pol from age_policy;
  select birth_date into v_birth from user_birth where user_id = p_user;
  if v_birth is not null then
    v_age := _age_years(v_birth);
    return query select v_age < 18, (v_age >= 18 or v_age >= v_pol.use_guardian_below or _guardian_scope_ok(p_user, 'use'));
    return;
  end if;
  select age_band into v_band from user_age_declarations where user_id = p_user;
  if v_band is not null then
    return query select v_band <> 'adult', (v_band = 'adult');
    return;
  end if;
  if _age_blocked(p_user) = 'age_required' then
    return query select true, false;
    return;
  end if;
  return query select null::boolean, null::boolean;
end $$;

-- true = pode enviar a redação a um provedor externo de IA.
-- Regra: idade desconhecida (conta legada, ainda sem dado) => true, para não quebrar usuários atuais;
--        adulto => true; menor => só com autorização válida do responsável.
-- Fail-closed: usuário nulo => false. Chamada só pela Edge Function (service_role), antes de cota/plano/envio.
create or replace function essay_ai_allowed_for_user(p_user uuid)
returns boolean language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v record;
begin
  if p_user is null then return false; end if;
  select * into v from _essay_ai_age_info(p_user);
  if v.is_minor is null then return true; end if;
  if not v.is_minor then return true; end if;
  return coalesce(v.guardian_authorized, false);
end $$;

-- 2. Denúncias -------------------------------------------------------------------------------------------
create table if not exists essay_correction_reports (
  id uuid primary key default gen_random_uuid(),
  evaluation_id uuid not null unique references essay_evaluations (id) on delete cascade, -- 1 por avaliação
  user_id uuid not null references auth.users (id) on delete cascade,
  reason text not null check (reason in ('incorrect', 'offensive', 'inappropriate', 'other')),
  details text check (details is null or char_length(details) <= 500),
  status text not null default 'open' check (status in ('open', 'reviewing', 'resolved', 'dismissed')),
  created_at timestamptz not null default now(),
  reviewed_by uuid references auth.users (id) on delete set null,
  reviewed_at timestamptz,
  resolution text check (resolution is null or char_length(resolution) <= 1000)
);
create index if not exists essay_correction_reports_status_idx on essay_correction_reports (status, created_at);
create index if not exists essay_correction_reports_user_idx on essay_correction_reports (user_id, created_at desc);

select app_lock_tables(array['essay_correction_reports']); -- sem acesso direto: só RPCs

-- Denunciar (dono da redação; 1 por avaliação; teto de 10 por dia por usuário contra abuso).
-- Recebe a submission (o app já a conhece) e resolve a avaliação no servidor.
create or replace function report_essay_correction(p_submission_id uuid, p_reason text, p_details text default null)
returns uuid language plpgsql security definer set search_path = public, pg_temp as $$
declare v_user uuid := auth.uid(); v_eval uuid; v_id uuid;
begin
  if v_user is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_reason is null or p_reason not in ('incorrect', 'offensive', 'inappropriate', 'other') then
    raise exception 'invalid reason' using errcode = '22023';
  end if;
  select e.id into v_eval from essay_evaluations e
  where e.submission_id = p_submission_id and e.user_id = v_user;
  if v_eval is null then raise exception 'evaluation not found' using errcode = 'P0002'; end if;
  if (select count(*) from essay_correction_reports r
      where r.user_id = v_user and r.created_at > now() - interval '1 day') >= 10 then
    raise exception 'too many reports' using errcode = 'P0040';
  end if;
  insert into essay_correction_reports (evaluation_id, user_id, reason, details)
  values (v_eval, v_user, p_reason, nullif(left(btrim(coalesce(p_details, '')), 500), ''))
  on conflict (evaluation_id) do nothing
  returning id into v_id;
  if v_id is null then raise exception 'already reported' using errcode = 'P0041'; end if;
  return v_id;
end $$;

-- O app mostra "denúncia enviada" se já houver uma (sem expor a tabela).
create or replace function get_essay_correction_report_status(p_submission_id uuid)
returns text language sql stable security definer set search_path = public, pg_temp as $$
  select r.status from essay_correction_reports r
  join essay_evaluations e on e.id = r.evaluation_id
  where e.submission_id = p_submission_id and r.user_id = auth.uid();
$$;

-- Admin: lista (sem texto da redação; só nota/provedor/modelo/prompt para triagem) e atualização.
create or replace function admin_list_essay_correction_reports(p_status text default 'open', p_limit integer default 50)
returns table (id uuid, created_at timestamptz, status text, reason text, details text, evaluation_id uuid,
               provider text, model text, prompt_version text, total_score integer,
               reviewed_at timestamptz, resolution text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  perform require_admin();
  return query
  select r.id, r.created_at, r.status, r.reason, r.details, r.evaluation_id,
         e.provider, e.model, e.prompt_version, e.total_score, r.reviewed_at, r.resolution
  from essay_correction_reports r join essay_evaluations e on e.id = r.evaluation_id
  where p_status is null or r.status = p_status
  order by r.created_at desc limit least(greatest(coalesce(p_limit, 50), 1), 200);
end $$;

create or replace function admin_update_essay_correction_report(p_id uuid, p_status text, p_resolution text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_before jsonb;
begin
  perform require_admin();
  if p_status not in ('open', 'reviewing', 'resolved', 'dismissed') then
    raise exception 'invalid status' using errcode = '22023';
  end if;
  select to_jsonb(r) - 'details' into v_before from essay_correction_reports r where r.id = p_id;
  if v_before is null then raise exception 'report not found' using errcode = 'P0013'; end if;
  update essay_correction_reports set status = p_status,
    resolution = coalesce(nullif(left(btrim(p_resolution), 1000), ''), resolution),
    reviewed_by = auth.uid(), reviewed_at = now()
  where id = p_id;
  perform audit_event('essay_report.update', 'essay_correction_report', p_id::text, v_before,
    jsonb_build_object('status', p_status), null);
end $$;

select app_grant_functions(array['_essay_ai_age_info', 'essay_ai_allowed_for_user'], array['service_role']);
select app_grant_functions(array['report_essay_correction', 'get_essay_correction_report_status',
  'admin_list_essay_correction_reports', 'admin_update_essay_correction_report'], array['authenticated']);
