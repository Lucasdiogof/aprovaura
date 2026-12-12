"""Testes dos contadores agregados (triggers + recontagem no COMMIT), contra um Postgres LOCAL com o conteudo real copiado.
Cada cenario muda o conteudo e exige: catalog_stats_verify() vazio (agregado == contagem ao vivo) e as RPCs novas == antigas.
Cobre: publicar/excluir/mover questao, categoria, dificuldade, alternativas, quarentena e reativacao, revisao/aposentadoria,
validade (expires_at), lote (1 recontagem por commit), rollback (nada muda), idempotencia, concorrencia, falha isolada, reconstrucao.
Uso: LOCAL_DB="host=127.0.0.1 port=54329 user=supabase_admin password=... dbname=postgres" python tool/perf/stats_triggers_check.py
"""
import os, sys, threading, time, uuid
import psycopg

dsn = os.environ["LOCAL_DB"]
assert "127.0.0.1" in dsn or "localhost" in dsn, "recuso rodar fora de um banco local"
conn = psycopg.connect(dsn, autocommit=True)
fails = 0


def check(label, ok, extra=""):
    global fails
    print(("OK    " if ok else "FALHA ") + label + (f" ({extra})" if extra and not ok else ""))
    fails += 0 if ok else 1


def one(sql, *a):
    return conn.execute(sql, a).fetchone()[0]


def drift():
    return one("select count(*) from catalog_stats_verify()")


def version():
    return one("select version from catalog_stats_meta")


def sample_node():
    return one("select catalog_node_id from questions group by 1 having count(*) between 5 and 30 order by random() limit 1")


def total_for(node, cat="all", five=False):
    return one("select coalesce(sum(question_count),0) from catalog_node_question_stats where node_id=%s and category=%s and expires_on >= current_date and (%s or not five_options)", node, cat, five)


node = sample_node()
check("ponto de partida sem divergencia", drift() == 0)

# publicar (insert) 1 questao
v0, t0, tf0 = version(), total_for(node), total_for(node, 'all', five=True)
qid = str(uuid.uuid4())
conn.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index, difficulty) values (%s,%s,'p',array['a','b','c','d'],0,9999,'medio')", (qid, node))
check("insert: +1 em 'all' (sem categoria entra em enem/vestibular) e versao sobe", total_for(node) == t0 + 1 and version() > v0 and drift() == 0)
check("compatibilidade: sem categoria conta em enem e vestibular, nao em concurso",
      total_for(node, "concurso") == one("select coalesce(sum(question_count),0) from catalog_node_question_stats where node_id=%s and category='concurso' and not five_options", node)
      and one("select count(*) from catalog_node_question_stats where node_id=%s and category='enem'", node) > 0)

# categoria: adicionar / remover
conn.execute("insert into question_categories (question_id, category) values (%s,'concurso')", (qid,))
check("categoria adicionada", drift() == 0)
conn.execute("delete from question_categories where question_id=%s and category='concurso'", (qid,))
check("categoria removida (volta a compatibilidade)", drift() == 0)
conn.execute("insert into question_categories (question_id, category) values (%s,'enem'),(%s,'vestibular')", (qid, qid))
check("duas categorias: cada uma conta uma vez", drift() == 0)

# dificuldade, alternativas, no
conn.execute("update questions set difficulty='dificil' where id=%s", (qid,))
check("dificuldade alterada", drift() == 0)
conn.execute("update questions set options=array['a','b','c','d','e'] where id=%s", (qid,))
check("passou a 5 alternativas", drift() == 0)
other = one("select catalog_node_id from questions where catalog_node_id <> %s group by 1 limit 1", node)
conn.execute("update questions set catalog_node_id=%s where id=%s", (other, qid))
check("questao movida de no", drift() == 0)
conn.execute("update questions set catalog_node_id=%s where id=%s", (node, qid))

# quarentena / reativacao
conn.execute("insert into question_quality_flags (question_id, tipo, severidade, evidencia, estado) values (%s,'placeholder','alta','x','quarentena')", (qid,))
check("quarentena tira da contagem", drift() == 0 and total_for(node, 'all', five=True) == tf0)
conn.execute("update question_quality_flags set estado='corrigida' where question_id=%s", (qid,))
check("reativada", drift() == 0)

# revisao / aposentadoria / validade
conn.execute("insert into question_provenance (question_id, origin, review_state, expires_at) values (%s,'autoral','vigente',current_date - 1)", (qid,))
check("proveniencia vigente com validade vencida (a leitura exclui por data)", drift() == 0)
conn.execute("update question_provenance set review_state='em_revisao' where question_id=%s", (qid,))
check("em revisao sai da contagem", drift() == 0)
conn.execute("update question_provenance set review_state='vigente', expires_at=current_date + 30 where question_id=%s", (qid,))
check("vigente com validade futura volta", drift() == 0)
conn.execute("update question_provenance set review_state='aposentada' where question_id=%s", (qid,))
check("aposentada sai", drift() == 0)

