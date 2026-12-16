BEGIN;
INSERT INTO content_batches(code,version,description,status) VALUES ('oficial:c142c-mpes2026-revisao','1','C142-C: revisão de doze itens MPES 2026 dos cadernos CNS120, CNS123, CNS205 e CNS208','em_staging');
CREATE TEMP TABLE c142_reviewed ON COMMIT DROP AS SELECT * FROM (VALUES
('FGV-MPES-2026-CNS120-T1-Q036','C',8,30,'0e6e337086d7561a84a774cf33cb66ce5b0097cfad9032ab64ade84fbb157c5f'),
('FGV-MPES-2026-CNS123-T1-Q038','D',8,33,'36e98b51aa3feb01303829402f940770cb0088aff333ff73794dcff9e881ed64'),
('FGV-MPES-2026-CNS123-T1-Q042','B',8,33,'36e98b51aa3feb01303829402f940770cb0088aff333ff73794dcff9e881ed64'),
('FGV-MPES-2026-CNS123-T1-Q058','D',11,33,'36e98b51aa3feb01303829402f940770cb0088aff333ff73794dcff9e881ed64'),
('FGV-MPES-2026-CNS123-T1-Q060','E',11,33,'36e98b51aa3feb01303829402f940770cb0088aff333ff73794dcff9e881ed64'),
('FGV-MPES-2026-CNS205-T1-Q051','A',11,7,'e0bad7514bc394cf363a4c2422004195f6a7c4f1ffdd981139aa3c75eee4bcdd'),
('FGV-MPES-2026-CNS205-T1-Q060','B',13,7,'e0bad7514bc394cf363a4c2422004195f6a7c4f1ffdd981139aa3c75eee4bcdd'),
('FGV-MPES-2026-CNS208-T1-Q031','E',8,9,'28811a9ab473acc983ef260f67f3bcf5abbabff58011ad665062e7b48e0d055c'),
('FGV-MPES-2026-CNS208-T1-Q032','C',8,9,'28811a9ab473acc983ef260f67f3bcf5abbabff58011ad665062e7b48e0d055c'),
('FGV-MPES-2026-CNS208-T1-Q048','B',12,9,'28811a9ab473acc983ef260f67f3bcf5abbabff58011ad665062e7b48e0d055c'),
('FGV-MPES-2026-CNS208-T1-Q053','B',13,9,'28811a9ab473acc983ef260f67f3bcf5abbabff58011ad665062e7b48e0d055c'),
('FGV-MPES-2026-CNS208-T1-Q057','C',14,9,'28811a9ab473acc983ef260f67f3bcf5abbabff58011ad665062e7b48e0d055c')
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
SELECT b.id,c.source_key,c.subject,c.topic_key,c.categories,c.locale,replace(c.prompt,chr(92)||'n',chr(10)),c.options,c.correct_index,c.explanation,c.difficulty,c.provenance||jsonb_build_object('origin','oficial_autorizada','consulted_at','2026-12-16','license','Autorização de reutilização declarada pelo responsável do AprovAura, sem comprovação independente da licença institucional.','license_status','autorizacao_declarada_pelo_responsavel_sem_verificacao_independente','official_key',c.official_key,'source_page',c.source_page,'answer_key_page',c.key_page,'inspected_pdf_sha256',c.inspected_sha,'inspected_key_pdf_sha256','dc7f615c3e56c282054c8163c918173c95e0fcec848249b34ee3acaa6435dd0e','human_review',false,'explanation_by_ai',true,'review_c142c','Conferência textual por IA de enunciado, cinco alternativas e gabarito definitivo por cargo, tipo, página e número nos PDFs fornecidos. Conferência adicional pontual de LGPD art. 52, NR-4 item 4.3.6 e Resolução CNMP 283/2024 art. 6. Sem revisão humana especializada ou garantia de deduplicação semântica absoluta.'),'publicavel'
FROM eligible c CROSS JOIN content_batches b WHERE b.code='oficial:c142c-mpes2026-revisao';
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='oficial:c142c-mpes2026-revisao')<>12 THEN RAISE EXCEPTION 'C142C guard: candidatas divergentes'; END IF; END $guard$;
SELECT content_promote_batch('oficial:c142c-mpes2026-revisao',(SELECT jsonb_object_agg(s.topic_key,s.topic_key) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='oficial:c142c-mpes2026-revisao'));
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id JOIN questions q ON q.id=s.promoted_question_id JOIN servable_questions v ON v.id=q.id JOIN question_provenance p ON p.question_id=q.id WHERE b.code='oficial:c142c-mpes2026-revisao' AND q.correct_index=s.correct_index AND q.options=s.options)<>12 THEN RAISE EXCEPTION 'C142C guard promoção'; END IF; END $guard$;
COMMIT;