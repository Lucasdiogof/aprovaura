"""Testes de CONCORRÊNCIA e de endurecimento financeiro dos portais, SÓ em Postgres descartável no Docker.
Uso: PGTEST_PORT=54411 python tool/qa/concorrencia_portais.py   (container criado por supabase/tests/local/run_migrations.py)
Cada cenário abre N conexões reais simultâneas (barreira) e confere a invariante no banco. Nada remoto; dados fictícios."""
import os, sys, threading, uuid
import psycopg

PORT = int(os.environ.get("PGTEST_PORT", "54411"))
DSN = dict(host="127.0.0.1", port=PORT, user="postgres", password="postgres", dbname="postgres", autocommit=True)
res = {"ok": 0, "falhas": []}
adm = str(uuid.uuid4())


def conn(sub=None, role="authenticated"):
    c = psycopg.connect(**DSN)
    if sub:
        c.execute("select set_config('request.jwt.claim.sub', %s, false)", (sub,))
    c.execute(f"set role {role}")
    return c


root = psycopg.connect(**DSN)


def q(sql, *a):
    c = root.execute(sql, a)
    return c.fetchall() if c.description else None


def check(nome, cond, det=""):
    print(("OK    " if cond else "FALHA ") + nome + ("" if cond else f" -> {det}"))
    if cond:
        res["ok"] += 1
    else:
        res["falhas"].append(nome)


def mkuser(tag):
    u = str(uuid.uuid4())
    q("insert into auth.users (id,email,email_confirmed_at) values (%s,%s,now())", u, f"{tag}-{u[:6]}@t.test")
    q("insert into email_verifications (user_id, verified_at, method) values (%s, now(), 'otp') on conflict do nothing", u)
    return u


def race(n, factory, fn):
    """Roda fn(i, conexão) em n threads liberadas ao mesmo tempo; devolve [(ok, resultado|sqlstate)]."""
    bar, out = threading.Barrier(n), [None] * n

    def w(i):
        c = None
        try:
            c = factory(i)
            bar.wait(10)
            out[i] = (True, fn(i, c))
        except Exception as e:
            out[i] = (False, getattr(e, "sqlstate", None) or str(e)[:80])
        finally:
            if c:
                c.close()
    ts = [threading.Thread(target=w, args=(i,)) for i in range(n)]
    [t.start() for t in ts]
    [t.join(30) for t in ts]
    return out


q("insert into auth.users (id,email,email_confirmed_at) values (%s,'adm@t.test',now())", adm)
q("insert into email_verifications (user_id, verified_at, method) values (%s, now(), 'otp')", adm)
q("insert into app_admins (user_id) values (%s)", adm)
as_admin = lambda i: conn(adm)
as_service = lambda i: psycopg.connect(**DSN)  # o esqueleto local não concede EXECUTE a service_role; em produção os webhooks chamam como service_role


def new_partner(tag):
    u = mkuser(tag)
    with conn(adm) as c:
        pid = c.execute("select admin_promote_partner(%s::uuid,%s::text,null::text,5000,null::jsonb)", (u, "Prof " + tag)).fetchone()[0]
    return u, pid


# 1. Dois repasses simultâneos que, juntos, excedem o saldo -> só um passa; saldo nunca negativo
pu, pid = new_partner("p1")
al = mkuser("al1")
with conn(adm) as c:
    c.execute("select admin_set_student_partner(%s::uuid,%s::uuid,null::text)", (al, pid))
root.execute("select record_confirmed_payment('mercadopago',%s::text,%s::uuid,'monthly',10000,0,0,now(),null::jsonb)", ("ext-" + uuid.uuid4().hex[:8], al))  # comissão 50% = 5000
comp = q("select to_char(date_trunc('month', now()),'YYYY-MM-DD')")[0][0]
r = race(2, as_admin, lambda i, c: c.execute("select admin_register_payout(%s::uuid,4000,%s::date,now(),null::text,null::text,%s::text)", (pid, comp, f"k-{i}-{uuid.uuid4().hex[:6]}")).fetchone())
bal = q("select coalesce(sum(amount_cents),0) from commission_ledger where partner_id=%s", pid)[0][0]
check("repasses simultâneos acima do saldo: exatamente 1 aceito", sum(a for a, _ in r) == 1, r)
check("saldo do professor nunca fica negativo", bal >= 0, bal)
check("o recusado falha por saldo (P0041)", any((not a and e == "P0041") for a, e in r), r)

