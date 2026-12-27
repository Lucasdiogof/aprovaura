-- F14: categoria 'enade' independente e questions.preserve_option_order.
-- Gerada de definicoes lidas da producao (fase14/db/gen_migrations.py). Reexecutavel.
-- Chamadas sem categoria (apps antigos) passam a excluir questoes ENADE.
begin;

alter table public.questions add column if not exists preserve_option_order boolean not null default false;
alter table public.content_question_staging add column if not exists preserve_option_order boolean not null default false;
create or replace view public.servable_questions with (security_invoker = true) as
 SELECT id,
    catalog_node_id,
    prompt,
    options,
    correct_index,
    explanation,
    order_index,
    created_at,
    difficulty,
    preserve_option_order
   FROM questions q
  WHERE (( SELECT content_access_ok() AS content_access_ok) AND (NOT (id IN ( SELECT app_private.hidden_question_ids() AS hidden_question_ids))));

alter table public.content_categories drop constraint if exists content_categories_code_check;
alter table public.content_categories add constraint content_categories_code_check
  check (code = any (array['enem', 'vestibular', 'concurso', 'enade']));
insert into public.content_categories (code, name, order_index) values ('enade', 'ENADE', 4) on conflict (code) do nothing;
alter table public.content_question_staging drop constraint if exists content_question_staging_categories_check;
alter table public.content_question_staging add constraint content_question_staging_categories_check
  check (cardinality(categories) between 1 and 4 and categories <@ array['enem', 'vestibular', 'concurso', 'enade']);

CREATE OR REPLACE FUNCTION public.question_in_category(p_question_id uuid, p_category text)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select (p_category is null and not exists (select 1 from public.question_categories e where e.question_id = p_question_id and e.category = 'enade'))
      or exists (select 1 from question_categories qc where qc.question_id = p_question_id and qc.category = p_category)
      or (p_category in ('enem', 'vestibular')
          and not exists (select 1 from question_categories qc where qc.question_id = p_question_id));
$function$;

CREATE OR REPLACE FUNCTION public.catalog_node_progress(p_node_ids uuid[], p_difficulty text DEFAULT NULL::text)
 RETURNS TABLE(node_id uuid, total integer, completed integer)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  with recursive descendants as (
    select n.id, n.id as branch_root
    from catalog_nodes n
    where n.id = any(p_node_ids)
    union all
    select c.id, d.branch_root
    from catalog_nodes c
    join descendants d on c.parent_id = d.id
  )
  select d.branch_root as node_id,
         count(q.id)::int as total,
         count(*) filter (where up.is_correct)::int as completed
  from descendants d
  join servable_questions q on q.catalog_node_id = d.id
  left join user_question_progress up
    on up.question_id = q.id and up.user_id = auth.uid()
  where (p_difficulty is null or q.difficulty = p_difficulty)
    and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade')
  group by d.branch_root;
$function$;

CREATE OR REPLACE FUNCTION public.catalog_node_progress_by_category(p_node_ids uuid[], p_difficulty text DEFAULT NULL::text, p_category text DEFAULT NULL::text)
 RETURNS TABLE(node_id uuid, total integer, completed integer)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  with recursive descendants as (
    select n.id, n.id as branch_root from catalog_nodes n where n.id = any(p_node_ids)
    union all
    select c.id, d.branch_root from catalog_nodes c join descendants d on c.parent_id = d.id
  ), in_cat as (
    select qc.question_id from question_categories qc where qc.category = p_category
  ), any_cat as (
    select distinct qc.question_id from question_categories qc
  )
  select d.branch_root, count(q.id)::int, count(*) filter (where up.is_correct)::int
  from descendants d
  join servable_questions q on q.catalog_node_id = d.id
  left join user_question_progress up on up.question_id = q.id and up.user_id = auth.uid()
  where (p_difficulty is null or q.difficulty = p_difficulty)
    and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
         or q.id in (select question_id from in_cat)
         or (p_category in ('enem', 'vestibular') and q.id not in (select question_id from any_cat)))
  group by d.branch_root;
$function$;

