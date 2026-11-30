"""Promoção das questões aprovadas pela revisão por agentes (aprovada + corrigida_aprovada). Produção = QA; REVERSÍVEL.
  python revisao_agentes_promocao.py <alvo> preparar|backup|migracao|nos|staging|promover|registro|verificar|reverter [--dir DIR]
alvo = prod (Management API, token do cofre) | pgtest (docker). Fluxo: preparar (local, gera state/revisao_agentes/promocao.json) -> backup -> migracao -> nos ->
staging -> promover (content_promote_batch, um lote por vez) -> registro (content_review_registry, todas as decisões) -> verificar.
- Texto: padrão editorial já aplicado em `consolidar`; aqui embaralhar.aplicar (gabarito/explicação coerentes). Só pt-BR (en/es das questões não existem; dono aceitou).
- Nós: matérias do curriculum 'novas' -> nó RAIZ por tópico (id md5 'aura-content:no-novas:<key>', igual novas_materias.py) com en/es (novas_i18n.txt + revisao_i18n.txt);
  matérias antigas (tópico por título) -> nó existente (sem filhos) ou nó 'Questões complementares' (md5 'aura-content:no-complementar:<id>'); ambíguo/inexistente fica de fora (relatado).
- reverter: content_unpromote_batch dos lotes r* + apaga nós criados por este script (traduções/vínculos saem por cascade) + apaga linhas do registro. Recusa se houver histórico de usuário."""
import collections, datetime, hashlib, json, os, subprocess, sys, urllib.error, urllib.request, uuid

AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(AQUI, ".."))
sys.path[:0] = [AQUI, os.path.join(C, "lib"), os.path.join(C, "pipeline")]
REF = "cesuqfgrtcitatxvokez"; VAULT = os.path.expanduser("~/.config/claude-secrets/vault.ps1")
ST = os.environ.get("REVISAO_ST") or os.path.join(C, "state", "revisao_agentes"); PROTO = os.environ.get("REVISAO_PROTO", "revisao-agentes-v1"); LOTE0 = int(os.environ.get("REVISAO_LOTE0", "1")); PROMO = os.path.join(ST, "promocao.json")
DATA = "20261201"; TAM = 300
MIG = os.path.join(C, "..", "..", "supabase", "migrations", "20261223000100_content_review_registry.sql")
q = lambda s: "'" + str(s).replace("'", "''") + "'"
arr = lambda a: "array[" + ",".join(q(x) for x in a) + "]"
uuid5 = lambda s: str(uuid.UUID(hashlib.md5(s.encode()).hexdigest()))
nid = lambda key: uuid5("aura-content:no-novas:" + key)
cid_ = lambda parent: uuid5("aura-content:no-complementar:" + parent)
CAT = {"E": "enem", "V": "vestibular", "C": "concurso"}
ICON = {"Gestão": "📊", "Tecnologia e Computação": "💻", "Finanças": "💰", "Direito": "⚖️", "Educação": "🎓", "Matemática e Raciocínio": "🧮", "Humanas": "🧠", "Saúde": "🩺", "Linguagens": "📝"}
SUBJ = {  # as 27 matérias sem questões em produção: (pt, en, es)
    "afo": ("Administração Financeira e Orçamentária", "Public Financial and Budget Management", "Administración Financiera y Presupuestaria"),
    "contabilidade_publica": ("Contabilidade Pública", "Public Accounting", "Contabilidad Pública"),
    "dir_administrativo": ("Direito Administrativo", "Administrative Law", "Derecho Administrativo"),
    "dir_ambiental": ("Direito Ambiental", "Environmental Law", "Derecho Ambiental"),
    "dir_civil": ("Direito Civil", "Civil Law", "Derecho Civil"),
    "dir_constitucional": ("Direito Constitucional", "Constitutional Law", "Derecho Constitucional"),
    "dir_consumidor": ("Direito do Consumidor", "Consumer Law", "Derecho del Consumidor"),
    "dir_eleitoral": ("Direito Eleitoral", "Electoral Law", "Derecho Electoral"),
    "dir_empresarial": ("Direito Empresarial", "Business Law", "Derecho Empresarial"),
    "dir_internacional_publico": ("Direito Internacional Público", "Public International Law", "Derecho Internacional Público"),
    "dir_penal": ("Direito Penal", "Criminal Law", "Derecho Penal"),
    "dir_previdenciario": ("Direito Previdenciário", "Social Security Law", "Derecho Previsional"),
    "dir_proc_civil": ("Direito Processual Civil", "Civil Procedure", "Derecho Procesal Civil"),
    "dir_proc_penal": ("Direito Processual Penal", "Criminal Procedure", "Derecho Procesal Penal"),
    "dir_proc_trabalho": ("Direito Processual do Trabalho", "Labor Procedure", "Derecho Procesal del Trabajo"),
    "dir_trabalho": ("Direito do Trabalho", "Labor Law", "Derecho del Trabajo"),
    "dir_tributario": ("Direito Tributário", "Tax Law", "Derecho Tributario"),
    "direitos_humanos": ("Direitos Humanos", "Human Rights", "Derechos Humanos"),
    "educacao_inclusiva": ("Educação Inclusiva", "Inclusive Education", "Educación Inclusiva"),
    "etica_empresarial": ("Ética Empresarial", "Business Ethics", "Ética Empresarial"),
    "etica_servico_publico": ("Ética no Serviço Público", "Public Service Ethics", "Ética en el Servicio Público"),
    "gestao_escolar": ("Gestão Escolar", "School Management", "Gestión Escolar"),
    "legislacao_educacional": ("Legislação Educacional", "Education Legislation", "Legislación Educativa"),
    "legislacao_especifica": ("Legislação Específica", "Specific Legislation", "Legislación Específica"),
    "licitacoes_contratos": ("Licitações e Contratos", "Public Procurement and Contracts", "Licitaciones y Contratos"),
    "redacao_oficial": ("Redação Oficial", "Official Writing", "Redacción Oficial"),
    "saude_publica_sus": ("Saúde Pública e SUS", "Public Health and SUS", "Salud Pública y SUS"),
}
alvo, fase = sys.argv[1], sys.argv[2]
arg = lambda k, d=None: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d
DIR = arg("--dir", r"C:\dev\aura-backups\20261201_revisao")


