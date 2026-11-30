-- ENEM / Vestibulares / Concursos no app: RPCs de leitura com filtro de categoria.
-- ADITIVA: só funções. Nenhuma tabela, linha ou dado de usuário é tocado. Rollback:
-- supabase/rollbacks/20261214000100_category_aware_rpcs.down.sql (volta às assinaturas anteriores).
--
-- Regras:
--  * p_category nulo = comportamento idêntico ao anterior (todas as questões).
--  * p_category 'enem'|'vestibular'|'concurso' = só questões ligadas àquela categoria em question_categories.
--    Uma questão em várias categorias aparece em cada uma sem duplicar a entidade -> progresso (chave user+question) não muda.
--  * FALLBACK TRANSITÓRIO: enquanto o backfill das questões antigas não for aplicado, questão SEM nenhuma linha em
--    question_categories é tratada como pertencente a 'enem' e 'vestibular' (as 16 matérias clássicas continuam visíveis).
--    Nunca aparece em 'concurso'. Quando o backfill entrar, o ramo deixa de casar sozinho (a questão passa a ter categoria).
-- Depende de: i18n_catalog_questions_rpcs.sql (assinaturas base) e 20261209000100_content_classification.sql.

-- Matérias que têm questões na categoria (a UI mostra só o que tem conteúdo; sem fallback entre categorias).
create or replace function content_category_subjects(p_category text)
returns table (subject text, question_count bigint)
language sql stable
as $$
  select cn.subject, count(*)::bigint as question_count
  from questions q
  join catalog_nodes cn on cn.id = q.catalog_node_id
  where exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
     or (p_category in ('enem', 'vestibular')
         and not exists (select 1 from question_categories qc where qc.question_id = q.id))
  group by cn.subject
  order by question_count desc, cn.subject;
$$;

drop function if exists catalog_children(text, uuid, text);
create or replace function catalog_children(
  p_subject text,
  p_parent uuid,
  p_locale text default 'pt-BR',
  p_category text default null
) returns table (
  id uuid, subject text, parent_id uuid, title text, description text, icon text,
  order_index int, created_at timestamptz, manual_difficulty text
)
language sql stable
as $$
  with recursive descendants as (
    select n.id, n.id as branch_root
    from catalog_nodes n
    where p_category is not null and n.subject = p_subject and n.parent_id is not distinct from p_parent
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
      join questions q on q.catalog_node_id = d.id
      where d.branch_root = cn.id
        and (exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
             or (p_category in ('enem', 'vestibular')
                 and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
    ))
  order by cn.order_index;
$$;

drop function if exists catalog_children_with_difficulty(text, uuid, text, text);
create or replace function catalog_children_with_difficulty(
  p_subject text,
  p_parent uuid,
  p_difficulty text,
  p_locale text default 'pt-BR',
  p_category text default null
) returns table (
  id uuid, subject text, parent_id uuid, title text, description text, icon text,
  order_index int, created_at timestamptz, manual_difficulty text
)
language sql stable
as $$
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
      join questions q on q.catalog_node_id = d.id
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
        join questions q on q.catalog_node_id = d.id
        where d.branch_root = cn.id
          and q.difficulty = p_difficulty
          and (p_category is null
               or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
               or (p_category in ('enem', 'vestibular')
                   and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
      )
    )
  order by cn.order_index;
$$;

drop function if exists get_catalog_questions(uuid, text, text);
create or replace function get_catalog_questions(
  p_catalog_node_id uuid,
  p_difficulty text default null,
  p_locale text default 'pt-BR',
  p_category text default null
) returns table (
  id uuid, prompt text, options text[], correct_index int, explanation text, difficulty text
)
language sql stable
as $$
  select
    q.id,
    case when v.ok then qt.prompt else q.prompt end,
    case when v.ok then qt.options else q.options end,
    q.correct_index,
    coalesce(case when v.ok then qt.explanation end, q.explanation),
    q.difficulty
  from questions q
  left join question_translations qt on qt.question_id = q.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(q.options, 1) as ok
  ) v
  where q.catalog_node_id = p_catalog_node_id
    and (p_difficulty is null or q.difficulty = p_difficulty)
    and (p_category is null
         or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
         or (p_category in ('enem', 'vestibular')
             and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  order by q.order_index;
$$;

drop function if exists get_quick_practice_questions(integer, text);
create or replace function get_quick_practice_questions(
  p_limit integer default 10,
  p_locale text default 'pt-BR',
  p_category text default null
)
returns table (
  id uuid, catalog_node_id uuid, prompt text, options text[], correct_index int,
  explanation text, difficulty text, subject text
)
language sql stable
as $$
  with unanswered as (
    select q.id, q.catalog_node_id, q.prompt, q.options, q.correct_index, q.explanation, q.difficulty,
           cn.subject,
           row_number() over (partition by cn.subject order by random()) as round_index
    from questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where not exists (
      select 1 from user_question_progress up where up.user_id = auth.uid() and up.question_id = q.id
    )
      and (p_category is null
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  )
  select u.id, u.catalog_node_id,
         case when v.ok then qt.prompt else u.prompt end,
         case when v.ok then qt.options else u.options end,
         u.correct_index,
         coalesce(case when v.ok then qt.explanation end, u.explanation),
         u.difficulty, u.subject
  from unanswered u
  left join question_translations qt on qt.question_id = u.id and qt.locale = p_locale
  cross join lateral (
    select qt.question_id is not null and array_length(qt.options, 1) = array_length(u.options, 1) as ok
  ) v
  order by u.round_index, random()
  limit greatest(p_limit, 1);
$$;
