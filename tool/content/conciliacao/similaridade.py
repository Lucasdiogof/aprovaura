r"""Varredura de similaridade (MinHash/LSH + Jaccard exato) no acervo de producao (questions; todo o staging remoto ja esta promovido) e opcionalmente no pool local nao promovido.
Nunca escreve no banco. Saida: C:\dev\aura-backups\20261201_conciliacao\pares_similares.json (+ resumo no stdout).
  python similaridade.py [--local]"""
import collections, hashlib, json, os, re, sys, unicodedata
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(AQUI, ".."))
sys.path[:0] = [os.path.join(C, "lib")]
from prodread import select
OUT = r"C:\dev\aura-backups\20261201_conciliacao"
NUM = re.compile(r"\d+(?:[.,]\d+)?")


def norm(s):
    s = unicodedata.normalize("NFKD", s or "").encode("ascii", "ignore").decode().lower()  # NFKD ja converte o expoente em digito
    s = re.sub(r"([-+*/=<>^%])", lambda m: " " + m.group(1) + " ", s)  # operadores sao tokens (a+b != a-b)
    return re.sub(r"[^a-z0-9.,+*/=<>^% -]+", " ", s).replace(",", ".").strip()


def toks(s): return re.sub(r"(?<=\d)\.(?!\d)|(?<!\d)\.", " ", norm(s)).split()


def shingles(t, n=3): return {" ".join(t[i:i + n]) for i in range(max(1, len(t) - n + 1))} if t else set()


def jac(a, b): return len(a & b) / len(a | b) if a and b else 0.0


def carregar():
    rows = select("select q.id::text id, q.prompt, q.options, q.correct_index ci, q.catalog_node_id::text node, n.subject, n.title, coalesce(p.origin,'legado') origem, coalesce(p.review_state,'vigente') rs, (select s.source_key from content_question_staging s where s.promoted_question_id=q.id limit 1) sk, "
                  "(select count(*) from user_question_progress u where u.question_id=q.id) prog, (select count(*) from user_question_favorites f where f.question_id=q.id) fav "
                  "from questions q join catalog_nodes n on n.id=q.catalog_node_id left join question_provenance p on p.question_id=q.id")
    for r in rows: r["src"] = "prod"
    if "--local" in sys.argv:
        sys.path[:0] = [os.path.join(C, "pipeline")]
        import canonica
        have = {r["prompt"] for r in rows}
        for q in canonica.carregar().values():
            if q.get("enunciado") and q["enunciado"] not in have and q["estado"] in ("publicavel", "revisao_especializada_pendente", "aprovada_validacao_automatizada"):
                rows.append({"id": "local:" + q["id"], "prompt": q["enunciado"], "options": q["alternativas"], "ci": int(q["gabarito"]), "node": None, "subject": q["materia"], "title": q.get("topico"),
                             "origem": q.get("origem"), "rs": q["estado"], "prog": 0, "fav": 0, "src": "local"})
    return rows


def pares(rows, thr=0.6, H=128, B=32):
    rng = np.random.RandomState(7); a = rng.randint(1, 2**31 - 1, H, dtype=np.int64); b = rng.randint(0, 2**31 - 1, H, dtype=np.int64); P = 2**31 - 1
    for r in rows:
        r["tp"] = toks(r["prompt"]); r["sp"] = shingles(r["tp"]); r["sf"] = shingles(r["tp"] + [x for o in r["options"] for x in toks(o)])
        hs = np.array([int(hashlib.md5(s.encode()).hexdigest()[:8], 16) for s in r["sp"]] or [0], dtype=np.int64)
        r["sig"] = ((hs[None, :] * a[:, None] + b[:, None]) % P).min(axis=1)
    R = H // B; bk = collections.defaultdict(list)
    for i, r in enumerate(rows):
        for k in range(B): bk[(k, tuple(r["sig"][k * R:(k + 1) * R]))].append(i)
    cand = set()
    for ids in bk.values():
        if 1 < len(ids) <= 60:
            for x in range(len(ids)):
                for y in range(x + 1, len(ids)): cand.add((ids[x], ids[y]))
    out = []
    for i, j in cand:
        A, Bq = rows[i], rows[j]
        jp, jf = jac(A["sp"], Bq["sp"]), jac(A["sf"], Bq["sf"])
        if max(jp, jf) >= thr: out.append((i, j, jp, jf))
    return out


def classificar(A, B, jp, jf):
    nA, nB = NUM.findall(norm(A["prompt"])), NUM.findall(norm(B["prompt"]))
    ns = lambda r: collections.Counter(t for t in re.findall(r"\d+(?:\.\d+)?|[+\-*/=<>^%]", norm(r["prompt"] + " " + " ".join(r["options"]))))
    oA, oB = [norm(o) for o in A["options"]], [norm(o) for o in B["options"]]
    oset = jac(set(oA), set(oB)); corr = norm(A["options"][A["ci"]]) == norm(B["options"][B["ci"]])
    nOA, nOB = sorted(NUM.findall(" ".join(oA))), sorted(NUM.findall(" ".join(oB)))
    mesmos_num = ns(A) == ns(B)
    skel = lambda r: re.sub(r"\d+(?:\.\d+)?", "#", " ".join(r["tp"]))
    d = dict(jp=round(jp, 3), jf=round(jf, 3), opcoes_iguais=round(oset, 2), mesma_correta=corr, mesmos_numeros=mesmos_num, esqueleto_igual=skel(A) == skel(B))
    if jp >= 0.9 and mesmos_num and oset >= 0.75 and corr: d["classe"] = "duplicata_quase_exata"
    elif not mesmos_num and (nA != nB or nOA != nOB) and (skel(A) == skel(B) or jp >= 0.6) and (nA or nOA): d["classe"] = "variacao_parametros"
    elif mesmos_num and jf >= 0.75 and corr: d["classe"] = "mesmo_conceito_reformulado"
    else: d["classe"] = "similaridade_lexical_sem_equivalencia"
    return d


if __name__ == "__main__":
    rows = carregar(); print(len(rows), "questoes"); ps = pares(rows); print(len(ps), "pares >=0.6")
    res = []
    for i, j, jp, jf in ps:
        A, B = rows[i], rows[j]; d = classificar(A, B, jp, jf)
        res.append({"a": A["id"], "b": B["id"], "materia": A["subject"], "materia_b": B["subject"], "topico_a": A["title"], "topico_b": B["title"], "mesmo_no": A["node"] == B["node"],
                    "origem_a": A["origem"], "origem_b": B["origem"], "prog_a": A["prog"], "prog_b": B["prog"], "fav_a": A["fav"], "fav_b": B["fav"], "rs_a": A["rs"], "rs_b": B["rs"],
                    "sk_a": A.get("sk"), "sk_b": B.get("sk"), "prompt_a": A["prompt"], "prompt_b": B["prompt"], "opts_a": A["options"], "opts_b": B["options"], "ci_a": A["ci"], "ci_b": B["ci"], **d})
    res.sort(key=lambda r: (r["classe"], -r["jf"]))
    os.makedirs(OUT, exist_ok=True); json.dump(res, open(os.path.join(OUT, "pares_similares" + ("_local" if "--local" in sys.argv else "") + ".json"), "w", encoding="utf-8"), ensure_ascii=False, indent=0)
    print(collections.Counter(r["classe"] for r in res)); print("entre lotes/materias diferentes:", sum(r["materia"] != r["materia_b"] for r in res))
