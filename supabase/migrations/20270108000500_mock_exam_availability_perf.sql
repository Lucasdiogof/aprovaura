-- Simulado: get_mock_exam_availability levava ~57 s para ENEM/Vestibulares (estourava o timeout de 12 s do app e a tela mostrava
-- "precisa de conexao"). Causa: question_in_category() avaliada por linha (subconsultas correlacionadas, sob RLS) em ~15 mil questoes.
-- Mesma regra, em conjunto: pertence a categoria OU (enem/vestibular e sem nenhuma categoria). Mesma assinatura e mesmo retorno.
create or replace function get_mock_exam_availability(p_category text default null)
returns table (subject text, difficulty text, available_count integer)
language sql stable
as $$
  with in_cat as (
    select qc.question_id from question_categories qc where qc.category = p_category
  ), any_cat as (
    select distinct qc.question_id from question_categories qc
  ), counts as (
    select cn.subject, q.difficulty, count(*)::int as n
    from servable_questions q
    join catalog_nodes cn on cn.id = q.catalog_node_id
    where cn.subject <> 'atualidades'
      and (p_category is null
           or q.id in (select question_id from in_cat)
           or (p_category in ('enem', 'vestibular') and q.id not in (select question_id from any_cat)))
    group by cn.subject, q.difficulty
  )
  select c.subject, c.difficulty, c.n from counts c
  union all
  select c.subject, 'misto', sum(c.n)::int from counts c group by c.subject
  order by 1, 2;
$$;
