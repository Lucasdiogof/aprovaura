-- Rollback de 20270109000100: restaura a funcao como estava em producao (capturada com pg_get_functiondef antes da migration).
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
  )
  select d.branch_root, count(q.id)::int, count(*) filter (where up.is_correct)::int
  from descendants d
  join servable_questions q on q.catalog_node_id = d.id
  left join user_question_progress up on up.question_id = q.id and up.user_id = auth.uid()
  where (p_difficulty is null or q.difficulty = p_difficulty)
    and question_in_category(q.id, p_category)
  group by d.branch_root;
$function$
;
