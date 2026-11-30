-- Reverte 20261215000100. Antes, remover os vinculos aplicados (tool/content/integracao/backfill_categorias.py reverter), pois a tabela e a fonte dos ids:
--   delete from question_categories where question_id in (select question_id from question_category_classification where batch_code = 'backfill-20261130');
drop table if exists question_category_classification;
