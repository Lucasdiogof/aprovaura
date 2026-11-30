"""Backup JSONL (SOMENTE LEITURA) das tabelas tocadas pela rodada defeitos2: questions (+subject/title do nó), question_translations,
question_quality_flags e question_provenance, cada uma com .sha256.
  python defeitos2_backup.py <dir_destino>"""
import hashlib, json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
import prodread

SQLS = {
    "questions": "select q.*, n.subject, n.title from questions q join catalog_nodes n on n.id = q.catalog_node_id order by q.id",
    "translations": "select * from question_translations order by question_id, locale",
    "flags": "select * from question_quality_flags order by id",
    "provenance": "select * from question_provenance order by question_id",
}
PAG = 1500

if __name__ == "__main__":
    d = sys.argv[1]; os.makedirs(d, exist_ok=True)
    for nome, sql in SQLS.items():
        p = os.path.join(d, nome + ".jsonl"); n = 0
        with open(p, "w", encoding="utf-8", newline="\n") as f:
            while True:
                rows = prodread.select(f"{sql} limit {PAG} offset {n}")
                for r in rows: f.write(json.dumps(r, ensure_ascii=False, default=str) + "\n")
                n += len(rows)
                if len(rows) < PAG: break
        h = hashlib.sha256(open(p, "rb").read()).hexdigest()
        open(p.replace(".jsonl", ".sha256"), "w").write(h)
        print(nome, n, h[:12])
