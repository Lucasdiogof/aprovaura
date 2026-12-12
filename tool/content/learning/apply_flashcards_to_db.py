#!/usr/bin/env python3
"""Importa seeds 1.1.0 (flashcards e traducoes independentes), sem publicar.
Sempre valide o envelope original com batch_to_seed.py antes de importar.
Sem FC_LOCAL_DB_URL = validação local. Com URL local = transação revertida por
padrão. --apply --confirm-disposable permite COMMIT apenas em ambiente local.
"""
import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
CONTRACT = HERE / "contratos"


def read_json(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def canonical(obj):
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def validators():
    from jsonschema import Draft202012Validator
    from referencing import Registry, Resource

    schemas = [read_json(CONTRACT / f"schema_{name}.json")
               for name in ("flashcard", "traducao", "referencia")]
    registry = Registry().with_resources([(s["$id"], Resource.from_contents(s)) for s in schemas])
    return tuple(Draft202012Validator(s, registry=registry) for s in schemas[:2])


def check(validator, record, label):
    errors = list(validator.iter_errors(record))
    if errors:
        field = ".".join(str(p) for p in errors[0].absolute_path)
        raise ValueError(f"{label}, campo {field}: contrato invalido")


def validate_text(record, label):
    for field in ("front_md", "back_md"):
        if not isinstance(record.get(field), str) or not record[field].strip():
            raise ValueError(f"{label}: {field} ausente/vazio")


def load_seed(path):
    card_validator, _ = validators()
    seed = read_json(path)
    if not isinstance(seed, dict) or seed.get("contract_version") != "1.1.0":
        raise ValueError("contract_version deve ser 1.1.0")
    records = seed.get("flashcards")
    if not isinstance(records, list):
        raise ValueError("flashcards deve ser lista")
    seen = set()
    for i, record in enumerate(records):
        if not isinstance(record, dict):
            raise ValueError(f"registro {i}: formato invalido")
        candidate = {"record_type": "flashcard", **record}
        check(card_validator, candidate, f"registro {i}")
        validate_text(candidate, f"registro {i}")
        card_id = candidate["id"]
        if card_id in seen:
            raise ValueError(f"registro {i}: ID duplicado")
        seen.add(card_id)
        if not card_id.startswith(f"FC-{candidate['subject']}-{candidate['catalog_node_id'][:8]}-"):
            raise ValueError(f"registro {i}: ID nao corresponde ao no/materia")
        for locale, translation in candidate.get("translations", {}).items():
            validate_text(translation, f"registro {i}, traducao {locale}")
    return sorted(records, key=lambda r: r["id"])


def load_translations(path):
    _, validator = validators()
    seed = read_json(path)
    if not isinstance(seed, dict) or not isinstance(seed.get("traducoes"), list):
        raise ValueError("traducoes deve ser lista (traducoes_fora_do_lote.json)")
    if seed.get("contract_version", "1.1.0") != "1.1.0":
        raise ValueError("contract_version deve ser 1.1.0")
    seen, selected, skipped = set(), [], 0
    for i, record in enumerate(seed["traducoes"]):
        if not isinstance(record, dict):
            raise ValueError(f"traducao {i}: formato invalido")
        if record.get("target_type") in ("ficha", "trilha", "etapa"):
            skipped += 1
            continue  # outra frente, explicitamente contabilizada
        candidate = {"record_type": "traducao", **record}
        check(validator, candidate, f"traducao {i}")
        if candidate["target_type"] != "flashcard" or not re.fullmatch(
                r"FC-[a-z0-9_]+-[0-9a-f]{8}-[0-9]{4}", candidate["target_id"]):
            raise ValueError(f"traducao {i}: alvo invalido")
        validate_text(candidate, f"traducao {i}")
        if any(k in candidate for k in ("title", "body_md", "description", "objectives", "objective")):
            raise ValueError(f"traducao {i}: campos de outro tipo")
        key = (candidate["target_id"], candidate["locale"])
        if key in seen:
            raise ValueError(f"traducao {i}: alvo/idioma duplicado")
        seen.add(key)
        selected.append(candidate)
    return sorted(selected, key=lambda r: (r["target_id"], r["locale"])), skipped


def local_db_info(url):
    from psycopg.conninfo import conninfo_to_dict
    info = conninfo_to_dict(url)
    if info.get("host") not in ("localhost", "127.0.0.1", "::1") or any(
        key in info for key in ("hostaddr", "service", "servicefile")
    ) or os.getenv("PGHOSTADDR") or os.getenv("PGSERVICE"):
        raise ValueError("somente PostgreSQL descartavel local com host explicito")
    return info


def run(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("seed", nargs="?")
    ap.add_argument("--translations", help="traducoes_fora_do_lote.json")
    ap.add_argument("--batch-id", help="ID estável do lote; obrigatório para --apply")
    ap.add_argument("--report", type=Path)
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--confirm-disposable", action="store_true")
    args = ap.parse_args(argv)
    if not args.seed and not args.translations:
        ap.error("informe seed e/ou --translations")
    report = {"contract_version": "1.1.0", "status": "invalid", "applied": False}

    def finish(code):
        if args.report:
            args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
        print(json.dumps(report, ensure_ascii=False))
        return code

    try:
        cards = load_seed(args.seed) if args.seed else []
        translations, skipped = load_translations(args.translations) if args.translations else ([], 0)
        embedded = {(r["id"], loc) for r in cards for loc in r.get("translations", {})}
        if any((r["target_id"], r["locale"]) in embedded for r in translations):
            raise ValueError("traducao duplicada entre seed e arquivo independente")
    except (ValueError, OSError) as e:
        report["error"] = str(e) if isinstance(e, ValueError) else type(e).__name__
        return finish(1)
    digest = hashlib.sha256(canonical({"cards": cards, "translations": translations})).hexdigest()
    batch_id = args.batch_id or f"fc-{digest[:32]}"
    if not re.fullmatch(r"[A-Za-z0-9_.-]{1,160}", batch_id):
        report["error"] = "batch_id invalido"
        return finish(1)
    report.update(batch_id=batch_id, digest=digest, cards=len(cards),
                  translations=len(translations), skipped_other_targets=skipped,
                  card_ids=[r["id"] for r in cards],
                  translation_targets=[f"{r['target_id']}:{r['locale']}" for r in translations])
    url = os.getenv("FC_LOCAL_DB_URL")
    if args.apply and (not url or not args.confirm_disposable or not args.batch_id):
        report["error"] = "--apply exige FC_LOCAL_DB_URL, --confirm-disposable e --batch-id"
        return finish(2)
    if not url:
        report["status"] = "contract_only"
        return finish(0)
    import psycopg
    from psycopg.types.json import Jsonb
    try:
        local_db_info(url)
        with psycopg.connect(url, autocommit=False) as conn:
            counts = Counter()
            # Serialize batches (plus per-card locks in SQL), stable order.
            conn.execute("select pg_advisory_xact_lock(hashtextextended('flashcard_import_batch_global',0))")
            for record in cards:
                result = conn.execute("select public.content_upsert_flashcard(%s)", (Jsonb(record),)).fetchone()[0]
                counts[f"card_{result}"] += 1
            for record in translations:
                result = conn.execute("select public.content_upsert_flashcard_translation(%s)", (Jsonb(record),)).fetchone()[0]
                counts[f"translation_{result}"] += 1
            batch = conn.execute("select public.content_register_flashcard_batch(%s,%s,%s)",
                                 (batch_id, digest, Jsonb(dict(counts)))).fetchone()[0]
            report.update(counts=dict(counts), batch=batch)
            if args.apply:
                conn.commit()
                report.update(status="committed_local", applied=True)
            else:
                conn.rollback()
                report["status"] = "rolled_back"
        return finish(0)
    except Exception as e:
        # No DSN, Markdown, credentials or DB error details in logs.
        report.update(status="failed_rolled_back", error=type(e).__name__,
                      sqlstate=getattr(e, "sqlstate", None))
        return finish(3)


if __name__ == "__main__":
    raise SystemExit(run())
