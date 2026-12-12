"""QA INTEGRADO local de flashcards: Postgres Supabase + GoTrue REAL + PostgREST REAL, tudo descartavel (Docker, nunca remoto).
Cria um aluno sintetico pelo signup real do GoTrue, semeia cartoes sinteticos e exercita as RPCs pelo PostgREST com o JWT do aluno.
Grava as respostas reais em --out (JSON) para o teste Dart de contrato (test/features/flashcards/data/flashcard_real_contract_test.dart).
Uso: python real_stack_flashcards.py [--out DIR] [--keep]   (containers fc-gt-db/-auth/-rest, rede fc-gt, portas 9988/9989)"""
import base64, glob, hashlib, hmac, json, os, subprocess, sys, time, urllib.request, urllib.error, uuid
AQUI = os.path.dirname(os.path.abspath(__file__)); MIG = os.path.join(AQUI, "..", "..", "migrations")
DB, AUTH, REST, NET, SECRET = "fc-gt-db", "fc-gt-auth", "fc-gt-rest", "fc-gt", "test-jwt-secret-with-at-least-32-characters!!"
AUTH_URL, REST_URL = "http://127.0.0.1:9988", "http://127.0.0.1:9989"
OUT = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else os.path.join(AQUI, "_real_out")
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
    sh("docker", "run", "-d", "--name", DB, "--network", NET, "-e", "POSTGRES_PASSWORD=pw", "public.ecr.aws/supabase/postgres:17.12.0.002")
    for _ in range(60):
        if sh("docker", "exec", DB, "pg_isready", "-U", "postgres").returncode == 0 and sh("docker", "exec", DB, "psql", "-U", "postgres", "-tAc", "select 1 from pg_roles where rolname='supabase_auth_admin'").stdout.strip(): break
        time.sleep(2)
    psql("alter role supabase_auth_admin with password 'pw'; alter role authenticator with password 'pw'", user="supabase_admin")
    env = {"API_EXTERNAL_URL": AUTH_URL, "GOTRUE_API_HOST": "0.0.0.0", "PORT": "9999", "GOTRUE_DB_DRIVER": "postgres", "GOTRUE_DB_NAMESPACE": "auth",
           "GOTRUE_DB_DATABASE_URL": f"postgres://supabase_auth_admin:pw@{DB}:5432/postgres", "GOTRUE_SITE_URL": "http://127.0.0.1:3000",
           "GOTRUE_JWT_SECRET": SECRET, "GOTRUE_JWT_EXP": "3600", "GOTRUE_JWT_AUD": "authenticated", "GOTRUE_JWT_DEFAULT_GROUP_NAME": "authenticated", "GOTRUE_EXTERNAL_EMAIL_ENABLED": "true", "GOTRUE_MAILER_AUTOCONFIRM": "true"}
    a = ["docker", "run", "-d", "--name", AUTH, "--network", NET, "-p", "9988:9999"]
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
    a = ["docker", "run", "-d", "--name", REST, "--network", NET, "-p", "9989:3000", "-e", f"PGRST_DB_URI=postgres://authenticator:pw@{DB}:5432/postgres",
         "-e", "PGRST_DB_SCHEMAS=public", "-e", "PGRST_DB_ANON_ROLE=anon", "-e", f"PGRST_JWT_SECRET={SECRET}", "postgrest/postgrest:v12.2.12"]
    sh(*a)
    for _ in range(60):
        if http("GET", REST_URL + "/")[0] in (200, 401): break
        time.sleep(2)
    else: raise SystemExit("PostgREST nao subiu: " + sh("docker", "logs", "--tail", "10", REST).stderr.decode())

def rpc(fn, args, token): return http("POST", f"{REST_URL}/rpc/{fn}", args, token)
def save(name, text):
    os.makedirs(OUT, exist_ok=True); open(os.path.join(OUT, name + ".json"), "w", encoding="utf-8").write(text)

