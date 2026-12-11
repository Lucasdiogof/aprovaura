"""Custo da recontagem no COMMIT, concorrencia, contencao e recuperacao dos contadores. SOMENTE Postgres local.
Uso: LOCAL_DB=... python tool/perf/commit_cost_check.py [--json out.json]
"""
import json, os, statistics, sys, threading, time
import psycopg

dsn = os.environ["LOCAL_DB"]
assert "127.0.0.1" in dsn or "localhost" in dsn, "recuso rodar fora de um banco local"
conn = psycopg.connect(dsn, autocommit=True)
out = {"importacao": {}, "concorrencia": {}, "recuperacao": {}}
fails = 0


def one(sql, *a):
    return conn.execute(sql, a or None).fetchone()[0]


def check(label, ok, extra=""):
    global fails
    print(("OK    " if ok else "FALHA ") + label + (f" ({extra})" if extra and not ok else ""), flush=True)
    fails += 0 if ok else 1


nodes = [r[0] for r in conn.execute("select catalog_node_id from questions group by 1 order by count(*) desc limit 60").fetchall()]
INS = """insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index, difficulty)
         select gen_random_uuid(), (%s::uuid[])[1 + (g %% %s)], %s || g, array['a','b','c','d'], 0, 100000 + g,
                (array['facil','medio','dificil'])[1 + (g %% 3)] from generate_series(1, %s) g"""


def drift():
    return one("select count(*) from catalog_stats_verify()")


def cleanup(tag):
    conn.execute("delete from questions where prompt like %s", (tag + "%",))


# 1. custo por tamanho de importacao (uma instrucao, commit incluido) ----------------------------------------------------------
for n in (1000, 3000, 10000, 50000):
    tag = f"imp{n}_"
    c = psycopg.connect(dsn, autocommit=True)
    c.execute("set session_replication_role = replica")          # linha de base: sem triggers/contadores
    t = time.time(); c.execute(INS, (nodes[:50], 50, tag, n)); base = time.time() - t
    c.execute("delete from questions where prompt like %s", (tag + "%",)); c.execute("set session_replication_role = origin")
    cleanup(tag); conn.execute("select app_private.catalog_stats_rebuild_all()")
    t = time.time(); conn.execute(INS, (nodes[:50], 50, tag, n)); full = time.time() - t
    ok = drift() == 0
    t = time.time(); cleanup(tag); rem = time.time() - t
    out["importacao"][str(n)] = {"insert_sem_contadores_s": round(base, 2), "insert_com_contadores_s": round(full, 2),
                                  "custo_extra_s": round(full - base, 2), "remocao_com_contadores_s": round(rem, 2), "consistente": ok}
    print(n, out["importacao"][str(n)], flush=True)
    check(f"importacao de {n}: contadores consistentes e remocao consistente", ok and drift() == 0)


# 2. concorrencia ---------------------------------------------------------------------------------------------------------------
def run_concurrent(label, k, n, same_nodes):
    errs, times = [], []
    tag = f"cc_{label}_"

    def worker(i):
        try:
            c = psycopg.connect(dsn, autocommit=True)
            ns = nodes[:10] if same_nodes else nodes[i * 6:(i + 1) * 6]
            t = time.time()
            c.execute(INS, (ns, len(ns), f"{tag}{i}_", n))
            times.append(time.time() - t)
        except Exception as e:  # noqa
            errs.append(type(e).__name__ + ": " + str(e)[:80])

    ths = [threading.Thread(target=worker, args=(i,)) for i in range(k)]
    t0 = time.time(); [t.start() for t in ths]; [t.join() for t in ths]; wall = time.time() - t0
    rows = one("select count(*) from questions where prompt like %s", tag + "%")
    res = {"sessoes": k, "linhas_por_sessao": n, "mesmos_nos": same_nodes, "parede_s": round(wall, 2),
           "mediana_sessao_s": round(statistics.median(times), 2) if times else None,
           "pior_sessao_s": round(max(times), 2) if times else None, "erros": errs,
           "linhas_ok": rows == k * n, "divergencias": drift()}
    out["concorrencia"][label] = res
    print(label, res, flush=True)
    check(f"{label}: sem erro/deadlock, nenhuma linha perdida, contadores consistentes",
          not errs and rows == k * n and res["divergencias"] == 0, errs[:1])
    cleanup(tag)


