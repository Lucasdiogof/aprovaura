"""Compara JSON do lote com question_translations e (com --aplicar) atualiza prompt/options/explanation onde difere.
Log de reversao: NOME.sync.log.json (valores anteriores). Uso: sincronizar_lote.py NOME [--aplicar] [--ids-de arq.json]"""
import sys, json, os
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
nome = sys.argv[1]; aplicar = "--aplicar" in sys.argv
base = os.path.join("docs","content","i18n_lotes",nome)
src = json.load(open(base+".src.json",encoding="utf-8"))
ids = [r["id"] for r in src]
db = {}
for r in run("select question_id,locale,prompt,options,explanation from question_translations where question_id in (%s)" % ",".join("'%s'"%i for i in ids)):
    db[(r["question_id"], r["locale"])] = r
dif = []
for loc in ("en","es"):
    tr = json.load(open(f"{base}.{loc}.json",encoding="utf-8"))
    for i in ids:
        t = tr.get(i); d = db.get((i,loc))
        if not t or "nao_traduzir" in t or not d: continue
        if (t["prompt"],t["options"],t.get("explanation")) != (d["prompt"],d["options"],d["explanation"]):
            dif.append({"question_id":i,"locale":loc,"prompt":t["prompt"],"options":t["options"],"explanation":t.get("explanation"),
                        "antes":{"prompt":d["prompt"],"options":d["options"],"explanation":d["explanation"]}})
print(nome, "diferencas:", len(dif), {l: sum(1 for x in dif if x["locale"]==l) for l in ("en","es")})
if aplicar and dif:
    rows = [{k:v for k,v in x.items() if k!="antes"} for x in dif]
    sql = ("update question_translations t set prompt=x.p, options=array(select jsonb_array_elements_text(x.o)), explanation=x.e from "
      "(select (j->>'question_id')::uuid qid, j->>'locale' loc, j->>'prompt' p, j->'options' o, j->>'explanation' e from jsonb_array_elements($j$"
      + json.dumps(rows,ensure_ascii=False)+"$j$::jsonb) j) x where t.question_id=x.qid and t.locale=x.loc returning t.question_id")
    n = len(run(sql, write=True))
    json.dump({"lote":nome,"atualizados":n,"antes":dif}, open(base+".sync.log.json","w",encoding="utf-8"), ensure_ascii=False, indent=1)
    print("atualizados", n)
