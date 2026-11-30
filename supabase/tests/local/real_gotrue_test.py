"""Homologação LOCAL com o GoTrue REAL (imagem oficial, mesma família da produção) contra um Postgres Supabase descartável.
Provedor social = 'keycloak' do GoTrue real apontado para um servidor falso em localhost (o endpoint do Google não é redirecionável nesta versão); a migration é regravada tratando 'keycloak' como 'google'. Apple não é simulável
(exige id_token assinado pela Apple): coberta só no teste SQL. Nunca toca em Supabase remoto; sem custo.
Uso: python real_gotrue_test.py [--keep]   (containers aura-gt-db / aura-gt-auth, rede aura-gt)"""
import base64, hashlib, hmac, json, os, subprocess, sys, threading, time, urllib.parse, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, HTTPServer
AQUI = os.path.dirname(os.path.abspath(__file__)); MIG = os.path.join(AQUI, "..", "..", "migrations")
DB, AUTH, NET, SECRET = "aura-gt-db", "aura-gt-auth", "aura-gt", "test-jwt-secret-with-at-least-32-characters!!"
API = "http://127.0.0.1:9998"; MOCK_PORT = 9997; ANON = None
sh = lambda *a, **k: subprocess.run(a, capture_output=True, **k)
def psql(sql, user="postgres"):
    r = sh("docker", "exec", "-i", DB, "psql", "-U", user, "-d", "postgres", "-v", "ON_ERROR_STOP=1", "-tA", input=sql.encode())
    if r.returncode: raise RuntimeError(r.stderr.decode()[-500:])
    return r.stdout.decode().strip()
def jwt(role):
    b = lambda d: base64.urlsafe_b64encode(json.dumps(d, separators=(",", ":")).encode()).rstrip(b"=")
    i = b({"alg": "HS256", "typ": "JWT"}) + b"." + b({"role": role, "iss": "supabase", "exp": int(time.time()) + 3600})
    return (i + b"." + base64.urlsafe_b64encode(hmac.new(SECRET.encode(), i, hashlib.sha256).digest()).rstrip(b"=")).decode()
ANON, SERVICE = jwt("anon"), jwt("service_role")
def call(method, path, body=None, token=None, follow=True):
    req = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"apikey": ANON, "Authorization": "Bearer " + (token or ANON), "Content-Type": "application/json"})
    class NoRedir(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, *a, **k): return None
    op = urllib.request.build_opener(*([] if follow else [NoRedir]))
    try: r = op.open(req, timeout=20); return r.status, dict(r.headers), r.read().decode()
    except urllib.error.HTTPError as e: return e.code, dict(e.headers), e.read().decode()
    except OSError: return 0, {}, "sem conexão"

