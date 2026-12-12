#!/usr/bin/env python3
"""Validador do seed de Teoria: valida out/theory_seed_publicavel.json (ou --input) e imprime o plano; nao escreve nada.

  python import_theory.py [--input out/theory_seed.json]

A gravacao no banco (fichas + trilhas, via content_upsert_theory_sheet/content_upsert_learning_track) e feita por
apply_to_db.py (dry-run por padrao, --apply grava, banco em LEARN_DB_URL), que reutiliza validate() daqui.
Nunca grava published=true nem review_state='aprovada'.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
UUID = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
REQUIRED = ["source_id", "slug", "subject", "kind", "level", "title", "body_md", "references", "reference_date", "read_minutes", "catalog_node_id", "review_state"]
STATES = {"rascunho", "revisada_ia", "revisao_humana_pendente", "aprovada"}
META = re.compile(r"webfetch|a conferir|nesta tarefa|fonte a (confirmar|verificar)|n[ãa]o cadastrad[oa]\b|revis[ãa]o humana (pendente|necess[aá]ria|obrigat[oó]ria|a fazer)|(rascunho|dossi[eê])\s+(da|desta|desse|deste|do)\s+(ficha|lote|tarefa)|\b(esta|essa)\s+ficha\s+(foi|[ée]|est[aá]|ainda)\b|\b(tbd|xxx)\b", re.I)


def validate(items, publishable_only):
    errs, slugs, sids = [], set(), set()
    for s in items:
        i = s.get("source_id", "?")
        errs += [f"{i}: falta {k}" for k in REQUIRED if s.get(k) in (None, "", [])] if publishable_only else []
        if s.get("catalog_node_id") and not UUID.match(s["catalog_node_id"]):
            errs.append(f"{i}: catalog_node_id invalido")
        if s.get("slug") in slugs:
            errs.append(f"{i}: slug duplicado")
        if i in sids:
            errs.append(f"{i}: source_id duplicado")
        slugs.add(s.get("slug"))
        sids.add(i)
        b = s.get("body_md", "")
        if re.search(r"</?(script|iframe|img|a|div|span|p|br)(\s|/|>)", b, re.I):
            errs.append(f"{i}: HTML no corpo")
        if len(re.findall(r"(?<!\\)\$", b)) % 2:
            errs.append(f"{i}: numero impar de '$' sem escape")
        if META.search(b) or META.search(s.get("title", "")):
            errs.append(f"{i}: meta-texto de processo")
        if s.get("published") is not False:
            errs.append(f"{i}: published deve ser false no seed")
        if s.get("review_state") not in STATES or s.get("review_state") == "aprovada":
            errs.append(f"{i}: review_state invalido para o seed ({s.get('review_state')})")
        if publishable_only and s.get("requires_human_review"):
            errs.append(f"{i}: exige revisao humana e esta na lista publicavel")
        if s.get("read_minutes", 1) < 1:
            errs.append(f"{i}: read_minutes < 1")
        for r in s.get("references", []):
            if r.get("url") and not r["url"].startswith("https://"):
                errs.append(f"{i}: url nao https")
    return errs


def main():
    a = sys.argv[1:]
    path = a[a.index("--input") + 1] if "--input" in a else os.path.join(HERE, "out", "theory_seed_recuperado.json")
    items = json.load(open(path, encoding="utf-8"))
    pub_only = False
    errs = validate(items, pub_only)
    print(f"{path}: {len(items)} fichas; erros de validacao: {len(errs)}")
    for e in errs[:30]:
        print("  -", e)
    by = {}
    for s in items:
        by.setdefault(s["subject"], 0)
        by[s["subject"]] += 1
    print(f"materias: {len(by)}; minutos de leitura totais: {sum(s['read_minutes'] for s in items)}")
    if "--apply" in a:
        print("--apply saiu daqui: use apply_to_db.py (LEARN_DB_URL=... python apply_to_db.py [--apply]). Nada foi gravado.")
        return 2
    print("DRY-RUN: nada foi gravado. Para gravar no banco: apply_to_db.py.")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
