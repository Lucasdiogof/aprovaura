"""Benchmark de escala antigo x novo, SOMENTE em Postgres local (recusa outro host).
Parte do conteudo real ja copiado no banco local e o multiplica ate o alvo (mesmos nos, categorias, traducoes e proveniencia,
com ids novos; distribuicao desigual preservada). Depois mede tempo de servidor (EXPLAIN ANALYZE) como `authenticated`.
Uso: LOCAL_DB=... python tool/perf/scale_bench.py 20000 100000 400000 1000000 [--json out.json]
"""
import json, os, statistics, sys, time, uuid
import psycopg

dsn = os.environ["LOCAL_DB"]
assert "127.0.0.1" in dsn or "localhost" in dsn, "recuso rodar fora de um banco local"
conn = psycopg.connect(dsn, autocommit=True)
MAX_REPS = 30
BUDGET_S = 20  # por consulta
TIMEOUT_S = 120  # uma medicao acima disso e registrada como estouro (nao e repetida)


def one(sql, *a):
    return conn.execute(sql, a or None).fetchone()[0]


def shrink():
    """Volta ao conteudo real (remove os clones) para medir a escada do menor ao maior."""
    conn.execute("set session_replication_role = replica")
    conn.execute("delete from questions where prompt like 'clone:%'")
    # com triggers/FKs desligados o ON DELETE CASCADE nao roda: remover os orfaos explicitamente
    for t in ("question_categories", "question_translations", "question_provenance", "question_quality_flags"):
        conn.execute(f"delete from {t} where question_id not in (select id from questions)")
    conn.execute("set session_replication_role = origin")
    conn.execute("delete from user_question_progress")
    for t in ("questions", "question_categories", "question_translations", "question_provenance"):
        conn.execute(f"vacuum analyze {t}")
    conn.execute("select app_private.catalog_stats_rebuild_all()")


def grow(target):
    """Multiplica o conteudo ate ~target questoes (ids novos). Triggers desligados; contadores reconstruidos no fim (medido)."""
    cur = one("select count(*) from questions")
    if cur >= target:
        return None
    conn.execute("set session_replication_role = replica")
    base = one("select count(*) from questions where prompt not like 'clone:%'")
    rounds = -(-(target - cur) // base)  # teto: chega a pelo menos target
    t = time.time()
    for r in range(rounds):
        conn.execute("create temp table m on commit drop as select id old_id, gen_random_uuid() new_id from questions where prompt not like 'clone:%'") if False else None
        conn.execute("drop table if exists pg_temp.m")
        conn.execute("create temp table m as select id old_id, gen_random_uuid() new_id from questions where prompt not like 'clone:%'")
        conn.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, explanation, order_index, difficulty) "
                     "select m.new_id, q.catalog_node_id, 'clone:' || q.prompt, q.options, q.correct_index, q.explanation, q.order_index + %s, q.difficulty "
                     "from questions q join m on m.old_id = q.id", (r + 1,))
        conn.execute("insert into question_categories (question_id, category) select m.new_id, c.category from question_categories c join m on m.old_id = c.question_id")
        conn.execute("insert into question_translations (question_id, locale, prompt, options, explanation) "
                     "select m.new_id, t.locale, t.prompt, t.options, t.explanation from question_translations t join m on m.old_id = t.question_id")
        conn.execute("insert into question_provenance (question_id, origin, review_state, expires_at) "
                     "select m.new_id, p.origin, p.review_state, p.expires_at from question_provenance p join m on m.old_id = p.question_id where p.origin in ('autoral','legado_nao_registrado')")
    conn.execute("set session_replication_role = origin")
    conn.execute("analyze questions; analyze question_categories; analyze question_translations; analyze question_provenance")
    load_s = time.time() - t
    t = time.time()
    conn.execute("select app_private.catalog_stats_rebuild_all()")
    conn.execute("analyze catalog_node_question_stats; analyze catalog_subject_question_stats")
    return {"load_s": round(load_s, 1), "rebuild_all_s": round(time.time() - t, 2)}


def heavy_user(n):
    uid = str(uuid.uuid4())
    conn.execute("set session_replication_role = replica")
    conn.execute("delete from user_question_progress where user_id = %s", (uid,))
    conn.execute("insert into user_question_progress (user_id, question_id, is_correct) select %s, id, random() < 0.6 from questions order by random() limit %s", (uid, n))
    conn.execute("set session_replication_role = origin")
    conn.execute("analyze user_question_progress")
    return uid


