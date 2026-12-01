"""Valida traducoes de um lote. Uso: validar_lote.py NOME  (le NOME.src.json, NOME.en.json, NOME.es.json)
Formato .en/.es.json: {id: {"prompt":..., "options":[...], "explanation": opcional}} ou {id:{"nao_traduzir":"motivo"}}"""
import sys, json, re, os
sys.path.insert(0, os.path.dirname(__file__))
from _norm import norm
base = os.path.join("docs","content","i18n_lotes",sys.argv[1])
src = json.load(open(base+".src.json",encoding="utf-8"))
_mil = lambda s: re.sub(r"\b([1-9]\d{0,2})[.,\s ](\d{3})\b", r"\1\2", s)  # 5 040 = 5.040 = 5,040
nums = lambda s: sorted(re.findall(r"\d+(?:[.,]\d+)?", _mil(s)))
bad = 0
for loc in ("en","es"):
    tr = json.load(open(f"{base}.{loc}.json",encoding="utf-8"))
    for r in src:
        t = tr.get(r["id"])
        if t is None: print(loc,r["id"],"AUSENTE"); bad+=1; continue
        if "nao_traduzir" in t: continue
        errs=[]
        if len(t["options"])!=len(r["options"]): errs.append("n_opcoes")
        if not t["prompt"].strip() or any(not o.strip() for o in t["options"]): errs.append("vazio")
        pt_all = r["prompt"]+" "+" ".join(r["options"]); tr_all = t["prompt"]+" "+" ".join(t["options"])
        # numeros: comparar ignorando separador decimal
        n = norm
        if n(pt_all)!=n(tr_all): errs.append("numeros")
        for o,p in zip(t["options"],r["options"]):
            if not 0.3 < (len(o)+1)/(len(p)+1) < 3.5: errs.append("tamanho_opcao"); break
        if not 0.3 < len(t["prompt"])/max(1,len(r["prompt"])) < 3.5: errs.append("tamanho_prompt")
        if r.get("explanation"):
            e = t.get("explanation") or ""
            if not e.strip(): errs.append("sem_explicacao")
            else:
                if n(r["explanation"])!=n(e): errs.append("numeros_explicacao")
                if not 0.3 < len(e)/len(r["explanation"]) < 3.5: errs.append("tamanho_explicacao")
        if errs: print(loc,r["id"],errs); bad+=1
print("problemas:",bad)
