BEGIN;
INSERT INTO content_batches(code,version,description,status) VALUES ('oficial:c142d-mpes2026-revisao','1','C142-D: revisão de dez itens MPES 2026 dos cadernos CNM001, CNS105 e CNS114','em_staging');
CREATE TEMP TABLE c142_reviewed ON COMMIT DROP AS SELECT * FROM (VALUES
('FGV-MPES-2026-CNM001-T1-Q060','C',13,1,'dc9eaa593538726f780b459c29d0a28582dc924890317e616f9f009607739c21'),
('FGV-MPES-2026-CNS105-T1-Q023','C',6,16,'cf49225be481d3d4ac90c3ddde31429ea4ec888e958cb8cb4142c29e4e458312'),
('FGV-MPES-2026-CNS105-T1-Q026','C',7,16,'cf49225be481d3d4ac90c3ddde31429ea4ec888e958cb8cb4142c29e4e458312'),
('FGV-MPES-2026-CNS105-T1-Q060','B',15,16,'cf49225be481d3d4ac90c3ddde31429ea4ec888e958cb8cb4142c29e4e458312'),
('FGV-MPES-2026-CNS114-T1-Q027','A',7,24,'776ddaa245e1cfe64131fe263da4a68c5e32e50aa0b69e974fd3e7a8d3d8c295'),
('FGV-MPES-2026-CNS114-T1-Q029','D',7,24,'776ddaa245e1cfe64131fe263da4a68c5e32e50aa0b69e974fd3e7a8d3d8c295'),
('FGV-MPES-2026-CNS114-T1-Q035','C',8,24,'776ddaa245e1cfe64131fe263da4a68c5e32e50aa0b69e974fd3e7a8d3d8c295'),
('FGV-MPES-2026-CNS114-T1-Q041','D',10,24,'776ddaa245e1cfe64131fe263da4a68c5e32e50aa0b69e974fd3e7a8d3d8c295'),
('FGV-MPES-2026-CNS114-T1-Q051','B',11,24,'776ddaa245e1cfe64131fe263da4a68c5e32e50aa0b69e974fd3e7a8d3d8c295'),
('FGV-MPES-2026-CNS114-T1-Q059','A',13,24,'776ddaa245e1cfe64131fe263da4a68c5e32e50aa0b69e974fd3e7a8d3d8c295')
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
SELECT b.id,c.source_key,c.subject,c.topic_key,c.categories,c.locale,replace(c.prompt,chr(92)||'n',chr(10)),c.options,c.correct_index,CASE WHEN c.source_key='FGV-MPES-2026-CNS114-T1-Q059' THEN 'O art. 13 do Decreto 4.297/2002 diferencia potencialidade natural, associada aos recursos e aptidões do território, de fragilidade natural potencial, relacionada a indicadores de perda de biodiversidade, vulnerabilidade do solo e recursos hídricos. O diagnóstico inclui tendências de ocupação e articulação regional. Logo, F, F, V.' ELSE c.explanation END,c.difficulty,c.provenance||jsonb_build_object('origin','oficial_autorizada','consulted_at','2026-12-16','license','Autorização de reutilização declarada pelo responsável do AprovAura, sem comprovação independente da licença institucional.','license_status','autorizacao_declarada_pelo_responsavel_sem_verificacao_independente','official_key',c.official_key,'source_page',c.source_page,'answer_key_page',c.key_page,'inspected_pdf_sha256',c.inspected_sha,'inspected_key_pdf_sha256','dc7f615c3e56c282054c8163c918173c95e0fcec848249b34ee3acaa6435dd0e','human_review',false,'explanation_by_ai',true,'review_c142d','Conferência por IA dos textos nos PDFs fornecidos, gabarito definitivo por cargo, tipo e número (páginas 1, 16 e 24), e fórmulas CNS105 Q023 e Q026 visualizadas. Consulta às Leis 9.433/1997, 11.445/2007, 10.257/2001, 12.651/2012, 12.527/2011 e Decreto 4.297/2002. Sem revisão humana especializada ou garantia semântica absoluta.'),'publicavel'
FROM eligible c CROSS JOIN content_batches b WHERE b.code='oficial:c142d-mpes2026-revisao';
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='oficial:c142d-mpes2026-revisao')<>10 THEN RAISE EXCEPTION 'C142D guard: candidatas divergentes'; END IF; END $guard$;
SELECT content_promote_batch('oficial:c142d-mpes2026-revisao',(SELECT jsonb_object_agg(s.topic_key,s.topic_key) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='oficial:c142d-mpes2026-revisao'));
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id JOIN questions q ON q.id=s.promoted_question_id JOIN servable_questions v ON v.id=q.id JOIN question_provenance p ON p.question_id=q.id WHERE b.code='oficial:c142d-mpes2026-revisao' AND q.correct_index=s.correct_index AND q.options=s.options)<>10 THEN RAISE EXCEPTION 'C142D guard promoção'; END IF; END $guard$;
COMMIT;