def timed(sql, params=()):
    """Tempo de execucao NO SERVIDOR (ms) via EXPLAIN ANALYZE (sem rede, sem desserializacao no cliente).
    1a execucao = 'primeira' (cache de buffers possivelmente frio); as demais = aquecido. Repete ate MAX_REPS ou ate gastar
    BUDGET_S por consulta; com poucas amostras o p95/p99 nao e confiavel e `n` mostra isso."""
    ts, first = [], None
    conn.execute(f"set statement_timeout = {TIMEOUT_S * 1000}")
    t0 = time.time()
    try:
        while len(ts) < MAX_REPS and (len(ts) < 4 or time.time() - t0 < BUDGET_S):
            plan = conn.execute("explain (analyze, buffers, format json) " + sql, params).fetchone()[0][0]
            if first is None:
                first = plan["Execution Time"]
            else:
                ts.append(plan["Execution Time"])
                last = plan
    except psycopg.errors.QueryCanceled:
        conn.execute("set statement_timeout = 0")
        return {"estourou_apos_s": TIMEOUT_S, "n": 0, "mediana_ms": TIMEOUT_S * 1000.0, "p95_ms": TIMEOUT_S * 1000.0,
                "p99_ms": TIMEOUT_S * 1000.0, "max_ms": TIMEOUT_S * 1000.0}
    conn.execute("set statement_timeout = 0")
    ts.sort()
    q = lambda f: round(ts[min(len(ts) - 1, max(0, int(round(f * len(ts))) - 1))], 1)
    return {"n": len(ts), "primeira_ms": round(first, 1), "media_ms": round(statistics.mean(ts), 1), "mediana_ms": round(statistics.median(ts), 1),
            "p95_ms": q(0.95), "p99_ms": q(0.99), "max_ms": round(ts[-1], 1),
            "buffers_hit": last["Shared Hit Blocks"] if "Shared Hit Blocks" in last else None,
            "buffers_read": last.get("Shared Read Blocks")}


def payload(sql, params=()):
    rows = conn.execute(sql, params).fetchall()
    return len(json.dumps(rows, default=str))


def measure(uid):
    conn.execute("set role authenticated")
    conn.execute("select set_config('request.jwt.claims', %s, false)", (json.dumps({"sub": uid, "role": "authenticated"}),))
    conn.execute("reset role"); conn.execute("set role authenticated")
    big = None
    conn.execute("reset role")
    big = one("select catalog_node_id from questions group by 1 order by count(*) desc limit 1")
    root = conn.execute("select id, subject from catalog_nodes where parent_id is null and subject = (select subject from catalog_nodes cn join questions q on q.catalog_node_id=cn.id group by 1 order by count(*) desc limit 1) limit 1").fetchone()
    conn.execute("set role authenticated")
    out = {}
    out["praticar_antigo(3 cat + atividade)"] = {k: timed(f"select * from content_category_subjects('{k}')") for k in ("enem",)}
    out["praticar_antigo(3 cat + atividade)"]["atividade"] = timed("select * from my_subject_activity('enem')")
    out["praticar_novo(1 chamada)"] = timed("select practice_overview()")
    out["praticar_novo(1 chamada)"]["payload_bytes"] = payload("select practice_overview()")
    out["filhos_antigo(children)"] = timed("select * from catalog_children(%s,%s,'pt-BR','enem')", (root[1], root[0]) if False else (root[1], None))
    ids = [r[0] for r in conn.execute("select id from catalog_nodes where subject=%s and parent_id is null", (root[1],)).fetchall()]
    out["progresso_antigo(by_category)"] = timed("select * from catalog_node_progress_by_category(%s::uuid[], null, 'enem')", (ids,))
    out["filhos_novo(overview)"] = timed("select * from catalog_children_overview(%s, null, 'pt-BR', 'enem', null)", (root[1],))
    out["deck_antigo(get_catalog_questions, maior no)"] = timed("select * from get_catalog_questions(%s, null, 'pt-BR', null)", (big,))
    out["deck_antigo(get_catalog_questions, maior no)"]["payload_bytes"] = payload("select * from get_catalog_questions(%s, null, 'pt-BR', null)", (big,))
    out["deck_antigo(get_catalog_questions, maior no)"]["questoes"] = len(conn.execute("select 1 from get_catalog_questions(%s, null, 'pt-BR', null)", (big,)).fetchall())
    out["pagina_nova(20, 1o bloco)"] = timed("select * from get_catalog_questions_page(%s, null, 'pt-BR', null, null, null, 20)", (big,))
    out["pagina_nova(20, 1o bloco)"]["payload_bytes"] = payload("select * from get_catalog_questions_page(%s, null, 'pt-BR', null, null, null, 20)", (big,))
    mid = conn.execute("select order_index, id from get_catalog_questions_page(%s, null, 'pt-BR', null, null, null, 100) offset 99 limit 1", (big,)).fetchone()
    out["pagina_nova(20, apos cursor 100)"] = timed("select * from get_catalog_questions_page(%s, null, 'pt-BR', null, %s, %s, 20)", (big, mid[0], mid[1]))
    conn.execute("reset role")
    return out


if __name__ == "__main__":
    outp = sys.argv[sys.argv.index("--json") + 1] if "--json" in sys.argv else None
    args = [a for a in sys.argv[1:] if a.isdigit()]
    res = {}
    if "--reset" in sys.argv:
        shrink()
    for target in map(int, args):
        info = grow(target)
        n = one("select count(*) from questions")
        uid = heavy_user(min(50000, n // 10))
        divergencias = one("select count(*) from catalog_stats_verify()")
        orfas = one("select count(*) from question_categories c where not exists (select 1 from questions q where q.id = c.question_id)")
        assert orfas == 0, f"ambiente invalido: {orfas} linhas orfas em question_categories"
        r = measure(uid)
        r["_meta"] = {"questoes": n, "usuario_respostas": one("select count(*) from user_question_progress where user_id=%s", uid),
                      "crescimento": info, "divergencias_agregados": divergencias, "orfas_question_categories": orfas}
        res[str(target)] = r
        print(json.dumps({str(target): r}, ensure_ascii=False), flush=True)
    if outp:
        json.dump(res, open(outp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
