-- Rollback de 20261224000100: devolve a view servable_questions a definicao de 20261218000100 (sem o filtro de quarentena).
create or replace view servable_questions as
select q.*
from questions q
where not exists (
  select 1 from question_provenance p
  where p.question_id = q.id
    and (p.review_state in ('em_revisao', 'aposentada')
         or (p.expires_at is not null and p.expires_at < current_date))
);
grant select on servable_questions to anon, authenticated, service_role;
drop index if exists question_quality_flags_quarentena_idx;
