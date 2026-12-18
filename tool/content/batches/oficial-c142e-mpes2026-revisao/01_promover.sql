BEGIN;
INSERT INTO content_batches(code,version,description,status) VALUES ('oficial:c142e-mpes2026-revisao','1','C142-E: revisão de doze itens MPES 2026 dos cadernos CNS104, CNS125 e CNS128','em_staging');
CREATE TEMP TABLE c142_reviewed ON COMMIT DROP AS SELECT * FROM (VALUES
('FGV-MPES-2026-CNS104-T1-Q041','B',8,15,'a2d3d52963bf0a8e62f261319cb53a8e43f5d2dd1b11dfe9748b8faaf9bb522b'),
('FGV-MPES-2026-CNS104-T1-Q047','D',9,15,'a2d3d52963bf0a8e62f261319cb53a8e43f5d2dd1b11dfe9748b8faaf9bb522b'),
('FGV-MPES-2026-CNS104-T1-Q051','A',10,15,'a2d3d52963bf0a8e62f261319cb53a8e43f5d2dd1b11dfe9748b8faaf9bb522b'),
('FGV-MPES-2026-CNS104-T1-Q054','B',10,15,'a2d3d52963bf0a8e62f261319cb53a8e43f5d2dd1b11dfe9748b8faaf9bb522b'),
('FGV-MPES-2026-CNS125-T1-Q022','D',5,35,'f0b105927659865a7e8ef52e14641dc7c87aaff9d49d840cc61e1049c6362184'),
('FGV-MPES-2026-CNS125-T1-Q024','A',6,35,'f0b105927659865a7e8ef52e14641dc7c87aaff9d49d840cc61e1049c6362184'),
('FGV-MPES-2026-CNS125-T1-Q033','B',8,35,'f0b105927659865a7e8ef52e14641dc7c87aaff9d49d840cc61e1049c6362184'),
('FGV-MPES-2026-CNS125-T1-Q058','B',14,35,'f0b105927659865a7e8ef52e14641dc7c87aaff9d49d840cc61e1049c6362184'),
('FGV-MPES-2026-CNS128-T1-Q036','A',8,38,'f6fca3c56e046309d8f2ca39f38080b27a5c14e733accbf9471bcfad3d893583'),
('FGV-MPES-2026-CNS128-T1-Q040','B',9,38,'f6fca3c56e046309d8f2ca39f38080b27a5c14e733accbf9471bcfad3d893583'),
('FGV-MPES-2026-CNS128-T1-Q044','D',10,38,'f6fca3c56e046309d8f2ca39f38080b27a5c14e733accbf9471bcfad3d893583'),
('FGV-MPES-2026-CNS128-T1-Q060','A',15,38,'f6fca3c56e046309d8f2ca39f38080b27a5c14e733accbf9471bcfad3d893583')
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
SELECT b.id,c.source_key,c.subject,c.topic_key,c.categories,c.locale,replace(c.prompt,chr(92)||'n',chr(10)),c.options,c.correct_index,c.explanation,c.difficulty,c.provenance||jsonb_build_object('origin','oficial_autorizada','consulted_at','2026-12-16','license','Autorização de reutilização declarada pelo responsável do AprovAura, sem comprovação independente da licença institucional.','license_status','autorizacao_declarada_pelo_responsavel_sem_verificacao_independente','official_key',c.official_key,'source_page',c.source_page,'answer_key_page',c.key_page,'inspected_pdf_sha256',c.inspected_sha,'inspected_key_pdf_sha256','dc7f615c3e56c282054c8163c918173c95e0fcec848249b34ee3acaa6435dd0e','human_review',false,'explanation_by_ai',true,'review_c142e','Conferência textual por IA diretamente nos cadernos fornecidos, por coluna, e no gabarito definitivo tipo 1, páginas 15, 35 e 38. Hashes SHA256 calculados nos arquivos disponibilizados nesta sessão. Revisão de coerência das explicações e deduplicação textual; sem revisão humana especializada, verificação jurídica independente de vigência ou garantia semântica absoluta.'),'publicavel'
FROM eligible c CROSS JOIN content_batches b WHERE b.code='oficial:c142e-mpes2026-revisao';
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='oficial:c142e-mpes2026-revisao')<>12 THEN RAISE EXCEPTION 'C142E guard: candidatas divergentes'; END IF; END $guard$;
SELECT content_promote_batch('oficial:c142e-mpes2026-revisao',(SELECT jsonb_object_agg(s.topic_key,s.topic_key) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='oficial:c142e-mpes2026-revisao'));
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id JOIN questions q ON q.id=s.promoted_question_id JOIN servable_questions v ON v.id=q.id JOIN question_provenance p ON p.question_id=q.id WHERE b.code='oficial:c142e-mpes2026-revisao' AND q.correct_index=s.correct_index AND q.options=s.options)<>12 THEN RAISE EXCEPTION 'C142E guard promoção'; END IF; END $guard$;
COMMIT;