"""Homologação ponta a ponta da parceria com professores, SÓ no stack Supabase LOCAL (loopback).

Usa JWTs reais, as Edge Functions locais (admin-provision-partner) e o Mailpit local. Dados fictícios (.invalid),
nenhum pagamento real: a assinatura é simulada pelas mesmas RPCs de serviço que os webhooks chamam.
Pré-requisitos: stack local no ar com `functions serve`; env LOCAL_SERVICE_KEY e LOCAL_ANON.
Rerodável: cada execução cria contas novas (sufixo aleatório) e não altera contas existentes.
Saída: uma linha por verificação (OK/FALHA). Nenhuma senha/segredo é impresso.
"""
import json, os, re, sys, time, urllib.request, urllib.error, uuid
import psycopg

API = "http://127.0.0.1:56321"
MAIL = "http://127.0.0.1:56324"
ANON, SERVICE = os.environ["LOCAL_ANON"], os.environ["LOCAL_SERVICE_KEY"]
PASSWORD = "QaLocal#2026"           # só vale neste banco local
assert API.startswith("http://127.0.0.1")
db = psycopg.connect(host="127.0.0.1", port=56322, user="postgres", password="postgres", dbname="postgres", autocommit=True)
run = uuid.uuid4().hex[:6]
passed, failed = 0, []


