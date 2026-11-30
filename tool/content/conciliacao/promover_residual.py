"""Promove a 1 questao aprovada que ficou fora (L2-humanas_ex-033, topico 'geografia.Rios' ambiguo: 6 nos 'Rios' no catalogo).
Decisao por CONTEUDO: o enunciado trata do Danubio (Europa) -> no 'Rios' filho de 'Europa' (f61b0f28...), folha sem questoes. Lote acervo-20261201-r006.
  python promover_residual.py sql   -> imprime o SQL (nao executa) ; a execucao em producao e feita com $TEMP/qw.py ... write"""
import json, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(AQUI, ".."))
sys.path[:0] = [os.path.join(C, "pipeline")]
import embaralhar
q = lambda s: "'" + str(s).replace("'", "''") + "'"
arr = lambda a: "array[" + ",".join(q(x) for x in a) + "]"
ID, NO, LOTE = "L2-humanas_ex-033", "f61b0f28-002f-4064-beea-76e7bd89f845", "acervo-20261201-r006"
a = [json.loads(l) for l in open(os.path.join(C, "state", "revisao_agentes", "aprovadas.jsonl"), encoding="utf-8") if ID in l][0]
e = embaralhar.aplicar({"id": ID, "alternativas": a["alternativas"], "gabarito": a["gabarito"], "explicacao": a["explicacao"]})
prov = {"origin": "autoral", "refs": [], "embaralhada": bool(e.get("embaralhada")), "id_pipeline": ID, "revisor_tipo": "agente_ia", "classificacao": a["classificacao"], "protocolo": "revisao-agentes-v1",
        "nota": "promovida na conciliacao de 01/12: topico geografia.Rios ambiguo, resolvido por conteudo (Danubio -> Europa)"}
sql = f"""begin;
insert into content_batches (code, version, description, status) values ({q(LOTE)}, 1, 'revisao por agentes - residual (topico sem no unico, resolvido na conciliacao)', 'em_staging') on conflict (code) do nothing;
insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, locale, prompt, options, correct_index, explanation, difficulty, provenance, validation_state)
 select b.id, {q(ID)}, {q(a['materia'])}, {q(a['topico'])}, {arr(a['categorias'])}, 'pt-BR', {q(a['enunciado'])}, {arr(e['alternativas'])}, {e['gabarito']}, {q(e['explicacao'])}, {q(a['dificuldade'])},
 {q(json.dumps(prov, ensure_ascii=False))}::jsonb, 'publicavel' from content_batches b where b.code = {q(LOTE)} on conflict (batch_id, source_key) do nothing;
select content_promote_batch({q(LOTE)}, {q(json.dumps({a['topico']: NO}))}::jsonb);
update questions q set order_index = coalesce((select max(l.order_index) from questions l where l.catalog_node_id = q.catalog_node_id and l.id <> q.id), 0) + 1
 where q.id in (select promoted_question_id from content_question_staging where source_key = {q(ID)}) and q.order_index = 0;
update content_review_registry g set question_id = s.promoted_question_id, batch_code = b.code from content_question_staging s join content_batches b on b.id = s.batch_id
 where s.source_key = g.source_key and b.code = {q(LOTE)} and s.promoted_question_id is not null;
commit;
select json_build_object('questions',(select count(*) from questions),'r006',(select count(*) from questions where id in (select promoted_question_id from content_question_staging where source_key={q(ID)})),'vinculada',(select count(question_id) from content_review_registry where source_key={q(ID)})) j;
"""
if __name__ == "__main__": print(sql)
