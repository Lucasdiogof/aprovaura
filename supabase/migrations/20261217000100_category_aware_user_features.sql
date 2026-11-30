-- ENEM / Vestibulares / Concursos nas demais features: Simulados, Revisão de erros, Favoritos, Perfil/progresso.
-- ADITIVA: só funções (nenhuma tabela/linha tocada). p_category nulo = comportamento idêntico ao anterior.
-- Rollback: supabase/rollbacks/20261217000100_category_aware_user_features.down.sql (volta às assinaturas anteriores).
-- Progresso (user_question_progress) segue único por questão; o recorte por objetivo é derivado por join em question_categories.
-- Mesma regra de 20261214000100: questão sem categoria vale ENEM+Vestibular (fallback transitório), nunca Concurso.
-- Depende de: 20261214000100, mock_exams.sql, error_review_by_source.sql, i18n_catalog_questions_rpcs.sql, profile_stats.sql.
-- Não substitui catalog_node_progress (função nova ao lado) nem get_daily_question_count (meta diária é global).

create or replace function question_in_category(p_question_id uuid, p_category text)
returns boolean
language sql stable
as $$
  select p_category is null
      or exists (select 1 from question_categories qc where qc.question_id = p_question_id and qc.category = p_category)
      or (p_category in ('enem', 'vestibular')
          and not exists (select 1 from question_categories qc where qc.question_id = p_question_id));
$$;

-- 1. Simulados -------------------------------------------------------------
drop function if exists get_mock_exam_availability();
create function get_mock_exam_availability(p_category text default null)
returns table (subject text, difficulty text, available_count integer)
language sql stable
as $$
  with counts as (
    select cn.subject, q.difficulty, count(*)::int as n
    from questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where cn.subject <> 'atualidades' and question_in_category(q.id, p_category)
    group by cn.subject, q.difficulty
  )
  select c.subject, c.difficulty, c.n from counts c
  union all
  select c.subject, 'misto', sum(c.n)::int from counts c group by c.subject
  order by 1, 2;
$$;

