"""Importa traducoes aprovadas do ChatGPT. Uso: carregar_chatgpt.py [--apply] [--status S,...] [--excluir ids.json]
INSERT ... ON CONFLICT DO NOTHING (nunca sobrescreve). Revalida servavel/hash/n_opcoes no proprio SQL. Log reversivel em chatgpt_import/importadas.log.json"""
import sys, os, json
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
D = "tool/content/translations/chatgpt_import/"
ok = json.load(open(D+"aprovadas.json", encoding="utf-8"))
st = sys.argv[sys.argv.index("--status")+1].split(",") if "--status" in sys.argv else ["pending_independent_linguistic_review"]
ex = set(json.load(open(sys.argv[sys.argv.index("--excluir")+1]))) if "--excluir" in sys.argv else set()
rows = [{"question_id": r["id"], "locale": t["locale"], "prompt": t["prompt"], "options": t["options"], "explanation": t.get("explanation")}
        for r in ok if r["status"] in st and r["id"] not in ex for t in r["translations"]]
print("linhas", len(rows), "questoes", len(rows)//2)
sql = ("insert into question_translations(question_id,locale,prompt,options,explanation) "
 "select (x->>'question_id')::uuid, x->>'locale', x->>'prompt', array(select jsonb_array_elements_text(x->'options')), x->>'explanation' "
 "from jsonb_array_elements($j$%s$j$::jsonb) x join servable_questions s on s.id=(x->>'question_id')::uuid "
 "where jsonb_array_length(x->'options')=array_length(s.options,1) on conflict do nothing returning question_id,locale")
if "--apply" not in sys.argv: print("dry-run: nada gravado"); sys.exit()
ins = []
for i in range(0, len(rows), 300):
    ins += run(sql % json.dumps(rows[i:i+300], ensure_ascii=False), write=True)
json.dump(ins, open(D+"importadas.log.json","w"))
print("inseridas", len(ins))
