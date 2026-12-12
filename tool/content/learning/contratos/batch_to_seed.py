#!/usr/bin/env python3
"""Converte lote(s) VALIDADO(S) (sem erros) nos seeds que o importador existente ja consome. Deterministico: ordenacao estavel,
chaves ordenadas, sem timestamps; rodar duas vezes gera arquivos byte-a-byte identicos. Nunca toca em banco nem altera entradas.

  python batch_to_seed.py <arquivo|pasta>... --saida DIR [mesmas opcoes de validate_batch.py]

Saidas em DIR (sempre as 6, mesmo vazias, para nao deixar sobra de execucao anterior):
  fichas_seed.json              lista no formato de out/theory_seed_recuperado.json, com translations {en,es:{title,body_md}} embutidas
                                -> python apply_to_db.py --sheets DIR/fichas_seed.json --tracks DIR/tracks_seed.json   (dry-run por padrao)
  tracks_seed.json              {"tracks":[...]} no formato de trails/out/tracks_seed.json (traducoes de trilha e etapa embutidas)
  tracks_extensao_sem_destino.json  (legado, sempre vazio) trilhas flashcards/error_review agora vao em tracks_seed.json
  flashcards_seed.json          validado, marcado SEM DESTINO DE BANCO (nao existem tabelas de flashcards)
  traducoes_fora_do_lote.json   traducoes cuja fonte so existe no conteudo existente (importar com apply_to_db.py --translations)
  manifest.json                 contagens e sha256 das demais saidas
Idempotencia: ficha por source_id, trilha por slug, etapa por posicao (upsert do importador, que ja nao regrava linha identica).
"""
import hashlib
import json
import os
import sys

import validate_batch as vb

HERE = os.path.dirname(os.path.abspath(__file__))
FICHA_DROP = {"record_type", "version", "reviewed_by_human", "human_reviewed_at"}
FLASH_DROP = {"record_type"}
STEP_KEYS = ("position", "kind", "title", "objective", "node_ids", "sheet_source_ids", "practice_target", "practice_difficulty", "est_minutes", "prerequisite_positions", "config")


def dump(obj):
    return json.dumps(obj, ensure_ascii=False, indent=1, sort_keys=True) + "\n"


def converte(c):
    por = {"ficha": {}, "trilha": {}, "flashcard": {}, "traducao": []}
    for _, _, r, _, _ in c.ok:
        if r["record_type"] == "traducao":
            por["traducao"].append(r)
        else:
            por[r["record_type"]][r.get({"ficha": "source_id", "trilha": "slug", "flashcard": "id"}[r["record_type"]])] = r
    lotes = {r[4] for r in c.recs}
    fichas = {}
    for sid, r in por["ficha"].items():
        d = {k: v for k, v in r.items() if k not in FICHA_DROP}
        d.update(lote=sorted(lotes)[0] if len(lotes) == 1 else next(b for _, _, rr, _, b in c.recs if rr is r), published=False)
        fichas[sid] = d
    tracks, ext = {}, {}
    for slug, r in por["trilha"].items():
        steps = []
        for s in sorted(r["steps"], key=lambda x: x["position"]):
            d = {k: s[k] for k in STEP_KEYS if k in s}
            d["sheet_source_ids"] = sorted(set(s.get("sheet_source_ids", [])) | set(s.get("sheet_ids", [])), key=(s.get("sheet_source_ids", []) + s.get("sheet_ids", [])).index)
            steps.append(d)
        t = {k: v for k, v in r.items() if k not in ("record_type", "reviewed_by_human", "steps")}
        t.update(steps=steps, translations={}, published=False)
        tracks[slug] = t  # flashcards/error_review: o banco os aceita desde 20270112000300 (kind check); ext fica vazio
    fl, fora = {}, []
    for fid, r in por["flashcard"].items():
        fl[fid] = {k: v for k, v in r.items() if k not in FLASH_DROP}
    for t in sorted(por["traducao"], key=lambda x: (x["target_type"], x["target_id"], x["locale"])):
        tt, tid, lo = t["target_type"], t["target_id"], t["locale"]
        if tt == "ficha" and tid in fichas:
            fichas[tid].setdefault("translations", {})[lo] = {"title": t["title"], "body_md": t["body_md"], "source_version": t["source_version"]}
        elif tt == "flashcard" and tid in fl:
            fl[tid].setdefault("translations", {})[lo] = {k: t[k] for k in ("front_md", "back_md", "hint_md") if k in t}
        elif tt in ("trilha", "etapa") and tid.partition("#")[0] in {**tracks, **ext}:
            slug, _, pos = tid.partition("#")
            tr = {**tracks, **ext}[slug]["translations"].setdefault(lo, {})
            if tt == "trilha":
                tr.update({k: t[k] for k in ("title", "description", "objectives")})
            else:
                tr.setdefault("steps", {})[pos] = {"title": t["title"], "objective": t["objective"]}
        else:
            fora.append({k: v for k, v in t.items() if k != "record_type"})
    return fichas, tracks, ext, fl, fora, sorted(lotes)


