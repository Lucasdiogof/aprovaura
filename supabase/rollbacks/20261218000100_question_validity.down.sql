-- Rollback de 20261218000100_question_validity.sql.
-- ORDEM: (1) reexecute supabase/migrations/20261214000100_category_aware_rpcs.sql; (2) este arquivo.
-- Os dados de revisão (colunas review_*) ficam; descomente o fim para removê-los também.

create or replace function get_quick_practice_questions(p_limit integer DEFAULT 10)
 RETURNS TABLE(id uuid, catalog_node_id uuid, prompt text, options text[], correct_index integer, explanation text, difficulty text, subject text)
 LANGUAGE sql
 STABLE
AS $function$

  with unanswered as (

    select q.id,

           q.catalog_node_id,

           q.prompt,

           q.options,

           q.correct_index,

           q.explanation,

           q.difficulty,

           cn.subject,

           row_number() over (

             partition by cn.subject order by random()

           ) as round_index

    from questions q

    join catalog_nodes cn on cn.id = q.catalog_node_id

    where not exists (

      select 1

      from user_question_progress up

      where up.user_id = auth.uid()

        and up.question_id = q.id

    )

  )

  select id,

         catalog_node_id,

         prompt,

         options,

         correct_index,

         explanation,

         difficulty,

         subject

  from unanswered

  order by round_index, random()

  limit greatest(p_limit, 1);

$function$;

create or replace function catalog_node_progress(p_node_ids uuid[], p_difficulty text DEFAULT NULL::text)
 RETURNS TABLE(node_id uuid, total integer, completed integer)
 LANGUAGE sql
 STABLE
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

  join questions q on q.catalog_node_id = d.id

  left join user_question_progress up

    on up.question_id = q.id and up.user_id = auth.uid()

  where p_difficulty is null or q.difficulty = p_difficulty

  group by d.branch_root;

$function$;

create or replace function get_mock_exam_availability()
 RETURNS TABLE(subject text, difficulty text, available_count integer)
 LANGUAGE sql
 STABLE
AS $function$

  with counts as (

    select cn.subject, q.difficulty, count(*)::int as n

    from questions q

    join catalog_nodes cn on cn.id = q.catalog_node_id

    where cn.subject <> 'atualidades'

    group by cn.subject, q.difficulty

  )

  select c.subject, c.difficulty, c.n

  from counts c

  union all

  select c.subject, 'misto', sum(c.n)::int

  from counts c

  group by c.subject

  order by 1, 2;

$function$;

create or replace function create_mock_exam(p_config jsonb)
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

    from questions q

    join catalog_nodes cn on cn.id = q.catalog_node_id

    where cn.subject = v_entry.subject

      and (v_entry.difficulty = 'misto' or q.difficulty = v_entry.difficulty);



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

drop function if exists admin_review_questions(uuid[], text, date, text);
drop function if exists admin_list_question_validity(integer, text, text, integer, integer);
drop function if exists question_effective_state(text, date);
drop view if exists servable_questions;
-- alter table question_provenance drop column if exists review_state, drop column if exists reviewed_at, drop column if exists reviewed_by, drop column if exists review_note;
