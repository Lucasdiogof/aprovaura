"""Reconcilia lotes do ChatGPT (branch chatgpt/traducoes-lote-01) com o banco. Uso: reconcilia_chatgpt.py
Saida: tool/content/translations/chatgpt_import/{aprovadas.json,rejeitadas.json,resumo.json}. Somente leitura no banco."""
import sys, os, json, subprocess, re
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
BR = "origin/chatgpt/traducoes-lote-01"; D = "tool/content/translations/chatgpt"
files = subprocess.check_output(["git","ls-tree","-r","--name-only",BR,D],text=True).split()
cur = {}
ids_all = []
batches = {}
for f in files:
    d = json.loads(subprocess.check_output(["git","show",f"{BR}:{f}"]))
    batches[f] = d
    for q in d["questions"]: ids_all.append(q["question_id"])
print("lotes", len(files), "questoes", len(ids_all), "unicas", len(set(ids_all)))
# estado atual
ids = sorted(set(ids_all))
for i in range(0, len(ids), 400):
    ch = ids[i:i+400]
    lst = ",".join("'%s'"%x for x in ch)
    rows = run(f"""select q.id, md5(jsonb_build_array(q.prompt,q.options,q.correct_index,q.explanation)::text) h, q.prompt, q.options, q.correct_index, q.explanation,
      (select array_agg(locale) from question_translations t where t.question_id=q.id) locs,
      exists(select 1 from servable_questions s where s.id=q.id) srv from questions q where q.id in ({lst})""")
    for r in rows: cur[r["id"]] = r
_mil = lambda s: re.sub(r"\b([1-9]\d{0,2})[.,\s ](\d{3})\b", r"\1\2", s)
n = lambda s: sorted(x.replace(",",".") for x in re.findall(r"\d+(?:[.,]\d+)?", _mil(s)))
ok, rej = [], []
for f, d in batches.items():
    for q in d["questions"]:
        c = cur.get(q["question_id"]); why = []
        if not c: why.append("inexistente")
        else:
            if not c["srv"]: why.append("nao_servavel")
            if c["locs"] and {"en","es"} <= set(c["locs"]): why.append("ja_traduzida")
            if c["h"] != q["source_hash"]: why.append("hash_mudou")
            if c["correct_index"] != q["correct_index"]: why.append("gabarito")
        st = {t["locale"]: t for t in q["translations"]}
        if set(st) != {"en","es"}: why.append("falta_locale")
        elif c:
            for loc, t in st.items():
                if len(t["options"]) != len(c["options"]): why.append(loc+":n_opcoes")
                if not t["prompt"].strip() or any(not o.strip() for o in t["options"]): why.append(loc+":vazio")
                if c["explanation"] and not (t.get("explanation") or "").strip(): why.append(loc+":sem_expl")
                if n(c["prompt"]+" ".join(c["options"])) != n(t["prompt"]+" ".join(t["options"])): why.append(loc+":numeros")
                if t["prompt"].strip() == c["prompt"].strip() and len(c["prompt"])>40: why.append(loc+":igual_pt")
        rec = {"id": q["question_id"], "lote": os.path.basename(f), "status": q.get("review_status") or d.get("status"), "translations": q["translations"]}
        (rej if why else ok).append({**rec, "why": why} if why else rec)
out = "tool/content/translations/chatgpt_import"
json.dump(ok, open(out+"/aprovadas.json","w",encoding="utf-8"), ensure_ascii=False)
json.dump(rej, open(out+"/rejeitadas.json","w",encoding="utf-8"), ensure_ascii=False, indent=0)
from collections import Counter
res = {"aprovadas": len(ok), "rejeitadas": len(rej), "motivos": Counter(w.split(":")[-1] for r in rej for w in r["why"]),
       "status_aprovadas": Counter(r["status"] for r in ok)}
json.dump(res, open(out+"/resumo.json","w"), indent=1, default=dict); print(json.dumps(res, default=dict, indent=1))
