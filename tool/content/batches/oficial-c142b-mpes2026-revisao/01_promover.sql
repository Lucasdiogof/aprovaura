BEGIN;
INSERT INTO content_batches(code,version,description,status) VALUES ('oficial:c142b-mpes2026-revisao','1','C142-B: revisão de vinte itens MPES 2026 dos cadernos CNS111, CNS117 e CNS119','em_staging');
CREATE TEMP TABLE c142_reviewed ON COMMIT DROP AS SELECT * FROM (VALUES
('FGV-MPES-2026-CNS111-T1-Q045','B',10,21,'fa20503819b7154d9d14b3a79aff4a024d29111cd6dd3d3e3061e788f73762aa'),
('FGV-MPES-2026-CNS111-T1-Q047','B',10,21,'fa20503819b7154d9d14b3a79aff4a024d29111cd6dd3d3e3061e788f73762aa'),
('FGV-MPES-2026-CNS111-T1-Q060','D',13,21,'fa20503819b7154d9d14b3a79aff4a024d29111cd6dd3d3e3061e788f73762aa'),
('FGV-MPES-2026-CNS117-T1-Q026','C',7,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS117-T1-Q027','C',7,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS117-T1-Q029','A',8,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS117-T1-Q034','B',9,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS117-T1-Q042','D',11,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS117-T1-Q044','B',11,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS117-T1-Q058','E',13,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS117-T1-Q059','A',13,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS117-T1-Q060','B',13,27,'41506784a67ae718286a2996bfab087f93e4dd84601ddb196f4c6e07dbf9e589'),
('FGV-MPES-2026-CNS119-T1-Q021','E',5,29,'dac704e989e13b7b91725c06bc75716f2b171ccbc3de4bbb1b23e9025bab8b36'),
('FGV-MPES-2026-CNS119-T1-Q026','D',6,29,'dac704e989e13b7b91725c06bc75716f2b171ccbc3de4bbb1b23e9025bab8b36'),
('FGV-MPES-2026-CNS119-T1-Q031','A',7,29,'dac704e989e13b7b91725c06bc75716f2b171ccbc3de4bbb1b23e9025bab8b36'),
('FGV-MPES-2026-CNS119-T1-Q032','C',7,29,'dac704e989e13b7b91725c06bc75716f2b171ccbc3de4bbb1b23e9025bab8b36'),
('FGV-MPES-2026-CNS119-T1-Q033','B',7,29,'dac704e989e13b7b91725c06bc75716f2b171ccbc3de4bbb1b23e9025bab8b36'),
('FGV-MPES-2026-CNS119-T1-Q039','B',8,29,'dac704e989e13b7b91725c06bc75716f2b171ccbc3de4bbb1b23e9025bab8b36'),
('FGV-MPES-2026-CNS119-T1-Q042','C',9,29,'dac704e989e13b7b91725c06bc75716f2b171ccbc3de4bbb1b23e9025bab8b36'),
('FGV-MPES-2026-CNS119-T1-Q058','B',12,29,'dac704e989e13b7b91725c06bc75716f2b171ccbc3de4bbb1b23e9025bab8b36')
) AS a(source_key,official_key,source_page,key_page,inspected_sha);
WITH candidate AS MATERIALIZED (
SELECT DISTINCT ON(s.source_key) s.*,r.official_key,r.source_page,r.key_page,r.inspected_sha,
regexp_replace(lower(replace(s.prompt,chr(92)||'n',' ')),'[^[:alnum:]]','','g') norm,
ARRAY(SELECT regexp_replace(lower(o),'[^[:alnum:]]','','g') FROM unnest(s.options)o) opts
FROM content_question_staging s JOIN c142_reviewed r USING(source_key)
WHERE s.promoted_question_id IS NULL AND s.validation_state='revisao_especializada_pendente'
AND cardinality(s.options)=5 AND s.correct_index=ascii(r.official_key)-65
AND NOT EXISTS(SELECT 1 FROM content_question_staging x WHERE x.source_key=s.source_key AND x.promoted_question_id IS NOT NULL)
AND EXISTS(SELECT 1 FROM catalog_nodes n WHERE n.id::text=s.topic_key AND n.subject=s.subject AND NOT EXISTS(SELECT 1 FROM catalog_nodes c WHERE c.parent_id=n.id))
ORDER BY s.source_key,s.created_at),
base AS MATERIALIZED (SELECT regexp_replace(lower(replace(prompt,chr(92)||'n',' ')),'[^[:alnum:]]','','g') norm,ARRAY(SELECT regexp_replace(lower(o),'[^[:alnum:]]','','g') FROM unnest(options)o) opts FROM questions),
eligible AS (SELECT c.* FROM candidate c WHERE NOT EXISTS(SELECT 1 FROM base b WHERE left(c.norm,55)=left(b.norm,55) OR (length(c.norm)>180 AND strpos(b.norm,substring(c.norm from (length(c.norm)/2-25) for 70))>0) OR (c.opts&&b.opts AND (SELECT count(*) FROM unnest(c.opts)x WHERE length(x)>30 AND x=ANY(b.opts))>=3)))
INSERT INTO content_question_staging(batch_id,source_key,subject,topic_key,categories,locale,prompt,options,correct_index,explanation,difficulty,provenance,validation_state)
SELECT b.id,c.source_key,c.subject,c.topic_key,c.categories,c.locale,replace(c.prompt,chr(92)||'n',chr(10)),c.options,c.correct_index,c.explanation,c.difficulty,c.provenance||jsonb_build_object('origin','oficial_autorizada','consulted_at','2026-12-16','license','Autorização de reutilização declarada pelo responsável do AprovAura, sem comprovação independente da licença institucional.','license_status','autorizacao_declarada_pelo_responsavel_sem_verificacao_independente','official_key',c.official_key,'source_page',c.source_page,'answer_key_page',c.key_page,'inspected_pdf_sha256',c.inspected_sha,'inspected_key_pdf_sha256','dc7f615c3e56c282054c8163c918173c95e0fcec848249b34ee3acaa6435dd0e','human_review',false,'explanation_by_ai',true,'review_c142b','Conferência por IA do texto dos cadernos fornecidos e do gabarito definitivo por cargo, tipo, página e número; tabelas de Q042 CNS117 e Q021, Q032, Q033 CNS119 e fórmulas de Q031 e Q039 CNS119 conferidas visualmente. Hashes inspected correspondem aos arquivos disponibilizados nesta sessão e diferem dos hashes históricos de algumas entradas; não se presume identidade binária. Revisão de coerência e deduplicação textual aproximada; sem revisão jurídica especializada ou garantia semântica absoluta.'),'publicavel'
FROM eligible c CROSS JOIN content_batches b WHERE b.code='oficial:c142b-mpes2026-revisao';
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='oficial:c142b-mpes2026-revisao')<>20 THEN RAISE EXCEPTION 'C142B guard: candidatas divergentes'; END IF; END $guard$;
SELECT content_promote_batch('oficial:c142b-mpes2026-revisao',(SELECT jsonb_object_agg(s.topic_key,s.topic_key) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='oficial:c142b-mpes2026-revisao'));
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id JOIN questions q ON q.id=s.promoted_question_id JOIN servable_questions v ON v.id=q.id JOIN question_provenance p ON p.question_id=q.id WHERE b.code='oficial:c142b-mpes2026-revisao' AND q.correct_index=s.correct_index AND q.options=s.options)<>20 THEN RAISE EXCEPTION 'C142B guard promoção'; END IF; END $guard$;
COMMIT;