# 2. Mesma chave de idempotência em paralelo -> 1 repasse só
key = "idem-" + uuid.uuid4().hex[:8]
r = race(5, as_admin, lambda i, c: str(c.execute("select admin_register_payout(%s::uuid,100,%s::date,now(),null::text,null::text,%s::text)", (pid, comp, key)).fetchone()[0]))
check("idempotência de repasse em paralelo: mesmo id para todos, 1 linha",
      len({x for a, x in r if a}) == 1 and all(a for a, _ in r) and q("select count(*) from payouts where idempotency_key=%s", key)[0][0] == 1, r)

# 3. Dupla comissão: mesmo webhook (mesmo external_id) 8x em paralelo -> 1 pagamento, 1 comissão
ext = "wh-" + uuid.uuid4().hex[:8]
r = race(8, as_service, lambda i, c: c.execute("select record_confirmed_payment('mercadopago',%s::text,%s::uuid,'monthly',10000,0,0,now(),null::jsonb)", (ext, al)).fetchone()[0])
check("webhook duplicado em paralelo: 1 pagamento", q("select count(*) from payments where external_id=%s", ext)[0][0] == 1, r)
check("webhook duplicado em paralelo: 1 comissão no razão",
      q("select count(*) from commission_ledger l join payments p on p.id=l.payment_id where p.external_id=%s and l.kind='commission'", ext)[0][0] == 1)
check("webhook duplicado: exatamente 1 'created=true'", sum(1 for a, x in r if a and x.get("created")) == 1, r)

# 4. Reembolso duplicado em paralelo (mesma external_ref) -> um único estorno de comissão
ref = "rf-" + uuid.uuid4().hex[:6]
r = race(6, as_service, lambda i, c: c.execute("select record_payment_refund('mercadopago',%s::text,now(),false,10000,0,0,%s::text)", (ext, ref)).fetchone()[0])
check("reembolso duplicado: 1 registro e 1 ajuste de comissão",
      q("select count(*) from payment_refunds r join payments p on p.id=r.payment_id where p.external_id=%s", ext)[0][0] == 1
      and q("select count(*) from commission_ledger l join payments p on p.id=l.payment_id where p.external_id=%s and l.kind='refund_adjustment'", ext)[0][0] == 1, r)

# 5. Conciliação duplicada em paralelo -> uma comissão
ext2 = "rc-" + uuid.uuid4().hex[:8]
root.execute("select record_confirmed_payment('mercadopago',%s::text,%s::uuid,'monthly',10000,300,0,now(),null::jsonb,'estimated','reported')", (ext2, al))
r = race(6, as_service, lambda i, c: c.execute("select record_payment_reconciliation('mercadopago',%s::text,300,0)", (ext2,)).fetchone()[0])
check("conciliação duplicada: 1 comissão no razão",
      q("select count(*) from commission_ledger l join payments p on p.id=l.payment_id where p.external_id=%s and l.kind='commission'", ext2)[0][0] == 1, r)

# 6. Dupla ativação de vínculo: o MESMO aluno tenta vincular a 2 professores ao mesmo tempo (link_partner)
_, pa = new_partner("pa")
_, pb = new_partner("pb")
st = mkuser("st")
r = race(2, lambda i: conn(st), lambda i, c: c.execute("select link_partner(%s::uuid,null::text)", (pa if i == 0 else pb,)).fetchone())
check("vínculo simultâneo a 2 professores: 1 único vínculo",
      q("select count(*) from partner_links where student_id=%s", st)[0][0] == 1
      and q("select count(*) from partner_link_history where student_id=%s", st)[0][0] == 1 and sum(a for a, _ in r) == 1, r)

# 7. Dupla ativação de parceria: 4 admins promovem o mesmo usuário ao mesmo tempo
u7 = mkuser("u7")
r = race(4, as_admin, lambda i, c: c.execute("select admin_promote_partner(%s::uuid,'Prof Sete'::text,null::text,5000,null::jsonb)", (u7,)).fetchone())
check("promoção simultânea do mesmo usuário: 1 parceria, demais recusados",
      q("select count(*) from partners where user_id=%s", u7)[0][0] == 1 and sum(a for a, _ in r) == 1, r)

