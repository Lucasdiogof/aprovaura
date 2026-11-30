"""Plano da rodada 'defeitos2' (20261201): sobrescritos/subscritos pelo padrao_editorial. Só lê o backup JSONL; grava plano_sobrescritos.jsonl.
  python defeitos2_plano.py sobrescritos <dir_backup>
Formato de saída = editorial_aplicar (tabela/id/locale/antes/depois/regras_campo); aplicar: python defeitos2_aplicar.py <dir> <plano.jsonl> <lote>"""
import collections, json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pipeline"))
import padrao_editorial as P

NOVAS = {"unidade_expoente", "orbital_expoente", "expoente_circunflexo", "indice_sublinha", "ion_carga", "formula_subscrito", "sobrescrito_pontual"}

def sobrescritos(d):
    plano, viol, cont = [], [], collections.Counter()
    for l in open(os.path.join(d, "questions.jsonl"), encoding="utf-8"):
        q = json.loads(l)
        r = P.normalizar(q["prompt"], q["options"], q["explanation"], "pt-BR", q["id"])
        regs = {x[1] for x in r["regras"]}
        if not regs & NOVAS: continue
        antes = {"prompt": q["prompt"], "options": q["options"], "explanation": q["explanation"]}
        dep = {k: r[k] for k in antes}
        v = P.invariantes(antes, dep, pontual=bool(regs & {"sobrescrito_pontual"}))
        if v: viol.append((q["id"], v)); continue
        for g in regs & NOVAS: cont[g] += 1
        plano.append({"tabela": "questions", "id": q["id"], "locale": "pt-BR", "antes": antes, "depois": dep, "regras": sorted(regs),
                      "regras_campo": {c: sorted({x[1] for x in r["regras"] if x[0] == c}) for c in antes}})
    with open(os.path.join(d, "plano_sobrescritos.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for p in plano: f.write(json.dumps(p, ensure_ascii=False) + "\n")
    print("questões alteradas:", len(plano), "| violações:", viol, "|", dict(cont))

if __name__ == "__main__":
    if sys.argv[1] == "sobrescritos": sobrescritos(sys.argv[2])


# ---------------------------------------------------------------------------------------------------------- 2) citações truncadas na explicação
import re
def carregar(d, nome="questions_cur"):
    return [json.loads(l) for l in open(os.path.join(d, nome + ".jsonl"), encoding="utf-8")]

def item(q, dep, regras):
    antes = {"prompt": q["prompt"], "options": q["options"], "explanation": q["explanation"]}
    return {"tabela": "questions", "id": q["id"], "locale": "pt-BR", "antes": antes, "depois": {**antes, **dep}, "regras": regras,
            "regras_campo": {c: (regras if c in dep else []) for c in antes}}

def citacoes(d):
    """«texto truncado…» na explicação -> «alternativa completa» (a alternativa é achada pelo prefixo, tem de ser única)."""
    plano, falhas = [], []
    for q in carregar(d):
        e = q["explanation"] or ""
        def sub(m):
            c = [o for o in q["options"] if o.startswith(m.group(1).rstrip())]
            if len(c) != 1: falhas.append(q["id"]); return m.group(0)
            return "«" + c[0].rstrip().rstrip(".") + "»"
        n = re.sub(r"«([^»]*?)(?:…|\.\.\.)»", sub, e)
        if n != e: plano.append(item(q, {"explanation": n}, ["citacao_completa"]))
    with open(os.path.join(d, "plano_citacoes.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for p in plano: f.write(json.dumps(p, ensure_ascii=False) + "\n")
    print("explicações com citação truncada:", len(plano), "| falhas:", falhas)

if __name__ == "__main__" and sys.argv[1] == "citacoes": citacoes(sys.argv[2])
