"""Painel de QUALIDADE (só leitura; zero tokens): auditorias amostrais, bloqueios, corrigidas/descartadas, problemas por matéria/lote/origem,
integração externa, revisões humanas pendentes e cobertura real. Grava docs/content/PAINEL_QUALIDADE.md e devolve o texto (incluído em PAINEL_ACERVO.md).
As taxas são de AMOSTRAS (n pequeno, um avaliador); não são extrapoláveis ao acervo inteiro."""
import collections, glob, json, os, re, sys
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")); RAIZ = os.path.abspath(os.path.join(C, "..", ".."))
jl = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()] if os.path.exists(p) else []
BOM = ("boa", "aceitavel"); PROB = ("superficial", "obvia", "artificial", "ridicula", "erro")


def tabela(cab, linhas):
    return ["| " + " | ".join(cab) + " |", "|" + "|".join("---" if i == 0 else "---:" for i in range(len(cab))) + "|"] + ["| " + " | ".join(str(x) for x in l) + " |" for l in linhas]


def main():
    aud = [r for f in sorted(glob.glob(os.path.join(C, "state", "auditoria_geral", "resultado_*.jsonl"))) for r in jl(f)]
    aud += [dict(r, lote=r.get("lote"), classe=r.get("classe"), recomendacao=None) for r in jl(os.path.join(C, "state", "auditoria_pedagogica_amostra.jsonl"))]
    n = len(aud); cl = collections.Counter(r["classe"] for r in aud); ok = sum(cl[c] for c in BOM); pr = sum(cl[c] for c in PROB)
    bl = json.load(open(os.path.join(C, "state", "qualidade_bloqueios.json"), encoding="utf-8"))["bloqueios"] if os.path.exists(os.path.join(C, "state", "qualidade_bloqueios.json")) else []
    idsb = {i for b in bl for i in b["ids"]}
    est = collections.Counter(); porlote = collections.defaultdict(collections.Counter); reparadas = 0; rej = 0
    for p in sorted(glob.glob(os.path.join(C, "batches", "lote-*", "estado", "questoes.jsonl"))):
        lote = p.split(os.sep)[-3]
        for q in jl(p):
            if not q.get("enunciado"): continue
            if q.get("reparo_de") and q["estado"] == "publicavel": reparadas += 1
            if q["estado"] == "rejeitada": rej += 1
            porlote[lote]["publicavel" if q["estado"] == "publicavel" and q["id"] not in idsb else "bloqueada" if q["id"] in idsb and q["estado"] == "publicavel" else q["estado"]] += 1
    L = ["## Qualidade do acervo (painel próprio; amostras, não o acervo inteiro)", "",
         f"Auditorias amostrais independentes (IA como avaliador único, com gabarito conferido): **{n}** questões. Rubrica: naturalidade, relevância, distratores, dificuldade real, raciocínio, pistas, repetição, explicação, referências e nível de prova brasileira. **Não extrapolar** as taxas ao acervo; onde há padrão sistemático a auditoria é ampliada no grupo.", "",
         "| Indicador | Valor |", "|---|---:|",
         f"| Questões auditadas (amostras) | {n} |", f"| Aprovadas na auditoria (boa + aceitável) | {ok} ({100 * ok // max(n, 1)}%) |", f"| Com problema (superficial/óbvia/artificial/ridícula/erro) | {pr} ({100 * pr // max(n, 1)}%) |",
         f"| Erro factual confirmado | {sum(1 for r in aud if r.get('erro_factual') is True)} |",
         f"| Bloqueadas por qualidade (saíram dos publicáveis; produção intocada) | {len(idsb)} |", f"| Corrigidas e revalidadas (versões reparadas hoje publicáveis) | {reparadas} |",
         f"| Rejeitadas/descartadas (versão atual, todos os lotes) | {rej} |", f"| Recomendação da auditoria: manter / corrigir / descartar | {sum(1 for r in aud if r.get('recomendacao') == 'manter')} / {sum(1 for r in aud if r.get('recomendacao') == 'corrigir')} / {sum(1 for r in aud if r.get('recomendacao') == 'descartar')} |", ""]
    L += ["### Classes na amostra", ""] + tabela(["Classe", "n"], sorted(cl.items(), key=lambda x: -x[1])) + [""]
    por = collections.defaultdict(collections.Counter)
    for r in aud:
        o = "legado (produção)" if str(r.get("lote", "")).startswith("legado") else "gerador de código" if r.get("lote") in ("lote-0008", "lote-0009", "lote-0013", "lote-0014", "lote-0015", "lote-0016", "lote-0017", "lote-0018") else "autoral IA"
        por[o][r["classe"] if r["classe"] in cl else "?"] += 1
    L += ["### Problemas por origem (amostra)", ""] + tabela(["Origem", "n", "boa+aceitável", "com problema", "% problema"], [(o, sum(c.values()), sum(c[x] for x in BOM), sum(c[x] for x in PROB), f"{100 * sum(c[x] for x in PROB) // max(sum(c.values()), 1)}%") for o, c in por.items()]) + [""]
    pm = collections.defaultdict(collections.Counter)
    for r in aud: pm[r.get("materia") or "?"][("prob" if r["classe"] in PROB else "ok")] += 1
    top = sorted(pm.items(), key=lambda x: (-x[1]["prob"], -sum(x[1].values())))[:15]
    L += ["### Problemas por matéria (15 com mais problemas; n por matéria é 1–6: indicativo)", ""] + tabela(["Matéria", "auditadas", "problemas"], [(m, sum(c.values()), c["prob"]) for m, c in top]) + [""]
    pl = collections.defaultdict(collections.Counter)
    for r in aud: pl[r.get("lote") or "?"][("prob" if r["classe"] in PROB else "ok")] += 1
    L += ["### Problemas por lote (amostra)", ""] + tabela(["Lote", "auditadas", "problemas"], [(l, sum(c.values()), c["prob"]) for l, c in sorted(pl.items())]) + [""]
    L += ["### Situação dos publicáveis por lote (após bloqueios)", ""] + tabela(["Lote", "publicável", "bloqueada", "rejeitada", "em revisão"], [(l, c["publicavel"], c["bloqueada"], c["rejeitada"], c["em_revisao"]) for l, c in sorted(porlote.items())]) + [""]
    L += ["### Bloqueios por motivo", ""] + tabela(["Motivo", "n"], [(b["motivo"], len(b["ids"])) for b in bl]) + [""]
    # externo
    ST = os.path.join(C, "externo", "staging"); proc = []
    for f in sorted(glob.glob(os.path.join(ST, "*_processado.jsonl"))): proc += jl(f)
    ex = collections.Counter(r.get("estado_externo") for r in proc); ks2 = jl(os.path.join(ST, "ks2_corrigido.jsonl"))
    L += ["### Acervo externo efetivamente integrado (fila local; nenhuma aprovação humana; nenhuma publicada)", "",
          f"Processadas (traduzidas/curadas): **{len(proc)}** · aprovadas por IA: {ex.get('candidata_aprovada_ia', 0) + ex.get('candidata_piloto', 0) + ex.get('adaptada_aguardando_validacao', 0)} · retidas: {ex.get('retida_para_revisao', 0)} · descartadas por relevância: {ex.get('descartada_relevancia', 0)} · rejeitadas/não adequadas: {ex.get('rejeitada', 0) + ex.get('nao_adequada', 0)}. KS2: {len(ks2)} transcrições corrigidas contra o PDF oficial, prontas para revisão humana.", ""]
    # humanas e cobertura
    can = open(os.path.join(RAIZ, "docs", "content", "CONTAGEM_CANONICA.md"), encoding="utf-8").read() if os.path.exists(os.path.join(RAIZ, "docs", "content", "CONTAGEM_CANONICA.md")) else ""
    cob = open(os.path.join(RAIZ, "docs", "content", "COBERTURA_CURRICULAR.md"), encoding="utf-8").read() if os.path.exists(os.path.join(RAIZ, "docs", "content", "COBERTURA_CURRICULAR.md")) else ""
    t = re.search(r"Tópicos cobertos \(≥3 aprovadas\): \*\*(\d+)/(\d+)\*\*", cob); m = re.search(r"aguardando_revisao_humana\s*\|\s*(\d+)", can)
    L += ["### Pendências e cobertura", "", f"- Revisão humana obrigatória pendente: normativas/jurídicas aguardando especialista (ver contagem canônica) + todas as externas + todas as bloqueadas por referência.",
          f"- Cobertura curricular real (tópicos com ≥3 aprovadas): **{t.group(1) + ' de ' + t.group(2) if t else '?'}** (conta questões aprovadas por IA; bloqueadas por qualidade ainda não descontadas da cobertura).", ""]
    txt = "\n".join(L)
    open(os.path.join(RAIZ, "docs", "content", "PAINEL_QUALIDADE.md"), "w", encoding="utf-8", newline="\n").write(txt)
    return txt


if __name__ == "__main__":
    print(main())