try:
    setup()
    # Aluno sintetico pelo signup real do GoTrue.
    st, body = http("POST", AUTH_URL + "/signup", {"email": "aluno.sintetico@fixture.test", "password": "Sintetico-Local-123!"})
    check("signup real do GoTrue", st == 200 and "access_token" in body, body)
    tok = json.loads(body)["access_token"]; uid = json.loads(body)["user"]["id"]
    psql(f"insert into app_admins(user_id) values ('{uuid.uuid4()}') on conflict do nothing" if False else "select 1")
    # Cartoes sinteticos: nodo + 12 cartoes publicados pelo caminho de conteudo (service_role) e aprovacao humana sintetica.
    admin = str(uuid.uuid4())
    psql(f"""insert into auth.users(id,email,email_confirmed_at,created_at) values ('{admin}','admin.sintetico@fixture.test',now(),now());
insert into app_admins(user_id) values ('{admin}');
insert into catalog_nodes(id,subject,title) values ('fc300001-0000-0000-0000-000000000001','testmat','No sintetico');
create temp table r as select jsonb_build_object('id','FC-testmat-fc300001-'||lpad(i::text,4,'0'),'catalog_node_id','fc300001-0000-0000-0000-000000000001','subject','testmat','kind','conceito','level','fundamental','front_md','FRENTE SINTETICA '||i,'back_md','VERSO SINTETICO '||i,'categories',jsonb_build_array('enem'),'review_state','rascunho','requires_human_review',true,'version',1) x from generate_series(1,12) i;
grant select on r to service_role;
set role service_role;
do $$ declare x jsonb; begin for x in select r.x from r loop perform public.content_upsert_flashcard(x); perform public.content_review_flashcard(x->>'id',1,'{admin}',true); end loop; end $$;""")
    s, t = rpc("get_flashcard_overview", {"p_category": "enem"}, tok); save("overview", t)
    ov = json.loads(t) if s == 200 else []
    check("overview real", s == 200 and len(ov) == 1 and ov[0]["total"] == 12 and ov[0]["new_available"] == 12, t)
    s, t = rpc("get_flashcard_session", {"p_category": "enem", "p_limit": 5, "p_new_limit": 5, "p_mode": "new"}, tok); save("session", t)
    deck = json.loads(t) if s == 200 else []
    check("sessao real (5 cartoes)", s == 200 and len(deck) == 5, t)
    now = time.strftime("%Y-%m-%dT%H:%M:%S.000Z", time.gmtime())
    ev = [{"id": str(uuid.uuid4()), "flashcard_id": c["id"], "grade": 3, "reviewed_at": now, "content_version": c["version"], "owner_id": uid} for c in deck]
    s, t = rpc("submit_flashcard_reviews", {"p_reviews": ev}, tok); save("receipt", t)
    r = json.loads(t) if s == 200 else {}
    check("recibo real: 5 aceitos", s == 200 and len(r.get("accepted", [])) == 5, t)
    s, t = rpc("submit_flashcard_reviews", {"p_reviews": ev}, tok); save("receipt_dup", t)
    check("reenvio = 5 duplicados (idempotente)", s == 200 and len(json.loads(t).get("duplicates", [])) == 5, t)
    s, t = rpc("get_flashcard_stats", {"p_category": "enem"}, tok); save("stats", t)
    check("stats real", s == 200 and json.loads(t)["studied"] == 5, t)
    s, t = rpc("get_flashcard_history", {"p_limit": 50}, tok); save("history", t)
    check("historico real", s == 200 and len(json.loads(t)) == 5, t)
    s, t = rpc("get_due_summary", {"p_category": "enem"}, tok); save("due_summary", t)
    check("due_summary real", s == 200, t)
    s, t = rpc("get_flashcard_node_availability", {"p_node": "fc300001-0000-0000-0000-000000000001"}, tok); save("node_availability", t)
    check("disponibilidade do no (12 publicados)", s == 200 and json.loads(t)["published"] == 12, t)
    s, t = rpc("validate_flashcard_session", {"p_cards": [{"id": deck[0]["id"]}]}, tok)
    check("validate_flashcard_session real", s == 200, t)
    # Autorizacao: aluno nao e admin; anon nao chama RPC de aluno.
    s, t = rpc("admin_list_flashcard_reviews", {}, tok); check("aluno nao lista revisao editorial (403/42501)", s in (401, 403), (s, t))
    s, t = rpc("get_flashcard_overview", {}, None); check("anon bloqueado", s in (401, 403), (s, t))
    s, t = http("GET", REST_URL + "/flashcards?select=*", None, tok); check("aluno nao le a tabela flashcards direto", s in (401, 403, 404) or t.strip() in ("[]",), (s, t))
    # Porta Premium: gate ligado, sem acesso -> 402 (PT402) pelo PostgREST.
    psql("update commercial_config set enforcement_enabled=true, launch_marker=now()-interval '1 day'; update auth.users set created_at=now()-interval '60 days' where email='aluno.sintetico@fixture.test'")
    s, t = rpc("get_flashcard_overview", {}, tok); save("premium_blocked", t)
    check("gate Premium: PostgREST devolve 402", s == 402, (s, t))
finally:
    if "--keep" not in sys.argv: sh("docker", "rm", "-f", AUTH, REST, DB); sh("docker", "network", "rm", NET)
print(f"\n{ok} ok, {fail} falhas"); sys.exit(1 if fail else 0)