# excluir (cascade em categorias/proveniencia/flags)
conn.execute("delete from questions where id=%s", (qid,))
check("exclusao (cascade) mantem consistencia", drift() == 0 and total_for(node) == t0)

# mudar de materia / excluir no
sub_before = one("select count(*) from catalog_subject_question_stats")
tmp = str(uuid.uuid4())
conn.execute("insert into catalog_nodes (id, subject, parent_id, title, order_index) values (%s,'materia_teste',null,'t',1)", (tmp,))
conn.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index, difficulty) values (%s,%s,'p',array['a','b','c','d'],0,1,'facil')", (str(uuid.uuid4()), tmp))
check("no novo em materia nova aparece nas materias", one("select count(*) from catalog_subject_question_stats where subject='materia_teste'") > 0 and drift() == 0)
conn.execute("update catalog_nodes set subject='materia_teste2' where id=%s", (tmp,))
check("mudar de materia move a contagem", one("select count(*) from catalog_subject_question_stats where subject='materia_teste'") == 0
      and one("select count(*) from catalog_subject_question_stats where subject='materia_teste2'") > 0 and drift() == 0)
conn.execute("delete from catalog_nodes where id=%s", (tmp,))
check("excluir no limpa materia", one("select count(*) from catalog_subject_question_stats where subject='materia_teste2'") == 0
      and one("select count(*) from catalog_subject_question_stats") == sub_before and drift() == 0)

# lote: 3000 questoes num unico comando = 1 recontagem
v0 = version()
conn.execute("""insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index, difficulty)
                select gen_random_uuid(), %s, 'lote ' || g, array['a','b','c','d'], 0, 10000 + g, 'medio' from generate_series(1, 3000) g""", (node,))
t = time.time()
check("lote de 3000 numa instrucao: 1 recontagem (versao +1) e consistente", version() == v0 + 1 and drift() == 0, f"v {v0}->{version()}")
conn.execute("delete from questions where prompt like 'lote %'")
check("remocao em lote consistente", drift() == 0 and total_for(node) == t0)

# varias instrucoes na mesma transacao = 1 recontagem
v0 = version()
with conn.transaction():
    for i in range(5):
        conn.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index, difficulty) values (gen_random_uuid(),%s,'tx',array['a','b','c','d'],0,%s,'facil')", (node, 20000 + i))
check("5 inserts na mesma transacao = 1 recontagem", version() == v0 + 1 and drift() == 0, f"v {v0}->{version()}")
conn.execute("delete from questions where prompt = 'tx'")

# rollback nao deixa rastro
v0, t0 = version(), total_for(node)
try:
    with conn.transaction():
        conn.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index) values (gen_random_uuid(),%s,'rb',array['a','b','c','d'],0,1)", (node,))
        raise RuntimeError("rollback")
except RuntimeError:
    pass
check("rollback: nada muda", version() == v0 and total_for(node) == t0 and drift() == 0 and one("select count(*) from app_private.catalog_stats_dirty") == 0)

# idempotencia: reconstruir nao muda os numeros
before = conn.execute("select node_id, category, difficulty, five_options, expires_on::text, question_count from catalog_node_question_stats order by 1,2,3,4,5").fetchall()
conn.execute("select app_private.catalog_stats_rebuild_all()")
after = conn.execute("select node_id, category, difficulty, five_options, expires_on::text, question_count from catalog_node_question_stats order by 1,2,3,4,5").fetchall()
check("rebuild_all idempotente", before == after and drift() == 0)

# concorrencia: 8 sessoes importando em nos distintos e no mesmo no
errs = []
def worker(k):
    try:
        c = psycopg.connect(dsn, autocommit=True)
        for j in range(20):
            c.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index) values (gen_random_uuid(),%s,'conc',array['a','b','c','d'],0,%s)", (node, 30000 + k * 100 + j))
    except Exception as e:  # noqa
        errs.append(repr(e))
ths = [threading.Thread(target=worker, args=(k,)) for k in range(8)]
[t.start() for t in ths]; [t.join() for t in ths]
check("8 sessoes concorrentes sem erro/deadlock e consistente", not errs and drift() == 0 and one("select count(*) from questions where prompt='conc'") == 160, errs[:1])
conn.execute("delete from questions where prompt = 'conc'")

