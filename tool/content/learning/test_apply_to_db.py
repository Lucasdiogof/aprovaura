#!/usr/bin/env python3
"""Teste do apply_to_db.py contra Postgres DESCARTAVEL local (recusa host que nao seja localhost/127.0.0.1).
Pre-requisito: banco montado por supabase/tests/local/run_migrations.py com catalog_nodes do cache
(perf_learning_seed.py --seed faz isso). Uso: LEARN_DB_URL=postgresql://postgres:pg@127.0.0.1:54412/postgres python test_apply_to_db.py
Verifica: dry-run nao grava; --apply com referencia a ficha ausente FALHA (exit 3, nada gravado) e so passa com
--allow-missing-refs; --apply grava tudo nao publicado; reimportar e idempotente (mesmos ids de ficha/trilha/etapa, nada
publicado/despublicado, nenhuma linha regravada: updated_at/xmin iguais) e preserva o progresso dos alunos, inclusive com a
trilha publicada (completa pela regra D3)."""
import os
import subprocess
import sys
from urllib.parse import urlparse

import psycopg

HERE = os.path.dirname(os.path.abspath(__file__))
URL = os.environ["LEARN_DB_URL"]
assert urlparse(URL).hostname in ("localhost", "127.0.0.1"), "so banco local descartavel"
U = "7e000000-0000-0000-0000-000000000001"


def _tracks_com_ref_ausente():
    """Copia das trilhas com uma referencia a ficha inexistente (o seed atual religa tudo e ficaria sem ausentes)."""
    import json, tempfile
    d = json.load(open(os.path.join(HERE, "trails", "out", "tracks_seed.json"), encoding="utf-8"))
    d["tracks"][0]["steps"][0].setdefault("sheet_source_ids", []).append("INEXISTENTE-TESTE-999")
    f = os.path.join(tempfile.mkdtemp(), "tracks.json"); json.dump(d, open(f, "w", encoding="utf-8"), ensure_ascii=False)
    return f


TRACKS = _tracks_com_ref_ausente()


