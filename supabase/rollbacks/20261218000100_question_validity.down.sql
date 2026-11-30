-- Rollback de 20261218000100_question_validity.sql.
-- ORDEM: (1) este arquivo; (2) rollbacks/20261217000100_category_aware_user_features.down.sql; (3) reexecute 20261214000100_category_aware_rpcs.sql;
-- (4) reexecute 20261217000100_category_aware_user_features.sql (a 20261217 não é idempotente sem o passo 2). 3 e 4 devolvem as RPCs sem servable_questions.
-- Este arquivo restaura catalog_node_progress e get_quick_practice_questions(integer) de produção.
drop function if exists get_mock_exam_availability(text);
drop function if exists create_mock_exam(jsonb, text);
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


drop function if exists admin_review_questions(uuid[], text, date, text);
drop function if exists admin_list_question_validity(integer, text, text, integer, integer);
drop function if exists question_effective_state(text, date);
drop view if exists servable_questions;
-- alter table question_provenance drop column if exists review_state, drop column if exists reviewed_at, drop column if exists reviewed_by, drop column if exists review_note;
