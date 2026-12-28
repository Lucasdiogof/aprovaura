"""Pipeline de conteúdo retomável e auditável. Uso: python tool/content/pipeline/run.py <comando> <lote>
Comandos (nesta ordem): ingest · dedupe · blind-export · ingest-resolution · ingest-review · status · export-sql · report
Estado persistido em batches/<lote>/estado/questoes.jsonl (+ historico por questão). Reexecutar é seguro (idempotente):
só reprocessa questão cujo conteúdo mudou. Nunca grava no banco; nunca apaga questão existente."""
import collections, datetime, glob, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qc
from dedupe import Index

ROOT = os.path.abspath(os.path.join(qc.CONTENT, "..", ".."))
HOJE = datetime.date.today().isoformat()

def bdir(lote): return os.path.join(qc.CONTENT, "batches", lote)
def estado_path(lote): return os.path.join(bdir(lote), "estado", "questoes.jsonl")

def read_jsonl(p):
    if not os.path.exists(p): return []
    return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]

def write_jsonl(p, rows):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    tmp = p + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False, sort_keys=True) + "\n")
    os.replace(tmp, p)  # checkpoint atômico

def mover(q, estado, etapa, motivo=None):
    q["estado"] = estado
    q.setdefault("historico", []).append({"etapa": etapa, "estado": estado, "em": HOJE, **({"motivo": motivo} if motivo else {})})
    if motivo: q.setdefault("motivos", []).append(f"{etapa}:{motivo}")
    elif estado != "rejeitada": pass

def rejeitar(q, etapa, motivos):
    for m in (motivos if isinstance(motivos, list) else [motivos]): mover(q, "rejeitada", etapa, m)

def load(lote): return {q["id"]: q for q in read_jsonl(estado_path(lote))}
def save(lote, qs): write_jsonl(estado_path(lote), sorted(qs.values(), key=lambda q: q["id"]))


def bloquear_infra(q):
    """Infraestrutura indisponível ≠ falha da questão: estado próprio, sem motivo de rejeição, histórico explicativo."""
    mover(q, "bloqueado_infra", "validacao_estrutural"); q["historico"][-1]["nota"] = "sandbox_indisponivel; retomar com 'run.py retomar-infra'"


def cmd_retomar_infra(lote):
    """Revalida (só o que depende do sandbox) as questões bloqueadas por infraestrutura. Chamado automaticamente por ingest/dedupe/status."""
    qs = load(lote); bl = [q for q in qs.values() if q["estado"] == "bloqueado_infra"]
    if not bl: return 0
    if not qc.docker_disponivel(): print(f"retomar-infra: sandbox ainda indisponível; {len(bl)} questões preservadas em 'bloqueado_infra'"); return 0
    ok = rej = 0
    for q in sorted(bl, key=lambda x: x["id"]):
        e, _ = qc.verificar_calculo(q)
        if e == [qc.INFRA]: break
        q["gabarito_mais_longa"] = qc.gabarito_mais_longa(q) if not e else None; q["expira_em"] = qc.expira_em(q) if not e else None
        if e: rejeitar(q, "validacao_estrutural", e); rej += 1
        else: mover(q, "aguardando_revisao", "validacao_estrutural"); q["historico"][-1]["nota"] = "retomada_apos_infra"; ok += 1
    save(lote, qs); print(f"retomar-infra: {ok} liberadas, {rej} rejeitadas por falha computacional da questão"); return ok + rej