def _pat():
    return subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", VAULT, "get", "--id", "supabase.aprovaura.production.pat"], capture_output=True, text=True, check=True).stdout.strip()


def run(sql):
    """Executa; devolve o objeto da coluna `j` da última linha, ou as linhas."""
    if alvo == "prod":
        req = urllib.request.Request(f"https://api.supabase.com/v1/projects/{REF}/database/query", data=json.dumps({"query": sql}).encode("utf-8"),
                                     headers={"Authorization": "Bearer " + _pat(), "Content-Type": "application/json", "User-Agent": "aura-revisao-agentes/1"})
        try:
            with urllib.request.urlopen(req, timeout=300) as r: rows = json.loads(r.read().decode("utf-8"))
        except urllib.error.HTTPError as e: raise SystemExit("ERRO SQL: " + e.read().decode("utf-8", "replace")[:800])
        return rows[-1]["j"] if isinstance(rows, list) and rows and "j" in rows[-1] else rows
    r = subprocess.run(["docker", "exec", "-i", "pgtest", "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1", "-q", "-t", "-A"], input=sql.encode("utf-8"), capture_output=True)
    if r.returncode: raise SystemExit("ERRO SQL: " + r.stderr.decode("utf-8", "replace")[-800:])
    ls = [x for x in r.stdout.decode("utf-8").splitlines() if x.strip().startswith(("{", "["))]
    return json.loads(ls[-1]) if ls else None


def jl(p): return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]


def i18n():
    tr = {}
    for f in ("novas_i18n.txt", "revisao_i18n.txt"):
        for l in open(os.path.join(AQUI, f), encoding="utf-8"):
            if l.strip(): k, en, es = l.rstrip("\n").split("|"); tr[k] = (en, es)
    return tr


