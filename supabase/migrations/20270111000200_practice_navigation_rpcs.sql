-- RPCs de navegacao do Praticar (leitura), VERSIONADAS e aditivas: as RPCs antigas continuam intactas para apps ja publicados.
-- Dependem de 20270111000100_catalog_question_stats.sql. Todas SECURITY INVOKER, search_path fixo, sem receber user_id:
-- o usuario vem de auth.uid() (como as RPCs de hoje) e o acesso a conteudo, de content_access_ok() via policy/view.
--
--   practice_overview()           -> tela Praticar: materias (3 objetivos) + atividade do aluno + versao do conteudo, 1 chamada.
--   catalog_children_overview()   -> tela de materia/subtema: filhos + total + concluidas, 1 chamada (sem N+1, sem 2a ida ao servidor).
--   get_catalog_questions_page()  -> resolucao: bloco de questoes por cursor (order_index, id) + total vindo dos contadores.
-- Rollback: supabase/rollbacks/20270111000200_practice_navigation_rpcs.down.sql

-- Chave de desempate do cursor; o indice existente (catalog_node_id, order_index) nao cobre o id (ha order_index repetido).
create index if not exists questions_node_order_id_idx on public.questions (catalog_node_id, order_index, id);

-- 1. Praticar ---------------------------------------------------------------------------------------------------------------
create or replace function public.practice_overview()
returns jsonb
language sql stable
set search_path = public, pg_temp
as $$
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
          where st.category in ('enem', 'vestibular', 'concurso')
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
             where qc.question_id = q.id and qc.category in ('enem', 'vestibular', 'concurso')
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
$$;

-- 2. Materia / subtema ------------------------------------------------------------------------------------------------------
-- Equivale a catalog_children[_with_difficulty] + catalog_node_progress_by_category numa chamada:
--   visivel: (sem categoria OU ha servivel na categoria) E (sem dificuldade OU dificuldade manual do no OU ha servivel da dificuldade)
--   total:   servivel do no e descendentes na categoria (e dificuldade, se houver)
--   concluidas: respostas certas do aluno nesse mesmo conjunto
-- O total vem dos contadores (custo independente do numero de questoes); as concluidas partem das respostas do proprio aluno.
create or replace function public.catalog_children_overview(
  p_subject text, p_parent uuid, p_locale text default 'pt-BR', p_category text default null, p_difficulty text default null
)
returns table (
  id uuid, subject text, parent_id uuid, title text, description text, icon text, order_index integer,
  created_at timestamptz, manual_difficulty text, total integer, completed integer, content_version bigint
)
language sql stable
set search_path = public, pg_temp
as $$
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
      and (p_category is null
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
$$;

-- 3. Questoes em blocos -----------------------------------------------------------------------------------------------------
-- Mesmo conjunto, traducao e ordem de get_catalog_questions, em blocos por cursor (order_index, id).
-- Primeiro bloco: p_after_order e p_after_id nulos. Proximo: order_index e id da ULTIMA questao recebida.
-- total_count = servivel do no com esses filtros (dos contadores); o app mostra "Questao 1 de N" sem baixar as N.
create or replace function public.get_catalog_questions_page(
  p_catalog_node_id uuid, p_difficulty text default null, p_locale text default 'pt-BR', p_category text default null,
  p_after_order integer default null, p_after_id uuid default null, p_limit integer default 20
)
returns table (
  id uuid, prompt text, options text[], correct_index integer, explanation text, difficulty text,
  order_index integer, total_count integer
)
language sql stable
set search_path = public, pg_temp
as $$
  with page as (
    select q.id, q.prompt, q.options, q.correct_index, q.explanation, q.difficulty, q.order_index
    from public.servable_questions q
    where q.catalog_node_id = p_catalog_node_id
      and (p_difficulty is null or q.difficulty = p_difficulty)
      and (p_category is null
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
         q.difficulty, q.order_index, t.n
  from page q
  cross join total t
  left join public.question_translations qt on qt.question_id = q.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(q.options, 1) as ok
  ) v
  order by q.order_index, q.id;
$$;

grant execute on function public.practice_overview() to authenticated, service_role;
grant execute on function public.catalog_children_overview(text, uuid, text, text, text) to anon, authenticated, service_role;
grant execute on function public.get_catalog_questions_page(uuid, text, text, text, integer, uuid, integer) to anon, authenticated, service_role;
revoke execute on function public.practice_overview() from public, anon;
