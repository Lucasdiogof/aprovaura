"""Baixa (SOMENTE LEITURA) as questões de produção para state/qualidade_acervo/prod.jsonl (gitignored). Zero custo.
  python dump_acervo.py"""
import json, os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(D, "..", "lib"))
import prodread
OUT = os.path.join(D, "..", "state", "qualidade_acervo", "prod.jsonl")
SQL = """select q.id, n.subject as materia, n.title as topico, q.prompt, q.options, q.correct_index, q.explanation, q.difficulty,
 p.batch_id, p.origin, p.reference_date, p.expires_at
 from questions q join catalog_nodes n on n.id=q.catalog_node_id left join question_provenance p on p.question_id=q.id
 order by q.id limit 1500 offset %d"""
if __name__ == "__main__":
    os.makedirs(os.path.dirname(OUT), exist_ok=True); n = 0
    with open(OUT, "w", encoding="utf-8") as f:
        while True:
            rows = prodread.select(SQL % n)
            for r in rows: f.write(json.dumps(r, ensure_ascii=False, default=str) + "\n")
            n += len(rows)
            if len(rows) < 1500: break
    print("questões:", n)
