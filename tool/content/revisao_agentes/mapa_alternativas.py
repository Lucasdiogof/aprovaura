#!/usr/bin/env python3
"""Tabela de correspondência de alternativas: letra no parecer (R1/R2/R3) -> letra final publicada (após embaralhar.aplicar).
Os pareceres ficam INALTERADOS; só se acrescenta o mapa. Grava state/revisao_agentes/mapa_alternativas.jsonl:
  {id, embaralhada, parecer_para_final:[letra_final de cada letra do texto revisado], gabarito_parecer, gabarito_final, original_r1?:{alternativas,gabarito}}
`gabarito_parecer` = gabarito do texto revisado (o que R2/R3 viram, sem embaralhar). `original_r1` só existe quando o R1 alterou o texto das alternativas
(o R1 viu a fila original; R2/R3 viram o texto revisado)."""
import json, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(AQUI, ".."))
sys.path[:0] = [os.path.join(C, "pipeline"), AQUI]
import embaralhar, revisao_agentes as ra
L = "ABCDE"
RESIDUAIS = {"L2-humanas_ex-033"}


def calcular():
    fila = ra._fila_idx(); r1 = ra.lido("r1"); out = []
    promo = {q["id"]: q for q in json.load(open(os.path.join(ra.ST, "promocao.json"), encoding="utf-8"))["itens"]}
    for a in ra.jl(os.path.join(ra.ST, "aprovadas.jsonl")):
        i = a["id"]
        if i not in promo and i not in RESIDUAIS: continue  # RESIDUAIS: promovidas depois, na conciliacao (lote r006)
        e = embaralhar.aplicar({"id": i, "alternativas": a["alternativas"], "gabarito": a["gabarito"], "explicacao": a["explicacao"]})
        if i in promo: assert e["alternativas"] == promo[i]["alternativas"] and e["gabarito"] == promo[i]["gabarito"], i
        n = len(a["alternativas"]); perm = e.get("ordem_original") or list(range(n))
        m = {"id": i, "embaralhada": bool(e.get("embaralhada")), "parecer_para_final": [L[perm.index(j)] for j in range(n)],
             "gabarito_parecer": L[a["gabarito"]], "gabarito_final": L[e["gabarito"]]}
        assert m["parecer_para_final"][a["gabarito"]] == m["gabarito_final"]
        f = fila[i]; ca = (r1[i].get("correcao") or {}).get("alternativas")
        if ca is not None and ca != f["alternativas"]:
            m["original_r1"] = {"alternativas": f["alternativas"], "gabarito": L[f["gabarito"]]}
        out.append(m)
    return out


def sql_registro():
    """SQL idempotente que grava o mapa em content_review_registry.mapa_alternativas (pareceres intactos)."""
    NL = chr(10); lit = lambda x: "'" + x.replace("'", "''") + "'"
    rows = [f"({lit(m['id'])}, {lit(json.dumps({k: v for k, v in m.items() if k != 'id'}, ensure_ascii=False))}::jsonb)" for m in calcular()]
    return NL.join(["begin;", "update content_review_registry g set mapa_alternativas = v.m from (values", ("," + NL).join(rows), ") as v(k, m) where g.source_key = v.k;", "commit;",
                    "select json_build_object('com_mapa', (select count(*) from content_review_registry where mapa_alternativas is not null)) j;", ""])


if __name__ == "__main__":
    if sys.argv[1:] == ["sql"]: print(sql_registro()); sys.exit()
    m = calcular(); ra.wjl(os.path.join(ra.ST, "mapa_alternativas.jsonl"), m)
    print(len(m), "itens;", sum(x["embaralhada"] for x in m), "embaralhadas;", sum("original_r1" in x for x in m), "com alternativas alteradas pelo R1")