drop function if exists create_mock_exam(jsonb);
create function create_mock_exam(p_config jsonb, p_category text default null)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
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
    from questions q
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
           order by random()
         )
  from (
    select q.id,
           q.options,
           q.difficulty,
           cn.subject,
           c.question_count,
           row_number() over (
             partition by cn.subject order by random()
           ) as rn
    from jsonb_to_recordset(p_config)
      as c(subject text, difficulty text, question_count integer)
    join catalog_nodes cn on cn.subject = c.subject
    join questions q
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
$$;

-- 2. Revisão de erros ------------------------------------------------------
drop function if exists list_pending_error_topics(text, text);
create function list_pending_error_topics(
  p_locale text default 'pt-BR',
  p_source text default null,
  p_category text default null
)
returns table (
  catalog_node_id uuid, subject text, title text, parent_title text, wrong_count integer, last_wrong_at timestamptz
)
language sql stable
as $$
  select q.catalog_node_id,
         cn.subject,
         coalesce(t.title, cn.title) as title,
         coalesce(pt.title, parent.title) as parent_title,
         count(*)::int as wrong_count,
         max(up.updated_at) as last_wrong_at
  from user_question_progress up
  join questions q on q.id = up.question_id
  join catalog_nodes cn on cn.id = q.catalog_node_id
  left join catalog_nodes parent on parent.id = cn.parent_id
  left join catalog_node_translations t on t.catalog_node_id = cn.id and t.locale = p_locale
  left join catalog_node_translations pt on pt.catalog_node_id = parent.id and pt.locale = p_locale
  where up.user_id = auth.uid()
    and up.is_correct = false
    and (p_source is null or up.source = p_source)
    and question_in_category(q.id, p_category)
  group by q.catalog_node_id, cn.subject, cn.title, t.title, parent.title, pt.title
  order by last_wrong_at desc;
$$;

drop function if exists get_wrong_questions_for_node(uuid, text);
create function get_wrong_questions_for_node(
  p_catalog_node_id uuid,
  p_locale text default 'pt-BR',
  p_category text default null
) returns table (
  id uuid, catalog_node_id uuid, prompt text, options text[], correct_index int,
  explanation text, order_index int, difficulty text, created_at timestamptz
)
language sql stable
as $$
  select
    q.id, q.catalog_node_id,
    case when v.ok then qt.prompt else q.prompt end,
    case when v.ok then qt.options else q.options end,
    q.correct_index,
    coalesce(case when v.ok then qt.explanation end, q.explanation),
    q.order_index, q.difficulty, q.created_at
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
$$;

-- 3. Favoritos -------------------------------------------------------------
drop function if exists list_favorite_topics();
drop function if exists list_favorite_topics(text);
create function list_favorite_topics(p_locale text default 'pt-BR', p_category text default null)
returns table (
  catalog_node_id uuid, subject text, title text, parent_title text, favorite_count integer, last_favorited_at timestamptz
)
language sql stable
as $$
  select q.catalog_node_id,
         cn.subject,
         coalesce(t.title, cn.title) as title,
         coalesce(pt.title, parent.title) as parent_title,
         count(*)::int as favorite_count,
         max(f.created_at) as last_favorited_at
  from user_question_favorites f
  join questions q on q.id = f.question_id
  join catalog_nodes cn on cn.id = q.catalog_node_id
  left join catalog_nodes parent on parent.id = cn.parent_id
  left join catalog_node_translations t on t.catalog_node_id = cn.id and t.locale = p_locale
  left join catalog_node_translations pt on pt.catalog_node_id = parent.id and pt.locale = p_locale
  where f.user_id = auth.uid()
    and question_in_category(q.id, p_category)
  group by q.catalog_node_id, cn.subject, cn.title, t.title, parent.title, pt.title
  order by last_favorited_at desc;
$$;

drop function if exists get_favorite_questions_for_node(uuid, text);
create function get_favorite_questions_for_node(
  p_catalog_node_id uuid,
  p_locale text default 'pt-BR',
  p_category text default null
) returns table (
  id uuid, catalog_node_id uuid, prompt text, options text[], correct_index int,
  explanation text, order_index int, difficulty text, created_at timestamptz
)
language sql stable
as $$
  select
    q.id, q.catalog_node_id,
    case when v.ok then qt.prompt else q.prompt end,
    case when v.ok then qt.options else q.options end,
    q.correct_index,
    coalesce(case when v.ok then qt.explanation end, q.explanation),
    q.order_index, q.difficulty, q.created_at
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
$$;

-- 4. Perfil / progresso ----------------------------------------------------
drop function if exists get_profile_stats();
create function get_profile_stats(p_category text default null)
returns table (total_answered integer, correct_answered integer)
language sql stable
as $$
  select count(*)::int, count(*) filter (where up.is_correct)::int
  from user_question_progress up
  where up.user_id = auth.uid()
    and question_in_category(up.question_id, p_category);
$$;

-- Função NOVA (catalog_node_progress atual fica intacta): totais/concluídas por nó só com questões do objetivo.
-- "Concluída" = acertada (regra de progress_domain_only.sql). Sem regiões de mapa.
create or replace function catalog_node_progress_by_category(
  p_node_ids uuid[], p_difficulty text default null, p_category text default null
)
returns table (node_id uuid, total integer, completed integer)
language sql stable
as $$
  with recursive descendants as (
    select n.id, n.id as branch_root from catalog_nodes n where n.id = any(p_node_ids)
    union all
    select c.id, d.branch_root from catalog_nodes c join descendants d on c.parent_id = d.id
  )
  select d.branch_root, count(q.id)::int, count(*) filter (where up.is_correct)::int
  from descendants d
  join questions q on q.catalog_node_id = d.id
  left join user_question_progress up on up.question_id = q.id and up.user_id = auth.uid()
  where (p_difficulty is null or q.difficulty = p_difficulty)
    and question_in_category(q.id, p_category)
  group by d.branch_root;
$$;
