"""Dry-run editorial: lê o backup JSONL (questions, question_translations, content_question_staging) e gera plano de mudanças + estatísticas.
Uso: python editorial_dryrun.py <dir_backup>   -> <dir>/plano.jsonl (question_id|id, tabela, locale, campo, antes, depois, regras) e imprime contagens."""
import collections, json, os, sys, random
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pipeline"))
import padrao_editorial as P

def L(d, n): return [json.loads(l) for l in open(os.path.join(d, n + ".jsonl"), encoding="utf-8")]

def main(d):
    plano, viol = [], []; por_regra = collections.Counter(); por_regra_q = collections.Counter(); tot = collections.Counter()
    def proc(tabela, key, loc, ident, p, o, e):
        tot[(tabela, loc)] += 1
        r = P.normalizar(p, o, e, loc, ident if tabela == "questions" else "")
        antes = {"prompt": p, "options": o, "explanation": e}; dep = {k: r[k] for k in antes}
        if dep == antes: return
        pont = any(x[1] == "ortografia_pontual" for x in r["regras"])
        v = P.invariantes(antes, dep, pontual=pont)
        if v: viol.append((tabela, ident, loc, v, antes, dep)); return
        regs = sorted({x[1] for x in r["regras"]})
        for x in r["regras"]: por_regra[(tabela, loc, x[1])] += 1
        for g in regs: por_regra_q[(tabela, loc, g)] += 1
        plano.append({"tabela": tabela, "id": ident, "locale": loc, "antes": antes, "depois": dep, "regras": regs, "regras_campo": {c: sorted({x[1] for x in r["regras"] if x[0] == c}) for c in ("prompt", "options", "explanation")}})
    for x in L(d, "questions"): proc("questions", "id", "pt-BR", x["id"], x["prompt"], x["options"], x["explanation"])
    for x in L(d, "question_translations"): proc("question_translations", "question_id", x["locale"], x["question_id"], x["prompt"], x["options"], x["explanation"])
    for x in L(d, "content_question_staging"): proc("content_question_staging", "id", x["locale"], x["id"], x["prompt"], x["options"], x["explanation"])
    with open(os.path.join(d, "plano.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for r in plano: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    with open(os.path.join(d, "violacoes.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for r in viol: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    print("linhas por tabela/locale", dict(tot)); print("mudanças planejadas:", len(plano), "| violações de invariante (bloqueadas):", len(viol))
    for k, v in sorted(por_regra_q.items()): print(k, "questões:", v, "ocorrências:", por_regra[k])
    random.seed(7); amostra = random.sample(plano, min(25, len(plano)))
    with open(os.path.join(d, "amostra_diff.txt"), "w", encoding="utf-8") as f:
        for r in amostra:
            f.write(f"## {r['tabela']} {r['id']} {r['locale']} {r['regras']}\n")
            for c in ("prompt", "options", "explanation"):
                if r["antes"][c] != r["depois"][c]: f.write(f"- {c}: {r['antes'][c]!r}\n+ {c}: {r['depois'][c]!r}\n")
if __name__ == "__main__": main(sys.argv[1])
