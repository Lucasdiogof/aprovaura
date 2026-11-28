#!/usr/bin/env python3
"""Valida trilhas (zero tokens): tópicos únicos e existentes na matriz (quando há lista), pré-requisitos dentro da trilha, sem ciclos, ordem coerente, níveis válidos.
  python validar_trilhas.py <dir_trilhas>"""
import glob, json, os, sys
d = sys.argv[1]; cur = json.load(open(os.path.join(os.path.dirname(os.path.abspath(d)), "curriculum.json"), encoding="utf-8")); ex = cur.get("existentes", {}); erros = []
NIV = {"fundamental": 0, "intermediario": 1, "avancado": 2}
for f in sorted(glob.glob(os.path.join(d, "*.json"))):
    t = json.load(open(f, encoding="utf-8")); m = t["materia"]; et = t["etapas"]; tops = [e["topico"] for e in et]
    if len(set(tops)) != len(tops): erros.append(f"{m}: tópico repetido")
    if [e["ordem"] for e in et] != list(range(1, len(et) + 1)): erros.append(f"{m}: ordem não sequencial")
    mat = set(((ex.get(m) or {}).get("topicos")) or [])
    if mat and (set(tops) - mat or mat - set(tops)): erros.append(f"{m}: difere da matriz {sorted(set(tops) ^ mat)[:4]}")
    pos = {e["topico"]: e["ordem"] for e in et}
    for e in et:
        if e.get("nivel") not in NIV: erros.append(f"{m}:{e['topico']} nível inválido")
        for p in e.get("prerequisitos") or []:
            if p not in pos: erros.append(f"{m}:{e['topico']} pré-requisito fora da trilha {p}")
            elif pos[p] >= e["ordem"]: erros.append(f"{m}:{e['topico']} pré-requisito posterior/ciclo {p}")
            elif NIV[next(x["nivel"] for x in et if x["topico"] == p)] > NIV[e["nivel"]]: erros.append(f"{m}:{e['topico']} depende de etapa de nível maior")
        if not isinstance(e.get("estimativa_horas"), (int, float)) or e["estimativa_horas"] <= 0: erros.append(f"{m}:{e['topico']} sem estimativa_horas")
print("ok" if not erros else erros[:30], "| trilhas:", len(glob.glob(os.path.join(d, "*.json"))))
