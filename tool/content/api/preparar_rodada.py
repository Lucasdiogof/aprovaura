"""Prepara a PRÓXIMA rodada da fila (idempotente, sem API, sem executar). Uso: python preparar_rodada.py [--gravar]
Sem --gravar só imprime o que adicionaria. Nunca remove nem altera tarefas existentes; ids novos com prefixos rc0002/rc0005 (recuperação), 0006 (lote-0006) e T- (teoria).
Pré-requisito: python auditoria/classificar.py (gera state/auditoria_rejeicoes.json)."""
import sys, os, json, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orquestrador as O
sys.path.insert(0, os.path.join(O.CONTENT, "pipeline")); import qc

GRAVAR = "--gravar" in sys.argv
LOTE6 = ["economia", "educacao_financeira", "dir_ambiental", "direitos_humanos", "dir_consumidor", "artes", "educacao_fisica", "filosofia", "sociologia",
         "literatura", "governanca_controle", "gestao_pessoas", "gestao_projetos", "didatica", "adm_publica"]
SEMENTE_FONTES = {"dir_ambiental": ["planalto-cf88", "planalto-lei6938"], "direitos_humanos": ["planalto-cf88", "onu-oea-tratados", "planalto-eca"],
                  "dir_consumidor": ["planalto-cdc", "planalto-cf88"]}  # matérias sem uso prévio: fontes cadastradas, a verificar pelo dossiê
DOSSIE = ("dir_ambiental", "direitos_humanos", "dir_consumidor")


def jl(p):
    return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]

def wjl(p, rows):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False, sort_keys=True) + "\n")

def rel(p): return os.path.relpath(p, O.ROOT).replace("\\", "/")
def B(lote, *a): return os.path.join(O.CONTENT, "batches", lote, *a)

def matriz_fontes():
    """curriculum/fontes_normativas.json: matéria normativa -> fontes oficiais cadastradas (uso real nas questões + sementes). Cadastro != verificação."""
    srcs = qc.fontes_texto_oficial(); uso = collections.defaultdict(collections.Counter)
    for l in ("lote-0001", "lote-0002", "lote-0003", "lote-0004", "lote-0005"):
        for q in jl(B(l, "estado", "questoes.jsonl")):
            for r in q.get("referencias") or []: uso[q["materia"]][r.get("fonte")] += 1
    mats = {}
    for m in sorted(qc.NORMATIVAS | set(LOTE6) & qc.NORMATIVAS):
        ids = [i for i, n in uso[m].most_common() if i in srcs and n >= 2] or []
        ids = list(dict.fromkeys(ids + SEMENTE_FONTES.get(m, [])))
        if not ids: continue
        e = {"fontes": {i: srcs[i]["url"] for i in ids}, "status": "cadastrada_nao_verificada"}
        if m in DOSSIE: e["dossie"] = f"tool/content/curriculum/dossies/{m}.json"
        mats[m] = e
    out = {"_nota": "Fontes oficiais por matéria normativa. Cadastro NÃO é verificação: dispositivos só valem com conferência por WebFetch (tarefa revisao_fontes/fontes_dossie) e revisão humana especializada continua obrigatória.",
           "gerado_em": O.agora()[:10], "materias": mats}
    p = os.path.join(O.CONTENT, "curriculum", "fontes_normativas.json")
    if GRAVAR: O.gravar_json(p, out)
    return mats


