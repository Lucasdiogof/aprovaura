#!/usr/bin/env python3
"""Contagem canônica do acervo (só leitura; zero tokens). Cada questão canônica tem EXATAMENTE UM estado.
  python canonica.py [--md docs/content/CONTAGEM_CANONICA.md] [--json saida.json]
Definições:
  linhagem = cadeia de reparos (`reparo_de`) até a raiz; versão atual = folha da cadeia (empate: maior id).
  NÃO-QUESTÃO: linha sem enunciado (fichas de teoria/complementos que o ingest registrou) — fora de toda contagem de questões.
  RETIRADA: versão atual `desatualizada` (ex.: gerada por família que depois foi corrigida) — fora das únicas, contada à parte.
  DUPLICADA: enunciado normalizado igual ao de outra questão atual (fica a de melhor estado) ou ao acervo legado — fora das únicas.
  única = linhagem real, não retirada, não duplicada. Estados: publicavel | humana_pendente | rejeitada | em_aberto (soma = únicas).
  aprovada_atual = publicavel + humana_pendente (aprovação AUTOMATIZADA/IA; humana só onde registrada) · NADA está publicado em produção."""
import collections, glob, json, os, re, sys

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "batches")
LEGADO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "state", "legacy_full.jsonl")
ORDEM = {"publicavel": 0, "revisao_especializada_pendente": 1, "aguardando_revisao": 2, "em_revisao": 2, "aprovada_validacao_automatizada": 2, "rascunho": 3, "rejeitada": 4}
GRUPO = {"publicavel": "publicavel", "revisao_especializada_pendente": "humana_pendente", "rejeitada": "rejeitada"}


NL = chr(10)
BLOQ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "state", "qualidade_bloqueios.json")


def bloqueios():
    """id -> motivo. Questões publicáveis com erro/evidência inválida/referência obrigatória não verificada saem da contagem até corrigidas e revalidadas."""
    if not os.path.exists(BLOQ): return {}
    return {i: b["motivo"] for b in json.load(open(BLOQ, encoding="utf-8"))["bloqueios"] for i in b["ids"]}


def norm(t): return re.sub(r"\W+", " ", (t or "").lower()).strip()


def carregar():
    rows = {}
    for p in sorted(glob.glob(os.path.join(RAIZ, "lote-*", "estado", "questoes.jsonl"))):
        lote = p.split(os.sep)[-3]
        for l in open(p, encoding="utf-8"):
            if l.strip():
                q = json.loads(l); q["_lote"] = lote; rows[q["id"]] = q
    return rows


def legado():
    if not os.path.exists(LEGADO): return set()
    return {norm(json.loads(l).get("prompt")) for l in open(LEGADO, encoding="utf-8") if l.strip()}


def contar(rows, leg=None, bloq=None):
    leg = legado() if leg is None else leg
    nao_q = {i for i, q in rows.items() if not q.get("enunciado")}
    reais = {i: q for i, q in rows.items() if i not in nao_q}
    filhos = collections.defaultdict(list)
    for i, q in reais.items():
        if q.get("reparo_de") in reais: filhos[q["reparo_de"]].append(i)

    def raiz(i):
        seen = set()
        while reais[i].get("reparo_de") in reais and i not in seen: seen.add(i); i = reais[i]["reparo_de"]
        return i

    lin = collections.defaultdict(list)
    for i in reais: lin[raiz(i)].append(i)
    atual = {r: max([i for i in ids if not filhos.get(i)] or ids) for r, ids in lin.items()}
    retiradas = [a for a in atual.values() if reais[a]["estado"] == "desatualizada"]
    vivas = [a for a in atual.values() if reais[a]["estado"] != "desatualizada"]
    dup_sem = [a for a in vivas if reais[a]["estado"] == "rejeitada" and any("deduplicacao" in str(m) for m in reais[a].get("motivos") or [])]  # quase-duplicata de outra questão: não é questão única
    vivas = [a for a in vivas if a not in set(dup_sem)]
    por_txt = collections.defaultdict(list)
    for a in vivas: por_txt[norm(reais[a]["enunciado"])].append(a)
    unicas, dup_interna, dup_legado = [], 0, 0
    for txt, ids in por_txt.items():
        if txt in leg: dup_legado += len(ids); continue
        ids.sort(key=lambda a: (ORDEM.get(reais[a]["estado"], 5), a)); unicas.append(ids[0]); dup_interna += len(ids) - 1
    bloq = bloqueios() if bloq is None else bloq
    est = collections.Counter(); por_mat = collections.defaultdict(collections.Counter); por_lote = collections.defaultdict(collections.Counter)
    for a in unicas:
        q = reais[a]; g = "bloqueada_qualidade" if q["estado"] == "publicavel" and a in bloq else GRUPO.get(q["estado"], "em_aberto"); est[g] += 1; por_mat[q.get("materia", "?")][g] += 1; por_lote[q["_lote"]][g] += 1
    tot = {"linhas_registradas": len(rows), "nao_questoes_fora_da_contagem": len(nao_q), "versoes_de_questoes": len(reais), "linhagens": len(lin),
           "versoes_antigas_substituidas": len(reais) - len(lin), "linhagens_reescritas": sum(1 for ids in lin.values() if len(ids) > 1),
           "retiradas_desatualizadas": len(retiradas), "rejeitadas_por_duplicidade_semantica": len(dup_sem), "duplicadas_entre_atuais": dup_interna, "duplicadas_do_acervo_legado": dup_legado,
           "questoes_unicas": len(unicas), "publicavel": est["publicavel"], "aguardando_revisao_humana": est["humana_pendente"], "rejeitadas_versao_atual": est["rejeitada"],
           "em_aberto": est["em_aberto"], "bloqueada_qualidade": est["bloqueada_qualidade"], "aprovadas_versao_atual": est["publicavel"] + est["humana_pendente"], "publicadas_em_producao": 0}
    return tot, est, por_mat, por_lote


