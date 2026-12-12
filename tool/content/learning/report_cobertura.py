"""Gera docs/learning/COBERTURA.md a partir do seed recuperado e do catálogo (nós) — sem rede, sem banco."""
import json, os, collections
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(H, "out")
J = lambda p: json.load(open(os.path.join(OUT, p), encoding="utf-8"))
recs = J("theory_seed_recuperado.json"); cat = J("catalog_nodes_cache.json")
cat = cat if isinstance(cat, list) else cat.get("nodes", cat)
nodes = collections.Counter(n["subject"] for n in cat); cob = collections.defaultdict(set); st = collections.defaultdict(collections.Counter)
for r in recs:
    if r.get("catalog_node_id"): cob[r["subject"]].add(r["catalog_node_id"])
    st[r["subject"]][r["review_state"]] += 1
subs = sorted(nodes)
L = ["# Cobertura de teoria (seed recuperado)", "",
     f"{len(recs)} fichas; {sum(1 for s in subs if st[s])}/{len(subs)} matérias com alguma ficha; nós com ficha: {sum(len(v) for v in cob.values())}/{sum(nodes.values())}. "
     "Nenhuma ficha aprovada por humano ou publicada (D2: só `aprovada` publica).", "",
     "| matéria | nós | nós com ficha | fichas | revisada_ia | revisão humana pendente |", "|---|---|---|---|---|---|"]
for s in subs:
    L.append(f"| {s} | {nodes[s]} | {len(cob[s])} | {sum(st[s].values())} | {st[s]['revisada_ia']} | {st[s]['revisao_humana_pendente']} |")
L += ["", "Matérias sem ficha: " + (", ".join(s for s in subs if not st[s]) or "nenhuma")]
open(os.path.join(H, "..", "..", "..", "docs", "learning", "COBERTURA.md"), "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")
print(len(subs), "materias")
