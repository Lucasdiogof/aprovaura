-- Quarentena de conteudo: questao com flag de qualidade em estado 'quarentena' SAI de sorteios e listagens de estudo.
-- Estende a view servable_questions (usada por catalog_children*, get_catalog_questions, get_quick_practice_questions, content_category_subjects,
-- catalog_node_progress*, create_mock_exam, get_mock_exam_availability). ADITIVA e REVERSIVEL (rollbacks/20261224000100_quarentena_servable_questions.down.sql).
-- NAO apaga nem altera `questions`, progresso, favoritos, erros, simulados ja criados nem historico: essas telas leem `questions` e continuam legiveis.
-- Sair da quarentena = mudar question_quality_flags.estado (corrigida/descartada/confirmada...): a questao volta sozinha.
-- A view e do postgres (nao security_invoker), entao le question_quality_flags mesmo fechada a anon/authenticated.
create or replace view servable_questions as
select q.*
from questions q
where not exists (
  select 1 from question_provenance p
  where p.question_id = q.id
    and (p.review_state in ('em_revisao', 'aposentada')
         or (p.expires_at is not null and p.expires_at < current_date))
)
and not exists (
  select 1 from question_quality_flags f
  where f.question_id = q.id and f.estado = 'quarentena'
);
grant select on servable_questions to anon, authenticated, service_role;
create index if not exists question_quality_flags_quarentena_idx on question_quality_flags (question_id) where estado = 'quarentena';
