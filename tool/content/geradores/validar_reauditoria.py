#!/usr/bin/env python3
"""Valida saída de revisor com evidência: python validar_reauditoria.py <entrada.jsonl> <saida.jsonl>
Checa ids completos, minha_resposta==gabarito nos aprovados, calculo específico (não vazio, não repetido), parecer válido."""
import json, sys
L = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
ent = {r["id"]: r for r in L(sys.argv[1])}; sai = L(sys.argv[2]); ids = [r["id"] for r in sai]
erros = []
if set(ids) != set(ent) or len(ids) != len(set(ids)): erros.append(f"ids: faltam {sorted(set(ent)-set(ids))[:5]} sobram {sorted(set(ids)-set(ent))[:5]}")
calc = [r.get("calculo", "") for r in sai]
if len(set(calc)) < len(calc) * 0.95: erros.append("calculos repetidos")
for r in sai:
    e = ent.get(r["id"])
    if not e: continue
    if len(r.get("calculo", "")) < 8: erros.append(f"{r['id']} calculo curto")
    if r.get("parecer") not in ("aprovado", "ajustar"): erros.append(f"{r['id']} parecer invalido")
    if r["parecer"] == "aprovado" and r.get("minha_resposta") != e.get("gabarito"): erros.append(f"{r['id']} resposta!=gabarito")
print("ok" if not erros else erros, "| aprovado", sum(r["parecer"] == "aprovado" for r in sai), "ajustar", [r["id"] for r in sai if r["parecer"] == "ajustar"])
