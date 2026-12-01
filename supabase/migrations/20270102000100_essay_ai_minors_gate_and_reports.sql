-- IA de redação x menores: (1) gate de elegibilidade no BACKEND; (2) denúncia de correção inadequada.
-- Decisão do dono: correção automática NÃO é removida de menores de forma indiscriminada, mas nenhum dado
-- de menor segue a provedor externo sem compatibilidade comprovada (docs/release/IA_REDACAO_MENORES.md).
-- Rollback: supabase/rollbacks/20270102000100_essay_ai_minors_gate_and_reports.down.sql

-- 1. Gate ----------------------------------------------------------------------------------------------
-- Integrado ao cadastro assistido (20270101*): lê user_birth, user_age_declarations, age_policy e guardian_grants.
-- Política (docs/release/IA_REDACAO_MENORES.md). IDADE DESCONHECIDA NÃO LIBERA A IA (decisão de 01/12/2026): a pessoa precisa
-- informar a faixa ou a data de nascimento antes de usar a correção por IA; o app e a redação continuam funcionando.
--   * data de nascimento conhecida: libera se idade >= age_policy.ai_guardian_below (padrão 18, provisório e configurável);
--     abaixo disso só com autorização do responsável no escopo 'ai' (guardian_grants);
--   * sem data, com faixa declarada: 'adult' libera; faixa de menor => 'age_required' (precisa informar a data para o
--     responsável poder autorizar);
--   * sem nenhum dado => 'age_required' (NÃO consome cota nem envia nada).
-- Resultado: {code: ok | age_required | guardian_required | denied, adult: bool}. 'adult' = adulto conhecido (data ou faixa):
-- só adulto pode ir ao Gemini (provedor sem compatibilidade comprovada para menores — a Edge exclui 'google' do plano dos demais).
create or replace function essay_ai_gate(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v_birth date; v_band text; v_age integer; v_pol age_policy%rowtype;
begin
  if p_user is null then return jsonb_build_object('code', 'denied', 'adult', false); end if;
  select * into v_pol from age_policy;
  select birth_date into v_birth from user_birth where user_id = p_user;
  if v_birth is not null then
    v_age := _age_years(v_birth);
    if v_age >= 18 then return jsonb_build_object('code', 'ok', 'adult', true); end if;
    if v_age >= v_pol.ai_guardian_below or _guardian_scope_ok(p_user, 'ai') then
      return jsonb_build_object('code', 'ok', 'adult', false);
    end if;
    return jsonb_build_object('code', 'guardian_required', 'adult', false);
  end if;
  select age_band into v_band from user_age_declarations where user_id = p_user;
  if v_band = 'adult' then return jsonb_build_object('code', 'ok', 'adult', true); end if;
  return jsonb_build_object('code', 'age_required', 'adult', false);
end $$;

-- true = pode enviar a redação a um provedor externo de IA. Fail-closed: usuário nulo/idade desconhecida => false.
-- Chamada só pela Edge Function (service_role), ANTES de cota/plano/envio.
create or replace function essay_ai_allowed_for_user(p_user uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(essay_ai_gate(p_user)->>'code' = 'ok', false);
$$;

-- Estado para o app (mostrar "informe a idade"/"peça autorização" antes de tentar corrigir). Só do próprio usuário.
create or replace function get_my_essay_ai_status() returns jsonb
language sql stable security definer set search_path = public, pg_temp as $$
  select essay_ai_gate(auth.uid()) - 'adult' where auth.uid() is not null;
$$;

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

-- Admin (UI feita por outro agente). Só require_admin(); nenhuma função devolve user_id, e-mail, texto da redação ou dados de
-- outros alunos: só o necessário para triar a correção (nota, provedor/modelo/prompt, feedback gerado pela IA, motivo).
-- Fluxo: open -> reviewing (triar) -> resolved | dismissed (fechar, com parecer). Fechada não reabre (P0042).
--   admin_list_essay_correction_reports(p_status text default 'open', p_limit int default 50, p_offset int default 0)
--     -> setof (id, created_at, status, reason, details, evaluation_id, provider, model, prompt_version, total_score,
--               reviewed_at, resolution, reporter_age_group)   -- p_status null = todos; reporter_age_group: minor | adult | unknown
--   admin_get_essay_correction_report(p_id uuid) -> jsonb (relatório + notas c1..c5 + feedback da IA + flags)
--   admin_update_essay_correction_report(p_id uuid, p_status text, p_resolution text default null) -> void   (triar/mover)
--   admin_resolve_essay_correction_report(p_id uuid, p_status text, p_note text default null) -> void   (contrato do app: status 'em análise'|'tratada'|'descartada' ou códigos)
--   admin_close_essay_correction_report(p_id uuid, p_outcome text, p_resolution text) -> void   (outcome resolved|dismissed; parecer obrigatório)
--   admin_essay_correction_report_counts() -> jsonb {open, reviewing, resolved, dismissed, open_minor}
create or replace function _essay_reporter_age_group(p_user uuid) returns text
language sql stable security definer set search_path = public, pg_temp as $$
  select case
    when b.birth_date is not null then case when _age_years(b.birth_date) < 18 then 'minor' else 'adult' end
    when a.age_band is not null then case when a.age_band = 'adult' then 'adult' else 'minor' end
    else 'unknown' end
  from (select 1) x left join user_birth b on b.user_id = p_user left join user_age_declarations a on a.user_id = p_user;
$$;

create or replace function admin_list_essay_correction_reports(p_status text default 'open', p_limit integer default 50, p_offset integer default 0)
returns table (id uuid, created_at timestamptz, status text, reason text, details text, evaluation_id uuid,
               provider text, model text, prompt_version text, total_score integer,
               reviewed_at timestamptz, resolution text, reporter_age_group text)
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  perform require_admin();
  return query
  select r.id, r.created_at, r.status, r.reason, r.details, r.evaluation_id,
         e.provider, e.model, e.prompt_version, e.total_score, r.reviewed_at, r.resolution,
         _essay_reporter_age_group(r.user_id)
  from essay_correction_reports r join essay_evaluations e on e.id = r.evaluation_id
  where p_status is null or r.status = coalesce(_essay_report_status(p_status), p_status)
  order by r.created_at desc
  limit least(greatest(coalesce(p_limit, 50), 1), 200) offset greatest(coalesce(p_offset, 0), 0);
end $$;

create or replace function admin_get_essay_correction_report(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare v jsonb;
begin
  perform require_admin();
  select jsonb_build_object('id', r.id, 'created_at', r.created_at, 'status', r.status, 'reason', r.reason, 'details', r.details,
    'reviewed_at', r.reviewed_at, 'resolution', r.resolution, 'reporter_age_group', _essay_reporter_age_group(r.user_id),
    'evaluation', jsonb_build_object('id', e.id, 'provider', e.provider, 'model', e.model, 'prompt_version', e.prompt_version,
      'total_score', e.total_score, 'scores', jsonb_build_array(e.c1_score, e.c2_score, e.c3_score, e.c4_score, e.c5_score),
      'general_feedback', e.general_feedback, 'strengths', e.strengths, 'priority_improvements', e.priority_improvements,
      'possible_theme_deviation', e.possible_theme_deviation, 'insufficient_text', e.insufficient_text))
    into v
  from essay_correction_reports r join essay_evaluations e on e.id = r.evaluation_id where r.id = p_id;
  if v is null then raise exception 'report not found' using errcode = 'P0013'; end if;
  return v;
end $$;

create or replace function admin_update_essay_correction_report(p_id uuid, p_status text, p_resolution text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
declare v_before jsonb; v_cur text;
begin
  perform require_admin();
  if p_status is null or p_status not in ('open', 'reviewing', 'resolved', 'dismissed') then
    raise exception 'invalid status' using errcode = '22023';
  end if;
  select r.status, to_jsonb(r) - 'details' into v_cur, v_before from essay_correction_reports r where r.id = p_id for update;
  if v_before is null then raise exception 'report not found' using errcode = 'P0013'; end if;
  if v_cur in ('resolved', 'dismissed') and p_status <> v_cur then
    raise exception 'report already closed' using errcode = 'P0042';
  end if;
  update essay_correction_reports set status = p_status,
    resolution = coalesce(nullif(left(btrim(p_resolution), 1000), ''), resolution),
    reviewed_by = auth.uid(), reviewed_at = now()
  where id = p_id;
  perform audit_event('essay_report.update', 'essay_correction_report', p_id::text, v_before,
    jsonb_build_object('status', p_status), null);
end $$;

-- Aceita os rótulos do app em português (em análise | tratada | descartada | aberta) e os códigos internos.
create or replace function _essay_report_status(p text) returns text
language sql immutable set search_path = public, pg_temp as $$
  select case lower(btrim(coalesce(p, '')))
    when 'open' then 'open' when 'aberta' then 'open' when 'aberto' then 'open'
    when 'reviewing' then 'reviewing' when 'em análise' then 'reviewing' when 'em analise' then 'reviewing' when 'em_analise' then 'reviewing'
    when 'resolved' then 'resolved' when 'tratada' then 'resolved' when 'tratado' then 'resolved'
    when 'dismissed' then 'dismissed' when 'descartada' then 'dismissed' when 'descartado' then 'dismissed' end;
$$;

create or replace function admin_resolve_essay_correction_report(p_id uuid, p_status text, p_note text default null)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform require_admin();
  if _essay_report_status(p_status) is null then raise exception 'invalid status' using errcode = '22023'; end if;
  perform admin_update_essay_correction_report(p_id, _essay_report_status(p_status), p_note);
end $$;

create or replace function admin_close_essay_correction_report(p_id uuid, p_outcome text, p_resolution text)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  perform require_admin();
  if p_outcome is null or p_outcome not in ('resolved', 'dismissed') then raise exception 'invalid status' using errcode = '22023'; end if;
  if nullif(btrim(coalesce(p_resolution, '')), '') is null then raise exception 'resolution required' using errcode = '22023'; end if;
  perform admin_update_essay_correction_report(p_id, p_outcome, p_resolution);
end $$;

create or replace function admin_essay_correction_report_counts() returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
begin
  perform require_admin();
  return jsonb_build_object(
    'open', (select count(*) from essay_correction_reports where status = 'open'),
    'reviewing', (select count(*) from essay_correction_reports where status = 'reviewing'),
    'resolved', (select count(*) from essay_correction_reports where status = 'resolved'),
    'dismissed', (select count(*) from essay_correction_reports where status = 'dismissed'),
    'open_minor', (select count(*) from essay_correction_reports where status in ('open', 'reviewing')
                    and _essay_reporter_age_group(user_id) = 'minor'));
end $$;

select app_grant_functions(array['essay_ai_gate', 'essay_ai_allowed_for_user', '_essay_reporter_age_group', '_essay_report_status'], array['service_role']);
select app_grant_functions(array['report_essay_correction', 'get_essay_correction_report_status', 'get_my_essay_ai_status',
  'admin_list_essay_correction_reports', 'admin_get_essay_correction_report', 'admin_update_essay_correction_report',
  'admin_close_essay_correction_report', 'admin_resolve_essay_correction_report', 'admin_essay_correction_report_counts'], array['authenticated']);
notify pgrst, 'reload schema';