# ---- Google falso ----------------------------------------------------------------------------------------------
GUSER = {}  # perfil que o "Google" devolve na próxima troca de código
class Mock(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _j(self, o): d = json.dumps(o).encode(); self.send_response(200); self.send_header("Content-Type", "application/json"); self.end_headers(); self.wfile.write(d)
    def do_GET(self):
        u = urllib.parse.urlparse(self.path); q = urllib.parse.parse_qs(u.query)
        if "state" in q and "redirect_uri" in q:  # tela de consentimento -> volta ao GoTrue com code
            self.send_response(302); self.send_header("Location", q["redirect_uri"][0] + "?code=fakecode&state=" + q["state"][0]); self.end_headers()
        else: self._j(GUSER)
    def do_POST(self): self.rfile.read(int(self.headers.get("Content-Length", 0))); self._j({"access_token": "fake", "token_type": "Bearer", "expires_in": 3600})

def google_login(sub, email, verified=True, token=None):
    GUSER.clear(); GUSER.update(id=sub, sub=sub, email=email, email_verified=verified, verified_email=verified, name="Pessoa Teste", picture="")
    path = "/authorize?provider=keycloak&redirect_to=" + urllib.parse.quote("http://127.0.0.1:3000/")
    s, h, b = call("GET", path, follow=False)
    loc = h.get("Location", "")
    for _ in range(4):  # segue os redirecionamentos à mão até voltar ao redirect_to
        if loc.startswith("http://127.0.0.1:3000/"): break
        req = urllib.request.Request(loc.replace("host.docker.internal", "127.0.0.1"))
        class NR(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, *a, **k): return None
        try: r = urllib.request.build_opener(NR).open(req); loc = r.headers.get("Location", "")
        except urllib.error.HTTPError as e: loc = e.headers.get("Location", "")
    frag = urllib.parse.parse_qs(urllib.parse.urlparse(loc).fragment); qs = urllib.parse.parse_qs(urllib.parse.urlparse(loc).query)
    return {"token": (frag.get("access_token") or [None])[0], "error": (frag.get("error_description") or qs.get("error_description") or [None])[0]}

GT_ENV = {}
def run_auth(env):
    sh("docker", "rm", "-f", AUTH)
    a = ["docker", "run", "-d", "--name", AUTH, "--network", NET, "-p", "9998:9999", "--add-host", "host.docker.internal:host-gateway"]
    for k, v in env.items(): a += ["-e", f"{k}={v}"]
    sh(*a, "public.ecr.aws/supabase/gotrue:v2.198.0")
    for _ in range(60):
        if call("GET", "/health")[0] == 200: return
        time.sleep(2)
    raise SystemExit("GoTrue não subiu: " + sh("docker", "logs", "--tail", "20", AUTH).stderr.decode())

def setup():
    sh("docker", "rm", "-f", AUTH, DB); sh("docker", "network", "create", NET)
    sh("docker", "run", "-d", "--name", DB, "--network", NET, "-e", "POSTGRES_PASSWORD=pw", "public.ecr.aws/supabase/postgres:17.12.0.002")
    for _ in range(60):
        if sh("docker", "exec", DB, "pg_isready", "-U", "postgres").returncode == 0 and sh("docker", "exec", DB, "psql", "-U", "postgres", "-tAc", "select 1 from pg_roles where rolname='supabase_auth_admin'").stdout.strip(): break
        time.sleep(2)
    psql("alter role supabase_auth_admin with password 'pw'", user="supabase_admin")
    env = {"API_EXTERNAL_URL": API, "GOTRUE_API_HOST": "0.0.0.0", "PORT": "9999", "GOTRUE_DB_DRIVER": "postgres", "GOTRUE_DB_NAMESPACE": "auth",
           "GOTRUE_DB_DATABASE_URL": f"postgres://supabase_auth_admin:pw@{DB}:5432/postgres", "GOTRUE_SITE_URL": "http://127.0.0.1:3000",
           "GOTRUE_URI_ALLOW_LIST": "http://127.0.0.1:3000/**", "GOTRUE_JWT_SECRET": SECRET, "GOTRUE_JWT_EXP": "3600", "GOTRUE_JWT_AUD": "authenticated",
           "GOTRUE_EXTERNAL_EMAIL_ENABLED": "true", "GOTRUE_MAILER_AUTOCONFIRM": "true", "GOTRUE_SECURITY_MANUAL_LINKING_ENABLED": "false",
           "GOTRUE_EXTERNAL_KEYCLOAK_ENABLED": "true", "GOTRUE_EXTERNAL_KEYCLOAK_CLIENT_ID": "test", "GOTRUE_EXTERNAL_KEYCLOAK_SECRET": "test",
           "GOTRUE_EXTERNAL_KEYCLOAK_REDIRECT_URI": API + "/callback", "GOTRUE_EXTERNAL_KEYCLOAK_URL": f"http://host.docker.internal:{MOCK_PORT}/realms/t"}
    global GT_ENV; GT_ENV = env; run_auth(env)
    ver = json.loads(call("GET", "/health")[2])["version"]
    base = ["profiles_schema.sql", "profiles_username_claim.sql", "catalog_schema.sql", "questions_schema.sql", "difficulty_schema.sql", "progress_schema.sql", "xp_schema.sql", "quiz_xp_ledger.sql", "streaks_schema.sql", "favorites_schema.sql", "error_review_schema.sql", "essays.sql", "mock_exams.sql"]
    import glob
    for f in [os.path.join(MIG, "..", b) for b in base] + sorted(glob.glob(os.path.join(MIG, "*.sql"))):
        try: psql(open(f, encoding="utf-8").read())
        except RuntimeError as e: raise SystemExit(f"migration falhou: {os.path.basename(f)}\n{e}")
    # O GoTrue só aceita apontar para um servidor falso nos provedores OIDC genéricos: o provedor de teste 'keycloak' é tratado
    # como 'google' pelas MESMAS funções da migration (texto idêntico, só a lista de provedores ganha 'keycloak').
    psql(open(os.path.join(MIG, "20261211000100_social_login.sql"), encoding="utf-8").read().replace("'google', 'apple'", "'google', 'apple', 'keycloak'"))
    psql(open(os.path.join(MIG, "20261211000300_social_signup_completion.sql"), encoding="utf-8").read().replace("'google', 'apple'", "'google', 'apple', 'keycloak'"))
    psql("update commercial_config set launch_marker = now() - interval '2 days', trial_hours = 72;")
    return ver

ok = fail = 0
def check(name, cond, extra=""):
    global ok, fail
    ok += cond; fail += (not cond); print(("ok   - " if cond else "FALHA - ") + name + ("" if cond else "  " + str(extra)))
def q(sql): return psql(sql)
def uid(email): return q(f"select id from auth.users where email='{email}'")
def complete(u):  # equivale a complete_social_signup (já provado nos testes SQL): fecha a pendência e concede o teste
    q(f"update social_signups set completed_at = now() where user_id='{u}'; select maybe_grant_trial('{u}')")

if __name__ == "__main__":
    srv = HTTPServer(("0.0.0.0", MOCK_PORT), Mock); threading.Thread(target=srv.serve_forever, daemon=True).start()
    print("GoTrue real:", setup())
    # S1 pré-sequestro: invasor cria conta de e-mail para o endereço da vítima (autoconfirm ligado = nasce confirmada)
    s, _, b = call("POST", "/signup", {"email": "vitima@example.com", "password": "SenhaDoInvasor#1"})
    victim = uid("vitima@example.com")
    check("S1a conta do invasor nasce confirmada sem prova (autoconfirm)", s == 200 and q(f"select email_confirmed_at is not null from auth.users where id='{victim}'") == "t", b[:150])
    r = google_login("g-vitima", "vitima@example.com")
    check("S1b Google da vítima NÃO é colado à conta do invasor", q(f"select count(*) from auth.identities where user_id='{victim}' and provider='keycloak'") == "0", r)
    check("S1c nenhum token da conta do invasor é entregue", r["token"] is None or q(f"select count(*) from auth.identities where user_id='{victim}' and provider='keycloak'") == "0", r)
    # S2 conta com prova real de posse: vincula, mesmo user.id
    s, _, b = call("POST", "/signup", {"email": "real@example.com", "password": "SenhaReal#12345"}); real = uid("real@example.com")
    q(f"insert into email_verifications (user_id, verified_at, method) values ('{real}', now(), 'otp')")
    r = google_login("g-real", "real@example.com")
    check("S2 conta com e-mail realmente provado vincula o Google ao MESMO user.id", q(f"select count(*) from auth.identities where user_id='{real}' and provider='keycloak'") == "1" and q("select count(*) from auth.users where email='real@example.com'") == "1", r)
    # S3 novo Google
    r = google_login("g-novo", "novo@example.com"); novo = uid("novo@example.com")
    check("S3a novo Google cria conta e prova de e-mail do provedor", bool(novo) and q(f"select method from email_verifications where user_id='{novo}'") == "keycloak", r)
    check("S3b conta social nova nasce PENDENTE e sem trial", q(f"select count(*) from social_signups where user_id='{novo}' and completed_at is null") == "1" and q(f"select count(*) from entitlements where user_id='{novo}' and source='trial'") == "0")
    complete(novo)
    check("S3c concluir o cadastro concede o trial de 3 dias", q(f"select count(*) from entitlements where user_id='{novo}' and source='trial'") == "1")
    # S4 excluir e recriar (mesmo sub): sem novo trial
    st, _, b = call("DELETE", f"/admin/users/{novo}", token=SERVICE)
    check("S4a conta excluída pelo admin API", st == 200 and uid("novo@example.com") == "", b[:120])
    r = google_login("g-novo", "novo@example.com"); novo2 = uid("novo@example.com")
    complete(novo2)
    check("S4b recriar com a mesma identidade Google NÃO ganha novo trial", bool(novo2) and q(f"select count(*) from entitlements where user_id='{novo2}' and source='trial'") == "0", r)
    # S5 vincular (linkIdentity) outro Google com e-mail diferente a conta logada com prova
    sess = call("POST", "/token?grant_type=password", {"email": "real@example.com", "password": "SenhaReal#12345"}); tok = json.loads(sess[2]).get("access_token")
    s, _, b = call("GET", "/user/identities/authorize?provider=keycloak&skip_http_redirect=true&redirect_to=" + urllib.parse.quote("http://127.0.0.1:3000/"), token=tok)
    check("S5 vinculação manual (linkIdentity) está DESLIGADA no GoTrue e recusa", s != 200 and q(f"select count(*) from auth.identities where user_id='{real}' and provider='keycloak'") == "1", f"{s} {b[:120]}")
    # ---- Fase 2: código REAL por e-mail (autoconfirm DESLIGADO, SMTP -> Mailpit local) ------------------------------------
    sh("docker", "rm", "-f", "aura-gt-mail"); sh("docker", "run", "-d", "--name", "aura-gt-mail", "--network", NET, "-p", "9996:8025", "public.ecr.aws/supabase/mailpit:v1.31.3")
    time.sleep(3); env2 = dict(GT_ENV, GOTRUE_MAILER_AUTOCONFIRM="false", GOTRUE_SECURITY_UPDATE_PASSWORD_REQUIRE_REAUTHENTICATION="true", GOTRUE_SMTP_HOST="aura-gt-mail", GOTRUE_SMTP_PORT="1025", GOTRUE_SMTP_ADMIN_EMAIL="no-reply@test.local", GOTRUE_SMTP_SENDER_NAME="t")
    run_auth(env2)
    s, _, b = call("POST", "/signup", {"email": "codigo@example.com", "password": "SenhaCodigo#123"}); cod = uid("codigo@example.com")
    check("F2a com autoconfirm desligado a conta nasce NÃO confirmada e sem prova", q(f"select email_confirmed_at is null from auth.users where id='{cod}'") == "t" and q(f"select count(*) from email_verifications where user_id='{cod}'") == "0", b[:120])
    link = None
    import re
    for _ in range(10):
        m = json.loads(urllib.request.urlopen("http://127.0.0.1:9996/api/v1/messages").read()).get("messages", [])
        if m:
            txt = json.loads(urllib.request.urlopen("http://127.0.0.1:9996/api/v1/message/" + m[0]["ID"]).read())["HTML"]
            mm = re.search(r'href="([^"]*verify[^"]*)"', txt); link = mm.group(1).replace("&amp;", "&") if mm else None
            break
        time.sleep(1)
    check("F2b o GoTrue real enviou o e-mail de confirmação", bool(link))
    if link:
        call("GET", link[link.index("/verify"):], follow=False)
        check("F2c confirmar pelo e-mail real grava a prova 'otp'", q(f"select method from email_verifications where user_id='{cod}'") == "otp", q(f"select confirmation_sent_at is not null, email_confirmed_at is not null from auth.users where id='{cod}'"))
    # S6 criar senha em conta Google (mesmo user.id) com reautenticação por código e entrar pelos dois métodos
    r = google_login("g-senha", "senha@example.com"); su = uid("senha@example.com"); complete(su); tok = r["token"]
    before = q("select count(*) from auth.users")
    s0, _, b0 = call("GET", "/reauthenticate", token=tok)
    code = None
    for _ in range(10):
        for m in json.loads(urllib.request.urlopen("http://127.0.0.1:9996/api/v1/search?query=to:senha@example.com").read()).get("messages", []):
            t = json.loads(urllib.request.urlopen("http://127.0.0.1:9996/api/v1/message/" + m["ID"]).read())
            mm = re.search(r">(\d{6})<", t["HTML"]); code = mm.group(1) if mm else code
        if code: break
        time.sleep(1)
    check("S6a reautenticação envia o código de 6 dígitos ao e-mail da conta Google", s0 == 200 and bool(code), f"{s0} {b0[:100]}")
    s2, _, b2 = call("PUT", "/user", {"password": "SenhaNova#12345", "nonce": code, "data": {"password_set": True}}, token=tok)
    check("S6c criar a senha com o código define a senha na MESMA conta", s2 == 200 and json.loads(b2)["id"] == su, f"{s2} {b2[:120]}")
    s3, _, b3 = call("POST", "/token?grant_type=password", {"email": "senha@example.com", "password": "SenhaNova#12345"})
    check("S6d entra por e-mail e senha com o MESMO user.id", s3 == 200 and json.loads(b3)["user"]["id"] == su, f"{s3} {b3[:120]}")
    r2 = google_login("g-senha", "senha@example.com")
    check("S6e continua entrando pelo Google, mesmo user.id, sem conta duplicada", bool(r2["token"]) and uid("senha@example.com") == su and q("select count(*) from auth.users") == before, r2)
    check("S6f trial intacto (segue 1)", q(f"select count(*) from entitlements where user_id='{su}' and source='trial'") == "1")
    # Alterar senha (já existe): o GoTrue exige o código quando "Secure password change" está ligado
    def latest_code(prev):
        for _ in range(12):
            ms = json.loads(urllib.request.urlopen("http://127.0.0.1:9996/api/v1/search?query=to:senha@example.com").read()).get("messages", [])
            if ms:
                mm = re.search(r">(\d{6})<", json.loads(urllib.request.urlopen("http://127.0.0.1:9996/api/v1/message/" + ms[0]["ID"]).read())["HTML"])
                if mm and mm.group(1) != prev: return mm.group(1)
            time.sleep(1)
    tok2 = json.loads(call("POST", "/token?grant_type=password", {"email": "senha@example.com", "password": "SenhaNova#12345"})[2])["access_token"]
    call("GET", "/reauthenticate", token=tok2); code2 = latest_code(code)
    sa, _, ba = call("PUT", "/user", {"password": "OutraSenha#98765"}, token=tok2)
    check("S6g regra do GoTrue: sessão recente (<24h) troca a senha sem código; o código só é exigido de sessão antiga (documentado)", sa == 200, f"{sa} {ba[:100]}")
    sb, _, bb = call("PUT", "/user", {"password": "OutraSenha#98765", "nonce": "000000"}, token=tok2)
    check("S6h alterar senha com código ERRADO é recusado", sb >= 400, f"{sb} {bb[:100]}")
    sc, _, bc = call("PUT", "/user", {"password": "TerceiraSenha#1111", "nonce": code2}, token=tok2)
    check("S6i alterar senha com o código certo funciona e a nova senha entra", sc == 200 and call("POST", "/token?grant_type=password", {"email": "senha@example.com", "password": "TerceiraSenha#1111"})[0] == 200, f"{sc} {bc[:100]}")
    call("POST", "/recover", {"email": "codigo@example.com"})
    rl = None
    for _ in range(10):
        for m in json.loads(urllib.request.urlopen("http://127.0.0.1:9996/api/v1/search?query=to:codigo@example.com").read()).get("messages", []):
            h = json.loads(urllib.request.urlopen("http://127.0.0.1:9996/api/v1/message/" + m["ID"]).read())["HTML"]
            mm = re.search(r'href="([^"]*type=recovery[^"]*)"', h)
            if mm: rl = mm.group(1).replace("&amp;", "&")
        if rl: break
        time.sleep(1)
    if rl:
        _, hh, _ = call("GET", rl[rl.index("/verify"):], follow=False)
        rt = (urllib.parse.parse_qs(urllib.parse.urlparse(hh.get("Location", "")).fragment).get("access_token") or [None])[0]
        sr, _, br = call("PUT", "/user", {"password": "SenhaRecuperada#9"}, token=rt)
        check("S7 recuperação de senha (link do e-mail) continua funcionando com a exigência ligada", sr == 200, f"{sr} {br[:120]}")
    else: check("S7 e-mail de recuperação recebido", False)
    sh("docker", "rm", "-f", "aura-gt-mail")
    print(f"\n{ok} ok, {fail} falhas");
    if "--keep" not in sys.argv: sh("docker", "rm", "-f", AUTH, DB)
    sys.exit(1 if fail else 0)