def preparar():
    """Gera promocao.json: questões prontas p/ staging + plano de nós. Local (lê produção só para o mapa de nós antigos)."""
    import embaralhar
    from prodread import select
    cur = json.load(open(os.path.join(C, "curriculum", "curriculum.json"), encoding="utf-8"))
    slugs = {s["slug"]: s for s in cur["novas"]}; tr = i18n()
    ap = jl(os.path.join(ST, "aprovadas.jsonl")); vistos = set(); itens = []; fora = collections.Counter(); nos = {}; compl = {}
    nodes = select("select id, subject, parent_id, title from catalog_nodes"); filhos = collections.Counter(n["parent_id"] for n in nodes if n["parent_id"])
    por_titulo = collections.defaultdict(list)
    for n in nodes: por_titulo[(n["subject"], n["title"])].append(n)
    for a in sorted(ap, key=lambda x: x["id"]):
        mat, key = a["materia"], a["topico"]
        s = slugs.get(mat); ids = {t["id"]: t for t in s["topicos"]} if s else {}
        if key in ids:  # tópico do curriculum 'novas': nó raiz por tópico
            no = nid(key)
            if key not in nos and key not in tr: fora["topico_novo_sem_traducao_de_no:" + key] += 1; continue
            if key not in nos:
                en, es = tr[key]
                nos[key] = {"id": no, "key": key, "subject": mat, "pt": ids[key]["nome"], "en": en, "es": es, "area": s["area"], "ord": list(ids).index(key), "cats": sorted({CAT[c] for c in s["categorias"]})}
            nos[key]["cats"] = sorted(set(nos[key]["cats"]) | set(a["categorias"] or []))
        else:  # matéria antiga, tópico por título
            ns = por_titulo.get((mat, key.split(".", 1)[1]), [])
            if len(ns) != 1: fora["topico_ambiguo_ou_inexistente"] += 1; continue
            n = ns[0]
            if not filhos.get(n["id"]): no = n["id"]
            else:
                no = cid_(n["id"]); compl[no] = {"id": no, "subject": mat, "parent_id": n["id"]}
            nos.setdefault(key, {"id": no, "key": key, "subject": mat, "existente": True})
        qq = {"id": a["id"], "alternativas": a["alternativas"], "gabarito": a["gabarito"], "explicacao": a["explicacao"]}
        e = embaralhar.aplicar(qq)
        if a["enunciado"] in vistos: fora["duplicada_no_lote"] += 1; continue
        vistos.add(a["enunciado"])
        itens.append({"id": a["id"], "materia": mat, "topico": key, "categorias": a["categorias"] or [CAT[c] for c in (s or {"categorias": ["C"]})["categorias"]],
                      "enunciado": a["enunciado"], "alternativas": e["alternativas"], "gabarito": e["gabarito"], "explicacao": e["explicacao"], "dificuldade": a["dificuldade"],
                      "origem": a.get("origem") or "autoral", "referencias": a.get("referencias") or [], "data_referencia": a.get("data_referencia"), "expira_em": a.get("expira_em"),
                      "embaralhada": bool(e.get("embaralhada")), "ordem_original": e.get("ordem_original"), "gabarito_antes": a["gabarito"], "classificacao": a["classificacao"]})
    lotes = [(f"acervo-{DATA}-r{i // TAM + LOTE0:03d}", itens[i:i + TAM]) for i in range(0, len(itens), TAM)]
    json.dump({"itens": itens, "nos": list(nos.values()), "complementares": list(compl.values()), "fora": dict(fora), "lotes": [c for c, _ in lotes]}, open(PROMO, "w", encoding="utf-8"), ensure_ascii=False)
    print(json.dumps({"itens": len(itens), "nos": len(nos), "novos_raiz": sum(1 for n in nos.values() if not n.get("existente")), "complementares": len(compl), "fora": dict(fora), "lotes": [(c, len(i)) for c, i in lotes]}, ensure_ascii=False))


def P(): return json.load(open(PROMO, encoding="utf-8"))


