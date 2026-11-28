#!/usr/bin/env python3
"""Preenche `origem` ausente (rejeição estrutural campo_ausente:origem) herdando-a da questão original (`reparo_de`; fallback `autoral`) e reabre as válidas.
  python corrigir_origem.py <lote>      (backup automático em versoes/ pelo `reabrir`; só toca questões rejeitadas só por esse motivo)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import run, qc

def main(lote):
    s = run.load(lote); outros = {}
    for f in __import__("glob").glob(os.path.join(qc.CONTENT, "batches", "*", "estado", "questoes.jsonl")):
        for l in open(f, encoding="utf-8"):
            if l.strip(): r = __import__("json").loads(l); outros[r["id"]] = r
    n = 0
    for q in s.values():
        if q["estado"] == "rejeitada" and not q.get("origem") and any("campo_ausente:origem" in m for m in q.get("motivos", [])):
            o = (outros.get(q.get("reparo_de")) or {}).get("origem"); q["origem"] = o if o in ("autoral", "autoral_baseada_em_referencias") else "autoral"; n += 1
        # data_referencia perdida na recuperação: herda a da original (mesmo conteúdo conferido; não inventa data)
        if q["estado"] == "rejeitada" and not q.get("data_referencia") and any("sem_data_referencia" in m for m in q.get("motivos", [])):
            d = (outros.get(q.get("reparo_de")) or {}).get("data_referencia")
            if d: q["data_referencia"] = d; n += 1
    run.save(lote, s); print(f"origem preenchida em {n} questões; reabrindo as estruturalmente válidas"); run.cmd_reabrir(lote)

if __name__ == "__main__": main(sys.argv[1])
