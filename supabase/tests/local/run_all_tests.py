"""Roda os test_*.sql; cada grupo em banco recém-montado (run_migrations.py), pois os testes reusam IDs fixos e não se limpam.
Grupo encadeado (reusa dados do anterior, nesta ordem): test_category_rpcs -> test_category_user_features -> test_subject_activity.
Grupo 2: test_social_login -> test_social_signup (signup usa t_assert criado no login).
Uso: PGTEST_CONTAINER=pgtest_hom python run_all_tests.py  (container Postgres 17 descartável; nunca remoto)"""
import glob, os, subprocess, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
PG = os.environ.get("PGTEST_CONTAINER") or os.environ.get("AURA_PG_CONTAINER", "pgtest")
CADEIA = ["test_category_rpcs.sql", "test_category_user_features.sql", "test_subject_activity.sql"]
CADEIA2 = ["test_social_login.sql", "test_social_signup.sql"]
# Testes compostos: o arquivo + estes, concatenados na MESMA sessao psql (ex.: rollback e reaplicacao da migration).
COMPOSTOS = {"test_learning_rollback.sql": ["../../rollbacks/20270110000100_learning_theory_tracks.down.sql", "learning_rollback_after_down.part.sql",
                                            "../../migrations/20270110000100_learning_theory_tracks.sql", "learning_rollback_after_reapply.part.sql"]}
resto = [os.path.basename(t) for t in sorted(glob.glob(os.path.join(AQUI, "test_*.sql"))) if os.path.basename(t) not in CADEIA + CADEIA2]
falhas = 0
for grupo in [CADEIA, CADEIA2] + [[t] for t in resto]:
    m = subprocess.run([sys.executable, os.path.join(AQUI, "run_migrations.py")], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if "ERRO" in m.stdout:
        print("MIGRATIONS FALHARAM\n", m.stdout[-800:]); sys.exit(2)
    for t in grupo:
        r = subprocess.run(["docker", "exec", "-i", PG, "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1"], input=b"\n".join(open(os.path.join(AQUI, f), "rb").read() for f in [t] + COMPOSTOS.get(t, [])), capture_output=True)
        out = (r.stdout + r.stderr).decode("utf-8", "replace")
        ok = r.returncode == 0 and "PASSARAM" in out
        falhas += not ok
        print("PASSOU" if ok else "FALHOU", t, out.count("ok - "), "assercoes", "" if ok else out[-600:])
        if not ok: break
sys.exit(1 if falhas else 0)
