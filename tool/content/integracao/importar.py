"""Importação do acervo novo (idempotente, em lotes pequenos, com verificação). Alvos: pgtest (Docker descartável) ou prod (Management API).
  python integracao/importar.py <alvo> plano|migracao|nos|staging|promover|verificar --dados dados.json [--lote N]
Fluxo: migração de classificação -> nós complementares (folha nova sob nó que já tem filhos) -> staging (invisível) -> content_promote_batch
(só matérias que já existem no catálogo do app) -> verificação. Matérias novas ficam em staging até o app suportar (ver relatório)."""
import hashlib, json, os, subprocess, sys, urllib.request, urllib.error, uuid
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
REF = "cesuqfgrtcitatxvokez"; VAULT = os.path.expanduser("~/.config/claude-secrets/vault.ps1")
DATA = "20261130"; TAM_PROMOVER = 250; TAM_STAGING = 500
MIG = os.path.join(RAIZ, "supabase", "migrations", "20261209000100_content_classification.sql")
alvo, fase = sys.argv[1], sys.argv[2]
arg = lambda k, d=None: sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d
D = json.load(open(arg("--dados"), encoding="utf-8")); so_lote = arg("--lote")


def _pat():
    return subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", VAULT, "get", "--id", "supabase.aprovaura.production.pat"],
                          capture_output=True, text=True, check=True).stdout.strip()


def run(sql):
    """Executa; devolve o objeto JSON da coluna `j` da última linha (ou None)."""
    if alvo == "prod":
        req = urllib.request.Request(f"https://api.supabase.com/v1/projects/{REF}/database/query", data=json.dumps({"query": sql}).encode("utf-8"),
                                     headers={"Authorization": "Bearer " + _pat(), "Content-Type": "application/json", "User-Agent": "aura-acervo/1"})
        try:
            with urllib.request.urlopen(req, timeout=300) as r: rows = json.loads(r.read().decode("utf-8"))
        except urllib.error.HTTPError as e: raise SystemExit("ERRO SQL: " + e.read().decode("utf-8", "replace")[:800])
        return rows[-1]["j"] if isinstance(rows, list) and rows and "j" in rows[-1] else rows
    r = subprocess.run(["docker", "exec", "-i", "pgtest", "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1", "-q", "-t", "-A"], input=sql.encode("utf-8"), capture_output=True)
    if r.returncode: raise SystemExit("ERRO SQL: " + r.stderr.decode("utf-8", "replace")[-800:])
    ls = [x for x in r.stdout.decode("utf-8").splitlines() if x.strip().startswith(("{", "["))]
    return json.loads(ls[-1]) if ls else None


q = lambda s: "'" + str(s).replace("'", "''") + "'"
arr = lambda a: "array[" + ",".join(q(x) for x in a) + "]"
uuid5 = lambda s: str(uuid.UUID(hashlib.md5(s.encode()).hexdigest()))


def plano():
    nodes = run("select json_agg(json_build_object('id',id,'subject',subject,'parent_id',parent_id,'title',title)) j from catalog_nodes")
    ch = {}
    for n in nodes:
        if n["parent_id"]: ch[n["parent_id"]] = ch.get(n["parent_id"], 0) + 1
    by = {}
    for n in nodes: by.setdefault((n["subject"], n["title"]), []).append(n)
    mapa, novos, erros = {}, {}, []
    for m, t in sorted({(d["materia"], d["topico"]) for d in D if d["destino"] == "promover"}):
        ns = by.get((m, t.split(".", 1)[1]), [])
        if len(ns) != 1: erros.append((m, t, len(ns))); continue
        n = ns[0]
        if not ch.get(n["id"]): mapa[t] = n["id"]
        else:
            cid = uuid5("aura-content:no-complementar:" + n["id"]); mapa[t] = cid; novos[cid] = {"id": cid, "subject": m, "parent_id": n["id"]}
    chaves = {(m, t) for m, t, _ in erros}  # título repetido em ramos diferentes: sem decisão automática, fica em staging
    for d in D:
        if d["destino"] == "promover" and (d["materia"], d["topico"]) in chaves: d["destino"] = "staging_topico_ambiguo"
    return mapa, list(novos.values()), erros


def lotes():
    plano()
    prom = sorted([d for d in D if d["destino"] == "promover"], key=lambda d: (d["materia"], d["id"]))
    nov = sorted([d for d in D if d["destino"] == "staging_materia_nova"], key=lambda d: (d["materia"], d["id"]))
    L = [(f"acervo-{DATA}-p{i // TAM_PROMOVER + 1:03d}", prom[i:i + TAM_PROMOVER], True) for i in range(0, len(prom), TAM_PROMOVER)]
    amb = sorted([d for d in D if d["destino"] == "staging_topico_ambiguo"], key=lambda d: d["id"])
    L += [(f"acervo-{DATA}-a001", amb, False)] if amb else []
    return L + [(f"acervo-{DATA}-n{i // TAM_STAGING + 1:03d}", nov[i:i + TAM_STAGING], False) for i in range(0, len(nov), TAM_STAGING)]