def sql_nos(p):
    s = ["begin;"]
    for n in p["nos"]:
        if n.get("existente"): continue
        sp = SUBJ.get(n["subject"]) or (n["subject"], n["subject"], n["subject"])
        s.append(f"insert into catalog_nodes (id, subject, parent_id, title, description, icon, order_index) values ({q(n['id'])}, {q(n['subject'])}, null, {q(n['pt'])}, {q(sp[0])}, {q(ICON.get(n['area'], '📚'))}, {n['ord']}) on conflict (id) do nothing;")
        for loc, t, d in (("en", n["en"], sp[1]), ("es", n["es"], sp[2])):
            s.append(f"insert into catalog_node_translations (catalog_node_id, locale, title, description) values ({q(n['id'])}, '{loc}', {q(t)}, {q(d)}) on conflict do nothing;")
        for c in n["cats"]:
            s.append(f"insert into catalog_node_categories (catalog_node_id, category) values ({q(n['id'])}, {q(c)}) on conflict do nothing;")
    for n in p["complementares"]:
        s.append(f"insert into catalog_nodes (id, subject, parent_id, title, description, icon, order_index) select {q(n['id'])}, {q(n['subject'])}, {q(n['parent_id'])}, 'Questões complementares', 'Mais questões deste tema', '📝', "
                 f"coalesce((select max(order_index) from catalog_nodes where parent_id={q(n['parent_id'])}),0)+1 on conflict (id) do nothing;")
        for loc, t, d in (("en", "Additional questions", "More questions on this topic"), ("es", "Preguntas complementarias", "Más preguntas de este tema")):
            s.append(f"insert into catalog_node_translations (catalog_node_id, locale, title, description) values ({q(n['id'])}, '{loc}', {q(t)}, {q(d)}) on conflict do nothing;")
    s += ["commit;", "select json_build_object('nos',(select count(*) from catalog_nodes),'trad',(select count(*) from catalog_node_translations),'cat',(select count(*) from catalog_node_categories)) j;"]
    return "\n".join(s)


def sql_staging(code, itens):
    s = ["begin;", f"insert into content_batches (code, version, description, status) values ({q(code)}, 1, 'revisao por agentes (revisao-agentes-v1) - aprovadas e corrigidas-aprovadas', 'em_staging') on conflict (code) do nothing;"]
    for d in itens:
        prov = {"origin": d["origem"], "refs": d["referencias"], "embaralhada": d["embaralhada"], "id_pipeline": d["id"], "revisor_tipo": "agente_ia", "classificacao": d["classificacao"], "protocolo": PROTO}
        dr = q(d["data_referencia"]) + "::date" if d["data_referencia"] else "null"
        ex = q(d["expira_em"]) + "::date" if d["expira_em"] else "null"
        s.append("insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, locale, prompt, options, correct_index, explanation, difficulty, provenance, validation_state, reference_date, expires_at) "
                 f"select b.id, {q(d['id'])}, {q(d['materia'])}, {q(d['topico'])}, {arr(d['categorias'])}, 'pt-BR', {q(d['enunciado'])}, {arr(d['alternativas'])}, {d['gabarito']}, {q(d['explicacao'])}, {q(d['dificuldade'])}, "
                 f"{q(json.dumps(prov, ensure_ascii=False))}::jsonb, 'publicavel', {dr}, {ex} from content_batches b where b.code = {q(code)} on conflict (batch_id, source_key) do nothing;")
    s += ["commit;", f"select json_build_object('lote', {q(code)}, 'staging', (select count(*) from content_question_staging s join content_batches b on b.id=s.batch_id where b.code={q(code)})) j;"]
    return "\n".join(s)


def sql_promover(code, mapa):
    ordem = ("update questions q set order_index = o.base + o.rn from (select s.promoted_question_id id, row_number() over (partition by q2.catalog_node_id order by md5(s.source_key)) rn, "
             "(select coalesce(max(l.order_index),0) from questions l where l.catalog_node_id=q2.catalog_node_id and l.order_index>0) base "
             f"from content_question_staging s join questions q2 on q2.id=s.promoted_question_id where s.batch_id=(select id from content_batches where code={q(code)})) o where q.id=o.id and q.order_index=0;")
    return (f"begin;\nselect content_promote_batch({q(code)}, {q(json.dumps(mapa))}::jsonb);\n{ordem}\ncommit;\n"
            f"select json_build_object('lote', {q(code)}, 'promovidas', (select count(*) from content_question_staging s join content_batches b on b.id=s.batch_id where b.code={q(code)} and s.promoted_question_id is not null)) j;")


