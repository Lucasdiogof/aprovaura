"""Backup (JSONL + sha256 + contagens) das tabelas de conteúdo afetadas. Fora do repositório. Tabelas de usuário: só contagem+impressão digital (não são alteradas)."""
import hashlib, json, os, sys, datetime
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
from prodread import select
d = sys.argv[1]; os.makedirs(d, exist_ok=True); man = {}
for t, order in [("catalog_nodes", "id"), ("catalog_node_translations", "catalog_node_id,locale"), ("questions", "id"), ("question_translations", "question_id,locale")]:
    rows = select(f"select * from {t} order by {order}")
    p = os.path.join(d, t + ".jsonl")
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False, sort_keys=True) + "\n")
    man[t] = {"linhas": len(rows), "sha256": hashlib.sha256(open(p, "rb").read()).hexdigest()}
for t, k in [("user_question_progress", "id::text||coalesce(is_correct::text,'n')||question_id::text"), ("user_question_favorites", "user_id::text||question_id::text"), ("mock_exam_items", "mock_exam_id::text||item_position::text||question_id::text||coalesce(selected_option::text,'n')"), ("question_reports", "id::text")]:
    r = select(f"select count(*) n, md5(coalesce(string_agg({k}, ',' order by {k}),'')) h from {t}")[0]
    man["usuario:" + t] = {"linhas": r["n"], "md5_chaves": r["h"]}
man["gerado_em"] = datetime.datetime.now().isoformat(timespec="seconds")
json.dump(man, open(os.path.join(d, "MANIFESTO.json"), "w"), indent=1); print(json.dumps(man, indent=1))
