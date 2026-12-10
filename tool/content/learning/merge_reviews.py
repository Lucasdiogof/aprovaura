"""Aplica as revisões por IA ao seed publicável e gera theory_seed_final.json.
Revisão por IA nunca vira 'aprovada'; 'reter' sai do seed."""
import json, glob, re, collections
seed = json.load(open("out/theory_seed_publicavel.json", encoding="utf-8"))
rev = {}
for f in glob.glob("review/out_*.json"):
    for r in json.load(open(f, encoding="utf-8")):
        rev[r["source_id"]] = r
META = re.compile(r"REVIS[ÃA]O HUMANA|revisão por IA|conferir antes de aprovar|WebFetch", re.I)
final, held, cnt = [], [], collections.Counter()
for s in seed:
    r = rev.get(s["source_id"])
    if not r:
        held.append((s["source_id"], "sem revisão")); continue
    cnt[r["decisao"]] += 1
    if r["decisao"] == "reter":
        held.append((s["source_id"], "; ".join(r.get("problemas", [])[:2]))); continue
    if r["decisao"] == "corrigir" and r.get("correcao"):
        c = r["correcao"]
        s["title"] = c.get("title", s["title"])
        s["body_md"] = c.get("body_md", s["body_md"])
        s["references"] = c.get("references", s["references"])
    for ref in s["references"]:
        if (ref.get("url") or "").startswith("http://"): ref["url"] = "https://" + ref["url"][7:]
    blob = s["title"] + s["body_md"] + json.dumps(s["references"], ensure_ascii=False)
    if META.search(blob):
        held.append((s["source_id"], "meta-texto remanescente")); continue
    s["review_state"] = "revisada_ia"
    s["review"]["ia_review_round2"] = {"decisao": r["decisao"], "problemas": r.get("problemas", []), "web": bool(r.get("fontes_consultadas"))}
    s["published"] = False
    final.append(s)
json.dump(final, open("out/theory_seed_final.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(cnt, "final", len(final), "retidas", held)