CREATE OR REPLACE FUNCTION public.catalog_children_with_difficulty(p_subject text, p_parent uuid, p_difficulty text, p_locale text DEFAULT 'pt-BR'::text, p_category text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, subject text, parent_id uuid, title text, description text, icon text, order_index integer, created_at timestamp with time zone, manual_difficulty text)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  with recursive descendants as (
    select n.id, n.id as branch_root
    from catalog_nodes n
    where n.subject = p_subject and n.parent_id is not distinct from p_parent
    union all
    select c.id, d.branch_root
    from catalog_nodes c join descendants d on c.parent_id = d.id
  )
  select cn.id, cn.subject, cn.parent_id,
         coalesce(t.title, cn.title), coalesce(t.description, cn.description),
         cn.icon, cn.order_index, cn.created_at, cn.manual_difficulty
  from catalog_nodes cn
  left join catalog_node_translations t on t.catalog_node_id = cn.id and t.locale = p_locale
  where cn.subject = p_subject
    and cn.parent_id is not distinct from p_parent
    and (p_category is null or exists (
      select 1
      from descendants d
      join servable_questions q on q.catalog_node_id = d.id
      where d.branch_root = cn.id
        and (exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
             or (p_category in ('enem', 'vestibular')
                 and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
    ))
    and (
      cn.manual_difficulty = p_difficulty
      or exists (
        select 1
        from descendants d
        join servable_questions q on q.catalog_node_id = d.id
        where d.branch_root = cn.id
          and q.difficulty = p_difficulty
          and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
               or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
               or (p_category in ('enem', 'vestibular')
                   and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
      )
    )
  order by cn.order_index;
$function$;

CREATE OR REPLACE FUNCTION public.catalog_children_overview(p_subject text, p_parent uuid, p_locale text DEFAULT 'pt-BR'::text, p_category text DEFAULT NULL::text, p_difficulty text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, subject text, parent_id uuid, title text, description text, icon text, order_index integer, created_at timestamp with time zone, manual_difficulty text, total integer, completed integer, content_version bigint)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  with recursive kids as (
    select n.id, n.subject, n.parent_id, n.title, n.description, n.icon, n.order_index, n.created_at, n.manual_difficulty
    from public.catalog_nodes n
    where n.subject = p_subject and n.parent_id is not distinct from p_parent
  ), d as (
    select k.id, k.id as branch_root from kids k
    union all
    select c.id, d.branch_root from public.catalog_nodes c join d on c.parent_id = d.id
  ), cnt as (
    select d.branch_root,
           sum(s.question_count)::integer as all_diff,
           coalesce(sum(s.question_count) filter (where s.difficulty = p_difficulty), 0)::integer as with_diff
    from d
    join public.catalog_node_question_stats s on s.node_id = d.id
    where s.category = coalesce(p_category, 'all')
      and s.expires_on >= current_date
      and (not s.five_options or (select app_private.client_supports_five_options()))
    group by d.branch_root
  ), done as (
    select d.branch_root, count(*)::integer as completed
    from public.user_question_progress up
    join public.servable_questions q on q.id = up.question_id
    join d on d.id = q.catalog_node_id
    where up.user_id = (select auth.uid()) and up.is_correct
      and (p_difficulty is null or q.difficulty = p_difficulty)
      and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
           or exists (select 1 from public.question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from public.question_categories qc where qc.question_id = q.id)))
    group by d.branch_root
  )
  select k.id, k.subject, k.parent_id, coalesce(t.title, k.title), coalesce(t.description, k.description),
         k.icon, k.order_index, k.created_at, k.manual_difficulty,
         case when p_difficulty is null then coalesce(c.all_diff, 0) else coalesce(c.with_diff, 0) end,
         coalesce(dn.completed, 0),
         (select m.version from public.catalog_stats_meta m)
  from kids k
  left join public.catalog_node_translations t on t.catalog_node_id = k.id and t.locale = p_locale
  left join cnt c on c.branch_root = k.id
  left join done dn on dn.branch_root = k.id
  where (p_category is null or coalesce(c.all_diff, 0) > 0)
    and (p_difficulty is null or k.manual_difficulty = p_difficulty or coalesce(c.with_diff, 0) > 0)
  order by k.order_index;
$function$;

CREATE OR REPLACE FUNCTION public.get_mock_exam_availability(p_category text DEFAULT NULL::text)
 RETURNS TABLE(subject text, difficulty text, available_count integer)
 LANGUAGE sql
 STABLE
AS $function$
  with in_cat as (
    select qc.question_id from question_categories qc where qc.category = p_category
  ), any_cat as (
    select distinct qc.question_id from question_categories qc
  ), counts as (
    select cn.subject, q.difficulty, count(*)::int as n
    from servable_questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where cn.subject <> 'atualidades'
      and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
           or q.id in (select question_id from in_cat)
           or (p_category in ('enem', 'vestibular') and q.id not in (select question_id from any_cat)))
    group by cn.subject, q.difficulty
  )
  select c.subject, c.difficulty, c.n from counts c
  union all
  select c.subject, 'misto', sum(c.n)::int from counts c group by c.subject
  order by 1, 2;
$function$;