STAT = ("select json_build_object('questions',(select count(*) from questions),'antigas_md5',(select md5(string_agg(q.id::text||q.catalog_node_id::text||q.prompt||array_to_string(q.options,'|')||q.correct_index||coalesce(q.explanation,'')||q.difficulty, ',' order by q.id)) "
        "from questions q where q.id not in (select question_id from question_provenance)), 'antigas',(select count(*) from questions q where q.id not in (select question_id from question_provenance)),"
        "'md5_todas_anteriores',(select md5(string_agg(q.id::text||q.catalog_node_id::text||q.prompt||array_to_string(q.options,'|')||q.correct_index||coalesce(q.explanation,'')||q.difficulty, ',' order by q.id)) from questions q where q.id not in (select promoted_question_id from content_question_staging where promoted_question_id is not null and batch_id in (select id from content_batches where code like 'acervo-%-r%'))),"
        "'prov',(select count(*) from question_provenance),'nos',(select count(*) from catalog_nodes),'trad',(select count(*) from catalog_node_translations),'ncat',(select count(*) from catalog_node_categories),"
        "'qcat',(select count(*) from question_categories),'dup',(select count(*)-count(distinct prompt) from questions),"
        "'materias_com_questao',(select count(distinct n.subject) from questions qq join catalog_nodes n on n.id=qq.catalog_node_id),"
        "'q_em_no_com_filhos',(select count(*) from questions qq where exists (select 1 from catalog_nodes c where c.parent_id=qq.catalog_node_id))) j;")


def backup():
    from prodread import select
    os.makedirs(DIR, exist_ok=True); man = {}
    for t, order in [("catalog_nodes", "id"), ("catalog_node_translations", "catalog_node_id,locale"), ("catalog_node_categories", "catalog_node_id,category"), ("questions", "id"),
                     ("question_categories", "question_id,category"), ("question_provenance", "question_id"), ("question_translations", "question_id,locale"),
                     ("content_batches", "code"), ("content_question_staging", "batch_id,source_key")]:
        rows = select(f"select * from {t} order by {order}"); p = os.path.join(DIR, t + ".jsonl")
        with open(p, "w", encoding="utf-8", newline="\n") as f:
            for r in rows: f.write(json.dumps(r, ensure_ascii=False, sort_keys=True) + "\n")
        man[t] = {"linhas": len(rows), "sha256": hashlib.sha256(open(p, "rb").read()).hexdigest()}
    for t, k in [("user_question_progress", "id::text||question_id::text"), ("user_question_favorites", "user_id::text||question_id::text")]:
        try: r = select(f"select count(*) n, md5(coalesce(string_agg({k}, ',' order by {k}),'')) h from {t}")[0]; man["usuario:" + t] = {"linhas": r["n"], "md5_chaves": r["h"]}
        except SystemExit: pass
        except Exception as e: man["usuario:" + t] = {"erro": str(e)[:100]}
    man["stat_antes"] = select(STAT)[0]["json_build_object"] if False else None
    man["gerado_em"] = datetime.datetime.now().isoformat(timespec="seconds")
    json.dump(man, open(os.path.join(DIR, "MANIFESTO.json"), "w"), indent=1); print(json.dumps(man, indent=1)[:1500])


def registro():
    reg = jl(os.environ.get("REVISAO_REG") or os.path.join(C, "registro", "revisao_agentes.jsonl")); p = P(); mapa_q = {}
    s = ["begin;"]
    for r in reg:
        s.append("insert into content_review_registry (source_key, batch_code, protocolo, materia, topico, classificacao, revisor_tipo, revisores, motivos, fontes_verificadas, vigencia, dificuldade_final, texto_sha256, reviewed_on) values "
                 f"({q(r['id'])}, null, {q(PROTO)}, {q(r['materia'])}, {q(r.get('topico'))}, {q(r['classificacao'])}, 'agente_ia', {q(json.dumps(r['revisores'], ensure_ascii=False))}::jsonb, {q(json.dumps(r['motivos'], ensure_ascii=False))}::jsonb, "
                 f"{q(json.dumps(r['fontes_verificadas'], ensure_ascii=False))}::jsonb, {q(r.get('vigencia'))}, {q(r.get('dificuldade_final'))}, {q(r.get('texto_sha256'))}, {q(r['data'])}::date) on conflict (source_key, protocolo) do nothing;")
    # vincula a questão promovida (id determinístico md5(code:source_key))
    s.append("update content_review_registry g set question_id = s.promoted_question_id, batch_code = b.code from content_question_staging s join content_batches b on b.id = s.batch_id "
             "where s.source_key = g.source_key and g.protocolo = '"+PROTO+"' and b.code like 'acervo-%-r%' and s.promoted_question_id is not null;")
    s += ["commit;", "select json_build_object('registro',(select count(*) from content_review_registry),'vinculadas',(select count(question_id) from content_review_registry)) j;"]
    print(run("\n".join(s)))


