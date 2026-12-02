-- Corrige o alerta CRITICAL do Security Advisor (0010 security_definer_view) em public.servable_questions.
-- A view rodava como dono (postgres) e ignorava o RLS de quem consulta. Agora roda como o chamador
-- (security_invoker): vale o RLS de questions (questions_premium_read -> content_access_ok()) e os grants.
-- A lista de questoes ocultas (revisao/aposentada/expirada/quarentena) vive em tabelas fechadas a anon/authenticated;
-- ela e lida por uma funcao definer em schema NAO exposto pela API (app_private), que devolve apenas ids ocultos.
-- Colunas, tipos, filtros e grants (authenticated + service_role; anon sem acesso) permanecem identicos.
create schema if not exists app_private;
revoke all on schema app_private from public, anon;
grant usage on schema app_private to authenticated, service_role;

create or replace function app_private.hidden_question_ids()
returns setof uuid
language sql stable security definer
set search_path = pg_catalog, public
as $$
  select p.question_id from public.question_provenance p
  where p.review_state in ('em_revisao', 'aposentada')
     or (p.expires_at is not null and p.expires_at < current_date)
  union
  select f.question_id from public.question_quality_flags f where f.estado = 'quarentena'
$$;
revoke all on function app_private.hidden_question_ids() from public, anon;
grant execute on function app_private.hidden_question_ids() to authenticated, service_role;

create or replace view public.servable_questions with (security_invoker = true) as
select q.id, q.catalog_node_id, q.prompt, q.options, q.correct_index, q.explanation,
       q.order_index, q.created_at, q.difficulty
from public.questions q
where (select public.content_access_ok())
  and q.id not in (select app_private.hidden_question_ids());
grant select on public.servable_questions to authenticated, service_role;
revoke select on public.servable_questions from anon;
notify pgrst, 'reload schema';