CREATE OR REPLACE FUNCTION public.get_theory_sheet(p_slug text, p_locale text DEFAULT 'pt-BR'::text, p_category text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  s theory_sheets; t theory_sheet_translations; v_prev text; v_next text; v_qc int; v_node_title text;
begin
  select * into s from theory_sheets x where x.slug = p_slug and x.published;
  if not found then return null; end if;
  select * into t from theory_sheet_translations x where x.sheet_id = s.id and x.locale = p_locale
     and coalesce(x.source_version, 0) >= s.content_version;  -- desatualizada: serve o portugues vigente (requested_locale_served = false)
  select coalesce(nt.title, n.title) into v_node_title
    from catalog_nodes n left join catalog_node_translations nt on nt.catalog_node_id = n.id and nt.locale = p_locale
   where n.id = s.catalog_node_id;
  select x.prev_slug, x.next_slug into v_prev, v_next from (
    select y.id, lag(y.slug) over w as prev_slug, lead(y.slug) over w as next_slug
      from theory_sheets y where y.published and y.catalog_node_id = s.catalog_node_id
        and (p_category is null
             or exists (select 1 from theory_sheet_categories c where c.sheet_id = y.id and c.category = p_category)
             or not exists (select 1 from theory_sheet_categories c where c.sheet_id = y.id))
      window w as (order by y.order_index, y.id)) x where x.id = s.id;
  select count(*)::int into v_qc from servable_questions q
   where q.catalog_node_id in (select node_id from app_private.catalog_subtree(array[s.catalog_node_id]))
     and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
          or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
          or (p_category in ('enem', 'vestibular') and not exists (select 1 from question_categories qc where qc.question_id = q.id)));
  return jsonb_build_object(
    'id', s.id, 'slug', s.slug, 'title', coalesce(t.title, s.title), 'kind', s.kind, 'level', s.level,
    'read_minutes', s.read_minutes, 'catalog_node_id', s.catalog_node_id, 'node_title', v_node_title, 'subject', s.subject,
    'order_index', s.order_index, 'body_md', coalesce(t.body_md, s.body_md), 'references', s.refs,
    'reference_date', s.reference_date, 'expires_at', s.expires_at, 'previous_slug', v_prev, 'next_slug', v_next,
    'question_count', v_qc,
    'is_read', exists (select 1 from user_theory_progress p where p.sheet_id = s.id and p.user_id = auth.uid() and p.read_at is not null),
    'is_favorite', exists (select 1 from user_theory_favorites f where f.sheet_id = s.id and f.user_id = auth.uid()),
    'requested_locale_served', p_locale = 'pt-BR' or t.sheet_id is not null,
    'translation_stale', exists (select 1 from theory_sheet_translations x where x.sheet_id = s.id and x.locale = p_locale
                                  and coalesce(x.source_version, 0) < s.content_version));
end $function$;

