#!/usr/bin/env python3
"""Relatório operacional (zero tokens): estados por lote INCLUINDO desatualizada/bloqueado_infra (fora da contagem canônica, mas identificáveis),
desatualizadas por família/motivo e conciliação nominal das famílias por situação de certificação. Gera docs/content/RELATORIO_OPERACIONAL.md."""
import collections, glob, json, os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D); sys.path.insert(0, os.path.join(D, "..", "geradores"))
import certificar as C, gerador as G  # noqa: E402

lotes = sorted(glob.glob(os.path.join(D, "..", "batches", "lote-*", "estado", "questoes.jsonl")))
por_lote = {}; desat = collections.Counter(); motivos = {}
for p in lotes:
    l = p.split(os.sep)[-3]; c = collections.Counter()
    for ln in open(p, encoding="utf-8"):
        if not ln.strip(): continue
        q = json.loads(ln); c[q["estado"]] += 1
        if q["estado"] == "desatualizada":
            f = next((t[8:] for t in q.get("tags", []) if t.startswith("gerador:")), "(sem gerador)"); h = q.get("historico") or [{}]
            desat[(l, f)] += 1; motivos[(l, f)] = f"{h[-1].get('etapa','?')}:{h[-1].get('motivo','?')}"
    por_lote[l] = c
estados = sorted({e for c in por_lote.values() for e in c})
S = ["# Relatório operacional do pipeline (gerado por `pipeline/relatorio_operacional.py`)", "",
     "Inclui estados fora da contagem canônica (`desatualizada`, `bloqueado_infra`), que continuam identificáveis aqui.", "",
     "| lote | " + " | ".join(estados) + " |", "|---|" + "---|" * len(estados)]
for l, c in por_lote.items(): S.append(f"| {l} | " + " | ".join(str(c.get(e, 0)) for e in estados) + " |")
S += ["", f"Total desatualizadas: **{sum(desat.values())}** · bloqueado_infra: **{sum(c.get('bloqueado_infra', 0) for c in por_lote.values())}**", "", "## Desatualizadas por família (retiradas por alteração da família; regenerar com a família certificada)", "",
      "| lote | família | questões | motivo |", "|---|---|---|---|"]
for (l, f), n in sorted(desat.items()): S.append(f"| {l} | {f} | {n} | {motivos[(l, f)]} |")
reg = json.load(open(os.path.join(D, "..", "geradores", "certificacao.json"), encoding="utf-8")); grupos = collections.defaultdict(list)
for n in G.FAMILIAS:
    if C.certificada(n, reg): grupos["certificada (hash válido)"].append(n)
    else: grupos[f"sem certificação válida — {(reg.get(n) or {}).get('status', 'nao_registrada')}"].append(n)
S += ["", f"## Conciliação nominal das famílias ({len(G.FAMILIAS)})", ""]
for g, ns in sorted(grupos.items()): S.append(f"- **{g}: {len(ns)}**" + ("" if g.startswith("certificada") else " → " + ", ".join(sorted(ns))))
out = os.path.join(D, "..", "..", "..", "docs", "content", "RELATORIO_OPERACIONAL.md")
open(out, "w", encoding="utf-8", newline="\n").write("\n".join(S) + "\n"); print(sum(desat.values()), {g: len(n) for g, n in grupos.items()})
