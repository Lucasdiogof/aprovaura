#!/usr/bin/env python3
"""Importa fichas (out/theory_seed_final.json) e trilhas (trails/out/tracks_seed.json) via RPCs de servico
content_upsert_theory_sheet / content_upsert_learning_track.

  LEARN_DB_URL=postgresql://... python apply_to_db.py [--apply] [--sheets X.json] [--tracks Y.json]

- DRY-RUN por padrao: sem LEARN_DB_URL so valida os arquivos; com LEARN_DB_URL executa tudo numa transacao e faz ROLLBACK
  (valida contra o banco real: nos, checks, pre-requisitos). --apply faz COMMIT.
- Nunca publica: p_published vai sempre nulo (registro novo = false; existente mantem o que o admin decidiu).
  review_state/requires_human_review/status so sao enviados para registros NOVOS (reimportar nao rebaixa revisao humana).
- Idempotente: fichas por source_id, trilhas por slug, etapas por posicao (ids estaveis: progresso dos alunos preservado).
- A URL do banco nunca e impressa. Use banco descartavel/homologacao; producao so com aprovacao do dono.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from import_theory import validate  # noqa: E402

REF_KEYS = {"fonte": "source", "citacao": "citation", "source": "source", "citation": "citation", "url": "url"}


def refs(items):
    return [{REF_KEYS[k]: v for k, v in r.items() if k in REF_KEYS and v not in (None, "")} for r in items or []]


def load(path):
    return json.load(open(path, encoding="utf-8"))


def main():
    a = sys.argv[1:]
    sheets_path = a[a.index("--sheets") + 1] if "--sheets" in a else os.path.join(HERE, "out", "theory_seed_final.json")
    tracks_path = a[a.index("--tracks") + 1] if "--tracks" in a else os.path.join(HERE, "trails", "out", "tracks_seed.json")
    apply = "--apply" in a
    sheets = load(sheets_path)
    tracks = load(tracks_path)["tracks"]

    errs = validate(sheets, False)
    errs += [f"{s['source_id']}: review_state {s['review_state']} nao importavel" for s in sheets if s.get("review_state") == "aprovada"]
    # slug por source_id: seed final + seed completo (ficha que ainda nao entrou liga sozinha numa reimportacao futura)
    slug_of = {s["source_id"]: s["slug"] for s in sheets}
    full = os.path.join(HERE, "out", "theory_seed.json")
    if os.path.exists(full):
        for s in load(full):
            slug_of.setdefault(s["source_id"], s["slug"])
    imported = {s["source_id"] for s in sheets}
    unlinked = sorted({i for t in tracks for st in t["steps"] for i in st.get("sheet_source_ids", []) if i not in imported})
    for t in tracks:
        if t.get("published") or t.get("status") == "publicada":
            errs.append(f"trilha {t['slug']}: seed nao pode vir publicado")
    print(f"fichas: {len(sheets)} ({len({s['subject'] for s in sheets})} materias); trilhas: {len(tracks)}; "
          f"etapas: {sum(len(t['steps']) for t in tracks)}; vinculos ficha->etapa sem ficha importada: {len(unlinked)}")
    print(f"erros de validacao: {len(errs)}")
    for e in errs[:30]:
        print("  -", e)
    if errs:
        return 1

    url = os.environ.get("LEARN_DB_URL")
    if not url:
        print("DRY-RUN sem banco (defina LEARN_DB_URL para validar contra o banco). Nada foi gravado.")
        return 0

    import psycopg  # noqa: PLC0415
    from psycopg.types.json import Jsonb  # noqa: PLC0415
    try:
        conn = psycopg.connect(url, autocommit=False)
    except Exception as e:  # noqa: BLE001 - nunca ecoar a URL
        print("falha ao conectar no banco:", type(e).__name__)
        return 2
    with conn:
        cur = conn.cursor()
        old_sheets = {r[0] for r in cur.execute("select source_id from theory_sheets where source_id = any(%s)", ([s["source_id"] for s in sheets],))}
        old_tracks = {r[0] for r in cur.execute("select slug from learning_tracks where slug = any(%s)", ([t["slug"] for t in tracks],))}
        # fichas ja no banco mas fora do seed continuam ligaveis (a etapa nao perde a ficha so porque ela saiu do seed final)
        for sid, slug in cur.execute("select source_id, slug from theory_sheets where source_id is not null"):
            slug_of.setdefault(sid, slug)
        for s in sheets:
            new = s["source_id"] not in old_sheets
            cur.execute(
                "select content_upsert_theory_sheet(p_source_id => %s, p_slug => %s, p_catalog_node_id => %s::uuid, p_title => %s,"
                " p_body_md => %s, p_kind => %s, p_level => %s, p_references => %s, p_read_minutes => %s, p_order_index => %s,"
                " p_origin => %s, p_reference_date => %s::date, p_expires_at => %s::date, p_review_state => %s,"
                " p_requires_human_review => %s, p_published => null, p_categories => %s, p_translations => %s)",
                (s["source_id"], s["slug"], s["catalog_node_id"], s["title"], s["body_md"], s.get("kind") or "ficha", s.get("level"),
                 Jsonb(refs(s.get("references"))), s.get("read_minutes"), s.get("order_index") or 0, "seed:" + (s.get("lote") or "?"),
                 s.get("reference_date"), s.get("expires_at"), s["review_state"] if new else None,
                 bool(s.get("requires_human_review")) if new else None, s.get("categories"),
                 Jsonb(s["translations"]) if s.get("translations") else None))
        for t in tracks:
            tr = t.get("translations") or {}
            steps = []
            for st in t["steps"]:
                pos = str(st["position"])
                step = {k: st[k] for k in ("position", "kind", "title", "objective", "practice_target", "est_minutes", "config",
                                           "prerequisite_positions", "node_ids") if k in st}
                if st.get("practice_difficulty"):
                    step["practice_difficulty"] = st["practice_difficulty"]
                step["sheet_slugs"] = [slug_of[i] for i in st.get("sheet_source_ids", []) if i in slug_of]
                step_tr = {loc: v["steps"][pos] for loc, v in tr.items() if pos in (v.get("steps") or {})}
                if step_tr:
                    step["translations"] = step_tr
                steps.append(step)
            new = t["slug"] not in old_tracks
            cur.execute(
                "select content_upsert_learning_track(p_slug => %s, p_title => %s, p_description => %s, p_subjects => %s,"
                " p_category => %s, p_status => %s, p_published => null, p_est_minutes => %s, p_objectives => %s, p_version => %s,"
                " p_order_index => %s, p_translations => %s, p_steps => %s)",
                (t["slug"], t["title"], t.get("description"), t.get("subjects") or [], t.get("category"),
                 (t.get("status") or "rascunho") if new else None, t.get("est_minutes"), Jsonb(t.get("objectives") or []),
                 t.get("version"), t.get("order_index", tracks.index(t) + 1),
                 Jsonb({loc: {k: v[k] for k in ("title", "description", "objectives") if k in v} for loc, v in tr.items()}) if tr else None,
                 Jsonb(steps)))
        n_s, n_t, n_st, n_pub = cur.execute(
            "select (select count(*) from theory_sheets where source_id = any(%s)), (select count(*) from learning_tracks where slug = any(%s)),"
            " (select count(*) from learning_track_steps s join learning_tracks t on t.id = s.track_id where t.slug = any(%s)),"
            " (select count(*) from theory_sheets where source_id = any(%s) and published)",
            ([s["source_id"] for s in sheets], [t["slug"] for t in tracks], [t["slug"] for t in tracks], [s["source_id"] for s in sheets])).fetchone()
        print(f"no banco: fichas {n_s} (novas {len(sheets) - len(old_sheets)}, publicadas {n_pub}); trilhas {n_t} "
              f"(novas {len(tracks) - len(old_tracks)}); etapas {n_st}")
        o_s = cur.execute("select source_id || ' (' || case when published then 'publicada' else review_state end || ')' from theory_sheets"
                          " where origin like 'seed:%%' and source_id <> all(%s) order by source_id", ([s["source_id"] for s in sheets],)).fetchall()
        o_t = cur.execute("select slug from learning_tracks where slug <> all(%s) order by slug", ([t["slug"] for t in tracks],)).fetchall()
        print(f"fora do seed (NUNCA apagadas/despublicadas aqui; trate pelo admin): fichas {len(o_s)}, trilhas {len(o_t)}")
        for r in o_s[:20]:
            print("  ficha", r[0])
        for r in o_t[:20]:
            print("  trilha", r[0])
        if apply:
            conn.commit()
            print("APLICADO (commit).")
        else:
            conn.rollback()
            print("DRY-RUN contra o banco: tudo executado e desfeito (rollback). Use --apply para gravar.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
