-- Já aplicado direto em produção em 30/11/2026 (revisão por agentes dos 747 casos); esta migration o registra.
-- Amplia os valores aceitos em question_category_classification: method 'revisao_agente' e review_state 'revisado'.
alter table question_category_classification drop constraint if exists question_category_classification_method_check;
alter table question_category_classification add constraint question_category_classification_method_check
  check (method in ('matriz_materia+classificacao_ia_agentes', 'revisao_agente'));
alter table question_category_classification drop constraint if exists question_category_classification_review_state_check;
alter table question_category_classification add constraint question_category_classification_review_state_check
  check (review_state in ('auto', 'auto_com_pendencia', 'pendente', 'revisado'));
