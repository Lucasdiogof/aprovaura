#!/usr/bin/env python3
"""Gera docs/content/GERADORES_FAMILIAS.md: famílias, estado de certificação e capacidade (enunciados distintos em 300 sementes). Zero tokens."""
import json, os, random, sys, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerador as G
cert = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "certificacao.json"), encoding="utf-8"))
cert = cert.get("familias", cert)
L = ["# Geradores determinísticos: famílias, certificação e capacidade", "", "Gerado por `tool/content/geradores/gerar_doc_familias.py`. Capacidade = enunciados distintos em 300 sementes (limite inferior). Certificada = revisão pedagógica independente por IA + conferência computacional; NÃO é revisão humana.", "",
     "| família | matéria | tópico | estado | capacidade (300 sem.) |", "|---|---|---|---|---|"]
est = collections.Counter(); tot = 0
for nome, (mat, top, cats, fn) in sorted(G.FAMILIAS.items(), key=lambda kv: (kv[1][0], kv[0])):
    v = set()
    for s in range(300):
        try: v.add(G.montar(nome, random.Random(s), s % 4)["enunciado"])
        except Exception: pass
    e = (cert.get(nome) or {}).get("status", "nao_registrada"); est[e] += 1; tot += len(v)
    L.append(f"| {nome} | {mat} | {top} | {e} | {len(v)} |")
L += ["", f"Famílias: **{len(G.FAMILIAS)}** · por estado: {dict(est)} · capacidade somada (300 sem.): {tot}", ""]
open(sys.argv[1] if len(sys.argv) > 1 else "GERADORES_FAMILIAS.md", "w", encoding="utf-8", newline="\n").write("\n".join(L))
print(len(G.FAMILIAS), dict(est), tot)
