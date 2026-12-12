#!/usr/bin/env python3
"""Aplica as recuperacoes (recuperacao/R*/<source_id>.json + .md) sobre o seed e gera um seed novo, sem tocar nos existentes.

  python build_recovered_seed.py [--check]     # --check: valida e compara com a saida atual, sem escrever

Entrada: out/theory_seed.json (260) com out/theory_seed_final.json por cima (mesma base do validate_rec.py).
Saida:   out/theory_seed_recuperado.json  (seed completo: aposentadas removidas, recuperadas substituidas)
         out/rec_aposentadas.json         (source_id aposentado -> alvo, para redirecionar etapas de trilha)
Idempotente: mesma entrada -> mesmos bytes (sem data do relogio; datas vem dos arquivos de recuperacao).
Preserva source_id e slug das fichas que continuam; so muda o que o arquivo de recuperacao declara.
Validacao: validate_rec.check (bloqueia em erro) e import_theory.validate (modo validacao, nao grava nada).
Nunca grava review_state='aprovada' nem published=true: toda ficha recuperada sai com requires_human_review=true.
"""
import copy
import datetime as dt
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(HERE)
sys.path.insert(0, L)
sys.path.insert(0, HERE)
from build_theory_seed import plain_words  # noqa: E402
from import_theory import validate  # noqa: E402
from validate_rec import APOSENTA, NOVA_ARQ, base_seed, catalogo, check, load_lote  # noqa: E402

OUT = os.path.join(L, "out", "theory_seed_recuperado.json")
OUT_AP = os.path.join(L, "out", "rec_aposentadas.json")
CAMPOS = ("title", "kind", "level", "categories", "catalog_node_id", "node_title", "topic_key", "expires_at", "expiry_policy")


def aplicar(base, r):
    x = copy.deepcopy(base)
    f = r["ficha"]
    for k in CAMPOS:
        if k in f: x[k] = f[k]
    x["body_md"] = r["_body"]
    x["references"] = f["references"]
    datas = [v["data"] for v in (y.get("verificacao") or {} for y in f["references"]) if v.get("situacao") in ("verificada", "parcial")]
    if datas:
        x["reference_date"], x["reference_date_assumed"] = max(datas), False
        if x.get("expires_at"):  # normativa: vigencia de 365 dias a partir da ultima conferencia
            x["expires_at"] = (dt.date.fromisoformat(max(datas)) + dt.timedelta(days=365)).isoformat()
    x["word_count"] = plain_words(r["_body"])
    x["read_minutes"] = max(1, math.ceil(x["word_count"] / 200))
    x["only_weak_references"] = not datas
    rv = r["revisao"]
    x["review_state"] = rv["estado"]
    x["requires_human_review"] = True
    x["publishability"] = "revisao_humana_pendente"
    x["publishability_reasons"] = [f"recuperacao {r['lote']}: {p}" for p in rv.get("pendencias", [])]
    x["published"] = False
    rev = x.get("review") or {}
    rev.update(reviewed_by_human=False, human_reviewed_at=None)
    x["review"] = rev
    x["recovery"] = {"lote": r["lote"], "acao": r["acao"], "arquivo": r["_arquivo"], "procedencia": r["procedencia"],
                     "revisao": rv, "supersedes": r["procedencia"].get("fundidas", [])}
    return x


def base_nova(r, cat):
    """Registro-base de uma ficha inedita (mesmos campos do seed); aplicar() sobrepoe titulo, corpo e referencias."""
    f = r["ficha"]; nd = cat[f["catalog_node_id"]]
    return {"source_id": r["source_id"], "slug": f["slug"], "subject": f["subject"], "kind": f["kind"], "level": f["level"],
            "level_assumed": False, "title": f["title"], "body_md": "", "locale": "pt-BR", "categories": f["categories"], "references": [],
            "reference_date": None, "reference_date_assumed": False, "expires_at": f.get("expires_at"), "expiry_policy": f.get("expiry_policy"),
            "read_minutes": 1, "word_count": 0, "catalog_node_id": f["catalog_node_id"], "node_title": f.get("node_title") or nd["title"],
            "node_kind": "folha", "node_is_root": nd.get("parent_id") is None, "node_children": 0, "node_match": "ficha nova (lote aditivo)",
            "topic_key": f.get("topic_key"), "lote": r["lote"], "published": False, "review_state": "rascunho",
            "requires_human_review": True, "publishability": "revisao_humana_pendente", "publishability_reasons": [], "review": {}}


def build(extra_dirs=()):
    seed = base_seed()
    NOVA_ARQ.clear()
    recs = {}
    # R5 (estrutura) primeiro: as rodadas seguintes partem da versão do R5 e prevalecem
    for d in sorted(os.listdir(HERE), key=lambda x: (x != "R5", x)):
        if d.startswith("R") and os.path.isdir(os.path.join(HERE, d)):
            recs.update(load_lote(os.path.join(HERE, d)))
    for d in extra_dirs: recs.update(load_lote(d))
    E, W = check(recs, seed)
    if E:
        print(f"validate_rec: {len(E)} erros; nada foi escrito")
        for e in E[:40]: print("  ERRO", e)
        sys.exit(1)
    apos = sorted(({"source_id": s, "alvo": r["alvo"], "lote": r["lote"], "acao": r["acao"], "motivo": r["motivo"]}
                   for s, r in recs.items() if r["acao"] in APOSENTA), key=lambda a: a["source_id"])
    fora = {a["source_id"] for a in apos}
    order = [x["source_id"] for x in json.load(open(os.path.join(L, "out", "theory_seed.json"), encoding="utf-8"))]
    items = [aplicar(seed[s], recs[s]) if s in recs and recs[s].get("ficha") else seed[s] for s in order if s not in fora]
    cat = catalogo()
    novas = sorted(s_ for s_, r in recs.items() if r["acao"] == "nova")
    items += [aplicar(base_nova(recs[s_], cat), recs[s_]) for s_ in novas]
    assert len(items) == len(order) - len(fora) + len(novas) and len({x["source_id"] for x in items}) == len(items)
    assert len({x["slug"] for x in items}) == len(items), "slug duplicado no seed recuperado"
    assert not any(x.get("review_state") == "aprovada" or x.get("published") for x in items)
    errs = validate(items, False)
    return items, apos, E, W, errs, recs


def main():
    items, apos, _, W, errs, recs = build()
    novo = json.dumps(items, ensure_ascii=False, indent=1) + "\n"
    novo_ap = json.dumps(apos, ensure_ascii=False, indent=1) + "\n"
    rec_ids = [s for s, r in recs.items() if r.get("ficha")]
    print(f"recuperacoes: {len(recs)} ({len(rec_ids)} com conteudo, {len(apos)} aposentadas); seed recuperado: {len(items)} fichas")
    print(f"avisos validate_rec: {len(W)}; import_theory.validate (modo validacao): {len(errs)} erros")
    for e in errs[:30]: print("  -", e)
    if errs: return 1
    if "--check" in sys.argv:
        atual = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        print("saida atual", "IGUAL" if atual == novo else "DIFERENTE", "(--check nao escreve)")
        return 0 if atual == novo else 1
    for p, t in ((OUT, novo), (OUT_AP, novo_ap)):
        with open(p, "w", encoding="utf-8", newline="\n") as f:
            f.write(t)
    print("escrito:", os.path.relpath(OUT, L), os.path.relpath(OUT_AP, L))
    return 0


if __name__ == "__main__":
    sys.exit(main())
