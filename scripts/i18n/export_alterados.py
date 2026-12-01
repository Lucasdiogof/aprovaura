"""Exporta lotes P00N com as questoes de pt_alterados_<data>.json que JA tem traducao (retraduzir prompt/options/explanation).
Uso: export_alterados.py ARQUIVO.json [tam=130]"""
import sys, json, hashlib, os
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
arq = sys.argv[1]; tam = int(sys.argv[2]) if len(sys.argv) > 2 else 130
ids = [x["id"] for x in json.load(open(arq,encoding="utf-8"))["ids"]]
rows = []
for k in range(0, len(ids), 150):
    sub = ",".join("'%s'" % i for i in ids[k:k+150])
    rows += run(f"""select q.id,q.prompt,q.options,q.correct_index,q.explanation,
      (select to_jsonb(t)-'question_id'-'locale' from question_translations t where t.question_id=q.id and t.locale='en') en,
      (select to_jsonb(t)-'question_id'-'locale' from question_translations t where t.question_id=q.id and t.locale='es') es
      from questions q where q.id in ({sub}) order by q.id""")
com = [r for r in rows if r["en"] and r["es"]]
for r in com: r["pt_hash"] = hashlib.sha256(json.dumps([r["prompt"],r["options"],r["explanation"]],ensure_ascii=False).encode()).hexdigest()[:16]
print(len(ids), "ids;", len(com), "com traducao (as demais serao traduzidas do zero depois)")
for n in range(0, len(com), tam):
    out = f"docs/content/i18n_lotes/P{n//tam+1:03d}.src.json"
    json.dump(com[n:n+tam], open(out,"w",encoding="utf-8"), ensure_ascii=False, indent=1); print(out, len(com[n:n+tam]))
