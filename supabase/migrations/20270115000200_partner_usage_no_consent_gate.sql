-- Decisão do proprietário (23/12/2026): estatísticas do professor passam a cobrir todo aluno vinculado,
-- sem exigir consentimento individual de compartilhamento nem coorte mínima de 5. Risco assumido pelo
-- proprietário. Reverte a lógica de "5. Estudo agregado" de 20261127000100_partner_portal.sql.
create or replace function partner_usage(p_from date, p_to date) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  v_pid uuid := _active_partner_id(); v_from timestamptz; v_to timestamptz;
  v_ids uuid[]; v_total integer; v_res jsonb;
begin
  if p_from is null or p_to is null or p_from > p_to or p_to - p_from > 730 then
    raise exception 'invalid period' using errcode = 'P0060';
  end if;
  v_from := _tz_day_start(p_from); v_to := _tz_day_start(p_to + 1);
  select count(*) into v_total from partner_links where partner_id = v_pid;
  select coalesce(array_agg(l.student_id), '{}') into v_ids from partner_links l
    where l.partner_id = v_pid;

  with act as (
    select user_id, (updated_at at time zone 'America/Sao_Paulo')::date d from user_question_progress
      where user_id = any (v_ids) and updated_at >= v_from and updated_at < v_to
    union all select user_id, (updated_at at time zone 'America/Sao_Paulo')::date from mock_exams
      where user_id = any (v_ids) and updated_at >= v_from and updated_at < v_to
    union all select user_id, (submitted_at at time zone 'America/Sao_Paulo')::date from essay_submissions
      where user_id = any (v_ids) and submitted_at >= v_from and submitted_at < v_to
    union all select user_id, (created_at at time zone 'America/Sao_Paulo')::date from xp_awards
      where user_id = any (v_ids) and created_at >= v_from and created_at < v_to
  ), days as (select distinct user_id, d from act)
  select jsonb_build_object(
    'suppressed', false, 'consented', coalesce(array_length(v_ids, 1), 0), 'total', v_total, 'min_cohort', 0,
    'active_students', (select count(distinct user_id) from days),
    'avg_study_days', (select round(count(*)::numeric / greatest(array_length(v_ids, 1), 1), 2) from days),
    'questions_total', (select count(*) from user_question_progress where user_id = any (v_ids)),
    'questions_in_period', (select count(*) from user_question_progress
        where user_id = any (v_ids) and answered_at >= v_from and answered_at < v_to),
    'accuracy_total', (select round(avg(is_correct::int)::numeric, 4) from user_question_progress
        where user_id = any (v_ids)),
    'accuracy_in_period', (select round(avg(is_correct::int)::numeric, 4) from user_question_progress
        where user_id = any (v_ids) and answered_at >= v_from and answered_at < v_to),
    'mock_exams_total', (select count(*) from mock_exams where user_id = any (v_ids) and status = 'finished')
  ) into v_res;
  return v_res;
end $$;
