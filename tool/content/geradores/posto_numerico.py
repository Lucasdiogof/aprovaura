#!/usr/bin/env python3
"""Pista de ordenação numérica (zero tokens): posto da correta entre as 4 alternativas ordenadas por valor (0=menor..3=maior), em N sementes.
  python posto_numerico.py <familia ...|--todas|--novas> [--n 300]
Posto fixo ou quase fixo é pista que o embaralhamento NÃO remove (ex.: 'a correta é sempre o menor valor'). Reprova se algum posto concentra >55% dos casos
ou se menos de 3 postos tiverem >=8%. Código de saída 1 se alguma família reprovar."""
import collections, os, random, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerador as G
NUM = re.compile(r"-?\d{1,3}(?:\.\d{3})*(?:,\d+)?|-?\d+(?:,\d+)?")


def posto(nome, n=300):
    c = collections.Counter()
    for s in range(n):
        q = G.montar(nome, random.Random(s), None); m = [NUM.search(a) for a in q["alternativas"]]
        if None in m: continue
        v = [float(x.group(0).replace(".", "").replace(",", ".")) for x in m]; c[sorted(v).index(v[q["gabarito"]])] += 1
    return [c[i] for i in range(4)]


def main(a):
    n = int(a[a.index("--n") + 1]) if "--n" in a else 300
    if "--todas" in a: nomes = list(G.FAMILIAS)
    elif "--novas" in a: nomes = [k for k in G.FAMILIAS if k in sum([list(getattr(__import__(f"familias_v{i}"), f"FAMILIAS_V{i}")) for i in (12, 13, 14, 15, 16) if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), f"familias_v{i}.py"))], [])]
    else: nomes = [x for x in a if not x.startswith("--") and not x.isdigit()]
    ruim = 0; res = {}
    for k in nomes:
        c = posto(k, n); e = n / 4; chi = sum((x - e) ** 2 / e for x in c); ok = max(c) <= 0.55 * n and sum(1 for x in c if x >= 0.08 * n) >= 3; ruim += not ok; res[k] = {"posto": c, "ok": ok}
        print(("OK     " if ok else "FIXO   ") + f"{k:38} menor-maior {c} chi2={chi:.0f}")
    if "--salvar" in a:
        import json; json.dump({"n": n, "total": len(nomes), "previsiveis": ruim, "familias": res}, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "state", "posto_numerico.json"), "w", encoding="utf-8"), indent=1)
    print(f"{ruim} de {len(nomes)} com posto previsível"); sys.exit(1 if ruim else 0)


if __name__ == "__main__": main(sys.argv[1:])