CREATE OR REPLACE FUNCTION public.next_practice_node(p_step_id uuid, p_category text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$  -- invoker: leitura, a RLS vale
declare v_uid uuid := auth.uid(); v_track learning_tracks; v_diff text; v_cat text; v_nodes jsonb; v_pick uuid; v_rem int;
begin
  if v_uid is null then raise exception 'not authenticated'; end if;
  if not content_access_ok() then raise sqlstate 'PT402' using message = 'premium_required'; end if;
  select t.* into v_track from learning_track_steps s join learning_tracks t on t.id = s.track_id where s.id = p_step_id and t.published;
  if not found then raise sqlstate 'PT409' using message = 'step_unavailable'; end if;
  v_cat := coalesce(p_category, v_track.category);
  select practice_difficulty into v_diff from learning_track_steps where id = p_step_id;
  with sn as (
    select catalog_node_id from learning_track_step_nodes where step_id = p_step_id
  ), tree as (
    select st.root_id, st.node_id from app_private.catalog_subtree(array(select catalog_node_id from sn)) st
  ), qs as (
    select distinct tr.root_id, q.id as question_id
    from tree tr join servable_questions q on q.catalog_node_id = tr.node_id
    where (v_diff is null or q.difficulty = v_diff)
      and ((v_cat is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = v_cat)
           or (v_cat in ('enem', 'vestibular') and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  ), agg as (
    select sn.catalog_node_id as node_id, count(qs.question_id)::int as av, count(up.question_id)::int as an
    from sn left join qs on qs.root_id = sn.catalog_node_id
    left join user_question_progress up on up.question_id = qs.question_id and up.user_id = v_uid
    group by sn.catalog_node_id
  )
  select coalesce(jsonb_agg(jsonb_build_object('node_id', node_id, 'available', av, 'answered', an) order by node_id), '[]'::jsonb),
         (array_agg(node_id order by an::numeric / nullif(av, 0), an, node_id) filter (where av > an))[1],
         count(*) filter (where av > an)::int
    into v_nodes, v_pick, v_rem
    from agg;
  return jsonb_build_object('step_id', p_step_id, 'node_id', v_pick, 'remaining_nodes', coalesce(v_rem, 0), 'nodes', v_nodes);
end $function$;

CREATE OR REPLACE FUNCTION app_private.learning_step_practice(p_step_ids uuid[], p_category text DEFAULT NULL::text)
 RETURNS TABLE(step_id uuid, available integer, answered integer, correct integer)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
      and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  )
  select qs.step_id, count(*)::int, count(up.question_id)::int, (count(up.question_id) filter (where up.is_correct))::int
  from qs
  left join user_question_progress up on up.question_id = qs.question_id and up.user_id = auth.uid()
  group by qs.step_id;
$function$;

CREATE OR REPLACE FUNCTION public.practice_overview()
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select jsonb_build_object(
    'version', (select m.version from public.catalog_stats_meta m),
    -- materias por objetivo com a contagem de questoes servaveis (mesma regra de content_category_subjects)
    'subjects', coalesce((
      select jsonb_object_agg(s.category, s.items)
      from (
        select g.category,
               jsonb_agg(jsonb_build_object('subject', g.subject, 'count', g.cnt) order by g.cnt desc, g.subject) as items
        from (
          select st.category, st.subject, sum(st.question_count)::integer as cnt
          from public.catalog_subject_question_stats st
          where st.category in ('enem', 'vestibular', 'concurso', 'enade')
            and st.expires_on >= current_date
            and (not st.five_options or (select app_private.client_supports_five_options()))
          group by st.category, st.subject
          having sum(st.question_count) > 0
        ) g
        group by g.category
      ) s
    ), '{}'::jsonb),
    -- o que o aluno respondeu por materia e objetivo (mesma regra de my_subject_activity), numa unica passada
    'activity', coalesce((
      select jsonb_object_agg(a.category, a.items)
      from (
        select r.category,
               jsonb_agg(jsonb_build_object('subject', r.subject, 'answered', r.answered, 'last', r.last_answered_at)) as items
        from (
          select c.category, cn.subject, count(*)::integer as answered, max(p.answered_at) as last_answered_at
          from public.user_question_progress p
          join public.questions q on q.id = p.question_id
          join public.catalog_nodes cn on cn.id = q.catalog_node_id
          cross join lateral (
            select qc.category from public.question_categories qc
             where qc.question_id = q.id and qc.category in ('enem', 'vestibular', 'concurso', 'enade')
            union all
            select v.x from (values ('enem'), ('vestibular')) v(x)
             where not exists (select 1 from public.question_categories qc where qc.question_id = q.id)
          ) c
          where p.user_id = (select auth.uid())
          group by c.category, cn.subject
        ) r
        group by r.category
      ) a
    ), '{}'::jsonb)
  );
$function$;

CREATE OR REPLACE FUNCTION app_private.catalog_stats_expected(p_nodes uuid[] DEFAULT NULL::uuid[])
 RETURNS TABLE(node_id uuid, category text, difficulty text, five_options boolean, expires_on date, question_count integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
  select q.catalog_node_id, c.category, coalesce(q.difficulty, ''), cardinality(q.options) > 4,
         coalesce(p.expires_at, 'infinity'::date), count(*)::integer
  from public.questions q
  left join public.question_provenance p on p.question_id = q.id
  cross join lateral (
    select 'all'::text as category where not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade')
    union all select qc.category from public.question_categories qc where qc.question_id = q.id
    union all select v.x from (values ('enem'), ('vestibular')) v(x)
              where not exists (select 1 from public.question_categories qc where qc.question_id = q.id)
  ) c
  where (p_nodes is null or q.catalog_node_id = any(p_nodes))
    and coalesce(p.review_state, '') not in ('em_revisao', 'aposentada')
    and not exists (select 1 from public.question_quality_flags f where f.question_id = q.id and f.estado = 'quarentena')
  group by 1, 2, 3, 4, 5;
$function$;

CREATE OR REPLACE FUNCTION public.content_upsert_flashcard(p_record jsonb)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'pg_temp'
AS $function$
declare fid text:=p_record->>'id'; node uuid:=(p_record->>'catalog_node_id')::uuid; sub text:=p_record->>'subject';
 ver integer:=(p_record->>'version')::integer; oldver integer; oldrecord jsonb; tr record; normalized jsonb;
begin
 if jsonb_typeof(p_record) is distinct from 'object' or fid is null or node is null or sub is null or ver is null or ver<1
   or fid !~ '^FC-[a-z0-9_]+-[0-9a-f]{8}-[0-9]{4}$'
   or left(fid,length('FC-'||sub||'-'||left(node::text,8)||'-')) <> 'FC-'||sub||'-'||left(node::text,8)||'-'
   or coalesce(p_record->>'record_type','flashcard')<>'flashcard'
   or coalesce(p_record->>'review_state','') not in ('rascunho','revisada_ia')
   or jsonb_typeof(p_record->'requires_human_review') is distinct from 'boolean'
   or coalesce(p_record->'published','false') <> 'false'::jsonb
   or coalesce(p_record->'reviewed_by_human','false') <> 'false'::jsonb
   or coalesce(p_record->'human_reviewed_at','null') <> 'null'::jsonb then
   raise sqlstate 'PT400' using message='invalid_flashcard_record';
 end if;
 if not exists(select 1 from public.catalog_nodes where id=node and subject=sub) then raise sqlstate 'PT400' using message='invalid_catalog_node'; end if;
 if jsonb_typeof(p_record->'categories') is distinct from 'array' then raise sqlstate 'PT400' using message='invalid_categories'; end if;
 if jsonb_array_length(p_record->'categories')=0 or exists(select 1 from jsonb_array_elements_text(p_record->'categories') c(v) where v not in ('enem','vestibular','concurso','enade') or v is null)
   or (select count(distinct v) from jsonb_array_elements_text(p_record->'categories') c(v))<>jsonb_array_length(p_record->'categories') then
   raise sqlstate 'PT400' using message='invalid_categories';
 end if;
 if jsonb_typeof(coalesce(p_record->'references','[]'))<>'array' or jsonb_typeof(coalesce(p_record->'translations','{}'))<>'object' then raise sqlstate 'PT400' using message='invalid_flashcard_metadata'; end if;
 if exists(select 1 from jsonb_array_elements(coalesce(p_record->'references','[]')) r(v) where
   jsonb_typeof(v) is distinct from 'object'
   or jsonb_typeof(v->'source') is distinct from 'string' or length(v->>'source') not between 3 and 600
   or jsonb_typeof(v->'citation') is distinct from 'string' or length(v->>'citation') not between 3 and 600
   or (v ? 'type' and (jsonb_typeof(v->'type') is distinct from 'string' or v->>'type' not in ('legislacao','norma_oficial','site_oficial','artigo','livro','curricular','outro')))
   or (v ? 'url' and (jsonb_typeof(v->'url') is distinct from 'string' or length(v->>'url')>600 or coalesce(v->>'url','') !~ '^https://[^[:space:]]+$'))
   or (v->>'type' in ('legislacao','norma_oficial','site_oficial','artigo') and not (v ? 'url'))
 ) then
   raise sqlstate 'PT400' using message='invalid_reference';
 end if;
 normalized:=p_record-'record_type'-'published'-'reviewed_by_human'-'human_reviewed_at'-'translations';
 perform pg_advisory_xact_lock(hashtextextended('flashcard_import:'||fid,0));
 select version into oldver from public.flashcards where id=fid for update;
 if found then
   select record into oldrecord from public.flashcard_versions where flashcard_id=fid and version=ver;
   if oldrecord=normalized then
     if ver=oldver then
       for tr in select key,value from jsonb_each(coalesce(p_record->'translations','{}')) loop
         perform public.content_upsert_flashcard_translation(tr.value||jsonb_build_object('target_type','flashcard','target_id',fid,'locale',tr.key,'source_version',ver));
       end loop;
     end if;
     return 'unchanged';
   end if;
   if ver<=oldver then raise sqlstate 'PT409' using message='flashcard_version_conflict'; end if;
   if exists(select 1 from public.flashcards where id=fid and (catalog_node_id<>node or subject<>sub)) then raise sqlstate 'PT409' using message='flashcard_identity_conflict'; end if;
 end if;
 insert into public.flashcards(id,catalog_node_id,subject,kind,level,front_md,back_md,hint_md,refs,tags,source_sheet_id,version,review_state,requires_human_review)
 values(fid,node,sub,p_record->>'kind',p_record->>'level',p_record->>'front_md',p_record->>'back_md',p_record->>'hint_md',coalesce(p_record->'references','[]'),coalesce(p_record->'tags','[]'),p_record->>'source_sheet_id',ver,p_record->>'review_state',true)
 on conflict(id) do update set kind=excluded.kind,level=excluded.level,front_md=excluded.front_md,back_md=excluded.back_md,hint_md=excluded.hint_md,refs=excluded.refs,tags=excluded.tags,source_sheet_id=excluded.source_sheet_id,version=excluded.version,review_state=excluded.review_state,requires_human_review=true,published=false,reviewed_by=null,reviewed_at=null,updated_at=now();
 insert into public.flashcard_versions(flashcard_id,version,record) values(fid,ver,normalized);
 delete from public.flashcard_categories where flashcard_id=fid;
 insert into public.flashcard_categories select fid,value from jsonb_array_elements_text(p_record->'categories');
 for tr in select key,value from jsonb_each(coalesce(p_record->'translations','{}')) loop
   perform public.content_upsert_flashcard_translation(tr.value||jsonb_build_object('target_type','flashcard','target_id',fid,'locale',tr.key,'source_version',ver));
 end loop;
 return case when oldver is null then 'inserted' else 'updated' end;
end $function$;

drop function if exists get_catalog_questions(uuid,text,text,text);
CREATE OR REPLACE FUNCTION public.get_catalog_questions(p_catalog_node_id uuid, p_difficulty text DEFAULT NULL::text, p_locale text DEFAULT 'pt-BR'::text, p_category text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, prompt text, options text[], correct_index integer, explanation text, difficulty text, preserve_option_order boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select
    q.id,
    case when v.ok then qt.prompt else q.prompt end,
    case when v.ok then qt.options else q.options end,
    q.correct_index,
    coalesce(case when v.ok then qt.explanation end, q.explanation),
    q.difficulty,
    q.preserve_option_order
  from servable_questions q
  left join question_translations qt on qt.question_id = q.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(q.options, 1) as ok
  ) v
  where q.catalog_node_id = p_catalog_node_id
    and (p_difficulty is null or q.difficulty = p_difficulty)
    and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
         or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
         or (p_category in ('enem', 'vestibular')
             and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  order by q.order_index;
$function$;
revoke all on function get_catalog_questions(uuid,text,text,text) from public, anon, authenticated, service_role;
grant execute on function get_catalog_questions(uuid,text,text,text) to postgres, public, anon, authenticated, service_role;

drop function if exists get_catalog_questions_page(uuid,text,text,text,integer,uuid,integer);
CREATE OR REPLACE FUNCTION public.get_catalog_questions_page(p_catalog_node_id uuid, p_difficulty text DEFAULT NULL::text, p_locale text DEFAULT 'pt-BR'::text, p_category text DEFAULT NULL::text, p_after_order integer DEFAULT NULL::integer, p_after_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 20)
 RETURNS TABLE(id uuid, prompt text, options text[], correct_index integer, explanation text, difficulty text, order_index integer, total_count integer, preserve_option_order boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  with page as (
    select q.id, q.prompt, q.options, q.correct_index, q.explanation, q.difficulty, q.order_index, q.preserve_option_order
    from public.servable_questions q
    where q.catalog_node_id = p_catalog_node_id
      and (p_difficulty is null or q.difficulty = p_difficulty)
      and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
           or exists (select 1 from public.question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from public.question_categories qc where qc.question_id = q.id)))
      and (p_after_order is null or (q.order_index, q.id) > (p_after_order, p_after_id))
    order by q.order_index, q.id
    limit least(greatest(coalesce(p_limit, 20), 1), 100)
  ), total as (
    select coalesce(sum(s.question_count), 0)::integer as n
    from public.catalog_node_question_stats s
    where s.node_id = p_catalog_node_id and s.category = coalesce(p_category, 'all')
      and (p_difficulty is null or s.difficulty = p_difficulty)
      and s.expires_on >= current_date
      and (not s.five_options or (select app_private.client_supports_five_options()))
  )
  select q.id,
         case when v.ok then qt.prompt else q.prompt end,
         case when v.ok then qt.options else q.options end,
         q.correct_index,
         coalesce(case when v.ok then qt.explanation end, q.explanation),
         q.difficulty, q.order_index, t.n, q.preserve_option_order
  from page q
  cross join total t
  left join public.question_translations qt on qt.question_id = q.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(q.options, 1) as ok
  ) v
  order by q.order_index, q.id;
$function$;
revoke all on function get_catalog_questions_page(uuid,text,text,text,integer,uuid,integer) from public, anon, authenticated, service_role;
grant execute on function get_catalog_questions_page(uuid,text,text,text,integer,uuid,integer) to postgres, public, anon, authenticated, service_role;

drop function if exists get_quick_practice_questions(integer,text,text);
CREATE OR REPLACE FUNCTION public.get_quick_practice_questions(p_limit integer DEFAULT 10, p_locale text DEFAULT 'pt-BR'::text, p_category text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, catalog_node_id uuid, prompt text, options text[], correct_index integer, explanation text, difficulty text, subject text, preserve_option_order boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  with unanswered as (
    select q.id, q.catalog_node_id, q.prompt, q.options, q.correct_index, q.explanation, q.difficulty, q.preserve_option_order,
           cn.subject,
           row_number() over (partition by cn.subject order by random()) as round_index
    from servable_questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where not exists (
      select 1 from user_question_progress up where up.user_id = auth.uid() and up.question_id = q.id
    )
      and ((p_category is null and not exists (select 1 from public.question_categories e where e.question_id = q.id and e.category = 'enade'))
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  )
  select u.id, u.catalog_node_id,
         case when v.ok then qt.prompt else u.prompt end,
         case when v.ok then qt.options else u.options end,
         u.correct_index,
         coalesce(case when v.ok then qt.explanation end, u.explanation),
         u.difficulty, u.subject, u.preserve_option_order
  from unanswered u
  left join question_translations qt on qt.question_id = u.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(u.options, 1) as ok
  ) v
  order by u.round_index, random()
  limit greatest(p_limit, 1);
$function$;
revoke all on function get_quick_practice_questions(integer,text,text) from public, anon, authenticated, service_role;
grant execute on function get_quick_practice_questions(integer,text,text) to postgres, public, anon, authenticated, service_role;

drop function if exists get_wrong_questions_for_node(uuid,text,text);
CREATE OR REPLACE FUNCTION public.get_wrong_questions_for_node(p_catalog_node_id uuid, p_locale text DEFAULT 'pt-BR'::text, p_category text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, catalog_node_id uuid, prompt text, options text[], correct_index integer, explanation text, order_index integer, difficulty text, created_at timestamp with time zone, preserve_option_order boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select
    q.id, q.catalog_node_id,
    case when v.ok then qt.prompt else q.prompt end,
    case when v.ok then qt.options else q.options end,
    q.correct_index,
    coalesce(case when v.ok then qt.explanation end, q.explanation),
    q.order_index, q.difficulty, q.created_at, q.preserve_option_order
  from questions q
  join user_question_progress up on up.question_id = q.id
  left join question_translations qt on qt.question_id = q.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(q.options, 1) as ok
  ) v
  where q.catalog_node_id = p_catalog_node_id
    and up.user_id = auth.uid()
    and up.is_correct = false
    and question_in_category(q.id, p_category)
  order by q.order_index;
$function$;
revoke all on function get_wrong_questions_for_node(uuid,text,text) from public, anon, authenticated, service_role;
grant execute on function get_wrong_questions_for_node(uuid,text,text) to postgres, public, anon, authenticated, service_role;

drop function if exists get_favorite_questions_for_node(uuid,text,text);
CREATE OR REPLACE FUNCTION public.get_favorite_questions_for_node(p_catalog_node_id uuid, p_locale text DEFAULT 'pt-BR'::text, p_category text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, catalog_node_id uuid, prompt text, options text[], correct_index integer, explanation text, order_index integer, difficulty text, created_at timestamp with time zone, preserve_option_order boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select
    q.id, q.catalog_node_id,
    case when v.ok then qt.prompt else q.prompt end,
    case when v.ok then qt.options else q.options end,
    q.correct_index,
    coalesce(case when v.ok then qt.explanation end, q.explanation),
    q.order_index, q.difficulty, q.created_at, q.preserve_option_order
  from questions q
  join user_question_favorites f on f.question_id = q.id
  left join question_translations qt on qt.question_id = q.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(q.options, 1) as ok
  ) v
  where q.catalog_node_id = p_catalog_node_id
    and f.user_id = auth.uid()
    and question_in_category(q.id, p_category)
  order by q.order_index;
$function$;
revoke all on function get_favorite_questions_for_node(uuid,text,text) from public, anon, authenticated, service_role;
grant execute on function get_favorite_questions_for_node(uuid,text,text) to postgres, public, anon, authenticated, service_role;

drop function if exists get_mock_exam_items(uuid,text);
CREATE OR REPLACE FUNCTION public.get_mock_exam_items(p_mock_exam_id uuid, p_locale text DEFAULT 'pt-BR'::text)
 RETURNS TABLE(item_position integer, question_id uuid, subject text, difficulty text, prompt text, options text[], selected_index integer, correct_index integer, is_correct boolean, explanation text, preserve_option_order boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select i.item_position,
         i.question_id,
         i.subject,
         i.difficulty,
         case when v.ok then qt.prompt else q.prompt end,
         array(
           select (case when v.ok then qt.options else q.options end)[o + 1]
           from unnest(i.option_order) with ordinality as u(o, n)
           order by u.n
         ),
         array_position(i.option_order, i.selected_option) - 1,
         case when e.status = 'finished'
           then array_position(i.option_order, q.correct_index) - 1
         end,
         case when e.status = 'finished' then i.is_correct end,
         case when e.status = 'finished'
           then coalesce(case when v.ok then qt.explanation end, q.explanation)
         end,
         q.preserve_option_order
  from mock_exam_items i
  join mock_exams e on e.id = i.mock_exam_id
  join questions q on q.id = i.question_id
  left join question_translations qt
    on qt.question_id = q.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null
      and array_length(qt.options, 1) = array_length(q.options, 1) as ok
  ) v
  where i.mock_exam_id = p_mock_exam_id
    and e.user_id = auth.uid()
  order by i.item_position;
$function$;
revoke all on function get_mock_exam_items(uuid,text) from public, anon, authenticated, service_role;
grant execute on function get_mock_exam_items(uuid,text) to postgres, public, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.create_mock_exam(p_config jsonb, p_category text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_exam_id uuid;
  v_active_id uuid;
  v_entry record;
  v_total integer;
  v_available integer;
  v_inserted integer;
begin
  if v_user_id is null then
    raise exception 'not authenticated';
  end if;

  -- Checagem amigável antes do trabalho todo. A garantia de verdade é o
  -- índice único parcial (tratado no insert abaixo).
  select e.id into v_active_id
  from mock_exams e
  where e.user_id = v_user_id and e.status = 'in_progress';
  if v_active_id is not null then
    raise exception using
      message = 'mock_exam_already_active',
      detail = v_active_id::text;
  end if;

  if p_config is null
     or jsonb_typeof(p_config) <> 'array'
     or jsonb_array_length(p_config) = 0 then
    raise exception using
      message = 'mock_exam_invalid_config',
      detail = 'config must be a non-empty array';
  end if;

  for v_entry in
    select c.subject, c.difficulty, c.question_count
    from jsonb_to_recordset(p_config)
      as c(subject text, difficulty text, question_count integer)
  loop
    if v_entry.subject is null
       or v_entry.subject = 'atualidades'
       or v_entry.difficulty is null
       or v_entry.difficulty not in ('facil', 'medio', 'dificil', 'misto')
       or v_entry.question_count is null
       or v_entry.question_count < 1 then
      raise exception using
        message = 'mock_exam_invalid_config',
        detail = format(
          'invalid entry %s:%s:%s',
          v_entry.subject, v_entry.difficulty, v_entry.question_count
        );
    end if;

    select count(*)::int into v_available
    from servable_questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where cn.subject = v_entry.subject
      and (v_entry.difficulty = 'misto' or q.difficulty = v_entry.difficulty)
      and question_in_category(q.id, p_category);

    if v_available < v_entry.question_count then
      raise exception using
        message = 'mock_exam_insufficient_questions',
        detail = format(
          '%s:%s:%s', v_entry.subject, v_entry.difficulty, v_available
        );
    end if;
  end loop;

  if (
    select count(*) <> count(distinct c.subject)
    from jsonb_to_recordset(p_config) as c(subject text)
  ) then
    raise exception using
      message = 'mock_exam_invalid_config',
      detail = 'each subject can appear only once';
  end if;

  select sum(c.question_count)::int into v_total
  from jsonb_to_recordset(p_config) as c(question_count integer);
  if v_total > 180 then
    raise exception using
      message = 'mock_exam_total_exceeded',
      detail = v_total::text;
  end if;

  begin
    insert into mock_exams (user_id, status, question_count)
    values (v_user_id, 'in_progress', v_total)
    returning id into v_exam_id;
  exception when unique_violation then
    -- Outra criação ganhou a corrida entre a checagem lá em cima e aqui.
    select e.id into v_active_id
    from mock_exams e
    where e.user_id = v_user_id and e.status = 'in_progress';
    raise exception using
      message = 'mock_exam_already_active',
      detail = coalesce(v_active_id::text, '');
  end;

  insert into mock_exam_subject_configs
    (mock_exam_id, subject, difficulty, question_count)
  select v_exam_id, c.subject, c.difficulty, c.question_count
  from jsonb_to_recordset(p_config)
    as c(subject text, difficulty text, question_count integer);

  -- Sorteio: dentro de cada matéria, ordem aleatória no pool daquela
  -- dificuldade (ou no pool inteiro da matéria, para 'misto' -- aleatório
  -- de verdade, sem cota por dificuldade), fica com as N primeiras. Depois
  -- o conjunto todo recebe posições em ordem aleatória, para as matérias
  -- saírem misturadas. A ordem das alternativas de cada questão é sorteada
  -- aqui também. Nada disso é sorteado de novo depois.
  insert into mock_exam_items
    (mock_exam_id, item_position, question_id, subject, difficulty, option_order)
  select v_exam_id,
         row_number() over (order by random()),
         picked.id,
         picked.subject,
         picked.difficulty,
         array(
           select g
           from generate_series(0, cardinality(picked.options) - 1) g
           order by case when picked.preserve_option_order then g else random() end
         )
  from (
    select q.id,
           q.options,
           q.preserve_option_order,
           q.difficulty,
           cn.subject,
           c.question_count,
           row_number() over (
             partition by cn.subject order by random()
           ) as rn
    from jsonb_to_recordset(p_config)
      as c(subject text, difficulty text, question_count integer)
    join catalog_nodes cn on cn.subject = c.subject
    join servable_questions q
      on q.catalog_node_id = cn.id
     and (c.difficulty = 'misto' or q.difficulty = c.difficulty)
     and question_in_category(q.id, p_category)
  ) picked
  where picked.rn <= picked.question_count;

  -- Cinto e suspensório: se o banco mudou entre a checagem e o sorteio,
  -- falha em vez de devolver um simulado menor fingindo sucesso.
  get diagnostics v_inserted = row_count;
  if v_inserted <> v_total then
    raise exception using
      message = 'mock_exam_insufficient_questions',
      detail = format('requested %s, drew %s', v_total, v_inserted);
  end if;

  return v_exam_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.content_promote_batch(p_batch_code text, p_topic_map jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_batch content_batches%rowtype;
  r content_question_staging%rowtype;
  v_node uuid;
  v_qid uuid;
  v_n int := 0;
begin
  select * into v_batch from content_batches where code = p_batch_code for update;
  if not found then raise exception 'lote % inexistente', p_batch_code; end if;
  for r in select * from content_question_staging where batch_id = v_batch.id and validation_state = 'publicavel'
           and promoted_question_id is null order by source_key loop
    v_node := nullif(p_topic_map ->> r.topic_key, '')::uuid;
    if v_node is null or not exists (select 1 from catalog_nodes where id = v_node) then
      raise exception 'tópico % sem nó de catálogo no mapa', r.topic_key;
    end if;
    if (r.provenance ->> 'origin' in ('oficial_autorizada', 'licenciada_aberta')
          and btrim(coalesce(r.provenance ->> 'license', '')) = '')
       or (coalesce(r.provenance ->> 'origin', '') <> 'oficial_autorizada'
          and r.provenance ?| array['banca', 'instituicao', 'institution', 'exam_year', 'url_prova']) then
      raise exception 'item %: prova oficial ou licenciada sem origem e licença declaradas', r.source_key;
    end if;
    -- id determinístico: reimportar o mesmo lote não duplica.
    v_qid := md5('aura-content:' || v_batch.code || ':' || r.source_key)::uuid;
    insert into questions (id, catalog_node_id, prompt, options, correct_index, explanation, difficulty, order_index, preserve_option_order)
    values (v_qid, v_node, r.prompt, r.options, r.correct_index, r.explanation, r.difficulty, 0, r.preserve_option_order)
    on conflict (id) do nothing;
    insert into question_categories (question_id, category)
      select v_qid, unnest(r.categories) on conflict do nothing;
    insert into question_provenance (question_id, origin, institution, banca, exam_year, source_url, license, consulted_at,
                                     content_version, validation_state, reference_date, expires_at, batch_id,
                                     source_id, source_version, source_locale, source_item_id)
    values (v_qid, coalesce(r.provenance ->> 'origin', 'autoral'), r.provenance ->> 'institution', r.provenance ->> 'banca',
            nullif(r.provenance ->> 'exam_year', '')::int, r.provenance ->> 'source_url', r.provenance ->> 'license',
            nullif(r.provenance ->> 'consulted_at', '')::date, v_batch.version, 'publicavel', r.reference_date, r.expires_at, v_batch.id,
            r.provenance ->> 'source_id', r.provenance ->> 'source_version', r.provenance ->> 'source_locale', r.provenance ->> 'source_item_id')
    on conflict (question_id) do nothing;
    update content_question_staging set promoted_question_id = v_qid where id = r.id;
    v_n := v_n + 1;
  end loop;
  update content_batches set status = 'promovido', promoted_at = now() where id = v_batch.id;
  return v_n;
end $function$;

notify pgrst, 'reload schema';
commit;
