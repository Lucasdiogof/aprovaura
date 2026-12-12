"""Ambiente de HOMOLOGACAO local descartavel e PERSISTENTE (Docker; nunca remoto): Postgres Supabase + GoTrue + PostgREST + proxy
no formato do Supabase (/auth/v1, /rest/v1) para o app rodar autenticado no emulador (http://10.0.2.2:9980) ou no navegador.
Uso:  python hml_stack.py up | down | proxy | users
  up     sobe db(9977) auth(9978) rest(9979), aplica TODAS as migrations do repositorio, liga o gate Premium e cria contas sinteticas
  proxy  roda o proxy na porta 9980 (bloqueia ate Ctrl+C)         users  imprime so ids/e-mails (as senhas sao sinteticas e fixas no codigo)
Contas: premium / gratis / admin @fixture.test, senha SINTETICA local. Banco: postgresql://postgres:pw@127.0.0.1:9977/postgres (so local)."""
import base64, glob, hashlib, hmac, json, os, subprocess, sys, time, urllib.request, urllib.error, uuid
AQUI = os.path.dirname(os.path.abspath(__file__)); MIG = os.path.join(AQUI, "..", "..", "migrations")
DB, AUTH, REST, NET, SECRET = "hml-db", "hml-auth", "hml-rest", "hml", "test-jwt-secret-with-at-least-32-characters!!"
AUTH_URL, REST_URL = "http://127.0.0.1:9978", "http://127.0.0.1:9979"
sh = lambda *a, **k: subprocess.run(a, capture_output=True, **k)
def psql(sql, user="postgres"):
    r = sh("docker", "exec", "-i", DB, "psql", "-U", user, "-d", "postgres", "-v", "ON_ERROR_STOP=1", "-tA", input=sql.encode())
    if r.returncode: raise RuntimeError(r.stderr.decode()[-800:])
    return r.stdout.decode().strip()
def b64(d): return base64.urlsafe_b64encode(json.dumps(d, separators=(",", ":")).encode()).rstrip(b"=")
def jwt(claims):
    i = b64({"alg": "HS256", "typ": "JWT"}) + b"." + b64({"iss": "supabase", "exp": int(time.time()) + 3600, **claims})
    return (i + b"." + base64.urlsafe_b64encode(hmac.new(SECRET.encode(), i, hashlib.sha256).digest()).rstrip(b"=")).decode()