def sql_staging(code, itens, prom):
    desc = "acervo novo (pipeline AprovaAura) - " + ("promovivel ao catalogo atual" if prom else "materias novas, aguardam suporte do app")
    s = ["begin;", f"insert into content_batches (code, version, description, status) values ({q(code)}, 1, {q(desc)}, 'em_staging') on conflict (code) do nothing;"]
    for d in itens:
        prov = {"origin": d["origem"], "refs": d["referencias"], "embaralhada": d["embaralhada"], "id_pipeline": d["id"]}
        dr = q(d["data_referencia"]) + "::date" if d["data_referencia"] else "null"
        ex = q(d["expira_em"]) + "::date" if d["expira_em"] else "null"
        s.append("insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, locale, prompt, options, correct_index, explanation, difficulty, provenance, validation_state, reference_date, expires_at) "
                 f"select b.id, {q(d['id'])}, {q(d['materia'])}, {q(d['topico'])}, {arr(d['categorias'])}, {q(d['idioma'])}, {q(d['enunciado'])}, {arr(d['alternativas'])}, {d['gabarito']}, {q(d['explicacao'])}, {q(d['dificuldade'])}, "
                 f"{q(json.dumps(prov, ensure_ascii=False))}::jsonb, 'publicavel', {dr}, {ex} from content_batches b where b.code = {q(code)} on conflict (batch_id, source_key) do nothing;")
    s += ["commit;", f"select json_build_object('lote', {q(code)}, 'staging', (select count(*) from content_question_staging s join content_batches b on b.id=s.batch_id where b.code={q(code)})) j;"]
    return "\n".join(s)


def sql_promover(code, mapa):
    ordem = ("update questions q set order_index = o.base + o.rn from (select s.promoted_question_id id, row_number() over (partition by q2.catalog_node_id order by md5(s.source_key)) rn, "
             "(select coalesce(max(l.order_index),0) from questions l where l.catalog_node_id=q2.catalog_node_id and l.order_index>0) base "
             f"from content_question_staging s join questions q2 on q2.id=s.promoted_question_id where s.batch_id=(select id from content_batches where code={q(code)})) o where q.id=o.id and q.order_index=0;")
    return (f"begin;\nselect content_promote_batch({q(code)}, {q(json.dumps(mapa))}::jsonb);\n{ordem}\ncommit;\n"
            f"select json_build_object('lote', {q(code)}, 'promovidas', (select count(*) from content_question_staging s join content_batches b on b.id=s.batch_id where b.code={q(code)} and s.promoted_question_id is not null)) j;")


if fase == "plano":
    mapa, novos, erros = plano()
    print(json.dumps({"topicos_mapeados": len(mapa), "nos_complementares": len(novos), "erros": erros, "lotes": [(c, len(i), p) for c, i, p in lotes()]}, ensure_ascii=False))
elif fase == "migracao":
    print(run("begin;\n" + open(MIG, encoding="utf-8").read() + "\ncommit;\nselect json_build_object('ok', true, 'categorias', (select count(*) from content_categories)) j;"))
elif fase == "nos":
    mapa, novos, erros = plano()
    s = ["begin;"]
    for n in novos:
        s.append(f"insert into catalog_nodes (id, subject, parent_id, title, description, icon, order_index) select {q(n['id'])}, {q(n['subject'])}, {q(n['parent_id'])}, 'Questões complementares', 'Mais questões deste tema', '📝', "
                 f"coalesce((select max(order_index) from catalog_nodes where parent_id={q(n['parent_id'])}),0)+1 on conflict (id) do nothing;")
        for loc, t, de in (("en", "Additional questions", "More questions on this topic"), ("es", "Preguntas complementarias", "Más preguntas de este tema")):
            s.append(f"insert into catalog_node_translations (catalog_node_id, locale, title, description) values ({q(n['id'])}, '{loc}', {q(t)}, {q(de)}) on conflict do nothing;")
    s += ["commit;", "select json_build_object('nos', (select count(*) from catalog_nodes)) j;"]
    print(run("\n".join(s)))
elif fase == "staging":
    for code, itens, prom in lotes():
        if so_lote and not code.endswith(so_lote): continue
        print(run(sql_staging(code, itens, prom)), flush=True)
elif fase == "promover":
    mapa, novos, erros = plano()
    for code, itens, prom in lotes():
        if not prom or (so_lote and not code.endswith(so_lote)): continue
        print(run(sql_promover(code, {t: mapa[t] for t in {d["topico"] for d in itens}})), flush=True)
elif fase == "verificar":
    print(run("""select json_build_object('questions',(select count(*) from questions),'nos',(select count(*) from catalog_nodes),
 'prompts_duplicados',(select count(*)-count(distinct prompt) from questions)) j"""))
