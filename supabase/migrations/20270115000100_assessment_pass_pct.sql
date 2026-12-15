-- Avaliacao final com aprovacao por acerto: o passo kind='assessment' so conclui a pratica com acerto >= config.pass_pct (%).
-- Acerto = questoes do passo hoje certas (user_question_progress guarda a ULTIMA resposta, entao refazer as erradas melhora a nota)
-- / respondidas. Outros tipos de passo nao mudam. ADITIVA nas tabelas; troca 3 funcoes (rollback: ..._assessment_pass_pct.down.sql).
-- Novo erro de record_track_step_progress: PT422 pass_score_not_reached (detail correct=;answered=;required_pct=).
-- learning_steps/learning_step_practice mudam de assinatura de retorno (colunas novas): drop + create, grants refeitos.


drop function app_private.learning_steps(uuid, text, text, uuid);
drop function app_private.learning_step_practice(uuid[], text);

create function app_private.learning_step_practice(p_step_ids uuid[], p_category text default null)
returns table (step_id uuid, available int, answered int, correct int)
language sql stable set search_path = public, pg_temp
as $$
  with sn as (
    select x.step_id, x.catalog_node_id from learning_track_step_nodes x where x.step_id = any (p_step_ids)
  ), tree as (
    select distinct sn.step_id, st.node_id
    from sn join app_private.catalog_subtree(array(select distinct catalog_node_id from sn)) st on st.root_id = sn.catalog_node_id
  ), qs as (
    -- exists por questao (indice da PK de question_categories) em vez de materializar todas as categorias
    select distinct tr.step_id, q.id as question_id
    from tree tr
    join learning_track_steps s on s.id = tr.step_id
    join servable_questions q on q.catalog_node_id = tr.node_id
    where (s.practice_difficulty is null or q.difficulty = s.practice_difficulty)
      and (p_category is null
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  )
  select qs.step_id, count(*)::int, count(up.question_id)::int, (count(up.question_id) filter (where up.is_correct))::int
  from qs
  left join user_question_progress up on up.question_id = qs.question_id and up.user_id = auth.uid()
  group by qs.step_id;
$$;

create function app_private.learning_steps(p_track_id uuid, p_locale text, p_category text, p_only_step uuid default null)
returns table (step_id uuid, step_position int, unlocked boolean, sheets_total int, sheets_read int, available int, answered int,
               target int, correct int, pass_pct int, theory_done_at timestamptz, practice_done_at timestamptz, completed_at timestamptz, step jsonb)
language sql stable set search_path = public, pg_temp
as $$
  with st as (
    select s.* from learning_track_steps s where s.track_id = p_track_id
  ), want as (
    select s.id from st s where p_only_step is null or s.id = p_only_step
  ), pr as (
    select * from app_private.learning_step_practice(array(select id from want), p_category)
  ), prog as (
    select p.* from user_track_step_progress p where p.user_id = auth.uid() and p.step_id in (select id from st)
  ), nodes as (
    select sn.step_id, array_agg(sn.catalog_node_id order by sn.catalog_node_id) as ids
    from learning_track_step_nodes sn where sn.step_id in (select id from want) group by sn.step_id
  ), sh as (
    select ss.step_id, array_agg(x.slug order by ss.position, x.slug) as slugs, count(*)::int as n, count(utp.read_at)::int as n_read
    from learning_track_step_sheets ss
    join theory_sheets x on x.id = ss.sheet_id and x.published
    left join user_theory_progress utp on utp.sheet_id = x.id and utp.user_id = auth.uid()
    where ss.step_id in (select id from want) group by ss.step_id
  )
  select s.id, s.position, u.unlocked, coalesce(sh.n, 0), coalesce(sh.n_read, 0), u.av, u.an, s.practice_target, u.cr, u.pp,
         g.theory_done_at, g.practice_done_at, g.completed_at,
         jsonb_build_object(
           'id', s.id, 'position', s.position, 'kind', s.kind,
           'title', coalesce(tr.title, s.title), 'objective', coalesce(tr.objective, s.objective),
           'state', case when g.completed_at is not null then 'completed'
                         when not u.unlocked then 'locked'
                         when g.theory_done_at is not null or u.an > 0 or coalesce(sh.n_read, 0) > 0 then 'in_progress'
                         else 'not_started' end,
           'node_ids', to_jsonb(coalesce(nodes.ids, '{}'::uuid[])),
           'sheet_slugs', to_jsonb(coalesce(sh.slugs, '{}'::text[])),
           'theory_done', g.theory_done_at is not null,
           'practice_target', s.practice_target, 'practice_answered', u.an, 'practice_available', u.av,
           'practice_correct', u.cr, 'pass_pct', u.pp,
           'est_minutes', s.est_minutes, 'unlocked', u.unlocked)
  from st s
  join want w on w.id = s.id
  left join learning_track_step_translations tr on tr.step_id = s.id and tr.locale = p_locale
  left join prog g on g.step_id = s.id
  left join pr on pr.step_id = s.id
  left join nodes on nodes.step_id = s.id
  left join sh on sh.step_id = s.id
  cross join lateral (select
    coalesce(pr.available, 0) as av, coalesce(pr.answered, 0) as an, coalesce(pr.correct, 0) as cr,
    case when s.kind = 'assessment' and (s.config->>'pass_pct') ~ '^[0-9]{1,3}$' then least((s.config->>'pass_pct')::int, 100) end as pp,
    (cardinality(s.prerequisite_positions) = 0 or not exists (
       select 1 from st p
       where p.position = any (s.prerequisite_positions)
         and not exists (select 1 from prog g2 where g2.step_id = p.id and g2.completed_at is not null))) as unlocked) u
  order by s.position;
$$;

revoke all on function app_private.learning_step_practice(uuid[], text), app_private.learning_steps(uuid, text, text, uuid) from public, anon;
grant execute on function app_private.learning_step_practice(uuid[], text), app_private.learning_steps(uuid, text, text, uuid) to authenticated, service_role;

create or replace function record_track_step_progress(
  p_step_id uuid, p_event text, p_locale text default 'pt-BR', p_category text default null
)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_uid uuid := auth.uid(); v_track learning_tracks; v_step_track uuid; r record; v_cat text;
  v_theory_at timestamptz; v_practice_at timestamptz; v_done boolean;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if p_event is null or p_event not in ('theory_done', 'practice_done') then
    raise sqlstate 'PT422' using message = 'invalid_event', detail = format('event=%s;allowed=theory_done,practice_done', p_event);
  end if;
  if not content_access_ok() then raise sqlstate 'PT402' using message = 'premium_required'; end if;
  select track_id into v_step_track from learning_track_steps where id = p_step_id;
  select * into v_track from learning_tracks where id = v_step_track and published;
  if not found then raise sqlstate 'PT409' using message = 'step_unavailable'; end if;
  v_cat := coalesce(p_category, v_track.category);

  insert into user_track_enrollments (user_id, track_id) values (v_uid, v_track.id) on conflict do nothing;
  select * into r from app_private.learning_steps(v_track.id, p_locale, v_cat, p_step_id);

  if r.completed_at is null then
    if not r.unlocked then
      raise sqlstate 'PT409' using message = 'step_locked', detail = 'missing_positions=' || (
        select string_agg(p.position::text, ',' order by p.position) from learning_track_steps s join learning_track_steps p
            on p.track_id = s.track_id and p.position = any (s.prerequisite_positions)
         where s.id = p_step_id and not exists (select 1 from user_track_step_progress g
            where g.user_id = v_uid and g.step_id = p.id and g.completed_at is not null));
    end if;
    if p_event = 'theory_done' and r.theory_done_at is null and r.sheets_read < r.sheets_total then
      raise sqlstate 'PT422' using message = 'theory_not_read', detail = format('read=%s;required=%s', r.sheets_read, r.sheets_total);
    end if;
    if p_event = 'practice_done' and r.practice_done_at is null and r.answered < least(r.target, r.available) then
      raise sqlstate 'PT422' using message = 'practice_not_reached',
        detail = format('answered=%s;required=%s;target=%s;available=%s', r.answered, least(r.target, r.available), r.target, r.available);
    end if;
    if p_event = 'practice_done' and r.practice_done_at is null and r.pass_pct is not null
       and r.correct * 100 < r.pass_pct * r.answered then
      raise sqlstate 'PT422' using message = 'pass_score_not_reached',
        detail = format('correct=%s;answered=%s;required_pct=%s', r.correct, r.answered, r.pass_pct);
    end if;
    v_theory_at := case when p_event = 'theory_done' then coalesce(r.theory_done_at, now()) else r.theory_done_at end;
    v_practice_at := case when p_event = 'practice_done' then coalesce(r.practice_done_at, now()) else r.practice_done_at end;
    v_done := (r.sheets_total = 0 or v_theory_at is not null)
          and (r.target = 0 or r.available = 0 or v_practice_at is not null);
    insert into user_track_step_progress (user_id, step_id, theory_done_at, practice_done_at, completed_at)
    values (v_uid, p_step_id, v_theory_at, v_practice_at, case when v_done then now() end)
    on conflict (user_id, step_id) do update
      set theory_done_at = excluded.theory_done_at, practice_done_at = excluded.practice_done_at,
          completed_at = excluded.completed_at;
    update user_track_enrollments
       set last_step_id = p_step_id, last_activity_at = now(),
           completed_at = case when not exists (
             select 1 from learning_track_steps s where s.track_id = v_track.id and not exists (
               select 1 from user_track_step_progress p
                where p.user_id = v_uid and p.step_id = s.id and p.completed_at is not null))
             then coalesce(completed_at, now()) else completed_at end
     where user_id = v_uid and track_id = v_track.id;
    perform register_activity_completion();
  end if;
  return (select ls.step from app_private.learning_steps(v_track.id, p_locale, v_cat, p_step_id) ls);
end $$;

notify pgrst, 'reload schema';

