"""Conteudo SINTETICO e fases da homologacao dinamica (Docker descartavel da hml_stack.py; nunca remoto).
Usa os IMPORTADORES REAIS (validate_batch -> batch_to_seed -> apply_to_db / apply_flashcards_to_db) e as RPCs ADMIN reais (JWT do admin sintetico
pelo GoTrue) para aprovar, publicar e despublicar. Nada e escrito por atalho de SQL, exceto catalogo e questoes (nao ha importador de catalogo no repo).
Uso:  python hml_content.py base | p1 .. p7 | estado
  base  catalogo (998 nos reais) + 14 questoes x 7 nos + matematica com teoria, cartoes e trilha de 5 etapas; portugues/historia so com questoes
  p1 ficha nova (portugues)  p2 cartoes novos (portugues)  p3 trilha nova (portugues)  p4 traducao en/es de ficha existente
  p5 atualiza ficha existente (versao 2)  p6 despublica ficha, cartao e trilha  p7 topico novo + questoes em materia sem questoes (filosofia)
Variaveis: HML_WORK (pasta de trabalho, padrao C:/dev/_hml_work)."""
import json, os, subprocess, sys, urllib.request, urllib.error

AQUI = os.path.dirname(os.path.abspath(__file__))
LEARN = os.path.normpath(os.path.join(AQUI, "..", "..", "..", "tool", "content", "learning"))
CONT = os.path.join(LEARN, "contratos")
sys.path.insert(0, CONT)
import gerar_fixtures as gf  # noqa: E402  (construtores validos de ficha/trilha/cartao/lote)

WORK = os.environ.get("HML_WORK", "C:/dev/_hml_work"); os.makedirs(WORK, exist_ok=True)
DBURL = "postgresql://postgres:pw@127.0.0.1:9977/postgres"
AUTH, REST = "http://127.0.0.1:9978", "http://127.0.0.1:9979"
ANON = open(os.path.join(WORK, "anon.key")).read().strip() if os.path.exists(os.path.join(WORK, "anon.key")) else ""
PASS = "Sintetico-Local-123!"
ENV = {**os.environ, "LEARN_DB_URL": DBURL, "FC_LOCAL_DB_URL": DBURL, "FC_CONFIRM_DISPOSABLE": "1", "PYTHONIOENCODING": "utf-8"}


def psql(sql):
    r = subprocess.run(["docker", "exec", "-i", "hml-db", "psql", "-U", "postgres", "-d", "postgres", "-v", "ON_ERROR_STOP=1", "-tA"], input=sql.encode(), capture_output=True)
    if r.returncode: raise SystemExit("psql: " + r.stderr.decode()[-800:])
    return r.stdout.decode().strip()


def run(*args, ok=(0,)):
    r = subprocess.run([sys.executable, *args], capture_output=True, text=True, encoding="utf-8", errors="replace", env=ENV, cwd=LEARN)
    out = (r.stdout + r.stderr)
    if r.returncode not in ok: raise SystemExit(f"FALHOU {' '.join(args)[:120]}\n{out[-1500:]}")
    return out


