-- Restaura a definicao anterior (security definer implicito) de servable_questions.
create or replace view public.servable_questions with (security_invoker = false) as
select q.id, q.catalog_node_id, q.prompt, q.options, q.correct_index, q.explanation,
       q.order_index, q.created_at, q.difficulty
from public.questions q
where (select public.content_access_ok())
and not exists (select 1 from public.question_provenance p where p.question_id = q.id
  and (p.review_state in ('em_revisao','aposentada') or (p.expires_at is not null and p.expires_at < current_date)))
and not exists (select 1 from public.question_quality_flags f where f.question_id = q.id and f.estado = 'quarentena');
grant select on public.servable_questions to authenticated, service_role;
revoke select on public.servable_questions from anon;
drop function if exists app_private.hidden_question_ids();
notify pgrst, 'reload schema';
