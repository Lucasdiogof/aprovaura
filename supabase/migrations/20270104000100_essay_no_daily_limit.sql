-- Redação: fim do limite diário de correções. Acesso válido (Premium/teste/cortesia, checado por
-- app_pre_request/access_allowed, intocado) corrige sem teto; a capacidade real é a dos provedores gratuitos.
-- Anti-abuso: 1 correção em voo por usuário (índice essay_submissions_one_in_flight_per_user, já existente)
-- + intervalo mínimo entre envios configurável (commercial_config.essay_min_interval_seconds).
-- Erro novo: P0009 'too frequent'. P0006 deixa de existir. essay_daily_limit fica na tabela, sem efeito (legado).
-- Rollback: supabase/rollbacks/20270104000100_essay_no_daily_limit.down.sql

alter table commercial_config
  add column if not exists essay_min_interval_seconds integer not null default 20
  check (essay_min_interval_seconds between 0 and 600);

create or replace function essay_daily_evaluation_limit()
returns integer language sql stable security definer set search_path = public, pg_temp as $$
  select null::integer  -- sem limite diário (NULL = ilimitado)
$$;

create or replace function start_essay_evaluation(p_submission_id uuid)
returns table (
  body text,
  theme_title text,
  theme_prompt text,
  supporting_texts jsonb,
  word_count integer
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_status text;
  v_today date := (now() at time zone 'America/Sao_Paulo')::date;
  v_interval integer;
begin
  if v_user_id is null then
    raise exception 'not authenticated';
  end if;

  -- Antes de qualquer coisa, enterra correções presas: sem isto, uma
  -- function que morreu no meio deixa o usuário sem conseguir corrigir
  -- nada, nem nesta redação nem em nenhuma outra, para sempre. A cota já
  -- debitada continua registrada na submission, então retentar hoje não
  -- paga de novo.
  update essay_submissions
  set status = 'failed', failure_reason = 'timeout'
  where user_id = v_user_id
    and status = 'evaluating'
    and evaluation_started_at < now() - essay_evaluation_stale_after();

  select s.status into v_status
  from essay_submissions s
  where s.id = p_submission_id and s.user_id = v_user_id
  for update;

  if v_status is null then
    raise exception 'submission not found' using errcode = 'P0002';
  end if;
  if v_status = 'evaluated' then
    raise exception 'already evaluated' using errcode = 'P0004';
  end if;
  if v_status = 'evaluating' then
    raise exception 'already evaluating' using errcode = 'P0005';
  end if;

  -- Intervalo mínimo entre envios (anti-abuso/automação): vale entre submissions diferentes.
  select essay_min_interval_seconds into v_interval from commercial_config;
  if coalesce(v_interval, 0) > 0 and exists (
    select 1 from essay_submissions o
    where o.user_id = v_user_id and o.id <> p_submission_id
      and o.evaluation_started_at > now() - make_interval(secs => v_interval)
  ) then
    raise exception 'too frequent' using errcode = 'P0009';
  end if;

  -- Sem teto diário: o uso continua registrado (relatórios), idempotente por submission.
  insert into essay_evaluation_quota (user_id, quota_date, submission_id)
  values (v_user_id, v_today, p_submission_id)
  on conflict (user_id, quota_date, submission_id) do nothing;

  update essay_submissions
  set status = 'evaluating',
      evaluation_started_at = now(),
      failure_reason = null
  where id = p_submission_id;

  return query
  select s.body, t.title, t.prompt, t.supporting_texts, s.word_count
  from essay_submissions s
  join essay_themes t on t.id = s.theme_id
  where s.id = p_submission_id;
end;
$$;

-- Portal: leitura e ajuste do intervalo (essay_daily_limit sai do contrato do portal).
do $m$
declare d text; d2 text;
begin
  select pg_get_functiondef('admin_get_config()'::regprocedure) into d;
  d2 := replace(d, '''essay_daily_limit'', c.essay_daily_limit', '''essay_min_interval_seconds'', c.essay_min_interval_seconds');
  if d2 = d then raise exception 'admin_get_config: trecho nao encontrado'; end if;
  execute d2;
  select pg_get_functiondef('admin_update_commercial_config(jsonb)'::regprocedure) into d;
  d2 := replace(d, 'essay_daily_limit = coalesce((p_patch->>''essay_daily_limit'')::integer, essay_daily_limit)',
    'essay_min_interval_seconds = coalesce((p_patch->>''essay_min_interval_seconds'')::integer, essay_min_interval_seconds)');
  if d2 = d then raise exception 'admin_update_commercial_config: trecho nao encontrado'; end if;
  execute d2;
end $m$;

notify pgrst, 'reload schema';