def token(email):
    req = urllib.request.Request(AUTH + "/token?grant_type=password", data=json.dumps({"email": email, "password": PASS}).encode(),
                                 headers={"apikey": ANON, "Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req).read())["access_token"]


def rpc(fn, args, tok):
    req = urllib.request.Request(f"{REST}/rpc/{fn}", data=json.dumps(args).encode(), headers={"apikey": ANON, "Authorization": "Bearer " + tok, "Content-Type": "application/json"})
    try: return json.loads(urllib.request.urlopen(req).read() or "null")
    except urllib.error.HTTPError as e: raise SystemExit(f"RPC {fn}: {e.code} {e.read().decode()[:300]}")


def nodes(subject, n, skip=0):
    rows = psql(f"select id||'|'||title from catalog_nodes c where subject='{subject}' and not exists (select 1 from catalog_nodes k where k.parent_id=c.id) order by order_index, id offset {skip} limit {n}")
    return [tuple(x.split("|", 1)) for x in rows.splitlines()]


def importa(nome, records, perm_atualizacao=False, extra_existentes=()):
    """Envelope -> validate_batch -> batch_to_seed -> importadores. So grava; NUNCA publica nem aprova."""
    d = os.path.join(WORK, nome); os.makedirs(d, exist_ok=True)
    env = os.path.join(d, "lote.json"); json.dump(gf.lote(records, bid="HML-" + nome.upper()), open(env, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    import glob
    # fichas ja importadas em fases anteriores contam como "existentes" (o validador so conhece os seeds do repo + estes)
    extra_existentes = list(extra_existentes) + [x for x in sorted(glob.glob(os.path.join(WORK, "*", "fichas_seed.json"))) if os.path.dirname(x) != d]
    v = ["contratos/validate_batch.py", env, "--relatorio-dir", "-"] + (["--permitir-atualizacao"] if perm_atualizacao else [])
    for e in extra_existentes: v += ["--existentes", e]
    run(*v); run("contratos/batch_to_seed.py", env, "--saida", d, *(["--permitir-atualizacao"] if perm_atualizacao else []), *sum((["--existentes", e] for e in extra_existentes), []))
    seeds = {k: os.path.join(d, k) for k in ("fichas_seed.json", "tracks_seed.json", "flashcards_seed.json", "traducoes_fora_do_lote.json")}
    n = {}
    if any(r["record_type"] in ("ficha", "trilha") for r in records):
        run("apply_to_db.py", "--sheets", seeds["fichas_seed.json"], "--tracks", seeds["tracks_seed.json"], "--apply", "--allow-missing-refs"); n["fichas_trilhas"] = 1
    if any(r["record_type"] == "traducao" for r in records) and json.load(open(seeds["traducoes_fora_do_lote.json"], encoding="utf-8"))["traducoes"]:
        run("apply_to_db.py", "--translations", seeds["traducoes_fora_do_lote.json"], "--apply"); n["traducoes"] = 1
    if any(r["record_type"] == "flashcard" for r in records):
        run("apply_flashcards_to_db.py", seeds["flashcards_seed.json"], "--batch-id", "HML-" + nome.upper(), "--apply", "--confirm-disposable"); n["flashcards"] = 1
    print("importado:", nome, n)


def aprova_fichas(slugs):
    ids = psql("select json_agg(id) from theory_sheets where slug in (%s)" % ",".join(f"'{s}'" for s in slugs))
    print("aprovar+publicar fichas:", rpc("admin_set_theory_review", {"p_ids": json.loads(ids), "p_state": "aprovada", "p_note": "homologacao local", "p_publish": True}, token("admin@fixture.test")))


def aprova_cartoes(prefix, version=1):
    t = token("admin@fixture.test")
    for fid in psql(f"select id from flashcards where id like '{prefix}%' and not published order by id").splitlines():
        rpc("admin_review_flashcard", {"p_id": fid, "p_version": version, "p_publish": True}, t)
    print("cartoes publicados:", psql(f"select count(*) from flashcards where id like '{prefix}%' and published"))


def publica_trilha(slug):
    tid = psql(f"select id from learning_tracks where slug='{slug}'")
    print("trilha", slug, "->", rpc("admin_set_learning_track_status", {"p_track_id": tid, "p_status": "publicada", "p_note": "homologacao local"}, token("admin@fixture.test")))


def cartoes(subj, node, prefix8, n, t, sheet=None):
    return [gf.flash(fid=f"FC-{subj}-{prefix8}-{i:04d}", node=node, subject=subj, source_sheet_id=sheet, front_md=f"{t} {i}: quanto vale $2+{i}$?", back_md=f"Vale ${2 + i}$.",
                     translations={"en": {"front_md": f"{t} {i}: how much is $2+{i}$?", "back_md": f"It is ${2 + i}$."}, "es": {"front_md": f"{t} {i}: ¿cuánto vale $2+{i}$?", "back_md": f"Vale ${2 + i}$."}})
            for i in range(1, n + 1)]


def _limpa(c):
    if c.get("source_sheet_id") is None: c.pop("source_sheet_id", None)
    return c


def ficha(sid, slug, subj, node, tag, titulo=None, **kw):
    f = gf.ficha(sid, slug, subj, node, tag, **kw)
    if titulo: f["title"] = titulo
    return f


def estado():
    print(psql("""select 'fichas pub '||count(*) filter (where published)||'/'||count(*) from theory_sheets;
select 'cartoes pub '||count(*) filter (where published)||'/'||count(*) from flashcards;
select 'trilhas pub '||count(*) filter (where published)||'/'||count(*) from learning_tracks;
select 'questoes '||count(*) from questions; select 'nos '||count(*) from catalog_nodes;"""))


def base():
    cache = json.load(open(os.path.join(LEARN, "out", "catalog_nodes_cache.json"), encoding="utf-8"))
    lit = lambda v: "null" if v is None else "'" + str(v).replace("'", "''") + "'"
    if psql("select count(*) from catalog_nodes") == "0":
        # pais antes dos filhos (FK)
        ordem = sorted(cache, key=lambda n: (n["parent_id"] is not None, n.get("order_index") or 0))
        psql("insert into catalog_nodes(id,subject,parent_id,title,order_index) values\n" + ",\n".join(
            f"({lit(n['id'])}::uuid,{lit(n['subject'])},{lit(n['parent_id'])}::uuid,{lit(n['title'])},{int(n.get('order_index') or 0)})" for n in ordem) + " on conflict do nothing;")
    M, P, H = nodes("matematica", 3), nodes("portugues", 2), nodes("historia", 2)
    for nid, title in M + P + H: questoes(nid, title)
    m1, m2 = M[0][0], M[1][0]
    recs = [ficha("HML1-matematica-0001", "hml-mat-funcoes", "matematica", m1, "hmlmatum", "Funções: ideia central (HML)"),
            ficha("HML1-matematica-0002", "hml-mat-geometria", "matematica", m2, "hmlmatdois", "Geometria: ideia central (HML)")]
    tr = gf.trilha(slug="hml-matematica-base", title="HML Matemática: do zero ao exercício", subjects=["matematica"], steps=[
        gf.step(1, "mixed", node_ids=[m1], sheet_source_ids=["HML1-matematica-0001"], title="Funções: teoria e prática"),
        gf.step(2, "flashcards", node_ids=[m1], title="Memorize funções", prerequisite_positions=[1]),
        gf.step(3, "mixed", node_ids=[m2], sheet_source_ids=["HML1-matematica-0002"], title="Geometria: teoria e prática", prerequisite_positions=[2]),
        gf.step(4, "practice", node_ids=[m2], title="Pratique geometria", prerequisite_positions=[3], config={"only_practice": True}),
        gf.step(5, "error_review", node_ids=[m1, m2], title="Revise seus erros", prerequisite_positions=[4])])
    importa("mat_base", recs + [tr] + [_limpa(c) for c in cartoes("matematica", m1, m1[:8], 6, "Funções", "HML1-matematica-0001") + cartoes("matematica", m2, m2[:8], 4, "Geometria", "HML1-matematica-0002")])
    aprova_fichas(["hml-mat-funcoes", "hml-mat-geometria"]); aprova_cartoes("FC-matematica-"); publica_trilha("hml-matematica-base")
    json.dump({"M": M, "P": P, "H": H}, open(os.path.join(WORK, "nodes.json"), "w"))
    estado()


def questoes(nid, title, n=14):
    vals = ",".join(f"('{nid}'::uuid,'HML {title.replace(chr(39), '')} — questão {i}','{{\"Alternativa A\",\"Alternativa B\",\"Alternativa C\",\"Alternativa D\"}}',{i % 4},'{('facil', 'medio', 'dificil')[i % 3]}',{i})" for i in range(1, n + 1))
    psql(f"""with q as (insert into questions(catalog_node_id,prompt,options,correct_index,difficulty,order_index) values {vals} returning id)
insert into question_categories(question_id,category) select id,'enem' from q;""")


def N():
    return json.load(open(os.path.join(WORK, "nodes.json")))


def p1():
    p0 = N()["P"][0]
    importa("p1", [ficha("HML1-portugues-0001", "hml-por-interpretacao", "portugues", p0[0], "hmlporum", "Interpretação de texto (HML)")])
    aprova_fichas(["hml-por-interpretacao"])


def p2():
    p0 = N()["P"][0][0]
    importa("p2", [_limpa(c) for c in cartoes("portugues", p0, p0[:8], 5, "Interpretação", "HML1-portugues-0001")]); aprova_cartoes("FC-portugues-")


def p3():
    P = N()["P"]
    tr = gf.trilha(slug="hml-portugues-intro", title="HML Português: leitura e prática", subjects=["portugues"], steps=[
        gf.step(1, "mixed", node_ids=[P[0][0]], sheet_source_ids=["HML1-portugues-0001"], title="Leia e pratique"),
        gf.step(2, "flashcards", node_ids=[P[0][0]], title="Memorize", prerequisite_positions=[1]),
        gf.step(3, "practice", node_ids=[P[1][0]], title="Mais prática", prerequisite_positions=[2], config={"only_practice": True})])
    importa("p3", [tr]); publica_trilha("hml-portugues-intro")


def p4():
    seed = os.path.join(WORK, "mat_base", "fichas_seed.json")
    importa("p4", [gf.trad_ficha("HML1-matematica-0001", "en", "hmlmatumen"), gf.trad_ficha("HML1-matematica-0001", "es", "hmlmatumes")], extra_existentes=[seed])


def p5():
    m1 = N()["M"][0][0]
    f = ficha("HML1-matematica-0001", "hml-mat-funcoes", "matematica", m1, "hmlmatum", "Funções: ideia central (HML) — revisada")
    f["body_md"] += "\n\n## Atualização\n\nConteúdo ATUALIZADO na versão 2 (homologação dinâmica)."
    importa("p5", [f], perm_atualizacao=True, extra_existentes=[os.path.join(WORK, "mat_base", "fichas_seed.json")])


def p5b():
    # traducao da versao 2 (a ficha PT mudou: traducao antiga fica 'stale' ate ser reenviada)
    seed = os.path.join(WORK, "mat_base", "fichas_seed.json")
    t = [gf.trad_ficha("HML1-matematica-0001", "en", "hmlmatumen", 2)]
    t[0]["body_md"] += "\n\n## Update\n\nCONTENT UPDATED in version 2 (dynamic homologation)."
    importa("p5b", t, extra_existentes=[os.path.join(WORK, "p5", "fichas_seed.json")])


def p6():
    t = token("admin@fixture.test")
    ids = json.loads(psql("select json_agg(id) from theory_sheets where slug='hml-mat-geometria'"))
    print("ficha despublicada:", rpc("admin_set_theory_review", {"p_ids": ids, "p_state": "rascunho", "p_note": "despublicar (homologacao)", "p_publish": False}, t))
    cid = psql("select id from flashcards where id like 'FC-matematica-%' order by id desc limit 1")
    rpc("admin_review_flashcard", {"p_id": cid, "p_version": 1, "p_publish": False}, t); print("cartao despublicado:", cid)
    tid = psql("select id from learning_tracks where slug='hml-portugues-intro'")
    print("trilha:", rpc("admin_set_learning_track_status", {"p_track_id": tid, "p_status": "aposentada", "p_note": "homologacao"}, t))


def p7():
    nid = psql("insert into catalog_nodes(subject,title,order_index) values ('filosofia','HML Tópico novo: ética',1) returning id").splitlines()[0]
    questoes(nid, "HML Tópico novo: ética"); print("novo no", nid, psql(f"select count(*) from questions where catalog_node_id='{nid}'"))


if __name__ == "__main__":
    fase = sys.argv[1] if len(sys.argv) > 1 else "estado"
    globals()[fase]()