def cmd_ingest(lote):
    cmd_retomar_infra(lote); infra_ok = qc.docker_disponivel()
    if not infra_ok: print("AVISO preflight: sandbox (Docker) indisponível; questões novas ficam em 'bloqueado_infra' (nada é rejeitado por isso)")
    qs = load(lote); mats = qc.carregar_curriculo(); fontes = qc.fontes_texto_oficial(); novos = alt = 0
    for f in sorted(glob.glob(os.path.join(bdir(lote), "autoria", "*.jsonl"))):
        area = os.path.basename(f)[:-6]
        if area in ("redacao_propostas", "teoria") or area.endswith("_teoria"): continue
        for raw in read_jsonl(f):
            q = qc.normalizar(raw); q["area"] = area; q["hash"] = qc.content_hash(q)
            q.pop("estado", None)
            ant = qs.get(q.get("id"))
            if ant and ant["hash"] == q["hash"]: continue  # inalterada: mantém o progresso
            if ant: alt += 1
            else: novos += 1
            q["historico"] = [{"etapa": "autoria", "estado": "rascunho", "em": HOJE}]; q["estado"] = "rascunho"; q["motivos"] = []
            if not q.get("id"): continue
            e, w = qc.estrutura(q, mats, fontes)
            if not e:
                e2 = [] if not infra_ok else qc.verificar_calculo(q)[0]
                if not infra_ok or e2 == [qc.INFRA]: e2 = [qc.INFRA]
                e += e2
            q["avisos"] = w
            if e == [qc.INFRA]: bloquear_infra(q); qs[q["id"]] = q; continue  # preserva a questão; retoma quando o sandbox voltar
            q["gabarito_mais_longa"] = qc.gabarito_mais_longa(q) if not e else None
            q["expira_em"] = qc.expira_em(q) if not e else None
            if e: rejeitar(q, "validacao_estrutural", e)
            else: mover(q, "aguardando_revisao", "validacao_estrutural")
            qs[q["id"]] = q
    save(lote, qs); print(f"ingest: {novos} novas, {alt} alteradas; total {len(qs)}")
    cmd_status(lote)


def acervo_index():
    p = os.path.join(qc.CONTENT, "state", "existing_questions.jsonl")
    ix = Index()
    for r in read_jsonl(p): ix.add("acervo:" + r["id"], r["prompt"], r.get("options") or [])
    return ix, os.path.exists(p)


def cmd_dedupe(lote):
    cmd_retomar_infra(lote); qs = load(lote); ix, tem = acervo_index()
    if not tem: print("AVISO: state/existing_questions.jsonl ausente (rode fetch_existing.py); dedupe só dentro do lote/lotes anteriores")
    for other in sorted(glob.glob(os.path.join(qc.CONTENT, "batches", "*", "estado", "questoes.jsonl"))):  # outros lotes: já aceitos
        if os.path.dirname(os.path.dirname(other)) == bdir(lote): continue
        for r in read_jsonl(other):
            if r["estado"] != "rejeitada": ix.add("lote:" + r["id"], r["enunciado"], r["alternativas"])
    n = 0
    for q in sorted(qs.values(), key=lambda x: x["id"]):
        if q["estado"] in ("rejeitada", "bloqueado_infra") or q.get("dedupe_ok") == q["hash"]: continue
        hit, s, tipo = ix.query(q["enunciado"], q["alternativas"], skip="lote:" + q["id"])
        if hit:
            n += 1; rejeitar(q, "deduplicacao", f"{tipo}:{hit}:{s:.2f}")
        else:
            q["dedupe_ok"] = q["hash"]; ix.add("lote:" + q["id"], q["enunciado"], q["alternativas"])  # a primeira ocorrência fica
    save(lote, qs); print(f"dedupe: {n} duplicatas rejeitadas (nada foi apagado do acervo)")


def cmd_blind_export(lote):
    qs = load(lote); por_area = collections.defaultdict(list)
    for q in qs.values():
        if q["estado"] == "aguardando_revisao":
            por_area[q["area"]].append({k: q[k] for k in ("id", "materia", "topico", "idioma", "enunciado", "alternativas") if k in q})
            mover(q, "em_revisao", "exportada_para_resolucao_cega")
    for a, rows in por_area.items(): write_jsonl(os.path.join(bdir(lote), "resolucao", f"{a}_cego.jsonl"), rows)
    save(lote, qs); print("blind-export:", {a: len(r) for a, r in por_area.items()})


EXIGE_EVIDENCIA = True  # resolução cega v2 (29/11/2026): concordância sem evidência proporcional NÃO vale como resolução independente
MIN_ANALISE = {"facil": 20, "medio": 30, "dificil": 45}
TIPOS_EVID = ("calculo", "conceito", "dispositivo", "interpretacao")


