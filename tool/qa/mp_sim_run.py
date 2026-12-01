"""Executa tool/qa/mp_sim_integration.ts injetando segredos por variavel de ambiente (nunca impressos)."""
import os, subprocess, sys
sys.path.insert(0, r"C:\Users\lucas\AndroidStudioProjects\aura\scripts\i18n")
from _db import run

def vget(i):
    return subprocess.check_output(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
        r"C:\Users\lucas\.config\claude-secrets\vault.ps1", "get", "--id", i], text=True).strip().splitlines()[-1]

em = vget("supabase-auth-test.aprovaura.production.qa-redacao-aluno-email")
uid = run("select id from auth.users where email='%s'" % em.replace("'", ""))[0]['id']
env = dict(os.environ, SUPABASE_URL="https://cesuqfgrtcitatxvokez.supabase.co",
           SB_SECRET=vget("supabase.aprovaura.production.secret-key"), QA_USER_ID=uid)
run("insert into payment_test_users(user_id,note) values ('%s','QA mp sim (temporario)') on conflict do nothing" % uid, write=True)
try:
    rc = subprocess.call(["deno", "run", "--allow-all", os.path.join(os.path.dirname(os.path.abspath(__file__)), "mp_sim_integration.ts")], env=env)
finally:  # nunca deixa o usuario de QA em payment_test_users
    run("delete from payment_test_users where user_id='%s'" % uid, write=True)
sys.exit(rc)