def main(argv=None):
    ap = vb.parser()
    ap.add_argument("--saida", required=True)
    a = ap.parse_args(argv)
    a.relatorio_dir = "-"
    try:
        c = vb.executar(a)
    except SystemExit as e:
        print(e)
        return 2
    erros = [p for p in c.problemas if p["severidade"] == "erro"]
    if erros:
        for p in erros[:30]:
            print(f"[erro] {p['arquivo']} :: {p['registro']} {p['campo']} {p['codigo']} - {p['motivo']}")
        print(f"RECUSADO: {len(erros)} erro(s) de validacao; nada foi gerado.")
        return 1
    fichas, tracks, ext, fl, fora, lotes = converte(c)
    lista = [fichas[k] for k in sorted(fichas)]
    from import_theory import validate  # noqa: PLC0415 - o mesmo validador que o importador usa
    ie = validate(lista, False)
    if ie:
        print("RECUSADO pelo validador do importador:", *ie[:10], sep="\n  ")
        return 1
    saidas = {
        "fichas_seed.json": lista,
        "tracks_seed.json": {"version": 1, "generated_for": "batch_to_seed " + ",".join(lotes), "tracks": [tracks[k] for k in sorted(tracks)]},
        "tracks_extensao_sem_destino.json": {"destino_banco": "SEM DESTINO: kind flashcards/error_review (contrato 1.1) e recusado pelo check atual de learning_track_steps.kind; nao importar",
                                             "tracks": [ext[k] for k in sorted(ext)]},
        "flashcards_seed.json": {"destino_banco": "importar com: python apply_flashcards_to_db.py <este arquivo> --batch-id ID [--apply --confirm-disposable]", "contract_version": "1.1.0",
                                 "flashcards": [fl[k] for k in sorted(fl)]},
        "traducoes_fora_do_lote.json": {"destino_banco": "importar com: python apply_to_db.py --translations <este arquivo> [--apply] (content_upsert_theory_translation; so fichas ja no banco)", "traducoes": fora},
    }
    os.makedirs(a.saida, exist_ok=True)
    man = {"lotes": lotes, "contagens": {"fichas": len(lista), "trilhas": len(tracks), "trilhas_extensao": len(ext), "flashcards": len(fl), "traducoes_fora_do_lote": len(fora)},
           "sha256": {}}
    for n, obj in saidas.items():
        txt = dump(obj)
        man["sha256"][n] = hashlib.sha256(txt.encode("utf-8")).hexdigest()
        with open(os.path.join(a.saida, n), "w", encoding="utf-8", newline="\n") as f:
            f.write(txt)
    with open(os.path.join(a.saida, "manifest.json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(dump(man))
    print(f"OK: {man['contagens']} em {a.saida}. Importar (dry-run): python apply_to_db.py --sheets {os.path.join(a.saida, 'fichas_seed.json')} --tracks {os.path.join(a.saida, 'tracks_seed.json')}")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
