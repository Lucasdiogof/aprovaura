create or replace function get_mock_exam_availability(p_category text default null)
returns table (subject text, difficulty text, available_count integer)
language sql stable
as $$
  with counts as (
    select cn.subject, q.difficulty, count(*)::int as n
    from servable_questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where cn.subject <> 'atualidades' and question_in_category(q.id, p_category)
    group by cn.subject, q.difficulty
  )
  select c.subject, c.difficulty, c.n from counts c
  union all
  select c.subject, 'misto', sum(c.n)::int from counts c group by c.subject
  order by 1, 2;
$$;
