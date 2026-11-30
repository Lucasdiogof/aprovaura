"""Segunda varredura (semantica leve, sem API): TF-IDF (uni+bigramas) do enunciado + alternativa correta, cosseno entre questoes da MESMA materia.
Pega reformulacoes que o MinHash de 3-gramas nao pega (mesmo conceito, redacao diferente). Nao escreve no banco.
  python semantica.py [limiar=0.80]  ->  C:\\dev\\aura-backups\\20261201_conciliacao\\pares_semanticos.json"""
import collections, json, math, os, sys
import numpy as np
from scipy import sparse
sys.path[:0] = [os.path.dirname(os.path.abspath(__file__))]
import similaridade as S

thr = float(sys.argv[1]) if len(sys.argv) > 1 else 0.80
rows = S.carregar(); print(len(rows), "questoes")
docs = []
for r in rows:
    t = S.toks(r["prompt"] + " " + r["options"][r["ci"]]); docs.append(t + [a + "_" + b for a, b in zip(t, t[1:])])
df = collections.Counter(w for d in docs for w in set(d)); vocab = {w: i for i, w in enumerate(w for w, c in df.items() if c >= 2)}
N = len(docs); ind, ptr, dat = [], [0], []
for d in docs:
    c = collections.Counter(w for w in d if w in vocab)
    v = {vocab[w]: (1 + math.log(n)) * math.log(N / df[w]) for w, n in c.items()}
    nrm = math.sqrt(sum(x * x for x in v.values())) or 1.0
    for k, x in v.items(): ind.append(k); dat.append(x / nrm)
    ptr.append(len(ind))
M = sparse.csr_matrix((dat, ind, ptr), shape=(N, len(vocab)))
por = collections.defaultdict(list)
for i, r in enumerate(rows): por[r["subject"]].append(i)
res = []
for mat, idx in por.items():
    sub = M[idx]
    for a in range(0, len(idx), 1500):
        sim = (sub[a:a + 1500] @ sub.T).tocoo()
        for x, y, v in zip(sim.row, sim.col, sim.data):
            if v >= thr and idx[a + x] < idx[y]: res.append((idx[a + x], idx[y], float(v)))
print(len(res), "pares com cosseno >=", thr)
out = []
for i, j, v in res:
    A, B = rows[i], rows[j]
    A["tp"] = S.toks(A["prompt"]); B["tp"] = S.toks(B["prompt"])
    A["sp"] = S.shingles(A["tp"]); B["sp"] = S.shingles(B["tp"])
    A["sf"] = S.shingles(A["tp"] + [x for o in A["options"] for x in S.toks(o)]); B["sf"] = S.shingles(B["tp"] + [x for o in B["options"] for x in S.toks(o)])
    jp, jf = S.jac(A["sp"], B["sp"]), S.jac(A["sf"], B["sf"]); d = S.classificar(A, B, jp, jf)
    out.append({"a": A["id"], "b": B["id"], "sk_a": A.get("sk"), "sk_b": B.get("sk"), "materia": A["subject"], "topico_a": A["title"], "topico_b": B["title"], "mesmo_no": A["node"] == B["node"], "cos": round(v, 3),
                "prog_a": A["prog"], "prog_b": B["prog"], "fav_a": A["fav"], "fav_b": B["fav"], "prompt_a": A["prompt"], "prompt_b": B["prompt"], "opts_a": A["options"], "opts_b": B["options"], "ci_a": A["ci"], "ci_b": B["ci"], **d})
out.sort(key=lambda r: -r["cos"])
json.dump(out, open(os.path.join(S.OUT, "pares_semanticos.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=0)
print(collections.Counter(r["classe"] for r in out))
