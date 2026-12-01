"""CONCORRÊNCIA do fluxo do responsável (pedido, reenvio, decisão duplicada, limitador), só em Postgres descartável no Docker.
Uso: PGTEST_PORT=54437 python tool/qa/concorrencia_guardian.py   (banco já migrado por supabase/tests/local/run_migrations.py)
Cada cenário solta N conexões reais ao mesmo tempo (barreira) e confere a invariante no banco. Dados fictícios."""
import os, sys, threading, uuid
import psycopg

PORT = int(os.environ.get("PGTEST_PORT", "54437"))
DSN = dict(host="127.0.0.1", port=PORT, user="postgres", password="postgres", dbname="postgres", autocommit=True)
root = psycopg.connect(**DSN)
falhas = []


def q(sql, *a):
    c = root.execute(sql, a)
    return c.fetchall() if c.description else None


def check(nome, cond, det=""):
    print(("OK    " if cond else "FALHA ") + nome + ("" if cond else f" -> {det}"))
    if not cond:
        falhas.append(nome)


def kid(tag):
    u = str(uuid.uuid4())
    q("insert into auth.users (id,email,email_confirmed_at) values (%s,%s,now())", u, f"{tag}-{u[:6]}@t.test")
    q("insert into profiles (id,name,username) values (%s,%s,%s) on conflict do nothing", u, "Kid", f"k{u[:8]}")
    q("insert into user_birth (user_id, birth_date) values (%s, current_date - interval '10 years')", u)
    return u


def race(n, fn):
    bar, out = threading.Barrier(n), [None] * n

    def w(i):
        c = None
        try:
            c = psycopg.connect(**DSN)
            bar.wait(15)
            out[i] = (True, fn(i, c))
        except Exception as e:
            out[i] = (False, getattr(e, "sqlstate", None) or str(e)[:80])
        finally:
            if c:
                c.close()
    ts = [threading.Thread(target=w, args=(i,)) for i in range(n)]
    [t.start() for t in ts]
    [t.join() for t in ts]
    return out


N = 8
# 1. Pedidos concorrentes da mesma conta: exatamente 1 vence, o resto cai no limite de reenvio; 1 só pendente
u = kid("req")
r = race(N, lambda i, c: c.execute("select guardian_create_request(%s, %s, false)", (u, f"resp{i}@t.test")).fetchone()[0])
ok = [x for x in r if x[0]]
check("1a pedidos concorrentes: 1 aceito", len(ok) == 1, r)
check("1b os demais recusados por limite (P0074), nunca erro inesperado", all(x[1] == "P0074" for x in r if not x[0]), r)
check("1c exatamente 1 pedido pendente e 1 linha", q("select count(*) from guardian_requests where user_id=%s", u)[0][0] == 1 and
      q("select count(*) from guardian_requests where user_id=%s and status='pending'", u)[0][0] == 1)
tok = ok[0][1]

# 2. Confirmação duplicada: 1 efeito
r = race(N, lambda i, c: c.execute("select guardian_decide(%s, true, true, true, null, true)", (tok,)).fetchone()[0])
check("2a decisão duplicada: 1 aceita", sum(1 for x in r if x[0]) == 1, r)
check("2b as outras recusadas como já usadas (P0076)", all(x[1] == "P0076" for x in r if not x[0]), r)
check("2c 1 grant por escopo (use, share, ai) — sem duplicar",
      sorted(q("select scope from guardian_grants where user_id=%s", u)[i][0] for i in range(3)) == ["ai", "share", "use"] and
      q("select count(*) from guardian_grants where user_id=%s", u)[0][0] == 3)
check("2d pedido granted uma vez", q("select status from guardian_requests where user_id=%s", u)[0][0] == "granted")

# 3. Alternância concorrente de escopo: consistente (último grant vale) e sem erro
r = race(N, lambda i, c: c.execute("select guardian_set_scope(%s, 'share', %s)", (tok, i % 2 == 0)).fetchone()[0])
check("3a set_scope concorrente sem erro", all(x[0] for x in r), r)
check("3b um grant por chamada (histórico append-only)", q("select count(*) from guardian_grants where user_id=%s and scope='share'", u)[0][0] == 1 + N)

# 4. Reenvio concorrente DEPOIS de expirar o cooldown: continua 1 pendente (só um supera os demais)
u2 = kid("resend")
q("select guardian_create_request(%s,'a@t.test',false)", u2)
q("update guardian_requests set created_at = now() - interval '10 minutes' where user_id=%s", u2)
r = race(N, lambda i, c: c.execute("select guardian_create_request(%s, %s, false)", (u2, f"b{i}@t.test")).fetchone()[0])
check("4a reenvios concorrentes: 1 aceito", sum(1 for x in r if x[0]) == 1, r)
check("4b 1 pendente; o anterior ficou superseded sem e-mail", q("select count(*) from guardian_requests where user_id=%s and status='pending'", u2)[0][0] == 1 and
      q("select count(*) from guardian_requests where user_id=%s and status='superseded' and guardian_email is null", u2)[0][0] == 1)

# 5. Limitador sob rajada: no máximo 60 'ok' por token em 10 min, mesmo com 70 conexões simultâneas
u3 = kid("rate")
t3 = q("select guardian_create_request(%s,'c@t.test',false)", u3)[0][0]
r = race(70, lambda i, c: c.execute("select guardian_public_check('11111111111111111111111111111111', %s)", (t3,)).fetchone()[0])
oks = sum(1 for x in r if x[0] and x[1] == "ok")
check("5a rajada de 70: exatamente 60 ok", oks == 60, f"ok={oks}")
check("5b sem erro de execução", all(x[0] for x in r), [x for x in r if not x[0]][:3])

print(f"\n{'FALHARAM: ' + ', '.join(falhas) if falhas else 'CONCORRENCIA DO RESPONSAVEL PASSOU'}")
sys.exit(1 if falhas else 0)
