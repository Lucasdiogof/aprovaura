"""Aplica o esqueleto + as migrations (em ordem) em um Postgres DESCARTÁVEL no Docker (container pgtest, porta 54399).
Nunca aponta para Supabase remoto. Uso: python run_migrations.py [--ate 20261211000100_social_login.sql]"""
import glob, os, subprocess, sys
PG =os.environ.get("PGTEST_CONTAINER", "pgtest")  # container descartável (use pgtest_hom p/ não colidir)
AQUI = os.path.dirname(os.path.abspath(__file__)); MIG = os.path.join(AQUI, "..", "..", "migrations")
def psql(sql, name):
    r = subprocess.run(["docker", "exec", "-i", PG, "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1", "-q"], input=sql.encode("utf-8"), capture_output=True)
    return r.returncode, (r.stderr or b"").decode("utf-8", "replace")[-600:]
if __name__ == "__main__":
    ate = sys.argv[sys.argv.index("--ate") + 1] if "--ate" in sys.argv else None
    subprocess.run(["docker", "exec", PG, "psql", "-U", "postgres", "-c", "drop schema public cascade; create schema public; drop schema if exists app_private cascade; drop schema if exists auth cascade; drop schema if exists extensions cascade;"], capture_output=True)
    BASE = ["profiles_schema.sql", "profiles_username_claim.sql", "profiles_username_unique.sql", "catalog_schema.sql", "questions_schema.sql", "difficulty_schema.sql", "progress_schema.sql", "xp_schema.sql", "quiz_xp_ledger.sql", "streaks_schema.sql", "favorites_schema.sql", "error_review_schema.sql", "essays.sql", "mock_exams.sql", "catalog_manual_difficulty.sql", "dossiers_schema.sql", "dossier_questions_schema.sql", "i18n_translations_schema.sql", "i18n_catalog_questions_rpcs.sql", "error_review_by_source.sql", "profile_stats.sql"]  # tabelas-base (fora de migrations/)
    arqs = [os.path.join(AQUI, "bootstrap_stub.sql")] + [os.path.join(MIG, "..", b) for b in BASE] + sorted(glob.glob(os.path.join(MIG, "*.sql")))
    for f in arqs:
        rc, err = psql(open(f, encoding="utf-8").read(), f)
        if f.endswith("bootstrap_stub.sql") and rc == 0: psql("grant usage on schema public to anon, authenticated, service_role;", "grants")  # public recriado perde o grant padrao do Supabase
        if rc != 0 and ("pg_cron" in err or "pg_net" in err):  # extensoes ausentes no Postgres de teste: so agendamento
            print("SKIP", os.path.basename(f), "(extensao de agendamento indisponivel no banco de teste)"); continue
        print(("OK  " if rc == 0 else "ERRO"), os.path.basename(f), "" if rc == 0 else err)
        if rc != 0 or (ate and os.path.basename(f) == ate): break
    if "--test" in sys.argv:  # roda os testes SQL sociais contra o banco recém-montado
        r = subprocess.run(["docker", "exec", "-i", PG, "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1"],
                           input=open(os.path.join(AQUI, "test_social_login.sql"), "rb").read(), capture_output=True)
        out = (r.stdout + r.stderr).decode("utf-8", "replace")
        print("testes SQL: %d asserções ok;" % out.count("ok - "), "PASSOU" if r.returncode == 0 and "PASSARAM" in out else "FALHOU\n" + out[-800:])

        r = subprocess.run(["docker", "exec", "-i", PG, "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1"],
                           input=open(os.path.join(AQUI, "test_social_signup.sql"), "rb").read(), capture_output=True)
        out = (r.stdout + r.stderr).decode("utf-8", "replace")
        print("testes cadastro social: %d asserções ok;" % out.count("ok - "), "PASSOU" if r.returncode == 0 and "PASSARAM" in out else "FALHOU " + out[-800:])

        r = subprocess.run(["docker", "exec", "-i", PG, "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1"],
                           input=open(os.path.join(AQUI, "test_partner_monitoring.sql"), "rb").read(), capture_output=True)
        out = (r.stdout + r.stderr).decode("utf-8", "replace")
        print("testes acompanhamento: %d asserções ok;" % out.count("ok - "), "PASSOU" if r.returncode == 0 and "PASSARAM" in out else "FALHOU " + out[-800:])
