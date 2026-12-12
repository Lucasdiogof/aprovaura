"""Teste do lote aditivo: ficha inedita entra no seed recuperado sem tocar no inventario original.
Uso: python test_nova_ficha.py   (usa so uma pasta temporaria; nao escreve em out/)."""
import copy, hashlib, json, os, sys, tempfile
import build_recovered_seed as B
import validate_rec as V

BODY = """## Ideia central

EXEMPLO DE TESTE: uma teoria inédita de laboratório, sem valor educacional, usada só para provar o fluxo de lote aditivo.

## Explicação

A área de um quadrado de lado $l$ é $l^2$. Dobrando o lado, a área quadruplica, porque $(2l)^2 = 4l^2$.

## Exemplo resolvido

Se $l = 3$, a área vale $3^2 = 9$.

## Erros comuns

- Confundir perímetro com área.

## Em resumo

- Área do quadrado: $l^2$.
"""


def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()


def rec(sid, slug, node, subject, lote="R6"):
    return {"schema": "rec/1", "lote": lote, "source_id": sid, "acao": "nova", "motivo": "teste do lote aditivo",
            "ficha": {"slug": slug, "subject": subject, "title": "Teste de teoria inédita", "kind": "ficha", "level": "intermediario",
                      "categories": ["enem"], "catalog_node_id": node, "body_md_arquivo": sid + ".md",
                      "references": [{"source": "Fonte de teste", "citation": "Documento de teste", "url": "https://example.org/t",
                                      "verificacao": {"data": "2026-12-10", "situacao": "verificada", "metodo": "teste", "nota": "n/a"}}]},
            "procedencia": {"origem": "nova", "fundidas": [], "etapa": "ia_rodada_1", "autor": "teste"},
            "revisao": {"estado": "rascunho", "humana": False, "humana_por": None, "humana_em": None, "pendencias": ["revisao humana"]},
            "log": [{"data": "2026-12-10", "etapa": "ia_rodada_1", "evento": "criada no teste"}]}


def write(d, r):
    json.dump(r, open(os.path.join(d, r["source_id"] + ".json"), "w", encoding="utf-8"), ensure_ascii=False)
    open(os.path.join(d, r["source_id"] + ".md"), "w", encoding="utf-8").write(BODY)


def erros(d):
    V.NOVA_ARQ.clear(); recs = V.load_lote(d)
    return V.check(recs, V.base_seed())[0]


def main():
    cat = V.catalogo(); node = next(n for n in cat.values() if n["subject"] == "matematica")
    orig = [os.path.join(B.L, "out", f) for f in ("theory_seed.json", "theory_seed_final.json")]
    antes = [sha(p) for p in orig]
    base_n = len(B.build()[0])
    with tempfile.TemporaryDirectory() as t:
        d = os.path.join(t, "R6"); os.makedirs(d)
        ok = rec("TESTE-NOVA-001", "teste-nova-ficha-inedita", node["id"], "matematica"); write(d, ok)
        assert erros(d) == [], erros(d)
        items, *_ = B.build([d]); items2, *_ = B.build([d])
        assert len(items) == base_n + 1, (len(items), base_n)
        n = next(x for x in items if x["source_id"] == "TESTE-NOVA-001")
        assert n["slug"] == "teste-nova-ficha-inedita" and n["catalog_node_id"] == node["id"] and n["review_state"] == "rascunho"
        assert n["published"] is False and n["requires_human_review"] is True and "$l^2$" in n["body_md"] and n["word_count"] > 0
        assert json.dumps(items) == json.dumps(items2), "build nao idempotente"
        assert len({x["slug"] for x in items}) == len(items)
        # casos de recusa
        seed_ids = [s for s in V.base_seed()][:1]; seed_slug = next(iter(V.base_seed().values()))["slug"]
        for nome, mut, trecho in (
            ("id existente", lambda r: r.update(source_id=seed_ids[0]), "reutiliza source_id"),
            ("slug do seed", lambda r: r["ficha"].update(slug=seed_slug), "slug duplicado"),
            ("no inexistente", lambda r: r["ficha"].update(catalog_node_id="00000000-0000-0000-0000-000000000000"), "inexistente no catalogo"),
            ("materia errada", lambda r: r["ficha"].update(subject="fisica"), "difere da do no"),
            ("sem referencias", lambda r: r["ficha"].update(references=[]), "sem referencias"),
            ("estado aprovada", lambda r: r["revisao"].update(estado="aprovada"), "revisao.estado invalido"),
            ("lote reservado", lambda r: r.update(lote="R4"), "lote proprio"),
            ("slug invalido", lambda r: r["ficha"].update(slug="Slug Ruim"), "slug invalido")):
            d2 = os.path.join(t, "x"); os.makedirs(d2, exist_ok=True)
            for f in os.listdir(d2): os.remove(os.path.join(d2, f))
            r = copy.deepcopy(ok); mut(r)
            if nome == "id existente": r["ficha"]["body_md_arquivo"] = "TESTE-NOVA-001.md"
            json.dump(r, open(os.path.join(d2, "a.json"), "w", encoding="utf-8"), ensure_ascii=False)
            open(os.path.join(d2, "TESTE-NOVA-001.md"), "w", encoding="utf-8").write(BODY)
            assert any(trecho in e for e in erros(d2)), (nome, erros(d2))
        # mesmo source_id novo em dois arquivos; slug repetido entre duas novas
        d3 = os.path.join(t, "dup"); os.makedirs(d3)
        a = copy.deepcopy(ok); b = copy.deepcopy(ok)
        for nome_arq, r in (("a", a), ("b", b)):
            json.dump(r, open(os.path.join(d3, nome_arq + ".json"), "w", encoding="utf-8"), ensure_ascii=False)
        open(os.path.join(d3, "TESTE-NOVA-001.md"), "w", encoding="utf-8").write(BODY)
        assert any("mais de um arquivo" in e for e in erros(d3)), erros(d3)
    assert [sha(p) for p in orig] == antes, "inventario original foi alterado"
    print("ok - lote aditivo: ficha inedita entra no seed; 8 recusas; idempotente; inventario original intacto")


if __name__ == "__main__":
    main()