def evidencia_ok(r, q):
    """(ok, motivo). Exige análise por alternativa, evidência tipada, cálculo reproduzível quando numérico, dispositivo quando normativo e dúvidas estruturadas."""
    an = r.get("analise"); ev = r.get("evidencia") or {}; dv = r.get("duvidas")
    mn = MIN_ANALISE.get(q.get("dificuldade"), 30); n = len(q.get("alternativas") or [])
    if not (isinstance(an, list) and len(an) == n and all(isinstance(x, str) and len(x.strip()) >= mn for x in an)): return False, f"analise_por_alternativa_ausente_ou_curta(min {mn} caracteres x {n})"
    if len({x.strip().lower() for x in an}) < n: return False, "analise_repetida"
    if not isinstance(ev, dict) or ev.get("tipo") not in TIPOS_EVID or len(str(ev.get("texto") or "").strip()) < 40: return False, "evidencia_ausente_ou_curta"
    numerica = sum(c.isdigit() for c in q.get("enunciado", "")) >= 3 and ev.get("tipo") != "dispositivo"
    if (ev["tipo"] == "calculo" or (numerica and q.get("materia") in NUMERICAS)) and len(str(ev.get("calculo") or "").strip()) < 8: return False, "calculo_reproduzivel_ausente"
    if ev["tipo"] == "dispositivo" and len(str(ev.get("dispositivo") or "").strip()) < 5: return False, "dispositivo_ausente"
    if not isinstance(dv, list): return False, "duvidas_nao_estruturadas(use [] se nenhuma)"
    for d in dv:
        if not (isinstance(d, dict) and d.get("tipo") in ("ambiguidade", "fonte", "calculo", "enunciado") and len(str(d.get("descricao") or "")) >= 10): return False, "duvida_mal_formada"
    return True, ""


NUMERICAS = {"matematica", "matematica_financeira", "estatistica", "fisica", "quimica", "contabilidade_geral", "contabilidade_custos", "economia", "raciocinio_logico", "arquitetura_computadores", "redes"}


def cmd_ingest_resolution(lote):
    qs = load(lote); ok = bad = sem = 0; reabrir = collections.defaultdict(list)
    enchimento_analise = collections.Counter(" ".join(a.lower().split()[-4:]) for f in glob.glob(os.path.join(bdir(lote), "resolucao", "*_respostas.jsonl")) for r in read_jsonl(f) for a in (r.get("analise") or []) if isinstance(a, str))  # sufixo repetido = enchimento para atingir o mínimo
    for f in glob.glob(os.path.join(bdir(lote), "resolucao", "*_respostas.jsonl")):
        for r in read_jsonl(f):
            q = qs.get(r["id"])
            if not q or q["estado"] != "em_revisao": continue
            if EXIGE_EVIDENCIA:
                eok, em = evidencia_ok(r, q)
                if eok and any(enchimento_analise.get(" ".join(a.lower().split()[-4:]), 0) >= 5 for a in r["analise"]): eok, em = False, "analise_com_enchimento_repetido"
                if not eok: sem += 1; q["resolucao_pendente"] = "evidencia_insuficiente:" + em; reabrir[os.path.basename(f)].append(q["id"]); continue
                if any(d.get("tipo") in ("ambiguidade", "enunciado") for d in r["duvidas"]): r["ambigua"] = True  # dúvida estruturada de ambiguidade vale como ambígua
            q.pop("resolucao_pendente", None)
            q["resolucao"] = {k: r.get(k) for k in ("resposta", "confianca", "ambigua", "comentario")}
            if r.get("ambigua") or r.get("resposta") != q["gabarito"]:
                bad += 1; rejeitar(q, "resolucao_independente", f"divergente_ou_ambigua:resolvedor={r.get('resposta')}_gabarito={q['gabarito']}_ambigua={bool(r.get('ambigua'))}")
            else: ok += 1; q["resolucao_ok"] = True
    for nome, ids in reabrir.items(): write_jsonl(os.path.join(bdir(lote), "resolucao", nome.replace("_respostas", "_reabrir")), [{"id": i, "motivo": qs[i]["resolucao_pendente"]} for i in ids])
    save(lote, qs); print(f"ingest-resolution: {ok} concordam, {bad} rejeitadas, {sem} sem evidência suficiente (permanecem em revisão; ver *_reabrir.jsonl)")


