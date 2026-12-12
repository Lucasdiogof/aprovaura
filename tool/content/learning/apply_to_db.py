#!/usr/bin/env python3
"""Importa fichas (out/theory_seed_recuperado.json, 223 fichas; nunca o theory_seed_final.json antigo) e trilhas (trails/out/tracks_seed.json) via RPCs de servico
content_upsert_theory_sheet / content_upsert_learning_track.

  LEARN_DB_URL=postgresql://... python apply_to_db.py [--apply] [--allow-missing-refs] [--sheets X.json] [--tracks Y.json]
  LEARN_DB_URL=postgresql://... python apply_to_db.py --translations traducoes.json [--apply]
                                   (so traducoes de fichas ja no banco; ver apply_translations)
  python apply_to_db.py --report   (so gera docs/learning/DEPENDENCIAS_TRILHAS.md + out/dependencias_trilhas.json; com
                                    LEARN_DB_URL le o estado das fichas no banco, somente leitura)

- DRY-RUN por padrao: sem LEARN_DB_URL so valida os arquivos; com LEARN_DB_URL executa tudo numa transacao e faz ROLLBACK
  (valida contra o banco real: nos, checks, pre-requisitos). --apply faz COMMIT.
- Nunca publica: p_published vai sempre nulo (registro novo = false; existente mantem o que o admin decidiu).
  review_state/requires_human_review/status so sao enviados para registros NOVOS (reimportar nao rebaixa revisao humana).
- Idempotente: fichas por source_id, trilhas por slug, etapas por posicao (ids estaveis: progresso dos alunos preservado).
- Dependencias trilha->etapa->ficha: toda ficha referenciada por etapa precisa existir (no banco ou no seed importado).
  Referencia ausente (ficha retida fora do seed final, ou source_id desconhecido) e listada uma a uma; com --apply FALHA
  (exit 3, nada gravado), salvo --allow-missing-refs (grava e so registra: a etapa fica sem a ficha ate reimportar).
- A URL do banco nunca e impressa. Use banco descartavel/homologacao; producao so com aprovacao do dono.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from import_theory import validate  # noqa: E402

REF_KEYS = {"fonte": "source", "citacao": "citation", "source": "source", "citation": "citation", "url": "url"}
# metadados de verificacao da referencia: preservados como vieram (nada e descartado em silencio; chaves fora desta lista sao ignoradas)
REF_META = ("type", "isbn", "verified", "verificacao")


def refs(items):
    out = []
    for r in items or []:
        x = {REF_KEYS[k]: v for k, v in r.items() if k in REF_KEYS and v not in (None, "")}
        x.update({k: r[k] for k in REF_META if r.get(k) not in (None, "")})
        out.append(x)
    return out


def ensure_batch(cur, code, frente="teoria"):
    """Registra o lote em content_batches (rastreio) sem mudar um lote existente; devolve o codigo usado em p_batch_code."""
    cur.execute("insert into content_batches (code, description, status) values (%s, %s, 'em_staging') on conflict (code) do nothing",
                (code, f"importacao {frente} (apply_to_db.py)"))
    return code


def batch_code_of(s):
    """Codigo de lote da ficha: 'teoria:<lote>' (campo 'lote' do seed = batch_id do envelope; prefixo para nao colidir com lotes de questoes)."""
    lote = (s.get("lote") or "").strip()
    return f"teoria:{lote}" if lote else None


def apply_translations(url, path, apply):
    """Importa SO traducoes de fichas ja existentes no banco (content_upsert_theory_translation). Arquivo: {"traducoes":[{target_type:'ficha',
    target_id: source_id, locale, title, body_md, source_version}]} (traducoes_fora_do_lote.json do batch_to_seed). Dry-run por padrao
    (rollback). Outros target_type (trilha/etapa/flashcard) nao tem destino aqui e sao so contados. Ficha ausente ou source_version
    invalida: a chamada inteira e recusada (nada gravado)."""
    import psycopg  # noqa: PLC0415
    items = load(path)["traducoes"]
    fichas = [t for t in items if t.get("target_type") == "ficha"]
    print(f"traducoes: {len(items)} no arquivo; de ficha: {len(fichas)}; sem destino aqui: {len(items) - len(fichas)}")
    if not url:
        print("DRY-RUN sem banco (defina LEARN_DB_URL). Nada foi gravado.")
        return 0
    try:
        conn = psycopg.connect(url, autocommit=False)
    except Exception as e:  # noqa: BLE001 - nunca ecoar a URL
        print("falha ao conectar no banco:", type(e).__name__)
        return 2
    with conn:
        cur = conn.cursor()
        try:
            for t in sorted(fichas, key=lambda x: (x["target_id"], x["locale"])):
                cur.execute("select content_upsert_theory_translation(%s, %s, %s, %s, %s)",
                            (t["target_id"], t["locale"], t["title"], t["body_md"], t["source_version"]))
        except psycopg.errors.Error as e:
            conn.rollback()
            print(f"RECUSADO ({e.sqlstate}): {str(e).splitlines()[0]} - nada foi gravado.")
            return 3
        if apply:
            conn.commit()
            print(f"APLICADO (commit): {len(fichas)} traducoes.")
        else:
            conn.rollback()
            print(f"DRY-RUN contra o banco: {len(fichas)} traducoes executadas e desfeitas (rollback). Use --apply para gravar.")
    return 0


def load(path):
    return json.load(open(path, encoding="utf-8"))


ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
REPORT_MD = os.path.join(ROOT, "docs", "learning", "DEPENDENCIAS_TRILHAS.md")
REPORT_JSON = os.path.join(HERE, "out", "dependencias_trilhas.json")


def dependency_report(tracks, sheets, full, db):
    """trilha -> etapa -> ficha com presenca e estado. db: {source_id: (slug, review_state, published)} (pode ser vazio).
    Estado: 'publicada' (published; review_state ao lado), review_state do banco/seed, 'retida' (no inventario
    out/theory_seed.json mas fora do seed importado e do banco) ou 'inexistente' (source_id desconhecido).
    D3: etapa de topico (kind 'mixed') precisa de >= 1 ficha aprovada E publicada."""
    seed = {s["source_id"]: s for s in sheets}
    inv = {s["source_id"]: s for s in full}
    out = []
    for t in tracks:
        steps = []
        for st in t["steps"]:
            refs_ = []
            for sid in st.get("sheet_source_ids", []):
                if sid in db:
                    slug, rs, pub = db[sid]
                    r = {"source_id": sid, "slug": slug, "present": True, "origin": "banco", "review_state": rs, "published": pub}
                elif sid in seed:
                    r = {"source_id": sid, "slug": seed[sid]["slug"], "present": True, "origin": "seed",
                         "review_state": seed[sid]["review_state"], "published": False}
                elif sid in inv:
                    r = {"source_id": sid, "slug": inv[sid]["slug"], "present": False, "origin": "inventario",
                         "review_state": inv[sid].get("review_state"), "published": False}
                else:
                    r = {"source_id": sid, "slug": None, "present": False, "origin": None, "review_state": None, "published": False}
                r["state"] = ("publicada" if r["published"] else r["review_state"]) if r["present"] else ("retida" if r["origin"] else "inexistente")
                refs_.append(r)
            d3 = st["kind"] != "mixed" or any(r["published"] and r["review_state"] == "aprovada" for r in refs_)
            steps.append({"position": st["position"], "kind": st["kind"], "title": st["title"], "d3_ok": d3, "sheets": refs_})
        out.append({"slug": t["slug"], "title": t["title"], "category": t.get("category"), "d3_ok": bool(steps) and all(s["d3_ok"] for s in steps),
                    "missing_refs": sum(not r["present"] for s in steps for r in s["sheets"]), "steps": steps})
    return out


def missing_refs(report):
    return [(t["slug"], s["position"], r) for t in report for s in t["steps"] for r in s["sheets"] if not r["present"]]


def write_report(report, source):
    os.makedirs(os.path.dirname(REPORT_JSON), exist_ok=True)
    with open(REPORT_JSON, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"source": source, "tracks": report}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    refs_all = [r for t in report for s in t["steps"] for r in s["sheets"]]
    by_state = {}
    for r in refs_all:
        by_state[r["state"]] = by_state.get(r["state"], 0) + 1
    mixed = [s for t in report for s in t["steps"] if s["kind"] == "mixed"]
    lines = ["# Dependências trilha → etapa → ficha", "",
             "> Gerado por `python tool/content/learning/apply_to_db.py --report` (não editar à mão). Fonte do estado: " + source + ".", "",
             "Estados: `publicada` (no banco e visível; revisão entre parênteses), `rascunho`/`revisada_ia`/`revisao_humana_pendente`/`aprovada` "
             "(presente, não publicada), `retida` (está no inventário `out/theory_seed.json`, mas fora do seed importado e do banco: a etapa "
             "fica **sem** essa ficha), `inexistente` (source_id desconhecido). D3 = toda etapa de tópico (`kind = mixed`) com ≥ 1 ficha "
             "`aprovada` **e** publicada; só assim a trilha pode ser publicada (o banco recusa com PT409 `track_incomplete`).", "",
             f"- Trilhas: {len(report)}; publicáveis pela D3: {sum(t['d3_ok'] for t in report)}",
             f"- Etapas de tópico (mixed): {len(mixed)}; com teoria aprovada e publicada: {sum(s['d3_ok'] for s in mixed)}",
             f"- Referências etapa→ficha: {len(refs_all)}; ausentes: {sum(not r['present'] for r in refs_all)}; por estado: "
             + ", ".join(f"{k} {v}" for k, v in sorted(by_state.items())), "",
             "| Trilha | D3 | Etapas mixed sem teoria aprovada publicada | Referências ausentes |", "|---|---|---|---|"]
    for t in report:
        miss = [str(s["position"]) for s in t["steps"] if not s["d3_ok"]]
        lines.append(f"| `{t['slug']}` | {'ok' if t['d3_ok'] else 'incompleta'} | {', '.join(miss) or '—'} | {t['missing_refs']} |")
    for t in report:
        lines += ["", f"## `{t['slug']}` — {t['title']}", "", "| Etapa | Tipo | D3 | Ficha (source_id) | Estado |", "|---|---|---|---|---|"]
        for s in t["steps"]:
            rows = [(f"`{r['source_id']}`" + ("" if r["present"] else " **AUSENTE**"),
                     r["state"] + (f" ({r['review_state']})" if r["state"] == "publicada" else "")) for r in s["sheets"]] or [("—", "—")]
            for i, (cell, stt) in enumerate(rows):
                first = i == 0
                head = f"{s['position']}. {s['title']}" if first else ""
                lines.append(f"| {head} | {s['kind'] if first else ''} | {('ok' if s['d3_ok'] else 'falta') if first else ''} | {cell} | {stt} |")
    with open(REPORT_MD, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def db_states(cur, ids):
    return {r[0]: (r[1], r[2], r[3]) for r in cur.execute(
        "select source_id, slug, review_state, published from theory_sheets where source_id = any(%s)", (list(ids),))}


def main():
    a = sys.argv[1:]
    sheets_path = a[a.index("--sheets") + 1] if "--sheets" in a else os.path.join(HERE, "out", "theory_seed_recuperado.json")
    tracks_path = a[a.index("--tracks") + 1] if "--tracks" in a else os.path.join(HERE, "trails", "out", "tracks_seed.json")
    apply = "--apply" in a
    if "--translations" in a:
        return apply_translations(os.environ.get("LEARN_DB_URL"), a[a.index("--translations") + 1], apply)
    allow_missing = "--allow-missing-refs" in a
    sheets = load(sheets_path)
    tracks = load(tracks_path)["tracks"]

    errs = validate(sheets, False)
    errs += [f"{s['source_id']}: review_state {s['review_state']} nao importavel" for s in sheets if s.get("review_state") == "aprovada"]
    # slug por source_id: seed final + seed completo (ficha que ainda nao entrou liga sozinha numa reimportacao futura)
    slug_of = {s["source_id"]: s["slug"] for s in sheets}
    full = os.path.join(HERE, "out", "theory_seed.json")
    full = load(full) if os.path.exists(full) else []
    for s in full:
        slug_of.setdefault(s["source_id"], s["slug"])
    ref_ids = {i for t in tracks for st in t["steps"] for i in st.get("sheet_source_ids", [])}
    url = os.environ.get("LEARN_DB_URL")
    if "--report" in a:
        db, source = {}, "seed (`out/theory_seed_recuperado.json` + inventário `out/theory_seed.json`), sem banco"
        if url:
            import psycopg  # noqa: PLC0415
            try:
                with psycopg.connect(url, autocommit=True) as conn:
                    conn.execute("set default_transaction_read_only = on")
                    db, source = db_states(conn.cursor(), ref_ids), "banco (somente leitura) + seed"
            except psycopg.OperationalError as e:
                print("falha ao conectar no banco:", type(e).__name__)
                return 2
        rep = dependency_report(tracks, sheets, full, db)
        write_report(rep, source)
        print(f"relatorio: {os.path.relpath(REPORT_MD, ROOT)} e {os.path.relpath(REPORT_JSON, ROOT)}; trilhas D3 ok "
              f"{sum(t['d3_ok'] for t in rep)}/{len(rep)}; referencias ausentes {len(missing_refs(rep))}")
        return 0
    imported = {s["source_id"] for s in sheets}
    unlinked = sorted({i for t in tracks for st in t["steps"] for i in st.get("sheet_source_ids", []) if i not in imported})
    for t in tracks:
        if t.get("published") or t.get("status") == "publicada":
            errs.append(f"trilha {t['slug']}: seed nao pode vir publicado")
    print(f"fichas: {len(sheets)} ({len({s['subject'] for s in sheets})} materias); trilhas: {len(tracks)}; "
          f"etapas: {sum(len(t['steps']) for t in tracks)}; vinculos ficha->etapa sem ficha importada: {len(unlinked)}")
    print(f"erros de validacao: {len(errs)}")
    print(f"referencias etapa->ficha: {sum(len(st.get('sheet_source_ids', [])) for t in tracks for st in t['steps'])} "
          f"({len(ref_ids)} fichas distintas); ausentes do seed importado: {len(unlinked)} (detalhe: apply_to_db.py --report)")
    for e in errs[:30]:
        print("  -", e)
    if errs:
        return 1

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
        missing = missing_refs(dependency_report(tracks, sheets, full, db_states(cur, ref_ids)))
        if missing:
            print(f"REFERENCIAS A FICHAS AUSENTES: {len(missing)} (a etapa ficaria sem a ficha; nao sao ignoradas em silencio)")
            for slug, pos, r in missing:
                print(f"  - trilha {slug} etapa {pos}: {r['source_id']} ({r['state']})")
            if apply and not allow_missing:
                conn.rollback()
                print("RECUSADO: --apply com referencias ausentes. Importe as fichas ou rode com --allow-missing-refs. Nada foi gravado.")
                return 3
            print("--allow-missing-refs: seguindo; as referencias acima ficam registradas como ausentes." if allow_missing
                  else "DRY-RUN: com --apply isto falharia (exit 3) sem --allow-missing-refs.")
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
                " p_requires_human_review => %s, p_published => null, p_categories => %s, p_translations => %s, p_batch_code => %s)",
                (s["source_id"], s["slug"], s["catalog_node_id"], s["title"], s["body_md"], s.get("kind") or "ficha", s.get("level"),
                 Jsonb(refs(s.get("references"))), s.get("read_minutes"), s.get("order_index") or 0, "seed:" + (s.get("lote") or "?"),
                 s.get("reference_date"), s.get("expires_at"), s["review_state"] if new else None,
                 bool(s.get("requires_human_review")) if new else None, s.get("categories"),
                 Jsonb(s["translations"]) if s.get("translations") else None,
                 ensure_batch(cur, batch_code_of(s)) if batch_code_of(s) else None))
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
                 t.get("version"), t.get("order_index", tracks.index(t) + 1 if new else None),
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