def run(*args, rc=0):
    r = subprocess.run([sys.executable, os.path.join(HERE, "apply_to_db.py"), "--tracks", TRACKS, *args], capture_output=True, text=True, encoding="utf-8")
    assert r.returncode == rc, r.stdout + r.stderr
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
    assert "REFERENCIAS A FICHAS AUSENTES" in out and "falharia (exit 3)" in out, out
    out = run("--apply", rc=3)
    assert "RECUSADO" in out and " - trilha " in out, out
    assert c.execute("select count(*) from theory_sheets where source_id not like 'PERF%'").fetchone()[0] == before, "--apply recusado gravou"
    print(run("--apply", "--allow-missing-refs").strip().splitlines()[-2])
    n_sheets, n_pub, n_tracks, n_tpub = c.execute(
        "select (select count(*) from theory_sheets where source_id not like 'PERF%'), (select count(*) from theory_sheets where source_id not like 'PERF%' and published),"
        " (select count(*) from learning_tracks where slug not like 'perf%'), (select count(*) from learning_tracks where slug not like 'perf%' and published)").fetchone()
    assert (n_sheets, n_pub, n_tracks, n_tpub) == (223, 0, 14, 0), (n_sheets, n_pub, n_tracks, n_tpub)
    assert c.execute("select count(*) from theory_sheets where source_id not like 'PERF%' and refs @> '[{}]' and jsonb_array_length(refs) > 0"
                     " and not exists (select 1 from jsonb_array_elements(refs) r where r ? 'fonte' or r ? 'citacao')").fetchone()[0] == 223, "refs mapeadas"
    # admin aprova e publica as fichas de 1 trilha completa (D3) e a trilha; aluno le, favorita, abre e conclui marco
    tid = c.execute("select t.id from learning_tracks t where t.slug not like 'perf%' and exists (select 1 from learning_track_steps s where s.track_id = t.id"
                    " and s.kind = 'mixed') and not exists (select 1 from learning_track_steps s where s.track_id = t.id and s.kind = 'mixed'"
                    " and not exists (select 1 from learning_track_step_sheets ss where ss.step_id = s.id)) order by t.slug limit 1").fetchone()[0]
    c.execute("update theory_sheets set review_state = 'aprovada', requires_human_review = false, published = true where id in (select ss.sheet_id from learning_track_step_sheets ss"
              " join learning_track_steps s on s.id = ss.step_id where s.track_id = %s)", (tid,))
    sid, step = c.execute("select ss.sheet_id, s.id from learning_track_steps s join learning_track_step_sheets ss on ss.step_id = s.id"
                          " where s.track_id = %s order by s.position limit 1", (tid,)).fetchone()
    c.execute("update learning_tracks set status = 'publicada', published = true where id = %s", (tid,))
    c.execute("insert into auth.users (id, email, email_confirmed_at) values (%s, 'imp@t.test', now()) on conflict do nothing", (U,))
    c.execute("insert into user_theory_progress (user_id, sheet_id, read_at, read_progress) values (%s, %s, now(), 1) on conflict do nothing", (U, sid))
    c.execute("insert into user_theory_favorites (user_id, sheet_id) values (%s, %s) on conflict do nothing", (U, sid))
    c.execute("insert into user_track_enrollments (user_id, track_id) values (%s, %s) on conflict do nothing", (U, tid))
    c.execute("insert into user_track_step_progress (user_id, step_id, theory_done_at) values (%s, %s, now()) on conflict do nothing", (U, step))
    assert c.execute("select max(content_version) from theory_sheets where source_id not like %s", ("PERF%",)).fetchone()[0] == 1, "reimportacao sem mudanca de corpo nao pode subir content_version"
    s1 = snap(c)
    rows = ("select string_agg(x::text, '|' order by x::text) from (select xmin, updated_at, content_version from theory_sheets union all"
            " select xmin, updated_at, version from learning_tracks union all select xmin, null, position from learning_track_steps union all"
            " select xmin, null, position from learning_track_step_sheets union all select xmin, null, 0 from theory_sheet_translations union all"
            " select xmin, null, 0 from learning_track_step_translations union all select xmin, null, 0 from learning_track_translations) x")
    w1 = c.execute(rows).fetchone()[0]
    run("--apply", "--allow-missing-refs")
    s2 = snap(c)
    assert s1 == s2, "reimportacao mudou ids, vinculos ou publicacao"
    assert c.execute(rows).fetchone()[0] == w1, "reimportacao identica regravou linhas (updated_at/content_version/xmin mudaram)"
    assert c.execute("select (select count(*) from user_theory_progress where user_id = %s and read_at is not null)"
                     " + (select count(*) from user_theory_favorites where user_id = %s) + (select count(*) from user_track_enrollments where user_id = %s)"
                     " + (select count(*) from user_track_step_progress where user_id = %s and theory_done_at is not null)", (U, U, U, U)).fetchone()[0] == 4, "progresso perdido"
    assert c.execute("select published from theory_sheets where id = %s", (sid,)).fetchone()[0], "reimportar despublicou"
    assert c.execute("select published and status = 'publicada' from learning_tracks where id = %s", (tid,)).fetchone()[0], "reimportar mexeu no status da trilha"
    # --- rastreio de lote, metadados de verificacao das referencias, order_index e traducao avulsa ---
    nb = c.execute("select count(*) from theory_sheets where source_id not like 'PERF%' and batch_id is not null").fetchone()[0]
    assert nb == 223, f"fichas sem lote rastreado: {nb}/223"
    assert c.execute("select count(*) from content_batches where code like 'teoria:%'").fetchone()[0] >= 1, "lote nao registrado em content_batches"
    nv = c.execute("select count(*) from theory_sheets, jsonb_array_elements(refs) r where source_id not like 'PERF%' and r ? 'verificacao'").fetchone()[0]
    ni = c.execute("select count(*) from theory_sheets, jsonb_array_elements(refs) r where source_id not like 'PERF%' and r ? 'isbn'").fetchone()[0]
    import json as _j
    seed = _j.load(open(os.path.join(HERE, "out", "theory_seed_recuperado.json"), encoding="utf-8"))
    assert nv == sum(1 for f in seed for r in f.get("references") or [] if r.get("verificacao")) and nv > 0, f"verificacao das referencias nao preservada ({nv})"
    assert ni == sum(1 for f in seed for r in f.get("references") or [] if r.get("isbn")), "isbn das referencias nao preservado"
    slug0 = c.execute("select slug from learning_tracks where slug not like 'perf%' order by slug limit 1").fetchone()[0]
    c.execute("update learning_tracks set order_index = 99 where slug = %s", (slug0,))
    run("--apply", "--allow-missing-refs")
    assert c.execute("select order_index from learning_tracks where slug = %s", (slug0,)).fetchone()[0] == 99, "reimportar zerou/alterou order_index de trilha existente"
    import tempfile
    sid0, ver0 = c.execute("select source_id, content_version from theory_sheets where source_id not like 'PERF%' order by source_id limit 1").fetchone()
    def trad(ver):
        f = os.path.join(tempfile.mkdtemp(), "trad.json")
        _j.dump({"traducoes": [{"target_type": "ficha", "target_id": sid0, "locale": "en", "title": "Title", "body_md": "Body", "source_version": ver},
                               {"target_type": "trilha", "target_id": "x", "locale": "en", "title": "t", "source_version": 1}]}, open(f, "w", encoding="utf-8"))
        return f
    def run_tr(f, *a, rc=0):
        r = subprocess.run([sys.executable, os.path.join(HERE, "apply_to_db.py"), "--translations", f, *a], capture_output=True, text=True, encoding="utf-8")
        assert r.returncode == rc, r.stdout + r.stderr
        assert URL not in r.stdout + r.stderr
        return r.stdout
    n_tr = lambda: c.execute("select count(*) from theory_sheet_translations").fetchone()[0]
    t0 = n_tr()
    assert "rollback" in run_tr(trad(ver0)) and n_tr() == t0, "dry-run de traducao gravou"
    assert "RECUSADO (PT422)" in run_tr(trad(ver0 + 1), "--apply", rc=3) and n_tr() == t0, "source_version maior que a vigente deveria ser recusada sem gravar"
    run_tr(trad(ver0), "--apply")
    assert n_tr() == t0 + 1 and c.execute("select source_version from theory_sheet_translations t join theory_sheets s on s.id = t.sheet_id where s.source_id = %s", (sid0,)).fetchone()[0] == ver0
    x = c.execute("select xmin::text from theory_sheet_translations").fetchall()
    run_tr(trad(ver0), "--apply")
    assert c.execute("select xmin::text from theory_sheet_translations").fetchall() == x, "reenviar traducao identica regravou"
    assert c.execute("select review_state, published, content_version from theory_sheets where source_id = %s", (sid0,)).fetchone()[1:] == (False, ver0), "traducao mexeu na ficha"
    print(f"OK: 223 fichas e 14 trilhas nao publicadas; dry-run nao grava; --apply com referencia ausente recusado (exit 3); reimportacao idempotente; lote rastreado, verificacao/ISBN das referencias preservados, order_index mantido, traducao avulsa com source_version validada"
          f" sem regravar linhas ({len(s1[1])} etapas, {s1[2]} vinculos), trilha publicada completa (D3) e progresso preservados")