def cmd_ingest_review(lote):
    qs = load(lote); fontes = qc.fontes_texto_oficial(); cont = collections.Counter()
    rf = collections.defaultdict(list)  # verificação de fontes COM web (tarefa revisao_fontes): o revisor pedagógico não tem WebFetch
    for f in glob.glob(os.path.join(bdir(lote), "revisao_reforcada", "*.jsonl")):
        for x in read_jsonl(f):
            if "id" in x and "fonte_verificada" in x: rf[x["id"]].append(x)
    for f in glob.glob(os.path.join(bdir(lote), "revisao", "*_revisao.jsonl")):
        for r in read_jsonl(f):
            q = qs.get(r["id"])
            if not q or q["estado"] != "em_revisao" or not q.get("resolucao_ok"): continue
            q["revisao"] = {k: r.get(k) for k in ("parecer", "qualidade_explicacao", "distratores", "fonte_verificada", "fonte_nota", "motivos", "enunciado_completo")}
            p = r.get("parecer"); mot = r.get("motivos") or []
            if p != "aprovado": rejeitar(q, "revisao_pedagogica", [f"{p}:" + "; ".join(mot)[:200]]); cont["rejeitada"] += 1; continue
            if (r.get("qualidade_explicacao") or 0) < 3 or r.get("distratores") == "fracos":
                rejeitar(q, "revisao_pedagogica", "explicacao_ou_distratores_abaixo_do_minimo"); cont["rejeitada"] += 1; continue
            if any(a.startswith("enunciado_curto:") for a in q.get("avisos", [])) and r.get("enunciado_completo") is not True:
                rejeitar(q, "revisao_pedagogica", "enunciado_curto_sem_confirmacao_de_completude"); cont["rejeitada"] += 1; continue
            normativa = q["materia"] in qc.NORMATIVAS
            web_ok = any(x.get("fonte_verificada") is True for x in rf.get(q["id"], []))
            if web_ok and r.get("fonte_verificada") is not True: q["revisao"]["fonte_verificada"] = True; q["revisao"]["fonte_nota"] = "[verificação web posterior] " + str((rf[q["id"]][-1].get("nota") or ""))[:200]
            if normativa and not web_ok and r.get("fonte_verificada") is not True:
                rejeitar(q, "verificacao_fontes", "sem_referencia_verificada"); cont["rejeitada"] += 1; continue
            mover(q, "aprovada_validacao_automatizada", "revisao_pedagogica")
            if q["materia"] in qc.ESPECIALISTA: mover(q, "revisao_especializada_pendente", "politica_juridica_contabil"); cont["especialista"] += 1
            else: mover(q, "publicavel", "gates_concluidos"); cont["publicavel"] += 1
    save(lote, qs); print("ingest-review:", dict(cont))


def cmd_status(lote):
    cmd_retomar_infra(lote); qs = load(lote); c = collections.Counter((q["area"], q["estado"]) for q in qs.values())
    est = collections.Counter(q["estado"] for q in qs.values()); print("estados:", dict(est))
    for a in sorted({k[0] for k in c}): print(f"  {a}: " + ", ".join(f"{e}={n}" for (aa, e), n in sorted(c.items()) if aa == a))
    for a in sorted({q["area"] for q in qs.values()}):
        arr = [q for q in qs.values() if q["area"] == a and q.get("gabarito_mais_longa") is not None]
        if arr:
            r = sum(q["gabarito_mais_longa"] for q in arr) / len(arr); g = collections.Counter(q["gabarito"] for q in arr)
            print(f"  [{a}] correta=mais longa em {r:.0%} (alerta >35%){' <<< VIÉS' if r > .35 else ''}; gabarito A-D {[g[i] for i in range(4)]}")


def sql_str(s): return "'" + str(s).replace("'", "''") + "'"
def sql_arr(a): return "array[" + ",".join(sql_str(x) for x in a) + "]"

