"""Amostra da rodada 2 (3 por matéria) -> docs/content/AMOSTRA_REVISAO_AGENTES_R2.md, com correspondência de letras antes/depois do embaralhamento."""
import collections, hashlib, json, os
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
jl = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
promo = json.load(open(os.path.join(C, "state", "revisao_agentes_r2", "promocao.json"), encoding="utf-8"))["itens"]
reg = {r["id"]: r for r in jl(os.path.join(C, "registro", "revisao_agentes_r2.jsonl"))}
L = "ABCDE"; por = collections.defaultdict(list)
for q in promo: por[q["materia"]].append(q)
out = ["# Amostra da rodada 2 de revisão por agentes (01/12/2026)", "",
       f"{sum(map(len, por.values()))} questões promovidas (lote `acervo-20261201-r006`, protocolo `revisao-agentes-v2`, `revisor_tipo = agente_ia`). 3 por matéria, texto FINAL publicado. "
       "Os pareceres citam as letras da ordem revisada (ANTES do embaralhamento); a tabela de cada item converte para as letras finais.", ""]
for mat in sorted(por):
    out += [f"## {mat} ({len(por[mat])})", ""]
    for q in sorted(por[mat], key=lambda q: hashlib.md5(q["id"].encode()).hexdigest())[:3]:
        r = reg[q["id"]]; rv = {x["papel"]: x for x in r["revisores"]}; n = len(q["alternativas"])
        perm = q.get("ordem_original") or list(range(n))  # nova[j] = antiga[perm[j]]
        fin = [L[perm.index(i)] for i in range(n)]
        out += [f"### {q['id']} — {q['topico']} — {q['dificuldade']} — {r['classificacao']}", "", f"**Enunciado:** {q['enunciado']}", ""]
        out += [f"- {L[i]}) {a}{'  **(gabarito)**' if i == q['gabarito'] else ''}" for i, a in enumerate(q["alternativas"])]
        out += ["", f"**Explicação:** {q['explicacao']}", "", f"**Parecer R1:** {rv['r1_especialista']['parecer']}"]
        for k, t in (("r2_independente_cego", "R2 (cego)"), ("r3_desempate", "R3")):
            if k in rv: out.append(f"**Parecer {t}** (respondeu {L[rv[k]['resposta']]} no texto pré-embaralhamento): {rv[k]['parecer']}")
        out += ["", "| Letra no parecer | " + " | ".join(L[:n]) + " |", "|---|" + "---|" * n, "| Letra final | " + " | ".join(fin) + " |", "",
                f"Embaralhada: {'sim' if q.get('embaralhada') else 'não'}. Gabarito no parecer: **{L[q['gabarito_antes']]}** -> gabarito final: **{L[q['gabarito']]}**.", ""]
open(os.path.join(C, "..", "..", "docs", "content", "AMOSTRA_REVISAO_AGENTES_R2.md"), "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
print("ok")
