-- Só funciona se nenhuma linha usar 'revisao_agente'/'revisado'.
alter table question_category_classification drop constraint if exists question_category_classification_method_check;
alter table question_category_classification add constraint question_category_classification_method_check check (method = 'matriz_materia+classificacao_ia_agentes');
alter table question_category_classification drop constraint if exists question_category_classification_review_state_check;
alter table question_category_classification add constraint question_category_classification_review_state_check check (review_state in ('auto', 'auto_com_pendencia', 'pendente'));
