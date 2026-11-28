#!/usr/bin/env python3
"""Encerra formalmente a recuperação das rejeitadas ATUAIS restantes de um lote (sem apagar histórico, motivos ou revisões).
  python encerrar_recuperacao.py <lote> [--gravar]
Marca q['recuperacao']={'encerrada':True,'motivo':...}. Ficam de fora: verificacao_fontes/outro (dependem de evidência documental) e itens já marcados."""
import collections, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orquestrador as O
sys.path.insert(0, os.path.join(O.CONTENT, "pipeline")); import run, canonica

MOT = (("resolucao_independente", "divergencia_cega"), ("revisao_pedagogica:rejeitar", "rejeitar_parecer"), ("verificacao_fontes", "fontes"), ("validacao_estrutural", "estrutural"), ("revisao_pedagogica", "ajustar"))


def motivo(q):
    m = " ".join(q.get("motivos") or []).lower()
    return next((g for k, g in MOT if k in m), "outro")


def main(lote, gravar):
    rows = canonica.carregar(); filhos = {q["reparo_de"] for q in rows.values() if q.get("reparo_de") in rows}; est = run.load(lote); c = collections.Counter()
    for q in rows.values():
        if q["_lote"] != lote or not q.get("enunciado") or q["id"] in filhos or q["estado"] != "rejeitada" or q.get("recuperacao"): continue
        g = motivo(q)
        if g in ("fontes", "outro"): continue
        c[g] += 1
        if gravar: est[q["id"]]["recuperacao"] = {"encerrada": True, "motivo": f"recuperação encerrada em {run.HOJE} por priorização (conteúdo novo por famílias certificadas rende mais por token); último motivo de rejeição: {g}; histórico preservado; reabrir só por decisão explícita", "em": run.HOJE}
    if gravar: run.save(lote, est)
    print(lote, dict(c), "gravado" if gravar else "simulação")


if __name__ == "__main__":
    main(sys.argv[1], "--gravar" in sys.argv)
