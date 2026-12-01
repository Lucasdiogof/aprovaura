"""Ensaio COMPLETO de migração + rollback das migrations 1.3.1, em Postgres DESCARTÁVEL no Docker (nunca remoto).
  fase 0  monta o banco até 20261231000500 (= produção hoje) e carrega a representação sanitizada (rehearsal/fixtures_sanitized_prod.sql)
  fase A  aplica 20270101000100, 20270101000200, 20270102000100 -> verifica (after_up.sql) -> desfaz na ordem inversa
          -> o catálogo (funções+grants, tabelas, constraints, índices, triggers, policies) e TODOS os dados-chave têm de ser idênticos ao início
  fase B  reaplica, simula atividade do responsável pela página nova, desfaz: o catálogo volta idêntico e as decisões novas
          migram de volta ao modelo anterior (after_down_b.sql); só 3 tabelas podem diferir em dados (as que a atividade tocou)
Uso: PGTEST_CONTAINER=pgtest_backend python tool/qa/migration_rehearsal.py"""
import os, subprocess, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
T = os.path.join(RAIZ, "supabase", "tests", "local")
MIG = os.path.join(RAIZ, "supabase", "migrations")
RB = os.path.join(RAIZ, "supabase", "rollbacks")
PG = os.environ.get("PGTEST_CONTAINER", "pgtest_backend")
UPS = ["20270101000100_menores_cadastro_assistido", "20270101000200_guardian_unify", "20270102000100_essay_ai_minors_gate_and_reports"]


def psql(path_or_sql, is_sql=False, quiet=True):
    data = path_or_sql.encode() if is_sql else open(path_or_sql, "rb").read()
    r = subprocess.run(["docker", "exec", "-i", PG, "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1"] + (["-q"] if quiet else []),
                       input=data, capture_output=True)
    out = (r.stdout + r.stderr).decode("utf-8", "replace")
    if r.returncode != 0:
        print("ERRO psql em", path_or_sql if not is_sql else "<sql>", "\n", out[-1500:])
        sys.exit(2)
    return out


def fp():
    out = psql(os.path.join(T, "rehearsal", "fp.sql"))
    return {"|".join(l.split("|")[:2]): l for l in out.splitlines() if "|" in l}


def diff(a, b, ignore_data=()):
    bad = []
    for k in sorted(set(a) | set(b)):
        if k.startswith("data|") and k.split("|")[1] in ignore_data:
            continue
        if a.get(k) != b.get(k):
            bad.append(f"  {k}: antes={'(ausente)' if k not in a else 'ok'} depois={'(ausente)' if k not in b else 'diferente' if k in a else 'novo'}")
    return bad


def up():
    for n in UPS:
        psql(os.path.join(MIG, n + ".sql"))


def down():
    for n in reversed(UPS):
        psql(os.path.join(RB, n + ".down.sql"))


falhas = 0


def check(nome, ruins):
    global falhas
    print(("OK    " if not ruins else "FALHA ") + nome)
    for r in ruins:
        print(r)
    falhas += bool(ruins)


print("fase 0: banco no estado de produção + dados sanitizados")
m = subprocess.run([sys.executable, os.path.join(T, "run_migrations.py"), "--ate", "20261231000500_reconcile_tax_guard.sql"],
                   capture_output=True, text=True, encoding="utf-8", errors="replace", env={**os.environ, "PGTEST_CONTAINER": PG})
if "ERRO" in m.stdout:
    print(m.stdout[-800:]); sys.exit(2)
psql(os.path.join(T, "rehearsal", "fixtures_sanitized_prod.sql"))
f0 = fp()
print(f"  {len(f0)} objetos/dados na impressão digital inicial")

print("fase A: aplicar -> verificar -> desfazer")
up()
out = psql(os.path.join(T, "rehearsal", "after_up.sql"), quiet=False)
print(f"  after_up.sql: {out.count('ok - ')} asserções ok")
f1 = fp()
check("A1 a migração muda o catálogo (sanidade do teste)", [] if diff(f0, f1) else ["  nada mudou?"])
down()
f2 = fp()
check("A2 rollback devolve catálogo + dados IDÊNTICOS ao estado anterior", diff(f0, f2))

print("fase B: reaplicar -> atividade do responsável -> desfazer")
up()
check("B1 reaplicar após rollback chega ao mesmo estado da 1ª aplicação", diff(f1, fp(), ignore_data=("guardian_consent_requests",)))
psql(os.path.join(T, "rehearsal", "phase_b_activity.sql"), quiet=False)
down()
f3 = fp()
check("B2 catálogo idêntico ao inicial após rollback com atividade", [d for d in diff(f0, f3) if not d.strip().startswith("data|")])
check("B3 dados: só as tabelas tocadas pela atividade podem diferir",
      [d for d in diff(f0, f3, ignore_data=("study_sharing_consents", "study_sharing_eligibility", "guardian_consent_requests")) if "data|" in d])
out = psql(os.path.join(T, "rehearsal", "after_down_b.sql"), quiet=False)
print(f"  after_down_b.sql: {out.count('ok - ')} asserções ok")
print("ENSAIO", "FALHOU" if falhas else "PASSOU")
sys.exit(1 if falhas else 0)
