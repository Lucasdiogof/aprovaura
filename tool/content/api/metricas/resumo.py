#!/usr/bin/env python3
"""Resumo MEDIDO de consumo por fase (tokens de subagente informados pelo harness; não são custo em US$: assinatura = custo marginal 0).
Só agrega o que está em consumo_agentes.jsonl; não projeta. Rode: python resumo.py"""
import json, os, collections
d = collections.defaultdict(list)
for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "consumo_agentes.jsonl"), encoding="utf-8"):
    if l.strip():
        r = json.loads(l)
        if r.get("tokens_subagente"): d[r["fase"]].append(r)
print(f"{'fase':48} {'agentes':>7} {'questoes':>8} {'tokens':>9} {'tok/questao':>11}")
for f, rs in sorted(d.items()):
    q = sum(r["questoes"] for r in rs); t = sum(r["tokens_subagente"] for r in rs)
    print(f"{f:48} {len(rs):7d} {q:8d} {t:9d} {(t / q if q else t):11.0f}" + ("" if q else "  (baseline sem questoes: tokens/agente)"))
