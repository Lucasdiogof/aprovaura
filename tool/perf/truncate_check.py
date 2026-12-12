"""TRUNCATE funcional e heal concorrente, em um banco DESCARTAVEL criado a partir do local (nunca toca o banco de trabalho nem producao).
Uso: LOCAL_DB=... python tool/perf/truncate_check.py   (cria e apaga o banco `perf_trunc_tmp`; precisa de superuser local)."""
import os, sys, threading, time
import psycopg
from psycopg import sql

dsn = os.environ["LOCAL_DB"]
assert "127.0.0.1" in dsn or "localhost" in dsn, "recuso rodar fora de um banco local"
NAME = "perf_trunc_tmp"
admin = psycopg.connect(dsn, autocommit=True)
src = admin.execute("select current_database()").fetchone()[0]
admin.execute(sql.SQL("drop database if exists {}").format(sql.Identifier(NAME)))
admin.execute(sql.SQL("create database {}").format(sql.Identifier(NAME)))
# o banco de trabalho tem outras sessoes (servicos do container), entao nao serve de template: copia por dump (so no container local)
import subprocess
subprocess.run(["docker", "exec", "aura-perf-pg", "sh", "-c",
                f"pg_dump -U supabase_admin -d {src} --no-owner | psql -q -U supabase_admin -d {NAME} >/dev/null 2>&1"], check=True)

tdsn = dsn.rsplit("/", 1)[0] + "/" + NAME
fails = 0


def check(label, ok, extra=""):
    global fails
    print(("OK    " if ok else "FALHA ") + label + (f" ({extra})" if extra and not ok else ""), flush=True)
    fails += 0 if ok else 1


try:
    c = psycopg.connect(tdsn, autocommit=True)
    one = lambda q: c.execute(q).fetchone()[0]
    drift = lambda: one("select count(*) from catalog_stats_verify()")
    check("copia descartavel consistente e com conteudo", drift() == 0 and one("select count(*) from questions") > 1000)
    n_rows = one("select count(*) from catalog_node_question_stats")
    v0 = one("select version from catalog_stats_meta")

    # 1. TRUNCATE de questions (CASCADE) numa transacao explicita: contadores so mudam no COMMIT, e zeram
    c.execute("begin"); c.execute("truncate questions cascade")
    during = one("select count(*) from catalog_node_question_stats")
    c.execute("commit")
    check("antes do COMMIT os contadores ainda eram os antigos", during == n_rows)
    check("apos o COMMIT: contadores zerados, versao subiu, verify vazio",
          one("select count(*) from catalog_node_question_stats") == 0 and one("select count(*) from catalog_subject_question_stats") == 0
          and one("select version from catalog_stats_meta") > v0 and drift() == 0)
    check("sem pendencias nem erro", one("select count(*) from app_private.catalog_stats_dirty") == 0 and one("select last_error is null from catalog_stats_meta"))

    # 2. TRUNCATE de question_categories sozinho: sem categoria => enem/vestibular
    c.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index) "
              "select gen_random_uuid(), id, 'q', array['a','b','c','d'], 0, 1 from catalog_nodes limit 5")
    c.execute("insert into question_categories (question_id, category) select id, 'concurso' from questions")
    check("com categoria concurso: contadores consistentes", drift() == 0 and one("select count(*) from catalog_node_question_stats where category='concurso'") == 5)
    c.execute("truncate question_categories")
    check("TRUNCATE de categorias: voltam a contar em enem/vestibular, nada em concurso",
          drift() == 0 and one("select count(*) from catalog_node_question_stats where category='concurso'") == 0
          and one("select count(*) from catalog_node_question_stats where category='enem'") == 5)

    # 3. TRUNCATE de proveniencia e de flags (nao quebram a contagem)
    c.execute("truncate question_provenance"); check("TRUNCATE de proveniencia consistente", drift() == 0)
    c.execute("truncate question_quality_flags"); check("TRUNCATE de flags consistente", drift() == 0)

    # 4. heal(true) (diario) concorrente com importacao: sem erro, sem deadlock, consistente ao fim
    errs = []
    def importer():
        try:
            k = psycopg.connect(tdsn, autocommit=True)
            for i in range(15):
                k.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index) "
                          "select gen_random_uuid(), id, 'imp', array['a','b','c','d'], 0, %s from catalog_nodes limit 50", (1000 + i,))
        except Exception as e:  # noqa
            errs.append(repr(e))
    def healer():
        try:
            k = psycopg.connect(tdsn, autocommit=True)
            for _ in range(15):
                k.execute("select catalog_stats_heal(true)"); k.execute("select catalog_stats_heal(false)")
        except Exception as e:  # noqa
            errs.append(repr(e))
    ts = [threading.Thread(target=importer), threading.Thread(target=importer), threading.Thread(target=healer)]
    [t.start() for t in ts]; [t.join() for t in ts]
    c.execute("select catalog_stats_heal(true)")
    check("heal concorrente com 2 importacoes: sem erro/deadlock e consistente", not errs and drift() == 0, errs[:1])
    check("saude final limpa", c.execute("select dirty_nodes, dirty_subjects, last_error from catalog_stats_health()").fetchone() == (0, 0, None))
    c.close()
finally:
    admin.execute(sql.SQL("drop database if exists {} with (force)").format(sql.Identifier(NAME)))
print("RESULTADO:", "TUDO OK" if not fails else f"{fails} falha(s)")
sys.exit(1 if fails else 0)
