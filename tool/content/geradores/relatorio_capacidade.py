#!/usr/bin/env python3
"""Relatório de capacidade por família geradora (zero tokens). Gera docs/content/CAPACIDADE_FAMILIAS.md.
  python relatorio_capacidade.py [saida.md]
Medidas: modelos de enunciado (esqueletos com números mascarados), enunciados distintos em 2000 sementes (capacidade estimada),
produzidas por lote, aproveitadas (estado vivo, não rejeitada por duplicidade), taxa de quase-duplicidade, dificuldades, capacidade restante
(= distintos estimados − aproveitadas) e classe: esgotada (<10 restantes), parcial (10–100), expansivel (>100)."""
import collections, json, os, random, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, "..", "pipeline"))
import gerador as G, canonica  # noqa: E402

N = 2000
rows = canonica.carregar(); prod = collections.Counter(); apro = collections.Counter(); dup = collections.Counter()
for q in rows.values():
    f = next((t[8:] for t in q.get("tags", []) if t.startswith("gerador:")), None)
    if not f: continue
    prod[f] += 1; mot = " ".join(map(str, q.get("motivos") or []))
    if q["estado"] == "rejeitada" and "deduplicacao" in mot: dup[f] += 1
    elif q["estado"] in ("publicavel", "revisao_especializada_pendente", "aprovada_validacao_automatizada", "aguardando_revisao", "em_revisao"): apro[f] += 1
reg = json.load(open(os.path.join(HERE, "certificacao.json"), encoding="utf-8"))
L = ["# Capacidade por família geradora (gerado por `tool/content/geradores/relatorio_capacidade.py`)", "",
     f"Capacidade = enunciados distintos em {N} sementes (limite inferior). Aproveitadas = questões vivas da família (inclui as que aguardam gate). Quase-duplicidade = rejeitadas pelo dedupe ÷ produzidas.", "",
     "| família | matéria | tópico | cert. | modelos | distintos/2000 | produzidas | aproveitadas | quase-dup | dificuldades | restante | classe |", "|---|---|---|---|---|---|---|---|---|---|---|---|"]
cls = collections.Counter(); linhas = []
for nome, (mat, top, cats, fn) in G.FAMILIAS.items():
    vis = set(); mod = set(); dif = collections.Counter()
    for s in range(N):
        try: q = G.montar(nome, random.Random(s), s % 4)
        except Exception: continue
        vis.add(q["enunciado"]); mod.add(re.sub(r"[\d.,]+", "#", q["enunciado"])[:90]); dif[q.get("dificuldade")] += 1
    rest = max(len(vis) - apro[nome], 0); c = "esgotada" if rest < 10 else "parcial" if rest <= 100 else "expansivel"; cls[c] += 1
    td = prod[nome] and f"{dup[nome] * 100 // prod[nome]}%" or "—"
    linhas.append((c, nome, f"| {nome} | {mat} | {top.split('.', 1)[-1]} | {'sim' if (reg.get(nome) or {}).get('status') == 'certificada' else 'não'} | {len(mod)} | {len(vis)} | {prod[nome]} | {apro[nome]} | {td} | {'/'.join(sorted(k for k in dif if k))} | {rest} | {c} |"))
for _, _, l in sorted(linhas, key=lambda x: ({"esgotada": 0, "parcial": 1, "expansivel": 2}[x[0]], x[1])): L.append(l)
L += ["", f"Famílias: **{len(G.FAMILIAS)}** · classes: {dict(cls)}", "",
      "`modelos` conta esqueletos de enunciado distintos (números mascarados): é um limite inferior de abordagens pedagógicas, não substitui a leitura da família. Uma abordagem nova exige raciocínio próprio, não só faixa numérica."]
open(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "..", "docs", "content", "CAPACIDADE_FAMILIAS.md"), "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")
print(len(G.FAMILIAS), dict(cls))
