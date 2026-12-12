"""Baseline de tempo NO SERVIDOR das RPCs do fluxo Praticar -> materia -> topicos -> questoes (somente leitura).

Cada medida e um EXPLAIN (ANALYZE) dentro de uma transacao read-only como o papel `authenticated`, com auth.uid()
de um usuario existente (so le o proprio progresso). Nao altera dados. Para ambientes de producao: poucas repeticoes.
Uso: DB_URL=<url postgres> python tool/perf/baseline_rpc.py [repeticoes=5] [json_saida]
Saida: mediana/p95/max em ms por RPC. Nunca imprime a URL.
"""
import json, os, statistics, sys, urllib.parse
import psycopg

REPS = int(sys.argv[1]) if len(sys.argv) > 1 else 5
OUT = sys.argv[2] if len(sys.argv) > 2 else None
u = urllib.parse.urlparse(os.environ["DB_URL"].replace("[", "").replace("]", ""))
conn = psycopg.connect(user=u.username, password=urllib.parse.unquote(u.password), host=u.hostname, port=u.port or 5432,
                       dbname=u.path[1:], sslmode="require", autocommit=True,
                       options="-c default_transaction_read_only=on -c statement_timeout=120000")


def one(sql, *a):
    return conn.execute(sql, a).fetchone()


def server_ms(sql, uid, params=()):
    """Tempo de execucao do servidor (EXPLAIN ANALYZE) como `authenticated` com auth.uid() = uid."""
    with conn.transaction():
        conn.execute("set local role authenticated")
        conn.execute("select set_config('request.jwt.claims', %s, true)", (json.dumps({"sub": uid, "role": "authenticated"}),))
        row = conn.execute("explain (analyze, format json) " + sql, params).fetchone()[0]
    return row[0]["Execution Time"]


uid = str(one("select user_id from user_question_progress group by 1 order by count(*) desc limit 1")[0])
n_prog = one("select count(*) from user_question_progress where user_id = %s", uid)[0]
res = {}


def bench(name, sql, params=()):
    ts = sorted(server_ms(sql, uid, params) for _ in range(REPS))
    res[name] = {"median_ms": round(statistics.median(ts), 1), "p95_ms": round(ts[max(0, int(len(ts) * 0.95) - 1)], 1),
                 "max_ms": round(ts[-1], 1), "n": len(ts)}
    print(f"{name:55s} mediana {res[name]['median_ms']:8.1f}  max {res[name]['max_ms']:8.1f} ms")


print(f"usuario com mais progresso: {n_prog} linhas")
for cat in ("enem", "vestibular", "concurso"):
    bench(f"content_category_subjects({cat})", "select * from content_category_subjects(%s)", (cat,))
    bench(f"my_subject_activity({cat})", "select * from my_subject_activity(%s)", (cat,))
    # maior materia da categoria, raiz e um no profundo
    subj = one("""select cn.subject from servable_questions q join catalog_nodes cn on cn.id=q.catalog_node_id
                  join question_categories qc on qc.question_id=q.id and qc.category=%s group by 1 order by count(*) desc limit 1""", cat)[0]
    bench(f"catalog_children(raiz {subj},{cat})", "select * from catalog_children(%s, null, 'pt-BR', %s)", (subj, cat))
    roots = [str(r[0]) for r in conn.execute("select id from catalog_nodes where subject=%s and parent_id is null", (subj,)).fetchall()]
    bench(f"catalog_node_progress_by_category({len(roots)} raizes {subj},{cat})",
          "select * from catalog_node_progress_by_category(%s::uuid[], null, %s)", (roots, cat))
big = one("select catalog_node_id, count(*) from questions group by 1 order by 2 desc limit 1")
bench(f"get_catalog_questions(maior no, {big[1]} questoes, sem categoria)", "select * from get_catalog_questions(%s, null, 'pt-BR', null)", (str(big[0]),))
bench(f"get_catalog_questions(maior no, {big[1]} questoes, enem)", "select * from get_catalog_questions(%s, null, 'pt-BR', 'enem')", (str(big[0]),))
if OUT:
    json.dump(res, open(OUT, "w"), indent=1)