ANON = jwt({"role": "anon"})
def http(method, url, body=None, token=None):
    req = urllib.request.Request(url, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"apikey": ANON, "Authorization": "Bearer " + (token or ANON), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r: return r.status, r.read().decode()
    except urllib.error.HTTPError as e: return e.code, e.read().decode()
    except Exception as e: return 0, str(e)
ok = fail = 0
def check(name, cond, extra=""):
    global ok, fail
    if cond: ok += 1
    else: fail += 1
    print(("ok   " if cond else "FALHOU ") + name + ("" if cond else "  " + str(extra)[:300]))

def setup():
    sh("docker", "rm", "-f", AUTH, REST, DB); sh("docker", "network", "create", NET)
    sh("docker", "run", "-d", "--name", DB, "--network", NET, "-p", "9977:5432", "-e", "POSTGRES_PASSWORD=pw", "public.ecr.aws/supabase/postgres:17.12.0.002")
    for _ in range(60):
        if sh("docker", "exec", DB, "pg_isready", "-U", "postgres").returncode == 0 and sh("docker", "exec", DB, "psql", "-U", "postgres", "-tAc", "select 1 from pg_roles where rolname='supabase_auth_admin'").stdout.strip(): break
        time.sleep(2)
    psql("alter role supabase_auth_admin with password 'pw'; alter role authenticator with password 'pw'", user="supabase_admin")
    env = {"API_EXTERNAL_URL": AUTH_URL, "GOTRUE_API_HOST": "0.0.0.0", "PORT": "9999", "GOTRUE_DB_DRIVER": "postgres", "GOTRUE_DB_NAMESPACE": "auth",
           "GOTRUE_DB_DATABASE_URL": f"postgres://supabase_auth_admin:pw@{DB}:5432/postgres", "GOTRUE_SITE_URL": "http://127.0.0.1:3000",
           "GOTRUE_JWT_SECRET": SECRET, "GOTRUE_JWT_EXP": "3600", "GOTRUE_JWT_AUD": "authenticated", "GOTRUE_JWT_DEFAULT_GROUP_NAME": "authenticated", "GOTRUE_EXTERNAL_EMAIL_ENABLED": "true", "GOTRUE_MAILER_AUTOCONFIRM": "true"}
    a = ["docker", "run", "-d", "--name", AUTH, "--network", NET, "-p", "9978:9999"]
    for k, v in env.items(): a += ["-e", f"{k}={v}"]
    sh(*a, "public.ecr.aws/supabase/gotrue:v2.198.0")
    for tentativa in range(4):  # o Postgres da imagem Supabase reinicia depois do init: o GoTrue pode cair na 1a vez
        if any(http("GET", AUTH_URL + "/health")[0] == 200 or time.sleep(2) for _ in range(15)): break
        sh("docker", "restart", AUTH)
    else: raise SystemExit("GoTrue nao subiu")
    base = ["profiles_schema.sql", "profiles_username_claim.sql", "profiles_username_unique.sql", "catalog_schema.sql", "questions_schema.sql", "difficulty_schema.sql", "progress_schema.sql", "xp_schema.sql", "quiz_xp_ledger.sql", "streaks_schema.sql", "favorites_schema.sql", "error_review_schema.sql", "essays.sql", "mock_exams.sql", "catalog_manual_difficulty.sql", "dossiers_schema.sql", "dossier_questions_schema.sql", "i18n_translations_schema.sql", "i18n_catalog_questions_rpcs.sql", "error_review_by_source.sql", "profile_stats.sql"]
    for f in [os.path.join(MIG, "..", b) for b in base] + sorted(glob.glob(os.path.join(MIG, "*.sql"))):
        try: psql(open(f, encoding="utf-8").read())
        except RuntimeError as e: raise SystemExit(f"migration falhou: {os.path.basename(f)}\n{e}")
    psql("grant usage on schema public to anon,authenticated,service_role; update commercial_config set enforcement_enabled=false;")
    a = ["docker", "run", "-d", "--name", REST, "--network", NET, "-p", "9979:3000", "-e", f"PGRST_DB_URI=postgres://authenticator:pw@{DB}:5432/postgres",
         "-e", "PGRST_DB_SCHEMAS=public", "-e", "PGRST_DB_ANON_ROLE=anon", "-e", f"PGRST_JWT_SECRET={SECRET}", "postgrest/postgrest:v12.2.12"]
    sh(*a)
    for _ in range(60):
        if http("GET", REST_URL + "/")[0] in (200, 401): break
        time.sleep(2)
    else: raise SystemExit("PostgREST nao subiu: " + sh("docker", "logs", "--tail", "10", REST).stderr.decode())


PASS = "Sintetico-Local-123!"
def users():
    out = {}
    for nome in ("premium", "gratis", "admin"):
        st, body = http("POST", AUTH_URL + "/signup", {"email": f"{nome}@fixture.test", "password": PASS})
        if st != 200:
            st, body = http("POST", AUTH_URL + "/token?grant_type=password", {"email": f"{nome}@fixture.test", "password": PASS})
        out[nome] = json.loads(body)["user"]["id"]
    psql(f"""insert into email_verifications(user_id, verified_at, method) select id, now(), 'otp' from auth.users on conflict do nothing;
insert into app_admins(user_id) values ('{out["admin"]}') on conflict do nothing;
insert into entitlements(user_id, source, state, starts_at, ends_at) values ('{out["premium"]}','courtesy','active', now()-interval '1 day', now()+interval '30 days') on conflict do nothing;""")
    return out

def proxy():
    import http.server, socketserver
    class H(http.server.BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.0"
        def do(self):
            for pre, base in (("/auth/v1", AUTH_URL), ("/rest/v1", REST_URL)):
                if self.path.startswith(pre):
                    url = base + self.path[len(pre):]; break
            else:
                self.send_response(404); self.end_headers(); return
            n = int(self.headers.get("Content-Length") or 0)
            req = urllib.request.Request(url, data=self.rfile.read(n) if n else None, method=self.command,
                                         headers={k: v for k, v in self.headers.items() if k.lower() not in ("host", "content-length", "connection")})
            try: r = urllib.request.urlopen(req, timeout=60); st, hd, body = r.status, r.headers, r.read()
            except urllib.error.HTTPError as e: st, hd, body = e.code, e.headers, e.read()
            self.send_response(st)
            for k, v in hd.items():
                if k.lower() not in ("transfer-encoding", "connection", "content-length"): self.send_header(k, v)
            self.send_header("Access-Control-Allow-Origin", "*"); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
        do_GET = do_POST = do_PATCH = do_PUT = do_DELETE = do_HEAD = do
        def do_OPTIONS(self):
            self.send_response(204)
            for k, v in (("Access-Control-Allow-Origin", "*"), ("Access-Control-Allow-Headers", "*"), ("Access-Control-Allow-Methods", "*")): self.send_header(k, v)
            self.end_headers()
        def log_message(self, *a): pass
    class S(socketserver.ThreadingMixIn, http.server.HTTPServer): daemon_threads = True
    S(("0.0.0.0", 9980), H).serve_forever()

if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "up"
    if cmd == "up":
        setup()
        psql("update commercial_config set enforcement_enabled=true, launch_marker=now()-interval '1 day', legacy_grace_until=now()-interval '1 hour';")
        print(json.dumps(users())); print("anon key:", ANON)
    elif cmd == "users": print(json.dumps(users()))
    elif cmd == "proxy": proxy()
    elif cmd == "down": sh("docker", "rm", "-f", AUTH, REST, DB); sh("docker", "network", "rm", NET)
