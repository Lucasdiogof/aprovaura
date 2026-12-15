-- Trilhas: nas etapas de revisao e avaliacao, "respondidas" passa a contar so as questoes respondidas (ou respondidas de novo)
-- depois que todas as etapas pre-requisito foram concluidas. Antes contava qualquer resposta antiga dos mesmos topicos, e a
-- avaliacao final aparecia 20/20 sem nunca ter sido aberta. Com pre-requisito pendente a etapa esta bloqueada e conta 0.
-- Demais etapas (teoria e pratica) seguem contando todo o historico. Mesma assinatura; nao altera dados nem marcos gravados.
create or replace function app_private.learning_step_practice(p_step_ids uuid[], p_category text default null)
returns table (step_id uuid, available int, answered int)
language sql stable set search_path = public, pg_temp
as $$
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
      and (p_category is null
           or exists (select 1 from question_categories qc where qc.question_id = q.id and qc.category = p_category)
           or (p_category in ('enem', 'vestibular')
               and not exists (select 1 from question_categories qc where qc.question_id = q.id)))
  ), since as (
    -- revisao/avaliacao: a partir de quando o ultimo pre-requisito foi concluido (now() se algum ainda nao foi)
    select s.id as step_id,
           case when bool_and(g.completed_at is not null) then max(g.completed_at) else now() end as at
    from learning_track_steps s
    join learning_track_steps p on p.track_id = s.track_id and p.position = any (s.prerequisite_positions)
    left join user_track_step_progress g on g.step_id = p.id and g.user_id = auth.uid()
    where s.id = any (p_step_ids) and s.kind in ('review', 'assessment')
    group by s.id
  )
  select qs.step_id, count(*)::int, count(up.question_id)::int
  from qs
  left join since on since.step_id = qs.step_id
  left join user_question_progress up on up.question_id = qs.question_id and up.user_id = auth.uid()
    and (since.at is null or up.updated_at >= since.at)
  group by qs.step_id;
$$;