def cmd_export_sql(lote):
    qs = [q for q in load(lote).values() if q["estado"] == "publicavel"]
    out = [f"-- Lote {lote}: SOMENTE staging (invisível ao app). Gerado por pipeline/run.py. Promoção ao catálogo só com autorização do dono.",
           "begin;", f"insert into content_batches (code, version, description, status) values ({sql_str(lote)}, 1, 'lote gerado pelo pipeline', 'em_staging') on conflict (code) do nothing;"]
    import embaralhar  # visão exportada: alternativas embaralhadas por código (ver embaralhar.py); o estado do pipeline não muda
    for q in sorted((embaralhar.aplicar(x) for x in qs), key=lambda x: x["id"]):
        prov = {"origin": q["origem"], "refs": q.get("referencias", []), "ordem_original": q.get("ordem_original"), "embaralhada": q.get("embaralhada", False)}
        if q["origem"] == "licenciada_aberta": prov.update(q["fonte_licenciada"])  # proveniência exigida pela constraint de staging
        out.append("insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, locale, prompt, options, correct_index, explanation, difficulty, preserve_option_order, provenance, validation_state, reference_date, expires_at) "
                   f"select b.id, {sql_str(q['id'])}, {sql_str(q['materia'])}, {sql_str(q['topico'])}, {sql_arr(q['categorias'])}, {sql_str(q.get('idioma', 'pt-BR'))}, {sql_str(q['enunciado'])}, {sql_arr(q['alternativas'])}, {q['gabarito']}, {sql_str(q['explicacao'])}, {sql_str(q['dificuldade'])}, {'true' if q.get('preserve_option_order') else 'false'}, {sql_str(json.dumps(prov, ensure_ascii=False))}::jsonb, 'publicavel', "
                   f"{sql_str(q['data_referencia']) + '::date' if q.get('data_referencia') else 'null'}, {sql_str(q['expira_em']) + '::date' if q.get('expira_em') else 'null'} from content_batches b where b.code = {sql_str(lote)} on conflict (batch_id, source_key) do nothing;")
    out.append("commit;")
    p = os.path.join(bdir(lote), "export", f"staging_{lote}.sql"); os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n"); print(f"export-sql: {len(qs)} questões publicáveis -> {p}")


def cmd_report(lote=None):
    inv = json.load(open(os.path.join(qc.CONTENT, "state", "inventory.json"), encoding="utf-8"))
    allq = []
    for f in sorted(glob.glob(os.path.join(qc.CONTENT, "batches", "*", "estado", "questoes.jsonl"))):
        allq += [dict(q, lote=os.path.basename(os.path.dirname(os.path.dirname(f)))) for q in read_jsonl(f)]
    est = collections.Counter(q["estado"] for q in allq)
    uniq = {q["id"] for q in allq}  # cada questão é UM registro com várias categorias: total único não soma duplicidade
    L = ["# Cobertura do acervo (atualizável)\n", f"Gerado por `python tool/content/pipeline/run.py report` em {HOJE}. **Planejado ≠ concluído**: só `publicavel` conta como aprovada; nada foi publicado a usuários.\n",
         "## Totais únicos\n", f"- Acervo ativo hoje (produção, {inv['data_consulta']}): **{inv['totais']['questoes']}** questões (legado; sem classificação por categoria; origem 'legado não registrado').",
         f"- Questões novas produzidas nos lotes: **{len(uniq)}** (únicas por id).",
         f"- Aprovadas e publicáveis (todos os gates, ficam em staging): **{est['publicavel']}**.", f"- Aprovadas na validação automatizada, **revisão especializada humana pendente**: **{est['revisao_especializada_pendente']}**.",
         f"- Rejeitadas: **{est['rejeitada']}** · em andamento (rascunho/aguardando/em revisão): **{est['rascunho'] + est['aguardando_revisao'] + est['em_revisao'] + est['aprovada_validacao_automatizada']}** · desatualizadas: {est['desatualizada']}.",
         f"- Total único potencial no catálogo se tudo for autorizado: {inv['totais']['questoes']} + {est['publicavel']} (+ {est['revisao_especializada_pendente']} após revisão humana).\n",
         "## Por matéria (novas, estado atual)\n", "| Matéria | publicável | espec. pendente | rejeitada | outras |", "|---|---:|---:|---:|---:|"]
    pm = collections.defaultdict(collections.Counter)
    for q in allq: pm[q.get("materia") or "(sem matéria: linha inválida)"][q["estado"]] += 1
    for m, c in sorted(pm.items()): L.append(f"| {m} | {c['publicavel']} | {c['revisao_especializada_pendente']} | {c['rejeitada']} | {sum(c.values()) - c['publicavel'] - c['revisao_especializada_pendente'] - c['rejeitada']} |")
    L += ["\n## Por categoria (questões únicas; uma questão em 2 categorias aparece nas duas linhas mas conta 1 no total)\n", "| Categoria | publicável | espec. pendente |", "|---|---:|---:|"]
    for cat in qc.CATEGORIAS:
        L.append(f"| {cat} | {sum(1 for q in allq if cat in q.get('categorias', []) and q['estado'] == 'publicavel')} | {sum(1 for q in allq if cat in q.get('categorias', []) and q['estado'] == 'revisao_especializada_pendente')} |")
    L += ["\n## Por dificuldade (publicável + espec. pendente)\n", "| Dificuldade | n |", "|---|---:|"]
    ok = [q for q in allq if q["estado"] in ("publicavel", "revisao_especializada_pendente")]
    for d in qc.DIFICULDADES: L.append(f"| {d} | {sum(1 for q in ok if q.get('dificuldade') == d)} |")
    L += ["\n## Por origem\n", "| Origem | n |", "|---|---:|", f"| legado_nao_registrado | {inv['totais']['questoes']} |"]
    for o in qc.ORIGENS: L.append(f"| {o} | {sum(1 for q in allq if q.get('origem') == o)} |")
    L += ["\n## Motivos de rejeição (etapa)\n", "| Etapa | n |", "|---|---:|"]
    mot = collections.Counter(m.split(":")[0] for q in allq if q["estado"] == "rejeitada" for m in q.get("motivos", [])[:1])
    for k, n in mot.most_common(): L.append(f"| {k} | {n} |")
    L.append("\n## Metas (ver MATRIZ_CURRICULAR.md)\n\nA meta de 20 mil questões aprovadas é de planejamento; o estoque real é o das tabelas acima.\n")
    open(os.path.join(ROOT, "docs", "content", "COBERTURA.md"), "w", encoding="utf-8", newline="\n").write("\n".join(L)); print("report: docs/content/COBERTURA.md")


