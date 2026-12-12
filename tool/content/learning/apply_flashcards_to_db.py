#!/usr/bin/env python3
"""Importa flashcards_seed.json 1.1.0 validado pelo batch_to_seed.
Dry-run sem banco por padrao; com FC_LOCAL_DB_URL roda e faz rollback.
--apply exige banco local e confirmacao explicita. Nunca publica.
Dependencias: jsonschema; psycopg apenas quando conectado.
"""
import argparse
import json
import os
from pathlib import Path
from collections import Counter

HERE = Path(__file__).resolve().parent


def load_seed(path):
    from jsonschema import Draft202012Validator, RefResolver

    with open(path, encoding="utf-8") as f:
        seed = json.load(f)
    if not isinstance(seed, dict) or seed.get("contract_version") != "1.1.0":
        raise ValueError("contract_version deve ser 1.1.0")
    records = seed.get("flashcards")
    if not isinstance(records, list):
        raise ValueError("flashcards deve ser lista")
    schemas = HERE / "contratos"
    schema = json.loads((schemas / "schema_flashcard.json").read_text(encoding="utf-8"))
    ref = json.loads((schemas / "schema_referencia.json").read_text(encoding="utf-8"))
    resolver = RefResolver.from_schema(schema, store={
        "https://aprovaura.app/contratos/learning/1/schema_referencia.json": ref,
        "schema_referencia.json": ref,
    })
    validator = Draft202012Validator(schema, resolver=resolver)
    seen = set()
    for i, record in enumerate(records):
        if not isinstance(record, dict):
            raise ValueError(f"registro {i}: formato invalido")
        candidate = {"record_type": "flashcard", **record}
        for error in validator.iter_errors(candidate):
            field = ".".join(str(p) for p in error.absolute_path)
            raise ValueError(f"registro {i}, campo {field}: contrato invalido")
        card_id = candidate["id"]
        if card_id in seen:
            raise ValueError(f"registro {i}: ID duplicado")
        seen.add(card_id)
        prefix = f"FC-{candidate['subject']}-{candidate['catalog_node_id'][:8]}-"
        if not card_id.startswith(prefix):
            raise ValueError(f"registro {i}: ID nao corresponde ao no/materia")
    return sorted(records, key=lambda r: r["id"])


def run(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("seed")
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--confirm-disposable", action="store_true")
    args = ap.parse_args(argv)
    try:
        records = load_seed(args.seed)
    except (ValueError, OSError) as e:
        print("RECUSADO:", str(e) if isinstance(e, ValueError) else type(e).__name__)
        return 1
    print(f"Flashcards validados: {len(records)}")
    url = os.getenv("FC_LOCAL_DB_URL")
    if args.apply and (not url or not args.confirm_disposable):
        print("RECUSADO: --apply exige FC_LOCAL_DB_URL e --confirm-disposable.")
        return 2
    if not url:
        print("Dry-run de contrato; nenhum banco acessado.")
        return 0
    import psycopg
    from psycopg.conninfo import conninfo_to_dict
    from psycopg.types.json import Jsonb
    try:
        info = conninfo_to_dict(url)
        # Fail closed: no remote endpoints, service aliases, hostaddr overrides,
        # or implicit libpq environment-based hosts.
        if info.get("host") not in ("localhost", "127.0.0.1", "::1") or any(
            key in info for key in ("hostaddr", "service", "servicefile")
        ) or os.getenv("PGHOSTADDR") or os.getenv("PGSERVICE"):
            print("RECUSADO: somente PostgreSQL descartavel local com host explicito.")
            return 2
        with psycopg.connect(url, autocommit=False) as conn:
            counts = Counter()
            for record in records:
                status = conn.execute(
                    "select public.content_upsert_flashcard(%s)", (Jsonb(record),)
                ).fetchone()[0]
                counts[status] += 1
            if args.apply:
                conn.commit()
            else:
                conn.rollback()
            print(dict(counts), "COMMIT local" if args.apply else "ROLLBACK")
        return 0
    except Exception as e:
        # No URL, credentials, card body or server error detail in logs.
        print("Falha de importacao; transacao revertida:", type(e).__name__)
        return 3


if __name__ == "__main__":
    raise SystemExit(run())
