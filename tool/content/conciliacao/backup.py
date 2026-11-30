"""Backup (somente leitura) das tabelas que a conciliacao de 01/12 pode tocar. python backup.py -> C:\dev\aura-backups\20261201_conciliacao\\"""
import datetime, hashlib, json, os, sys
sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib")]
from prodread import select
DIR = r"C:\dev\aura-backups\20261201_conciliacao"; os.makedirs(DIR, exist_ok=True); man = {}
for t, order in [("questions", "id"), ("question_provenance", "question_id"), ("question_categories", "question_id,category"), ("question_quality_flags", "id"),
                 ("question_category_classification", "question_id"), ("content_review_registry", "id"), ("content_batches", "code"), ("content_question_staging", "batch_id,source_key"),
                 ("catalog_nodes", "id")]:
    rows = select(f"select * from {t} order by {order}"); p = os.path.join(DIR, t + ".jsonl")
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False, sort_keys=True, default=str) + "\n")
    man[t] = {"linhas": len(rows), "sha256": hashlib.sha256(open(p, "rb").read()).hexdigest()}
open(os.path.join(DIR, "servable_questions.viewdef.sql"), "w", encoding="utf-8").write(select("select pg_get_viewdef('servable_questions'::regclass) d")[0]["d"])
for t, k in [("user_question_progress", "id::text||question_id::text"), ("user_question_favorites", "user_id::text||question_id::text")]:
    try: r = select(f"select count(*) n, md5(coalesce(string_agg({k}, ',' order by {k}),'')) h from {t}")[0]; man["usuario:" + t] = {"linhas": r["n"], "md5_chaves": r["h"]}
    except Exception as e: man["usuario:" + t] = {"erro": str(e)[:80]}
man["gerado_em"] = datetime.datetime.now().isoformat(timespec="seconds")
json.dump(man, open(os.path.join(DIR, "MANIFESTO.json"), "w"), indent=1); print(json.dumps(man, indent=1))