def backup_estado(lote):
    """Preserva a versão anterior do estado antes de qualquer reprocessamento (batches/<lote>/versoes/)."""
    import shutil
    d = os.path.join(bdir(lote), "versoes"); os.makedirs(d, exist_ok=True)
    dst = os.path.join(d, f"questoes.{datetime.datetime.now():%Y%m%d-%H%M%S}.jsonl"); shutil.copyfile(estado_path(lote), dst); return dst


def cmd_reabrir(lote):
    """Reabre (sem regenerar) rejeições SÓ estruturais que passam a ser válidas (matriz/fonte/categoria corrigidas). Preserva id, hash e histórico.
    Depois: dedupe -> blind-export -> resolução cega -> revisão (as etapas de IA continuam obrigatórias)."""
    qs = load(lote); mats = qc.carregar_curriculo(); fontes = qc.fontes_texto_oficial(); n = 0; ainda = collections.Counter()
    cand = [q for q in qs.values() if q["estado"] == "rejeitada" and q["historico"][-1].get("etapa") == "validacao_estrutural"
            and all(m.startswith("validacao_estrutural:") for m in q.get("motivos", []))]
    if cand: print("backup:", backup_estado(lote))
    for q in cand:
        e, w = qc.estrutura(q, mats, fontes)
        if not e: e, _ = qc.verificar_calculo(q)
        if e: ainda[e[0]] += 1; continue
        q["motivos_anteriores"] = q.get("motivos", []); q["motivos"] = []; q["avisos"] = w
        q["gabarito_mais_longa"] = qc.gabarito_mais_longa(q); q["expira_em"] = qc.expira_em(q)
        mover(q, "aguardando_revisao", "reaberta_estrutura_corrigida"); n += 1
    save(lote, qs); print(f"reabrir: {n} reabertas; ainda inválidas: {dict(ainda)}")