# 8. Estorno de repasse duplicado em paralelo -> 1 estorno, 1 linha payout_reversal
pid_pay = q("select id from payouts where partner_id=%s and status='paid' order by created_at limit 1", pid)[0][0]
r = race(5, as_admin, lambda i, c: c.execute("select admin_reverse_payout(%s::uuid,'estorno de teste concorrente'::text)", (pid_pay,)).fetchone())
check("estorno de repasse simultâneo: 1 aceito e 1 lançamento de reversão",
      sum(a for a, _ in r) == 1 and q("select count(*) from commission_ledger where payout_id=%s and kind='payout_reversal'", pid_pay)[0][0] == 1, r)

# 9. Pedido de troca de professor aprovado 4x em paralelo -> uma troca só
st2 = mkuser("st2")
with conn(st2) as c:
    c.execute("select link_partner(%s::uuid,null::text)", (pa,))
with conn(st2) as c:
    rid = c.execute("select request_partner_change(%s::uuid,'teste'::text)", (pb,)).fetchone()[0]
r = race(4, as_admin, lambda i, c: c.execute("select admin_review_partner_change(%s::uuid,true,'ok'::text)", (rid,)).fetchone())
check("aprovação dupla de troca: 1 'ok', demais already_processed, 1 registro no histórico",
      sum(1 for a, x in r if a and x[0].get('result') == 'ok') == 1 and all(a for a, _ in r)
      and q("select count(*) from partner_link_history where student_id=%s and action='changed'", st2)[0][0] == 1, r)


# 10. Endurecimento: payouts append-only
def tenta(sql, *a):
    try:
        root.execute(sql, a)
        return None
    except psycopg.Error as e:
        return e.sqlstate


check("DELETE em payouts é recusado (mesmo como superusuário)", tenta("delete from payouts") == "P0042")
check("TRUNCATE em payouts é recusado", tenta("truncate payouts") == "P0042")
check("TRUNCATE em commission_ledger é recusado", tenta("truncate commission_ledger") == "P0042")
check("editar valor do repasse é recusado", tenta("update payouts set amount_cents = 1") == "P0042")
check("editar chave Pix do snapshot é recusado", tenta("update payouts set pix_key = 'x'") == "P0042")
check("reverter 'reversed' para 'paid' é recusado", tenta("update payouts set status='paid' where status='reversed'") == "P0042")
check("estorno sem motivo é recusado", tenta("update payouts set status='reversed', reversed_at=now() where status='paid'") is not None)
check("inserir direto como 'reversed' é recusado",
      tenta("insert into payouts (partner_id,competence,amount_cents,status,paid_at,reversed_at,reverse_reason) values (%s, current_date, 1, 'reversed', now(), now(), 'x')", pid) == "P0042")
check("o estorno legítimo preservou a linha (status reversed)", q("select status from payouts where id=%s", pid_pay)[0][0] == "reversed")
check("authenticated/anon sem acesso direto a payouts",
      not q("select has_table_privilege('authenticated','payouts','DELETE') or has_table_privilege('authenticated','payouts','UPDATE') or has_table_privilege('anon','payouts','SELECT')")[0][0])

# 11. Consentimento do responsável: pedidos simultâneos -> 1 pendente; confirmações simultâneas -> 1 'confirmed'
mn = mkuser("menor")
r = race(4, as_service, lambda i, c: c.execute("select service_create_guardian_request(%s::uuid,'13_15',%s::text)", (mn, f"resp{i}@exemplo.com")).fetchone()[0])
check("pedidos simultâneos do responsável: 1 pendente", q("select count(*) from guardian_consent_requests where student_id=%s and status='pending'", mn)[0][0] == 1, r)
tok = [x for a, x in r if a and q("select status from guardian_consent_requests where token_hash=_sha256_hex(%s)", x)[0][0] == 'pending'][0]
r = race(6, as_service, lambda i, c: c.execute("select respond_guardian_consent(%s::text,true)", (tok,)).fetchone()[0])
sts = sorted(x["status"] for a, x in r if a)
check("confirmação simultânea do responsável: 1 'confirmed', demais 'already'", sts.count("confirmed") == 1 and sts.count("already") == 5, r)
check("confirmação simultânea: 1 elegibilidade e 1 consentimento concedido",
      q("select count(*) from study_sharing_eligibility where user_id=%s", mn)[0][0] == 1
      and q("select count(*) from study_sharing_consents where user_id=%s and granted", mn)[0][0] == 1)


print(f"\n{res['ok']} verificações OK; {len(res['falhas'])} falhas" + (": " + "; ".join(res["falhas"]) if res["falhas"] else ""))
sys.exit(1 if res["falhas"] else 0)
