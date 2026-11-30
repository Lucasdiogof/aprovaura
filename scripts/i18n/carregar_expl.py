"""Atualiza SO a coluna explanation em question_translations (en/es) a partir de E00N.<loc>.json.
Guarda explicacao anterior em E00N.log.json (reversao: update ... set explanation = old). Idempotente; so atualiza onde difere.
Uso: carregar_expl.py E00N"""
import sys, json, os
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
nome = sys.argv[1]; base = os.path.join("docs","content","i18n_lotes",nome)
src = json.load(open(base+".src.json",encoding="utf-8"))
rows=[]; log=[]
for loc in ("en","es"):
    tr = json.load(open(f"{base}.{loc}.json",encoding="utf-8"))
    for r in src:
        new = tr[r["id"]]["explanation"]
        old = r[loc].get("explanation")
        if new != old:
            rows.append({"question_id":r["id"],"locale":loc,"explanation":new})
            log.append({"question_id":r["id"],"locale":loc,"old":old,"pt_hash":r["pt_hash"]})
sql = ("update question_translations t set explanation = x.e from (select (j->>'question_id')::uuid qid, j->>'locale' loc, j->>'explanation' e "
 "from jsonb_array_elements($j$"+json.dumps(rows,ensure_ascii=False)+"$j$::jsonb) j) x where t.question_id=x.qid and t.locale=x.loc returning t.question_id")
n = len(run(sql, write=True))
json.dump({"lote":nome,"atualizados":n,"antes":log}, open(base+".log.json","w",encoding="utf-8"), ensure_ascii=False, indent=1)
print("atualizados", n, "de", len(rows))
