"""Backup LÓGICO (somente leitura) das tabelas/funções afetadas pelas migrations 1.3.1, para C:\\dev\\aura-backups\\1.3.1 (fora do repo).
Contém PII (e-mails, perfis): NUNCA commitar nem copiar para serviço externo. Só usa o endpoint read-only da Management API.
Uso: python tool/qa/backup_131.py [pasta_destino]"""
import json, subprocess, sys, os, hashlib, datetime, urllib.request, urllib.error

DEST = sys.argv[1] if len(sys.argv) > 1 else r"C:\dev\aura-backups\1.3.1"
REF = "cesuqfgrtcitatxvokez"
pat = subprocess.check_output(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
    os.path.expandvars(r"%USERPROFILE%\.config\claude-secrets\vault.ps1"), "get", "--service", "supabase", "--project", "aprovaura",
    "--environment", "production", "--purpose", "pat"], text=True).strip().splitlines()[-1]


def q(sql):
    r = urllib.request.Request(f"https://api.supabase.com/v1/projects/{REF}/database/query/read-only",
        data=json.dumps({"query": sql}).encode(), headers={"Authorization": "Bearer " + pat, "Content-Type": "application/json", "User-Agent": "curl/8"})
    try:
        return json.load(urllib.request.urlopen(r))
    except urllib.error.HTTPError as e:
        raise SystemExit(f"HTTP {e.code} {e.read().decode()[:300]}")


os.makedirs(DEST, exist_ok=True)
TABLES = ["guardian_consent_requests", "study_sharing_consents", "study_sharing_eligibility", "user_age_declarations",
          "partner_links", "profiles", "trial_grants", "entitlements", "commercial_config", "email_verifications"]
FUNCS = ["app_pre_request", "maybe_grant_trial", "get_my_access", "set_study_sharing", "get_study_sharing", "_student_shares",
         "authorize_adult_sharing", "get_my_sharing_authorization", "service_create_guardian_request", "peek_guardian_consent",
         "respond_guardian_consent", "_guardian_sharing_state", "_sha256_hex", "content_access_ok", "access_allowed"]
manifest = {"taken_at": datetime.datetime.now(datetime.timezone.utc).isoformat(), "project": REF, "tables": {}}
for t in TABLES:
    rows = q(f"select * from public.{t}")
    f = os.path.join(DEST, f"{t}.json")
    json.dump(rows, open(f, "w", encoding="utf-8"), ensure_ascii=False, default=str, indent=1)
    manifest["tables"][t] = len(rows)
# auth.users: só colunas de identidade/estado (sem hash de senha) — necessário para restaurar vínculos.
rows = q("select id, email, created_at, email_confirmed_at, last_sign_in_at, is_anonymous from auth.users")
json.dump(rows, open(os.path.join(DEST, "auth_users_min.json"), "w", encoding="utf-8"), ensure_ascii=False, default=str, indent=1)
manifest["tables"]["auth.users(min)"] = len(rows)
defs = q("select p.proname, pg_get_functiondef(p.oid) as def, p.proacl::text as acl from pg_proc p join pg_namespace n on n.oid=p.pronamespace "
         "where n.nspname='public' and p.proname in (" + ",".join("'%s'" % x for x in FUNCS) + ")")
open(os.path.join(DEST, "functions_before.sql"), "w", encoding="utf-8", newline="").write(
    "\n\n".join(f"-- {d['proname']}  acl={d['acl']}\n{d['def']};" for d in defs))
json.dump(defs, open(os.path.join(DEST, "functions_before.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)  # exato (corpo com CRLF, como em produção)
manifest["functions"] = [d["proname"] for d in defs]
misc = q("select 'trigger' k, tgrelid::regclass::text o, pg_get_triggerdef(oid) d from pg_trigger where not tgisinternal and tgrelid::regclass::text in "
         "('study_sharing_consents','study_sharing_eligibility','guardian_consent_requests') "
         "union all select 'constraint', conrelid::regclass::text, pg_get_constraintdef(oid) from pg_constraint where conrelid::regclass::text in "
         "('study_sharing_consents','study_sharing_eligibility','guardian_consent_requests','user_age_declarations') "
         "union all select 'policy', tablename, policyname||' '||coalesce(qual,'') from pg_policies where schemaname='public' and tablename like 'study_sharing%' "
         "union all select 'dbrole_setting', 'authenticator', x from (select unnest(setconfig) x from pg_db_role_setting where setrole=(select oid from pg_roles where rolname='authenticator')) s")
json.dump(misc, open(os.path.join(DEST, "triggers_constraints_policies.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
sums = {}
for fn in sorted(os.listdir(DEST)):
    if fn in ("manifest.json", "SHA256SUMS.txt"):
        continue
    sums[fn] = hashlib.sha256(open(os.path.join(DEST, fn), "rb").read()).hexdigest()
manifest["sha256"] = sums
json.dump(manifest, open(os.path.join(DEST, "manifest.json"), "w"), indent=1)
open(os.path.join(DEST, "SHA256SUMS.txt"), "w").write("\n".join(f"{h}  {n}" for n, h in sums.items()))
print("backup ok:", DEST, {k: v for k, v in manifest["tables"].items()})