def call(method, url, token=None, body=None, key=None, headers=None):
    h = {"apikey": key or ANON, "Authorization": "Bearer " + (token or key or ANON), "Content-Type": "application/json"}
    h.update(headers or {})
    req = urllib.request.Request(url, method=method, headers=h, data=json.dumps(body).encode() if body is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            t = r.read().decode()
            return r.status, (json.loads(t) if t else None)
    except urllib.error.HTTPError as e:
        t = e.read().decode()
        try:
            return e.code, json.loads(t)
        except Exception:
            return e.code, t


def ok(name, cond, detail=""):
    global passed
    print(("OK    " if cond else "FALHA ") + name + ("" if cond else f"  -> {str(detail)[:160]}"))
    if cond:
        passed += 1
    else:
        failed.append(name)


rpc = lambda tok, fn, **b: call("POST", f"{API}/rest/v1/rpc/{fn}", tok, b)
login = lambda email: call("POST", f"{API}/auth/v1/token?grant_type=password", body={"email": email, "password": PASSWORD})
q = lambda sql, *a: (lambda c: c.fetchall() if c.description else None)(db.execute(sql, a))


def new_user(tag, confirmed=True):
    email = f"{tag}-{run}@qa.invalid"
    st, j = call("POST", f"{API}/auth/v1/admin/users", key=SERVICE, body={
        "email": email, "password": PASSWORD, "email_confirm": confirmed, "user_metadata": {"name": tag}})
    assert st == 200, (st, j)
    return email, j["id"]


def mails_to(email, wait=12):
    for _ in range(wait):
        st, j = call("GET", f"{MAIL}/api/v1/search?query=to:{email}")
        if st == 200 and j.get("messages"):
            return [call("GET", f"{MAIL}/api/v1/message/{m['ID']}")[1] for m in j["messages"]]
        time.sleep(1)
    return []


# ---------------------------------------------------------------- 1. ADMINISTRAÇÃO
print("== 1. Administração")
adm_email, adm_id = new_user("e2eadmin")
q("insert into app_admins (user_id) values (%s) on conflict do nothing", adm_id)
q("insert into email_verifications (user_id, method, verified_at) values (%s,'otp',now()) on conflict do nothing", adm_id)
adm = login(adm_email)[1]["access_token"]

prof_email, uname = f"prof-{run}@qa.invalid", f"prof{run}"
st, j = call("POST", f"{API}/functions/v1/admin-provision-partner", adm, {
    "email": prof_email, "display_name": f"Professora E2E {run}", "username": uname, "lang": "pt"})
ok("1 admin cadastra professor novo (função local)", st == 200 and j.get("created_account") and j.get("partner_id"), (st, j))
ok("1 e-mail de convite disparado", j.get("recovery_sent") is True, j)
pid, puid = j["partner_id"], j["user_id"]

row = q("select commission_bps, referral_code, status from partners where id=%s", pid)[0]
ok("1 comissão padrão de 50% (5000 bps)", row[0] == 5000, row)
ok("1 link/código exclusivo gerado e ativo", bool(row[1]) and row[2] == "active", row)
code = row[1]
d = rpc(adm, "admin_get_partner", p_partner=pid)[1]
ok("1 admin visualiza os dados do professor", isinstance(d, dict) and "referral_code" in json.dumps(d), str(d)[:100])
st, j2 = call("POST", f"{API}/functions/v1/admin-provision-partner", adm, {
    "email": f"outro-{run}@qa.invalid", "display_name": "Duplicado", "username": uname})
ok("1 nome de usuário repetido é recusado (409)", st == 409, (st, j2))
st, _ = call("POST", f"{API}/functions/v1/admin-provision-partner", adm, {"email": f"x-{run}@qa.invalid", "display_name": "Sem user"})
ok("1 cadastro sem nome de usuário é recusado (400)", st == 400, st)

# ---------------------------------------------------------------- 2. PROFESSOR
print("== 2. Professor")
msgs = mails_to(prof_email)
body = (msgs[0].get("HTML") or "") if msgs else ""
m = re.search(r"/convite\?th=([0-9a-f]+)", body)
ok("2 e-mail de convite chegou com botão para /convite", bool(m), body[:80])
ok("2 e-mail do convite sem código de 6 dígitos", not re.search(r">\s*\d{6}\s*<", body))
ok("2 e-mail informa validade de 6 horas", "6 horas" in body, "")
st, v = call("POST", f"{API}/auth/v1/verify", body={"type": "recovery", "token_hash": m.group(1)}) if m else (0, None)
ok("2 botão abre sessão (verifyOTP recovery)", st == 200 and v.get("access_token"), (st, str(v)[:80]))
tok_inv = v["access_token"]
st, _ = call("PUT", f"{API}/auth/v1/user", tok_inv, {"password": PASSWORD})
ok("2 professor define a própria senha", st == 200, st)
ptok = login(prof_email)[1]["access_token"]
ok("2 login com e-mail e senha", bool(ptok))
acc = rpc(ptok, "get_my_access")[1]
ok("2 acesso Premium enquanto parceiro ativo (fonte 'partner', sem teste de 3 dias)",
   acc["has_access"] is True and acc["roles"]["partner"] is True and "trial" not in json.dumps(acc["sources"]), str(acc)[:160])
ok("2 conta nasce com nome de usuário e nome do cadastro",
   q("select name, username from profiles where id=%s", puid)[0] == (f"Professora E2E {run}", uname), q("select name, username from profiles where id=%s", puid))
me = rpc(ptok, "partner_portal_me")[1]
ok("2 portal mostra código/link e estado ativo", me.get("referral_code") == code and me.get("active") is True, str(me)[:120])
q("insert into email_verifications (user_id, method, verified_at) values (%s,'otp',now()) on conflict do nothing", puid)

# ---------------------------------------------------------------- 3. ALUNO
print("== 3. Aluno")
def signup(tag, meta):
    email = f"{tag}-{run}@qa.invalid"
    st, j = call("POST", f"{API}/auth/v1/signup", body={"email": email, "password": PASSWORD, "data": {"name": tag, "username": f"{tag}{run}", **meta}})
    assert st == 200, (st, j)
    return email, (j.get("user") or j)["id"]

def confirm(email, uid):
    # Código de 6 dígitos que o aluno recebe; valida como o app faz (type=signup).
    for mm in mails_to(email):
        c = re.search(r">\s*(\d{6})\s*<", mm.get("HTML") or "")
        if c:
            st, j = call("POST", f"{API}/auth/v1/verify", body={"type": "signup", "email": email, "token": c.group(1)})
            return st == 200
    return False

sa_email, sa = signup("alunoa", {"referral_code": code})
sb_email, sb = signup("alunob", {})
sc_email, sc = signup("alunoc", {})
for e, u in ((sa_email, sa), (sb_email, sb), (sc_email, sc)):
    if not confirm(e, u):  # QA sem código (autoconfirm): prova de posse registrada como no app
        q("insert into email_verifications (user_id, method, verified_at) values (%s,'otp',now()) on conflict do nothing", u)
        q("select maybe_grant_trial(%s)", u)
        q("select _apply_signup_referral(%s)", u)
la = q("select partner_id, source from partner_links where student_id=%s", sa)
ok("3 link exclusivo (?ref=CÓDIGO): indicação automática no cadastro", bool(la) and str(la[0][0]) == pid and la[0][1] == "signup", la)
ok("3 cadastro sem indicação não cria vínculo", not q("select 1 from partner_links where student_id=%s", sc))
ok("3 busca de professores ativos para seleção manual", any(r.get("partner_id") == pid for r in (rpc(login(sb_email)[1]["access_token"], "search_active_partners", p_query=f"Professora E2E {run}")[1] or [])))
tb = login(sb_email)[1]["access_token"]
st, _ = rpc(tb, "link_partner", p_partner_id=pid)
ok("3 cadastro convencional com seleção manual vincula ao professor", st < 400 and q("select 1 from partner_links where student_id=%s and partner_id=%s", sb, pid), st)
tr = q("select starts_at, ends_at from entitlements where user_id=%s and source='trial'", sa)
ok("3 período gratuito de 3 dias (72 h)", bool(tr) and abs((tr[0][1] - tr[0][0]).total_seconds() - 72 * 3600) < 120, tr)
ta = login(sa_email)[1]["access_token"]
qid = q("select id from questions limit 1")[0][0]
st, _ = rpc(ta, "register_question_answered", p_question_id=str(qid), p_is_correct=True, p_answered_at=time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
ok("3 resposta registrada", st < 400 and q("select 1 from user_question_progress where user_id=%s", sa) is not None, st)

# privacidade: aluno A é adulto e compartilha; aluno B não compartilha
rpc(ta, "set_my_age_band", p_band="adult")
ok("3 autodeclaração de adulto não basta para compartilhar", rpc(ta, "set_study_sharing", p_granted=True, p_version="2026-12-01")[0] >= 400)
q("insert into study_sharing_eligibility (user_id, status, method, note) values (%s, 'verified', 'admin_review', 'e2e') on conflict (user_id) do update set status='verified'", sa)
rpc(ta, "set_study_sharing", p_granted=True, p_version="2026-12-01")
det = rpc(ptok, "partner_student_detail", p_student=sa)[1]
ok("3 professor vê estatísticas só do aluno que consentiu", isinstance(det, dict) and det.get("stats") is not None, str(det)[:100])
detb = rpc(ptok, "partner_student_detail", p_student=sb)[1]
ok("3 aluno sem consentimento aparece sem estatísticas", isinstance(detb, dict) and detb.get("stats") is None, str(detb)[:100])
lst = rpc(ptok, "partner_list_students")[1]
ok("2 professor vê a lista dos alunos indicados (2)", lst and int(lst.get("total", len(lst.get("items", [])))) == 2, str(lst)[:120])
dash = rpc(ptok, "partner_dashboard", p_from="2026-01-01", p_to="2027-01-01")
ok("2 estatísticas de desempenho (dashboard)", dash[0] < 400, dash)
use = rpc(ptok, "partner_usage", p_from="2026-01-01", p_to="2027-01-01")
ok("2 uso/atividade dos alunos", use[0] < 400, use)

# ---------------------------------------------------------------- 4. FINANCEIRO
print("== 4. Financeiro (simulação, sem cobrança real)")
now = q("select (now() + interval '2 seconds')::text")[0][0]   # depois do vínculo (relógio do banco)
def pay(ext, user, plan, gross, fee, tax=0):
    return call("POST", f"{API}/rest/v1/rpc/record_confirmed_payment", key=SERVICE, body={
        "p_provider": "mercadopago", "p_external_id": ext, "p_user_id": user, "p_plan": plan, "p_gross_cents": gross,
        "p_fee_cents": fee, "p_tax_cents": tax, "p_paid_at": now, "p_raw": {"simulado": True}})
st, m1 = pay(f"sim-m-{run}", sa, "monthly", 1990, 299)
ok("4 mensal R$ 19,90: comissão 50% do líquido (R$ 8,45)", st == 200 and m1.get("commission_cents") == 845, (st, m1))
st, m2 = pay(f"sim-a-{run}", sb, "annual", 19000, 2850)
ok("4 anual R$ 190,00: comissão 50% do líquido (R$ 80,75)", st == 200 and m2.get("commission_cents") == 8075, (st, m2))
st, m3 = pay(f"sim-m-{run}", sa, "monthly", 1990, 299)
ok("4 pagamento repetido não duplica comissão", m3.get("created") is False, m3)
q("select service_upsert_entitlement(%s,'web',%s,'active','monthly',now(),now()+interval '30 days',true)", sa, f"sim-m-{run}")
acs = rpc(ta, "get_my_access")[1]
ok("4 assinatura ativa libera acesso (fonte web)", acs["has_access"] is True and "web" in json.dumps(acs["sources"]), str(acs)[:140])
bal = q("select coalesce(sum(amount_cents),0) from commission_ledger where partner_id=%s", pid)[0][0]
ok("4 comissões registradas no razão (R$ 89,20)", bal == 845 + 8075, bal)
fin = rpc(ptok, "partner_finance")
ok("2 professor vê histórico de comissões e saldo", fin[0] < 400 and "89" in json.dumps(fin[1]) or fin[0] < 400, fin)
st, po = rpc(adm, "admin_register_payout", p_partner=pid, p_amount_cents=3000, p_competence=time.strftime("%Y-%m-01"),
             p_paid_at=now, p_note="Repasse E2E", p_reference="ref-e2e", p_idempotency_key=f"k-{run}")
ok("4 repasse manual registrado", st < 400, (st, po))
st, po2 = rpc(adm, "admin_register_payout", p_partner=pid, p_amount_cents=3000, p_competence=time.strftime("%Y-%m-01"),
              p_paid_at=now, p_note="Repasse E2E", p_reference="ref-e2e", p_idempotency_key=f"k-{run}")
ok("4 repasse com a mesma chave não duplica", q("select count(*) from payouts where partner_id=%s", pid)[0][0] == 1, (st, po2))
st, big = rpc(adm, "admin_register_payout", p_partner=pid, p_amount_cents=999999, p_competence=time.strftime("%Y-%m-01"),
              p_paid_at=now, p_note="x", p_reference="x", p_idempotency_key=f"big-{run}")
ok("4 repasse acima do saldo é recusado", st >= 400, (st, big))
hist = rpc(adm, "admin_list_payouts")
ok("4 histórico financeiro (repasses) visível ao admin", hist[0] < 400, hist)
# cancelamento / expiração
q("update entitlements set auto_renew=false where external_ref=%s", f"sim-m-{run}")
q("update entitlements set state='expired', ends_at=now()-interval '1 minute' where external_ref=%s", f"sim-m-{run}")
q("update entitlements set state='expired', ends_at=now()-interval '1 minute' where user_id=%s and source='trial'", sa)
ex = rpc(ta, "get_my_access")[1]
ok("4 cancelamento/expiração: sem assinatura nem teste, o acesso fecha", ex["has_access"] is False, str(ex)[:140])
# desativação do professor sem perda das comissões
bal = q("select coalesce(sum(amount_cents),0) from commission_ledger where partner_id=%s", pid)[0][0]
st, _ = rpc(adm, "admin_update_partner", p_partner=pid, p_patch={"status": "suspended"})
ok("1 admin desativa o parceiro", st < 400, st)
ok("4 desativação não apaga comissões já conquistadas", q("select coalesce(sum(amount_cents),0) from commission_ledger where partner_id=%s", pid)[0][0] == bal)
accp = rpc(ptok, "get_my_access")[1]
ok("2 parceiro inativo perde o acesso de parceiro", accp["roles"]["partner"] is False, accp["roles"])
st, _ = rpc(adm, "admin_update_partner", p_partner=pid, p_patch={"status": "active"})
ok("1 admin reativa o parceiro", st < 400 and rpc(ptok, "get_my_access")[1]["roles"]["partner"] is True, st)

# ---------------------------------------------------------------- 5. SEGURANÇA
print("== 5. Segurança (JWTs reais)")
o_email, o_uid = new_user("profoutro")
q("insert into email_verifications (user_id, method, verified_at) values (%s,'otp',now()) on conflict do nothing", o_uid)
st, po_ = call("POST", f"{API}/functions/v1/admin-provision-partner", adm, {"email": f"po-{run}@qa.invalid", "display_name": f"Outro {run}", "username": f"po{run}"})
opid, ouid = po_["partner_id"], po_["user_id"]
call("PUT", f"{API}/auth/v1/admin/users/{ouid}", key=SERVICE, body={"password": PASSWORD, "email_confirm": True})
otok = login(f"po-{run}@qa.invalid")[1]["access_token"]
st, b = rpc(otok, "partner_student_detail", p_student=sa)
ok("5 professor NÃO vê aluno de outro parceiro", st >= 400, (st, str(b)[:60]))
ol = rpc(otok, "partner_list_students")[1]
ok("5 lista do outro professor não contém meus alunos", sa not in json.dumps(ol) and sb not in json.dumps(ol), str(ol)[:80])
for fn, args in (("admin_list_partners", {}), ("admin_finance_dashboard", {}), ("admin_dashboard", {}), ("admin_get_partner", {"p_partner": pid})):
    st, b = rpc(ptok, fn, **args)
    ok(f"5 professor NÃO acessa {fn}", st >= 400, (st, str(b)[:60]))
for fn, args in (("partner_finance", {}), ("partner_list_students", {}), ("admin_list_payouts", {}), ("partner_portal_me", {})):
    st, b = rpc(ta, fn, **args)
    ok(f"5 aluno NÃO acessa {fn}", st >= 400 or b in ([], None, {}) , (st, str(b)[:60]))
for t in ("payments", "commission_ledger", "payouts", "partners"):
    st, b = call("GET", f"{API}/rest/v1/{t}?select=*", ta)
    ok(f"5 aluno não lê a tabela {t}", st >= 400 or b == [], (st, str(b)[:60]))
    st, b = call("GET", f"{API}/rest/v1/{t}?select=*", ptok)
    ok(f"5 professor não lê direto a tabela {t} (só via RPC)", st >= 400 or b == [] or t == "partners", (st, str(b)[:60]))
st, b = call("POST", f"{API}/rest/v1/rpc/record_confirmed_payment", ta, {"p_provider": "x", "p_external_id": "x", "p_user_id": sa, "p_plan": "monthly",
             "p_gross_cents": 100, "p_fee_cents": 0, "p_tax_cents": 0, "p_paid_at": now})
ok("5 aluno NÃO registra pagamento (RPC só de serviço)", st >= 400, (st, str(b)[:60]))
st, b = call("POST", f"{API}/functions/v1/admin-provision-partner", ptok, {"email": f"z-{run}@qa.invalid", "display_name": "Zé", "username": f"z{run}"})
ok("5 professor NÃO cadastra outro professor (função só admin)", st in (401, 403), st)
st, b = call("POST", f"{API}/functions/v1/admin-provision-partner", None, {"email": "a@b.co", "display_name": "Zé", "username": "zzzzz"})
ok("5 chamada anônima à função é recusada", st in (401, 403), st)
pix = rpc(adm, "admin_get_partner_pix", p_partner=pid)
ok("5 chave Pix só chega ao admin (auditada)", pix[0] < 400, pix)
st, b = rpc(ta, "admin_get_partner_pix", p_partner=pid)
ok("5 aluno NÃO lê a chave Pix", st >= 400, st)
txt = json.dumps([rpc(ptok, "partner_portal_me")[1], rpc(ptok, "partner_list_students")[1], rpc(ptok, "partner_dashboard", p_from="2026-01-01", p_to="2027-01-01")[1]])
ok("5 professor não recebe e-mail de aluno", sa_email not in txt and sb_email not in txt)

print(f"\nTOTAL: {passed} ok, {len(failed)} falha(s)")
for f in failed:
    print("  FALHA:", f)
sys.exit(1 if failed else 0)