def main():
    ts = O.fila(); ex = {t["id"] for t in ts}; novas = []
    def add(t):
        if t["id"] not in ex and t["id"] not in {n["id"] for n in novas}: novas.append(t)
        return t["id"]
    fn = matriz_fontes(); O.FONTES_NORM.update(fn)
    aud = json.load(open(os.path.join(O.CONTENT, "state", "auditoria_rejeicoes.json"), encoding="utf-8"))["itens"]
    estado = {l: {q["id"]: q for q in jl(B(l, "estado", "questoes.jsonl"))} for l in ("lote-0002", "lote-0005")}
    faltam = set()
    def ag(m):
        a = O.AGENTE_CONTEUDO
        if not O.agente_existe(a): faltam.add(a)
        return a

    for L in ("0002", "0005"):
        lote = f"lote-{L}"; P = f"rc{L}"
        # ---- A/B: verificação de fontes (web) ----
        add(O.nova_tarefa(f"{P}-ingfontes", "ingest_fontes", lote, prioridade=0, objetivo="ingerir verificações web já existentes (fonte_verificada=true) -> revisao_especializada_pendente"))
        fp = collections.defaultdict(list)
        for i in aud:
            q = estado[lote].get(i["id"])
            if i["lote"] != lote or not q: continue
            if i["categoria"] == "fonte_nao_verificada" and i["subcausa"] in ("sem_ferramenta_de_consulta", "nao_verificada_sem_nota", "verificacao_posterior_inconclusiva"): fp[q["materia"]].append(q)
        if lote == "lote-0005":
            for q in estado[lote].values():
                if q["estado"] == "aguardando_revisao" and q["materia"] in qc.NORMATIVAS: fp[q["materia"]].append(q)  # reabertas (fonte recém-cadastrada)
        fontes = []
        for m, qs in sorted(fp.items()):
            for k in range(0, len(qs), 40):
                n = k // 40 + 1; ch = qs[k:k + 40]; pend = B(lote, "recuperacao", f"{m}_fp{n}.jsonl")
                if GRAVAR: wjl(pend, [{x: q.get(x) for x in ("id", "materia", "topico", "enunciado", "alternativas", "gabarito", "explicacao", "referencias", "data_referencia")} for q in ch])
                fontes.append(add(O.nova_tarefa(f"{P}-{m}-fontes{n}", "revisao_fontes", lote, materia=m, area=m, qtd=len(ch), prioridade=1, agente="auditor-legislacao",
                    objetivo=f"conferir por WebFetch as referências de {len(ch)} questões de {m} (revisão pedagógica já aprovada; falta só a fonte)",
                    entradas=[rel(pend)], saidas=[rel(B(lote, "revisao_reforcada", f"{m}_fontes2_{n}.jsonl"))])))
        ifs = add(O.nova_tarefa(f"{P}-ingfontes2", "ingest_fontes", lote, depende_de=fontes, prioridade=1, objetivo="ingerir as novas verificações web"))
        # ---- D: recuperação por reescrita (ia_especializada + deterministico), nunca humano/descartável ----
        grupos = collections.defaultdict(list); humanos = []
        for i in aud:
            if i["lote"] != lote: continue
            if i["grupo"] == "humano": humanos.append(i)
            if i["grupo"] in ("ia_especializada", "deterministico") and i["categoria"] not in ("fonte_nao_verificada", "topico_inexistente", "fonte_nao_cadastrada"):
                grupos[i["materia"]].append(i)
        if GRAVAR: wjl(B(lote, "recuperacao", "humano.jsonl"), humanos)
        recs, areas = [], {}
        for m, its in sorted(grupos.items()):
            for k in range(0, len(its), 25):
                n = k // 25 + 1; ch = its[k:k + 25]; area = f"{m}_rec{n}"; pend = B(lote, "recuperacao", f"{m}_p{n}.jsonl")
                rows = []
                for i in ch:
                    q = estado[lote][i["id"]]
                    rows.append({**{x: q.get(x) for x in ("id", "materia", "topico", "categorias", "dificuldade", "enunciado", "alternativas", "gabarito", "explicacao", "referencias", "data_referencia", "verificacao", "resolucao")},
                                 "motivos": (q.get("motivos") or []) + ((q.get("revisao") or {}).get("motivos") or []), "grupo": i["grupo"], "categoria_rejeicao": i["categoria"], "acao_sugerida": i["nota"]})
                if GRAVAR: wjl(pend, rows)
                r = O.nova_tarefa(f"{P}-{area}", "recuperacao", lote, materia=m, area=area, qtd=len(ch), prioridade=2, agente=ag(m), categoria=O.cat_legado(m),
                                  objetivo=f"recuperar {len(ch)} questões rejeitadas de {m} (parte {n}) sem regenerar do zero",
                                  entradas=[rel(pend)], saidas=[rel(B(lote, "autoria", f"{area}.jsonl")), rel(B(lote, "recuperacao", f"{area}_descartes.jsonl"))])
                recs.append(add(r)); areas[area] = (m, len(ch))
        # áreas reabertas / reparos de tópico entram na mesma cadeia (sem tarefa de autoria)
        extra = {"lote-0005": {"redacao": 40, "dir_empresarial": 6}, "lote-0002": {"educ_redoficial_reparo": 1, "linguagens_ex_reparo": 2}}[lote]
        for a, n in extra.items(): areas[a] = (estado[lote][next(q for q in estado[lote] if estado[lote][q]["area"] == a)]["materia"], n)
        ing = add(O.nova_tarefa(f"{P}-ingest", "ingest", lote, depende_de=recs, prioridade=2))
        dd = add(O.nova_tarefa(f"{P}-dedupe", "dedupe", lote, depende_de=[ing], prioridade=2))
        he = add(O.nova_tarefa(f"{P}-herdar", "herdar_resolucao", lote, depende_de=[dd], prioridade=2, objetivo="herdar resolução cega só quando enunciado/alternativas/gabarito são idênticos ao original"))
        be = add(O.nova_tarefa(f"{P}-blind", "blind_export", lote, depende_de=[he], prioridade=2))
        grp, cur, tot = [], [], 0  # agrupa áreas pequenas (<=50 itens/tarefa): o custo fixo por tarefa domina
        for a_, (m_, n_) in areas.items():
            if cur and tot + n_ > 50: grp.append(cur); cur, tot = [], 0
            cur.append(a_); tot += n_
        if cur: grp.append(cur)
        cegas = [add(O.nova_tarefa(f"{P}-g{j}-cega", "resolucao_cega", lote, materia=areas[g[0]][0], area=g[0], qtd=sum(areas[a_][1] for a_ in g), prioridade=2, agente="valida-gabaritos", depende_de=[be],
                 objetivo=f"resolver cegamente {len(g)} áreas: {', '.join(g)}", entradas=[rel(B(lote, "resolucao", f"{a_}_cego.jsonl")) for a_ in g], saidas=[rel(B(lote, "resolucao", f"g{j}_{P}_respostas.jsonl"))]))
                 for j, g in enumerate(grp, 1)]
        ir = add(O.nova_tarefa(f"{P}-ingres", "ingest_resolution", lote, depende_de=cegas, prioridade=2))
        fn_rec = [add(O.nova_tarefa(f"{P}-{a}-fontes", "revisao_fontes", lote, materia=m, area=a, qtd=n, prioridade=2, agente="auditor-legislacao", depende_de=[dd],
                  objetivo=f"conferir por WebFetch as referências das versões corrigidas de {a}", entradas=[rel(B(lote, "autoria", f"{a}.jsonl"))],
                  saidas=[rel(B(lote, "revisao_reforcada", f"{a}_{P}_fontes.jsonl"))])) for a, (m, n) in areas.items() if m in qc.NORMATIVAS and a not in extra]
        rvs = [add(O.nova_tarefa(f"{P}-g{j}-rev", "revisao_pedagogica", lote, materia=areas[g[0]][0], area=g[0], qtd=sum(areas[a_][1] for a_ in g), prioridade=2, depende_de=[ir],
                 objetivo=f"revisão independente de {len(g)} áreas: {', '.join(g)}", entradas=[rel(B(lote, "autoria", f"{a_}.jsonl")) for a_ in g] + [rel(B(lote, "estado", "questoes.jsonl"))],
                 saidas=[rel(B(lote, "revisao", f"g{j}_{P}_revisao.jsonl"))])) for j, g in enumerate(grp, 1)]
        irv = add(O.nova_tarefa(f"{P}-ingrev", "ingest_review", lote, depende_de=rvs + fn_rec + [ifs], prioridade=2))
        add(O.nova_tarefa(f"{P}-rel", "relatorio", lote, depende_de=[irv], prioridade=2))

    # ---- lote-0006: 15 matérias x 60 (2 partes de 30, por metade dos tópicos) ----
    lote = "lote-0006"; mats = qc.carregar_curriculo(); areas6 = {}; dos = {}
    for m in LOTE6:
        tops = sorted(mats[m]["topicos"]); metade = (len(tops) + 1) // 2
        if m in DOSSIE:
            dos[m] = add(O.nova_tarefa(f"0006-{m}-dossie", "fontes_dossie", lote, materia=m, area=m, qtd=20, prioridade=4, saidas=[f"tool/content/curriculum/dossies/{m}.json"],
                                       objetivo=f"dossiê verificado de fontes oficiais de {m}"))
        for suf, tp in (("a", tops[:metade]), ("b", tops[metade:])):
            area = f"{m}_{suf}"; calc = " Inclua `verificacao` python em toda questão de cálculo." if m in ("economia", "educacao_financeira") else ""
            add(O.nova_tarefa(f"0006-{area}-prod", "producao", lote, materia=m, area=area, qtd=30, prioridade=5, depende_de=[dos[m]] if m in dos else [], agente=ag(m), categoria=O.cat_legado(m),
                              saidas=[f"tool/content/batches/{lote}/autoria/{area}.jsonl"],
                              objetivo=f"30 questões inéditas de {m} (parte {suf.upper()}) nestes tópicos: {', '.join(tops_ for tops_ in tp)}. Distribua dificuldade sem forçar; estruturas variadas; ids novos.{calc}"))
            areas6[area] = (m, 30)
        add(O.nova_tarefa(f"0006-{m}-teoria", "teoria", lote, materia=m, area=m, qtd=3, prioridade=7, saidas=[f"tool/content/batches/{lote}/autoria/{m}_teoria.jsonl"], objetivo=f"3 fichas teóricas de {m}"))
    prods = [f"0006-{a}-prod" for a in areas6]
    ing = add(O.nova_tarefa("0006-ingest", "ingest", lote, depende_de=prods, prioridade=5)); dd = add(O.nova_tarefa("0006-dedupe", "dedupe", lote, depende_de=[ing], prioridade=5))
    fn6 = [add(O.nova_tarefa(f"0006-{a}-fontes", "revisao_fontes", lote, materia=m, area=a, qtd=30, prioridade=5, agente="auditor-legislacao", depende_de=[dd],
             objetivo=f"conferir por WebFetch as referências de {a}", entradas=[f"tool/content/batches/{lote}/autoria/{a}.jsonl"],
             saidas=[f"tool/content/batches/{lote}/revisao_reforcada/{a}_fontes.jsonl"])) for a, (m, n) in areas6.items() if m in qc.NORMATIVAS]
    cadeia = [t for t in O.cadeia_validacao(lote, {a: n for a, (m, n) in areas6.items()}, 5, [dd]) if t["id"] not in ex]
    for t in cadeia:
        if t["tipo"] == "ingest_review": t["depende_de"] += fn6
        add(t)

    # ---- teoria e trilhas (nunca misturadas com produção de questões) ----
    fich = []
    for l in ("lote-0001", "lote-0002", "lote-0005"):
        for f in sorted(os.listdir(B(l, "autoria"))):
            if f.endswith("teoria.jsonl"): fich.append((l, f))
    rev1 = {r["id"] for r in jl(B("lote-0001", "revisao_reforcada", "teoria_revisao.jsonl"))}
    pend = [(l, f) for l, f in fich if not (l == "lote-0001")]
    for k in range(0, len(pend), 6):
        ch = pend[k:k + 6]; n = k // 6 + 1
        add(O.nova_tarefa(f"T-rev{n}", "revisao_teoria", ch[0][0], materia="teoria", area=f"teoria{n}", qtd=3 * len(ch), prioridade=6, agente="revisor-pedagogico",
                          objetivo=f"revisão independente de {len(ch)} arquivos de fichas teóricas", entradas=[f"tool/content/batches/{l}/autoria/{f}" for l, f in ch],
                          saidas=[f"tool/content/batches/{ch[0][0]}/revisao_reforcada/teoria_rev{n}.jsonl"]))
    for m in LOTE6:
        add(O.nova_tarefa(f"T-{m}-compl", "teoria_compl", "lote-0006", materia=m, area=m, qtd=6, prioridade=8, agente=ag(m), categoria=O.cat_legado(m),
                          saidas=[f"tool/content/batches/lote-0006/autoria/{m}_teoria_compl.jsonl"], objetivo=f"2 exemplos resolvidos, 2 resumos e 2 erros comuns de {m}"))
        add(O.nova_tarefa(f"T-{m}-trilha", "trilha", "lote-0006", materia=m, area=m, qtd=1, prioridade=8, agente=ag(m), categoria=O.cat_legado(m),
                          saidas=[f"tool/content/curriculum/trilhas/{m}.json"], objetivo=f"trilha de aprendizagem de {m} (ordem, pré-requisitos, tópicos da matriz)"))
    cont = collections.Counter(t["tipo"] for t in novas)
    print(f"{len(novas)} tarefas novas ({dict(cont)}); agentes ausentes: {sorted(faltam) or 'nenhum'}; fichas existentes: {len(fich)} arquivos")
    if GRAVAR:
        O.salvar_fila(ts + novas); print("fila gravada (nenhuma chamada de API).")
    else: print("simulação: use --gravar")


if __name__ == "__main__": main()
