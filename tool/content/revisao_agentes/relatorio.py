"""Gera docs/content/REVISAO_AGENTES_<data>.md (tabelas) a partir do registro e da promoção. python relatorio.py"""
import json, collections, glob, os, datetime
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
ST = os.path.join(C, "state", "revisao_agentes")
reg = [json.loads(l) for l in open(os.path.join(C, "registro", "revisao_agentes.jsonl"), encoding="utf-8") if l.strip()]
fila = {}
for p in glob.glob(os.path.join(ST, "fila", "*.jsonl")):
    n = os.path.basename(p)[0]
    for l in open(p, encoding="utf-8"): fila[json.loads(l)["id"]] = n
pp = os.path.join(ST, "promocao.json")
promo = {q["id"] for q in json.load(open(pp, encoding="utf-8"))["itens"]} if os.path.exists(pp) else set()
cl = ["aprovada", "corrigida_aprovada", "reescrita", "revisao_humana", "rejeitada"]
tot = collections.Counter(r["classificacao"] for r in reg); fl = collections.defaultdict(collections.Counter); mat = collections.defaultdict(collections.Counter); mot = collections.Counter()
for r in reg:
    fl[fila[r["id"]]][r["classificacao"]] += 1; mat[r["materia"]][r["classificacao"]] += 1
    if r["id"] in promo: mat[r["materia"]]["promovida"] += 1
    if r["classificacao"] in ("reescrita", "revisao_humana", "rejeitada"):
        m = r["motivos"][0]
        k = ("distratores fracos (R2): reescrever distratores" if m.startswith("distratores_fracos") else "duplicata conceitual de outra questão (R1)" if "duplicata" in m.lower() else
             "divergência R1 x R2/R3 (resposta cega, vigência)" if "diverg" in m else "checagem automática de forma" if m.startswith("checagem") else
             "sem fonte local: norma, doutrina, obra ou dado não verificável" if r["classificacao"] == "revisao_humana" else m[:60])
        mot[(r["classificacao"], k)] += 1
nm = {"A": "A: 896 pendentes de revisão humana", "B": "B: 483 bloqueadas", "C": "C: lote-0022 (56 elegíveis)"}
L = ["# Revisão por agentes: contagens (gerado por `tool/content/revisao_agentes/relatorio.py`)", "", "| Fila | Total | " + " | ".join(cl) + " |", "|---|---|" + "---|" * 5]
for f in "ABC": L.append(f"| {nm[f]} | {sum(fl[f].values())} | " + " | ".join(str(fl[f][c]) for c in cl) + " |")
L.append(f"| **Total** | **{len(reg)}** | " + " | ".join(f"**{tot[c]}**" for c in cl) + " |")
L += ["", "## Por matéria (aprovadas = aprovada + corrigida_aprovada)", "", "| Matéria | Revisadas | Aprovadas | Promovidas | Reescrita | Rev. humana | Rejeitada |", "|---|---|---|---|---|---|---|"]
for m, v in sorted(mat.items()): L.append(f"| {m} | {sum(v[c] for c in cl)} | {v['aprovada'] + v['corrigida_aprovada']} | {v['promovida']} | {v['reescrita']} | {v['revisao_humana']} | {v['rejeitada']} |")
L += ["", "## Não aprovadas: por quê", "", "| Classe | Motivo | n |", "|---|---|---|"] + [f"| {c} | {k} | {n} |" for (c, k), n in sorted(mot.items(), key=lambda x: -x[1])]
out = os.path.join(C, "..", "..", "docs", "content", "REVISAO_AGENTES_TABELAS.md")
open(out, "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n"); print(tot, len(promo)); print("\n".join(L[-12:]))