def cmd_herdar_resolucao(lote):
    """Reparo com `reparo_de` cujo enunciado, alternativas e gabarito são IDÊNTICOS ao original (já com resolução independente correta): a resolução cega continua
    válida para esta versão e é herdada (comparação determinística, não declaração do agente). Qualquer mudança nesses campos exige nova resolução cega."""
    qs = load(lote); n = 0
    for q in qs.values():
        o = qs.get(q.get("reparo_de"))
        if q["estado"] != "aguardando_revisao" or not o or not o.get("resolucao_ok"): continue
        if (q["enunciado"], q["alternativas"], q["gabarito"]) != (o["enunciado"], o["alternativas"], o["gabarito"]): continue
        q["resolucao"] = o["resolucao"]; q["resolucao_ok"] = True; q["resolucao_herdada_de"] = o["id"]
        mover(q, "em_revisao", "resolucao_herdada_de_" + o["id"]); n += 1
    save(lote, qs); print(f"herdar-resolucao: {n} herdadas (seguem para revisão pedagógica independente)")


def cmd_ingest_fontes(lote):
    """Fecha a lacuna do pipeline: `revisao_reforcada/*.jsonl` (tarefa revisao_fontes com WebFetch) nunca era lida por ingest-review.
    Só considera rejeição por `verificacao_fontes` com parecer pedagógico aprovado, resolução correta e verificação POSTERIOR fonte_verificada=true.
    Sem --aplicar apenas grava a proposta (state/proposta_ingest_fontes_<lote>.json). Com --aplicar -> revisao_especializada_pendente (humano continua obrigatório)."""
    aplicar = "--aplicar" in sys.argv; qs = load(lote); rf = {}
    for f in glob.glob(os.path.join(qc.CONTENT, "batches", "*", "revisao_reforcada", "*.jsonl")):
        for r in read_jsonl(f):
            if "id" in r and "fonte_verificada" in r: rf.setdefault(r["id"], []).append(r)
    prop = []
    for q in qs.values():
        r = q.get("revisao") or {}
        if q["estado"] != "rejeitada" or q["historico"][-1].get("etapa") != "verificacao_fontes" or not q.get("resolucao_ok"): continue
        if r.get("parecer") != "aprovado" or (r.get("qualidade_explicacao") or 0) < 3 or r.get("distratores") == "fracos": continue
        v = [x for x in rf.get(q["id"], []) if x.get("fonte_verificada") is True]
        if v: prop.append({"id": q["id"], "materia": q["materia"], "nota": (v[-1].get("nota") or v[-1].get("fonte_nota") or "")[:240]})
    p = os.path.join(qc.CONTENT, "state", f"proposta_ingest_fontes_{lote}.json"); json.dump(prop, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    if aplicar and prop:
        print("backup:", backup_estado(lote)); ids = {x["id"]: x["nota"] for x in prop}
        for i, nota in ids.items():
            q = qs[i]; q["revisao"]["fonte_verificada"] = True; q["revisao"]["fonte_nota"] = "[ingest-fontes] " + nota
            q["motivos_anteriores"] = q.get("motivos", []); q["motivos"] = []
            mover(q, "aprovada_validacao_automatizada", "verificacao_fontes_reingerida")
            if q["materia"] in qc.ESPECIALISTA: mover(q, "revisao_especializada_pendente", "politica_juridica_contabil")
            else: mover(q, "publicavel", "gates_concluidos")
        save(lote, qs)
    print(f"ingest-fontes: {len(prop)} elegíveis ({'APLICADO' if aplicar else 'proposta apenas; use --aplicar'}) -> {p}")


CMDS = {"retomar-infra": cmd_retomar_infra, "ingest": cmd_ingest, "dedupe": cmd_dedupe, "blind-export": cmd_blind_export, "ingest-resolution": cmd_ingest_resolution,
        "ingest-review": cmd_ingest_review, "reabrir": cmd_reabrir, "herdar-resolucao": cmd_herdar_resolucao, "ingest-fontes": cmd_ingest_fontes, "status": cmd_status, "export-sql": cmd_export_sql, "report": cmd_report, "gabaritos": lambda *_: __import__("gabaritos").main()}

if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in CMDS: sys.exit(__doc__)
    CMDS[sys.argv[1]](*(sys.argv[2:3] or []))
