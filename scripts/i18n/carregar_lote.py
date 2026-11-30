"""Carrega lote validado em question_translations (so INSERT, ON CONFLICT DO NOTHING: nunca sobrescreve).
Uso: carregar_lote.py NOME. Gera NOME.log.json (ids + pt_hash) = reversao:
  delete from question_translations where question_id in (<ids do log>) and locale in ('en','es');
explanation traduzida a partir da pt do momento da exportacao (pt_hash no log)."""
import sys, json, os
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
nome = sys.argv[1]; base = os.path.join("docs","content","i18n_lotes",nome)
src = json.load(open(base+".src.json",encoding="utf-8"))
rows=[]
for loc in ("en","es"):
    tr = json.load(open(f"{base}.{loc}.json",encoding="utf-8"))
    for r in src:
        t = tr[r["id"]]
        if "nao_traduzir" in t: continue
        rows.append({"question_id":r["id"],"locale":loc,"prompt":t["prompt"],"options":t["options"],"explanation":t.get("explanation")})
sql = ("insert into question_translations(question_id,locale,prompt,options,explanation) "
 "select (x->>'question_id')::uuid, x->>'locale', x->>'prompt', array(select jsonb_array_elements_text(x->'options')), x->>'explanation' "
 "from jsonb_array_elements($j$"+json.dumps(rows,ensure_ascii=False)+"$j$::jsonb) x on conflict do nothing returning question_id")
n = len(run(sql, write=True))
json.dump({"lote":nome,"inseridos":n,"ids":[r["id"] for r in src],"pt_hash":{r["id"]:r["pt_hash"] for r in src},"explicacao_traduzida":True},
          open(base+".log.json","w",encoding="utf-8"), indent=1)
print("inseridos", n, "de", len(rows))
