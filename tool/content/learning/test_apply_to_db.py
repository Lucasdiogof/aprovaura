#!/usr/bin/env python3
"""Teste do apply_to_db.py contra Postgres DESCARTAVEL local (recusa host que nao seja localhost/127.0.0.1).
Pre-requisito: banco montado por supabase/tests/local/run_migrations.py com catalog_nodes do cache
(perf_learning_seed.py --seed faz isso). Uso: LEARN_DB_URL=postgresql://postgres:pg@localhost:54412/postgres python test_apply_to_db.py
Verifica: dry-run nao grava; --apply grava tudo nao publicado; reimportar e idempotente (mesmos ids de ficha/trilha/etapa,
nada publicado/despublicado) e preserva o progresso dos alunos."""
import os
import subprocess
import sys
from urllib.parse import urlparse

import psycopg

HERE = os.path.dirname(os.path.abspath(__file__))
URL = os.environ["LEARN_DB_URL"]
assert urlparse(URL).hostname in ("localhost", "127.0.0.1"), "so banco local descartavel"
U = "7e000000-0000-0000-0000-000000000001"


def run(*args):
    r = subprocess.run([sys.executable, os.path.join(HERE, "apply_to_db.py"), *args], capture_output=True, text=True, encoding="utf-8")
    assert r.returncode == 0, r.stdout + r.stderr
    assert URL not in r.stdout + r.stderr, "URL vazou na saida"
    return r.stdout


def snap(c):
    return c.execute("select (select array_agg(id::text || published::text order by source_id) from theory_sheets where source_id not like 'PERF%'),"
                     " (select array_agg(s.id::text order by t.slug, s.position) from learning_track_steps s join learning_tracks t on t.id = s.track_id"
                     "   where t.slug not like 'perf%'),"
                     " (select count(*) from learning_track_step_sheets ss join learning_track_steps s on s.id = ss.step_id"
                     "   join learning_tracks t on t.id = s.track_id where t.slug not like 'perf%')").fetchone()


with psycopg.connect(URL, autocommit=True) as c:
    before = c.execute("select count(*) from theory_sheets where source_id not like 'PERF%'").fetchone()[0]
    out = run()
    assert "rollback" in out, out
    assert c.execute("select count(*) from theory_sheets where source_id not like 'PERF%'").fetchone()[0] == before, "dry-run gravou"
    print(run("--apply").strip().splitlines()[-2])
    n_sheets, n_pub, n_tracks, n_tpub = c.execute(
        "select (select count(*) from theory_sheets where source_id not like 'PERF%'), (select count(*) from theory_sheets where source_id not like 'PERF%' and published),"
        " (select count(*) from learning_tracks where slug not like 'perf%'), (select count(*) from learning_tracks where slug not like 'perf%' and published)").fetchone()
    assert (n_sheets, n_pub, n_tracks, n_tpub) == (70, 0, 14, 0), (n_sheets, n_pub, n_tracks, n_tpub)
    assert c.execute("select count(*) from theory_sheets where source_id not like 'PERF%' and refs @> '[{}]' and jsonb_array_length(refs) > 0"
                     " and not exists (select 1 from jsonb_array_elements(refs) r where r ? 'fonte' or r ? 'citacao')").fetchone()[0] == 70, "refs mapeadas"
    # admin publica 1 ficha e 1 trilha; aluno le, favorita, abre e conclui marco
    sid, slug = c.execute("select s.id, s.slug from theory_sheets s join learning_track_step_sheets ss on ss.sheet_id = s.id limit 1").fetchone()
    tid, step = c.execute("select s.track_id, s.id from learning_track_steps s join learning_track_step_sheets ss on ss.step_id = s.id where ss.sheet_id = %s limit 1", (sid,)).fetchone()
    c.execute("update theory_sheets set published = true where id = %s", (sid,))
    c.execute("update learning_tracks set status = 'publicada', published = true where id = %s", (tid,))
    c.execute("insert into auth.users (id, email, email_confirmed_at) values (%s, 'imp@t.test', now()) on conflict do nothing", (U,))
    c.execute("insert into user_theory_progress (user_id, sheet_id, read_at, read_progress) values (%s, %s, now(), 1) on conflict do nothing", (U, sid))
    c.execute("insert into user_theory_favorites (user_id, sheet_id) values (%s, %s) on conflict do nothing", (U, sid))
    c.execute("insert into user_track_enrollments (user_id, track_id) values (%s, %s) on conflict do nothing", (U, tid))
    c.execute("insert into user_track_step_progress (user_id, step_id, theory_done_at) values (%s, %s, now()) on conflict do nothing", (U, step))
    assert c.execute("select max(content_version) from theory_sheets where source_id not like %s", ("PERF%",)).fetchone()[0] == 1, "reimportacao sem mudanca de corpo nao pode subir content_version"
    s1 = snap(c)
    run("--apply")
    s2 = snap(c)
    assert s1 == s2, "reimportacao mudou ids, vinculos ou publicacao"
    assert c.execute("select (select count(*) from user_theory_progress where user_id = %s and read_at is not null)"
                     " + (select count(*) from user_theory_favorites where user_id = %s) + (select count(*) from user_track_enrollments where user_id = %s)"
                     " + (select count(*) from user_track_step_progress where user_id = %s and theory_done_at is not null)", (U, U, U, U)).fetchone()[0] == 4, "progresso perdido"
    assert c.execute("select published from theory_sheets where id = %s", (sid,)).fetchone()[0], "reimportar despublicou"
    assert c.execute("select published and status = 'publicada' from learning_tracks where id = %s", (tid,)).fetchone()[0], "reimportar mexeu no status da trilha"
    print(f"OK: 70 fichas e 14 trilhas nao publicadas; dry-run nao grava; reimportacao idempotente ({len(s1[1])} etapas, {s1[2]} vinculos) e progresso preservado")