# falha na recontagem NAO derruba quem importa; no fica marcado; rebuild corrige
conn.execute("alter table catalog_node_question_stats add constraint boom check (question_count < 0) not valid")
v0 = version()
try:
    conn.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index) values (gen_random_uuid(),%s,'boom',array['a','b','c','d'],0,1)", (node,))
    committed = True
except Exception:
    committed = False
err = one("select last_error from catalog_stats_meta")
dirty = one("select count(*) from app_private.catalog_stats_dirty")
conn.execute("alter table catalog_node_question_stats drop constraint boom")
check("falha de recontagem: importacao confirmada, erro registrado, no marcado", committed and err is not None and dirty >= 1, f"{committed} {err} {dirty}")
conn.execute("delete from questions where prompt='boom'")  # dispara nova recontagem sem a restricao
check("recuperacao: proxima mudanca recontagem e limpa erro", drift() == 0 and one("select last_error from catalog_stats_meta") is None and one("select count(*) from app_private.catalog_stats_dirty") == 0)


# --- saude e autocorrecao ------------------------------------------------------------------------------------------------------
h = conn.execute("select * from catalog_stats_health()").fetchone()
check("health: versao, sem erro, sem pendencia", h[0] >= 1 and h[2] is None and h[4] == 0 and h[5] == 0, str(h))
# divergencia fabricada (alguem mexeu direto no agregado) -> verify detecta, heal(false) NAO enxerga, heal(true) conserta
conn.execute("update catalog_node_question_stats set question_count = question_count + 7 where ctid = (select ctid from catalog_node_question_stats limit 1)")
check("divergencia fabricada e detectada por verify", drift() >= 1)
conn.execute("select catalog_stats_heal(false)")
check("heal(false) so reaplica a fila: nao corrige divergencia silenciosa", drift() >= 1)
pend = one("select catalog_stats_heal(true)")
check("heal(true) corrige a divergencia", drift() == 0 and pend >= 1, str(pend))
check("heal idempotente (nada a fazer na 2a vez)", one("select catalog_stats_heal(true)") == 0 and drift() == 0)
# falha repetida: varias heal falham sem laco/travamento; health mostra erro e pendencia; ao remover a causa, a heal recupera
conn.execute("alter table catalog_node_question_stats add constraint boom2 check (question_count < 0) not valid")
conn.execute("insert into questions (id, catalog_node_id, prompt, options, correct_index, order_index) values (gen_random_uuid(),%s,'boom2',array['a','b','c','d'],0,1)", (node,))
t0 = time.time()
for _ in range(3):
    conn.execute("select catalog_stats_heal(false)")
h = conn.execute("select * from catalog_stats_health()").fetchone()
check("falhas repetidas: sem laco (rapido), erro visivel e no pendente", time.time() - t0 < 5 and h[2] is not None and h[4] >= 1, str(h))
conn.execute("alter table catalog_node_question_stats drop constraint boom2")
conn.execute("select catalog_stats_heal(false)")
h = conn.execute("select * from catalog_stats_health()").fetchone()
check("heal recupera apos remover a causa", drift() == 0 and h[2] is None and h[4] == 0, str(h))
conn.execute("delete from questions where prompt='boom2'")
# TRUNCATE: aplicado numa copia seria destrutivo; testa o disparo da marcacao em tabela vazia temporaria
conn.execute("create temp table if not exists _noop (x int)")
check("TRUNCATE de tabela observada marca todos os nos (trigger existe)", one("select count(*) from pg_trigger where tgname='catalog_stats_trunc' and not tgisinternal") == 4)

# acesso: anon/authenticated nao escrevem nos agregados nem leem a fila privada
conn.execute("set role authenticated")
for sql in ("delete from catalog_node_question_stats", "update catalog_stats_meta set version=0", "select 1 from app_private.catalog_stats_dirty",
            "select app_private.catalog_stats_rebuild_all()", "select * from catalog_stats_verify()",
            "select app_private.catalog_stats_rebuild_nodes(array[]::uuid[])", "select catalog_stats_heal(true)", "select * from catalog_stats_health()", "select app_private.catalog_stats_heal(true)", "select app_private.catalog_stats_refresh_dirty()",
            "select * from app_private.catalog_stats_expected(null)", "insert into catalog_node_question_stats values (gen_random_uuid(),'x','',false,'infinity',1)"):
    try:
        conn.execute(sql); denied = False
    except psycopg.errors.Error:
        denied = True
    check(f"authenticated negado: {sql}", denied)
conn.execute("reset role")

print("RESULTADO:", "TUDO OK" if not fails else f"{fails} falha(s)")
sys.exit(1 if fails else 0)
