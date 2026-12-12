"""Ciclo completo de migrations/rollbacks no Postgres LOCAL: verifica, desfaz 2 e 1, confere ausencia de residuos e que as RPCs
antigas seguem funcionando, reaplica e verifica de novo. Uso: LOCAL_DB=... python tool/perf/rollback_check.py (rodar com o banco ja migrado)."""
import os, subprocess, sys, re
import psycopg

dsn = os.environ["LOCAL_DB"]
assert "127.0.0.1" in dsn or "localhost" in dsn, "recuso rodar fora de um banco local"
conn = psycopg.connect(dsn, autocommit=True)
M = "supabase/migrations/"; R = "supabase/rollbacks/"
f1, f2 = "20270111000100_catalog_question_stats", "20270111000200_practice_navigation_rpcs"
fails = 0


def check(label, ok, extra=""):
    global fails
    print(("OK    " if ok else "FALHA ") + label + (f" ({extra})" if extra and not ok else ""), flush=True)
    fails += 0 if ok else 1


def run(path):
    conn.execute(open(path, encoding="utf-8").read())


def one(sql):
    return conn.execute(sql).fetchone()[0]


NEW = "('practice_overview','catalog_children_overview','get_catalog_questions_page','catalog_stats_verify','catalog_stats_health','catalog_stats_heal')"
residue = lambda: one(f"""select (select count(*) from pg_proc where proname in {NEW} or (pronamespace='app_private'::regnamespace and proname like 'catalog\\_stats\\_%'))
  + (select count(*) from pg_trigger where tgname like 'catalog\\_stats\\_%' and not tgisinternal)
  + (select count(*) from pg_tables where tablename in ('catalog_node_question_stats','catalog_subject_question_stats','catalog_stats_meta','catalog_stats_dirty'))
  + (select count(*) from pg_indexes where indexname='questions_node_order_id_idx')""")


def old_rpcs_work():
    node = one("select catalog_node_id from questions group by 1 order by count(*) desc limit 1")
    subj = one("select subject from catalog_nodes limit 1")
    conn.execute("select * from content_category_subjects('enem')").fetchall()
    conn.execute("select * from catalog_children(%s, null, 'pt-BR', 'enem')", (subj,)).fetchall()
    return len(conn.execute("select * from get_catalog_questions(%s, null, 'pt-BR', null)", (node,)).fetchall()) > 0


check("estado inicial: objetos presentes e consistente", residue() > 0 and one("select count(*) from catalog_stats_verify()") == 0)
run(R + f2 + ".down.sql")
check("rollback 2: RPCs novas removidas, contadores ainda existem", one("select count(*) from pg_proc where proname in ('practice_overview','catalog_children_overview','get_catalog_questions_page')") == 0
      and one("select count(*) from pg_tables where tablename='catalog_node_question_stats'") == 1)
check("rollback 2: RPCs antigas funcionam (app novo com backend revertido cai no fallback)", old_rpcs_work())
run(R + f1 + ".down.sql")
check("rollback 1: nenhum objeto residual", residue() == 0, residue())
check("rollback 1: RPCs antigas funcionam", old_rpcs_work())
run(M + f1 + ".sql")
check("reaplicar 1: consistente", one("select count(*) from catalog_stats_verify()") == 0)
run(M + f2 + ".sql")
check("reaplicar 2: RPCs novas respondem", one("select count(*) from pg_proc where proname in ('practice_overview','catalog_children_overview','get_catalog_questions_page')") == 3)
check("reaplicar: verify vazio e saude ok", one("select count(*) from catalog_stats_verify()") == 0 and conn.execute("select dirty_nodes from catalog_stats_health()").fetchone()[0] == 0)
check("reaplicar: grants (authenticated nao executa manutencao)", not one("select has_function_privilege('authenticated','public.catalog_stats_heal(boolean)','execute')"))
print("RESULTADO:", "TUDO OK" if not fails else f"{fails} falha(s)")
sys.exit(1 if fails else 0)