def md(tot, est, por_mat, por_lote):
    s = ["# Contagem canônica do acervo (gerada por `tool/content/pipeline/canonica.py`)", "",
         "Uma questão com várias versões conta uma vez, pela versão atual, com UM estado: publicável + humana pendente + rejeitada + em aberto = únicas (testado em `test_canonica.py`). Aprovada = aprovação automatizada/IA; revisão humana especializada segue pendente onde indicado. **Nada publicado em produção.** Cobre só as questões dos lotes do pipeline; o acervo legado (2.609) fica fora e só serve para detectar duplicidade exata. Linhas sem enunciado (fichas de teoria e complementos) e questões retiradas por família modificada não entram nas únicas.", "",
         "| métrica | valor |", "|---|---|"] + [f"| {k.replace('_', ' ')} | {v} |" for k, v in tot.items()]
    s += ["", "## Por lote (lote da versão atual)", "", "| lote | publicável | humana pendente | rejeitada | em aberto |", "|---|---|---|---|---|"]
    for l, c in sorted(por_lote.items()): s.append(f"| {l} | {c['publicavel']} | {c['humana_pendente']} | {c['rejeitada']} | {c['em_aberto']} |")
    s += ["", "## Por matéria", "", "| matéria | publicável | humana pendente | rejeitada | em aberto | únicas |", "|---|---|---|---|---|---|"]
    for m, c in sorted(por_mat.items(), key=lambda x: -sum(x[1].values())): s.append(f"| {m} | {c['publicavel']} | {c['humana_pendente']} | {c['rejeitada']} | {c['em_aberto']} | {sum(c.values())} |")
    return "\n".join(s) + "\n"


def atualizar_docs(tot, docs):
    """Reescreve as linhas de totais canônicos de COBERTURA.md e ROADMAP_EXPANSAO.md (marcadores TOTAIS-CANONICOS)."""
    f = lambda n: f"{n:,}".replace(",", ".")
    linha = (f"<!-- TOTAIS-CANONICOS -->**Totais canônicos ({__import__('time').strftime('%d/%m')}; ver `CONTAGEM_CANONICA.md`):** {f(tot['questoes_unicas'])} questões únicas = {f(tot['publicavel'])} publicáveis + {f(tot['aguardando_revisao_humana'])} aguardando revisão humana + {f(tot['rejeitadas_versao_atual'])} rejeitadas + {f(tot['em_aberto'])} em aberto + {f(tot['bloqueada_qualidade'])} bloqueadas por qualidade "
             f"({f(tot['retiradas_desatualizadas'])} retiradas por família modificada, {tot['duplicadas_entre_atuais']} duplicadas e {f(tot['nao_questoes_fora_da_contagem'])} linhas não-questão ficam fora). Aprovadas na versão atual: {f(tot['aprovadas_versao_atual'])}. **Publicadas em produção: 0.** Meta: 20.000 únicas em 75 matérias.<!-- /TOTAIS-CANONICOS -->")
    for p in docs:
        t = open(p, encoding="utf-8").read()
        if "<!-- TOTAIS-CANONICOS -->" in t: t = re.sub(r"<!-- TOTAIS-CANONICOS -->.*?<!-- /TOTAIS-CANONICOS -->", lambda m: linha, t, flags=re.S)
        else: i = t.find(NL); t = t[:i] + NL + NL + "> " + linha + NL + t[i:]
        open(p, "w", encoding="utf-8").write(t)


if __name__ == "__main__":
    a = sys.argv[1:]; tot, est, pm, pl = contar(carregar())
    print(json.dumps(tot, ensure_ascii=False, indent=1))
    if "--md" in a: open(a[a.index("--md") + 1], "w", encoding="utf-8").write(md(tot, est, pm, pl))
    if "--docs" in a: atualizar_docs(tot, [a[a.index("--docs") + 1], a[a.index("--docs") + 2]])
    if "--json" in a: json.dump(tot, open(a[a.index("--json") + 1], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
