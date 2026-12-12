"""Aplica a verificação bibliográfica (review/refs_out_*.json) ao seed final.
ok -> mantém; corrigir -> usa a correção verificada; remover/nao_verificavel -> sai.
Ficha sem nenhuma referência válida sai do seed (fica retida)."""
import json, glob, collections
SEED = "out/theory_seed_final.json"
seed = json.load(open(SEED, encoding="utf-8"))
res = {}
for f in glob.glob("review/refs_out_*.json"):
    for r in json.load(open(f, encoding="utf-8")): res[r["source_id"]] = r
out, held, cnt = [], [], collections.Counter()
for s in seed:
    r = res.get(s["source_id"])
    if not r:
        held.append((s["source_id"], "sem verificação bibliográfica")); continue
    refs = []
    for x in r["referencias"]:
        cnt[x["veredito"]] += 1
        if x["veredito"] == "ok":
            refs.append({"source": x["source"], "citation": x["citation"], "url": x.get("url_final") or x.get("url_original")})
        elif x["veredito"] == "corrigir" and x.get("correcao"):
            c = x["correcao"]; refs.append({"source": c["source"], "citation": c["citation"], "url": c.get("url")})
    refs = [{k: v for k, v in x.items() if v} for x in refs]
    if not r.get("ficha_ok") or not refs:
        held.append((s["source_id"], "sem referência verificada" + (" (ficha_ok=false)" if not r.get("ficha_ok") else ""))); continue
    for x in refs:
        if x.get("url", "").startswith("http://"): x["url"] = "https://" + x["url"][7:]
    s["references"] = refs
    s["review"]["refs_verified_by"] = "ia_com_web"
    out.append(s)
json.dump(out, open(SEED, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
json.dump(held, open("out/retidas_referencias.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(dict(cnt), "final", len(out), "retidas", len(held)); [print(h) for h in held]
