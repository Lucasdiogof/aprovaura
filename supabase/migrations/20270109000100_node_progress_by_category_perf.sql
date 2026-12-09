-- Progresso das materias/topicos: catalog_node_progress_by_category estourava o statement timeout (~8 s) em ENEM, Vestibulares e
-- Concursos, e o app ficava sem barra de progresso. Causa: question_in_category() avaliada por linha (subconsultas correlacionadas,
-- sob RLS). Mesma regra, em conjunto: pertence a categoria OU (enem/vestibular e sem nenhuma categoria). Mesma assinatura, retorno, SECURITY INVOKER, search_path e permissoes (create or replace preserva as ACLs).
create or replace function catalog_node_progress_by_category(
  p_node_ids uuid[], p_difficulty text default null, p_category text default null
)
returns table (node_id uuid, total integer, completed integer)
language sql stable
set search_path = public, pg_temp
as $$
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
    and (p_category is null
         or q.id in (select question_id from in_cat)
         or (p_category in ('enem', 'vestibular') and q.id not in (select question_id from any_cat)))
  group by d.branch_root;
$$;
