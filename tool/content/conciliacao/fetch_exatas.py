"""Baixa (somente leitura) as questoes das materias numericas/logicas para a conferencia por codigo. -> C:\dev\aura-backups\20261201_conciliacao\exatas.jsonl"""
import json, os, sys
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib")]
from prodread import select
SUBJ = ("matematica", "matematica_financeira", "estatistica", "fisica", "quimica", "raciocinio_logico", "contabilidade_custos", "contabilidade_geral", "contabilidade_publica", "economia", "educacao_financeira", "logica_programacao")
rows = select("select q.id::text id, n.subject, n.title, q.prompt, q.options, q.correct_index ci, q.explanation, q.difficulty, "
              "(select s.source_key from content_question_staging s where s.promoted_question_id=q.id limit 1) sk, "
              "(select string_agg(f.tipo||':'||f.estado, ',') from question_quality_flags f where f.question_id=q.id) flags "
              "from questions q join catalog_nodes n on n.id=q.catalog_node_id where n.subject in (" + ",".join("'%s'" % s for s in SUBJ) + ") order by q.id")
with open(r"C:\dev\aura-backups\20261201_conciliacao\exatas.jsonl", "w", encoding="utf-8") as f:
    for r in rows: f.write(json.dumps(r, ensure_ascii=False) + chr(10))
print(len(rows))
