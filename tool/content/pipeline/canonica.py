#!/usr/bin/env python3
"""Contagem canônica do acervo (só leitura; zero tokens). Uma questão com N versões (cadeia `reparo_de`) conta UMA vez, pela versão atual.
  python canonica.py [--md docs/content/CONTAGEM_CANONICA.md] [--json saida.json]
Definições: linhagem = cadeia de reparos até a raiz; versão atual = folha da cadeia (nenhuma outra a tem como `reparo_de`; empate: maior id).
  aprovada_atual = publicavel + revisao_especializada_pendente (aprovação AUTOMATIZADA/IA; humana só onde registrada) · NADA está publicado em produção."""
import collections, glob, json, os, sys

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "batches")
APROV = {"publicavel", "revisao_especializada_pendente"}
ABERTO = {"rascunho", "aguardando_revisao", "em_revisao"}


def carregar():
    rows = {}
    for p in sorted(glob.glob(os.path.join(RAIZ, "lote-*", "estado", "questoes.jsonl"))):
        lote = p.split(os.sep)[-3]
        for l in open(p, encoding="utf-8"):
            if l.strip():
                q = json.loads(l); q["_lote"] = lote; rows[q["id"]] = q
    return rows


def contar(rows):
    filhos = collections.defaultdict(list)
    for i, q in rows.items():
        if q.get("reparo_de") in rows: filhos[q["reparo_de"]].append(i)

    def raiz(i):
        seen = set()
        while rows[i].get("reparo_de") in rows and i not in seen: seen.add(i); i = rows[i]["reparo_de"]
        return i

    lin = collections.defaultdict(list)
    for i in rows: lin[raiz(i)].append(i)
    atual = {}
    for r, ids in lin.items():
        folhas = [i for i in ids if not filhos.get(i)]
        atual[r] = max(folhas or ids)
    cont = collections.Counter(); por_mat = collections.defaultdict(collections.Counter); por_lote = collections.defaultdict(collections.Counter)
    for r, a in atual.items():
        q = rows[a]; e = q["estado"]; grp = "aprovada_atual" if e in APROV else ("aberta" if e in ABERTO else e)
        cont[e] += 1; por_mat[q.get("materia", "?")][e] += 1; por_lote[q["_lote"]][e] += 1
    tot = {"versoes_total": len(rows), "questoes_unicas": len(lin), "versoes_antigas_substituidas": len(rows) - len(lin),
           "linhagens_reescritas": sum(1 for ids in lin.values() if len(ids) > 1),
           "aprovadas_versao_atual": sum(cont[e] for e in APROV), "publicavel": cont["publicavel"], "aguardando_revisao_humana": cont["revisao_especializada_pendente"],
           "rejeitadas_versao_atual": cont["rejeitada"], "em_aberto": sum(cont[e] for e in ABERTO), "publicadas_em_producao": 0}
    return tot, cont, por_mat, por_lote


def md(tot, cont, por_mat, por_lote):
    s = ["# Contagem canônica do acervo (gerada por `tool/content/pipeline/canonica.py`)", "",
         "Uma questão com várias versões conta uma vez, pela versão atual. Aprovada = aprovação automatizada/IA; revisão humana especializada segue pendente onde indicado. **Nada publicado em produção.** Cobre só as questões dos lotes do pipeline (`batches/`); o acervo legado (ctx.py: \"Acervo legado\") fica fora desta contagem.", "",
         "| métrica | valor |", "|---|---|"] + [f"| {k.replace('_', ' ')} | {v} |" for k, v in tot.items()]
    s += ["", "## Por lote (versão atual; o lote da versão atual)", "", "| lote | publicável | humana pendente | rejeitada | em aberto |", "|---|---|---|---|---|"]
    for l, c in sorted(por_lote.items()): s.append(f"| {l} | {c['publicavel']} | {c['revisao_especializada_pendente']} | {c['rejeitada']} | {sum(c[e] for e in ABERTO)} |")
    s += ["", "## Por matéria (versão atual)", "", "| matéria | aprovadas | humana pendente | rejeitadas | em aberto | únicas |", "|---|---|---|---|---|---|"]
    for m, c in sorted(por_mat.items(), key=lambda x: -sum(x[1].values())): s.append(f"| {m} | {c['publicavel']} | {c['revisao_especializada_pendente']} | {c['rejeitada']} | {sum(c[e] for e in ABERTO)} | {sum(c.values())} |")
    return "\n".join(s) + "\n"


if __name__ == "__main__":
    a = sys.argv[1:]; tot, cont, pm, pl = contar(carregar())
    print(json.dumps(tot, ensure_ascii=False, indent=1))
    if "--md" in a: open(a[a.index("--md") + 1], "w", encoding="utf-8").write(md(tot, cont, pm, pl))
    if "--json" in a: json.dump(tot, open(a[a.index("--json") + 1], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