def main():
    if fase == "preparar": return preparar()
    if fase == "backup": return backup()
    if fase == "migracao":
        print(run("begin;\n" + open(MIG, encoding="utf-8").read() + "\ncommit;\nselect json_build_object('ok', true) j;")); return
    if fase == "registro": return registro()
    p = P()
    if fase == "nos": print(run(sql_nos(p)))
    elif fase == "staging":
        for code, itens in zip(p["lotes"], [p["itens"][i:i + TAM] for i in range(0, len(p["itens"]), TAM)]): print(run(sql_staging(code, itens)), flush=True)
    elif fase == "promover":
        mapa = {n["key"]: n["id"] for n in p["nos"]}
        for code in p["lotes"]:
            if arg("--lote") and not code.endswith(arg("--lote")): continue
            print(run(sql_promover(code, mapa)), flush=True)
    elif fase == "verificar":
        print(run(STAT) if alvo == "pgtest" else __import__("prodread").select(STAT))
    elif fase == "reverter":
        ids = ",".join(q(n["id"]) for n in p["nos"] if not n.get("existente")) + ("," if any(not n.get("existente") for n in p["nos"]) and p["complementares"] else "") + ",".join(q(n["id"]) for n in p["complementares"])
        if PROTO != "revisao-agentes-v1":  # lote compartilhado com outras sessões: reverte SÓ os ids desta rodada (nada de unpromote_batch, não apaga nós)
            ks = ",".join(q(i["id"]) for i in p["itens"]); lotes = ",".join(q(c) for c in p["lotes"])
            sel = f"(select s.promoted_question_id from content_question_staging s join content_batches b on b.id=s.batch_id where b.code in ({lotes}) and s.source_key in ({ks}) and s.promoted_question_id is not null)"
            s = ["begin;", f"do $$ begin if exists (select 1 from questions q where q.id in {sel} and (exists (select 1 from user_question_progress x where x.question_id=q.id) or exists (select 1 from user_question_favorites x where x.question_id=q.id) "
                 f"or exists (select 1 from mock_exam_items x where x.question_id=q.id) or exists (select 1 from question_reports x where x.question_id=q.id))) then raise exception 'ha historico de usuario; reverta por desativacao'; end if; end $$;",
                 f"delete from content_review_registry where protocolo={q(PROTO)};", f"delete from questions where id in {sel};",
                 f"delete from content_question_staging where source_key in ({ks}) and batch_id in (select id from content_batches where code in ({lotes}));", "commit;", "select json_build_object('ok', true) j;"]
            print(run(chr(10).join(s))); return
        ids = ""  # rodadas seguintes não apagam nós (podem ser da rodada 1)
        s = ["begin;"] + [f"select content_unpromote_batch({q(c)}) from content_batches where code={q(c)} and status='promovido';" for c in p["lotes"]]
        s += ["delete from content_review_registry where protocolo='"+PROTO+"';"] + ([f"delete from catalog_nodes where id in ({ids});"] if ids else [])
        s += [f"delete from content_question_staging where batch_id in (select id from content_batches where code in ({','.join(q(c) for c in p['lotes'])}));", f"delete from content_batches where code in ({','.join(q(c) for c in p['lotes'])});", "commit;", "select json_build_object('ok', true) j;"]
        print(run("\n".join(s)))


main()