run_concurrent("4x3000_nos_distintos", 4, 3000, False)
run_concurrent("8x3000_nos_distintos", 8, 3000, False)
run_concurrent("8x3000_mesmos_nos", 8, 3000, True)
run_concurrent("4x10000_mesmos_nos", 4, 10000, True)

# 2b. leitura durante importacao: o app nunca deve ficar esperando o lock de recontagem
stop = threading.Event(); lat = []


def reader():
    c = psycopg.connect(dsn, autocommit=True)
    c.execute("set role authenticated")
    while not stop.is_set():
        t = time.time(); c.execute("select practice_overview()").fetchall(); lat.append(time.time() - t)


rt = threading.Thread(target=reader); rt.start()
imp = threading.Thread(target=lambda: psycopg.connect(dsn, autocommit=True).execute(INS, (nodes[:50], 50, "rd_", 50000)))
imp.start(); imp.join(); stop.set(); rt.join()
cleanup("rd_")
out["concorrencia"]["leitura_durante_importacao_50000"] = {"leituras": len(lat), "pior_ms": round(max(lat) * 1000, 1),
                                                            "mediana_ms": round(statistics.median(lat) * 1000, 1)}
print("leitura durante importacao", out["concorrencia"]["leitura_durante_importacao_50000"], flush=True)
check("leituras do Praticar nao bloqueiam durante importacao de 50 mil (pior < 2 s)", max(lat) < 2.0)

# 3. falha + recuperacao ---------------------------------------------------------------------------------------------------------
conn.execute("alter table catalog_node_question_stats add constraint boom check (question_count < 0) not valid")
conn.execute(INS, (nodes[:5], 5, "fail_", 200))                     # a importacao conclui; a recontagem falha
h = conn.execute("select * from catalog_stats_health()").fetchone()
check("falha detectavel: ultimo erro registrado e nos pendentes", h[2] is not None and h[4] >= 1, h)
check("agregados divergem enquanto a falha persiste", drift() > 0)
conn.execute("alter table catalog_node_question_stats drop constraint boom")
fixed = one("select catalog_stats_heal(false)")
h = conn.execute("select * from catalog_stats_health()").fetchone()
check("heal(false) reaplica a fila: erro limpo, sem pendentes, consistente", fixed >= 1 and h[2] is None and h[4] == 0 and drift() == 0, h)
out["recuperacao"]["fila_pendente_corrigida_por_heal"] = True
# nova escrita comum tambem cura pendencias antigas (sem chamar nada manual)
conn.execute("alter table catalog_node_question_stats add constraint boom check (question_count < 0) not valid")
conn.execute(INS, (nodes[:5], 5, "fail2_", 100))
conn.execute("alter table catalog_node_question_stats drop constraint boom")
conn.execute(INS, (nodes[5:6], 1, "ok2_", 1))                       # qualquer escrita seguinte
check("a proxima escrita normal cura as pendencias sozinha", drift() == 0 and one("select count(*) from app_private.catalog_stats_dirty") == 0)
out["recuperacao"]["proxima_escrita_cura"] = True
# divergencia silenciosa (alguem mexeu direto nos agregados): so a verificacao completa encontra
conn.execute("update catalog_node_question_stats set question_count = question_count + 7 where ctid = (select ctid from catalog_node_question_stats limit 1)")
conn.execute("delete from catalog_subject_question_stats where ctid = (select ctid from catalog_subject_question_stats limit 1)")
check("divergencia silenciosa detectada por verify", drift() > 0)
t = time.time(); n = one("select catalog_stats_heal(true)")
check("heal(true) corrige a divergencia silenciosa", drift() == 0, n)
out["recuperacao"]["heal_full_s"] = round(time.time() - t, 2)
for t_ in ("fail_", "fail2_", "ok2_"):
    cleanup(t_)
check("estado final consistente", drift() == 0)
print("heal_full_s", out["recuperacao"]["heal_full_s"])

if "--json" in sys.argv:
    json.dump(out, open(sys.argv[sys.argv.index("--json") + 1], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("RESULTADO:", "TUDO OK" if not fails else f"{fails} falha(s)")
sys.exit(1 if fails else 0)
