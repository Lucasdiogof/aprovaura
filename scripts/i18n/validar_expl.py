"""Valida retraducao de explicacoes. Uso: validar_expl.py E00N [en|es ...]  (le E00N.src.json e E00N.<loc>.json = {id:{"explanation":...}})"""
import sys, json, re, os
base = os.path.join("docs","content","i18n_lotes",sys.argv[1]); locs = sys.argv[2:] or ["en","es"]
src = json.load(open(base+".src.json",encoding="utf-8"))
_mil = lambda s: re.sub(r"\b([1-9]\d{0,2})[.,\s ](\d{3})\b", r"\1\2", s)
n = lambda s: sorted(x.replace(",",".") for x in re.findall(r"\d+(?:[.,]\d+)?", _mil(s)))
bad = 0
for loc in locs:
    tr = json.load(open(f"{base}.{loc}.json",encoding="utf-8"))
    for r in src:
        t = tr.get(r["id"]); errs = []
        if t is None or not (t.get("explanation") or "").strip(): print(loc, r["id"], "AUSENTE"); bad += 1; continue
        e, p = t["explanation"], r["explanation"]
        if n(p) != n(e): errs.append("numeros")
        if p.count("«") != e.count("«") or p.count("»") != e.count("»"): errs.append("aspas_«»")
        if not 0.3 < len(e)/len(p) < 3.5: errs.append("tamanho")
        if errs: print(loc, r["id"], errs); bad += 1
print("problemas:", bad)
