"""Aplica um plano 'defeitos2' (jsonl no formato editorial_aplicar) em produção, só questions, lotes atômicos de 50, compare-and-set,
log em editorial_revisao_log com revisor_tipo='agente_ia'. Reverter: python editorial_aplicar.py reverter <lote>.
  python defeitos2_aplicar.py <plano.jsonl> <lote> [N]"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from editorial_aplicar import aplicar_lote

if __name__ == "__main__":
    plano = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8") if l.strip()]
    lote = sys.argv[2]; N = int(sys.argv[3]) if len(sys.argv) > 3 else 50
    tot = {"total": 0, "casou": 0, "logados": 0, "atualizados": 0}
    for i in range(0, len(plano), N):
        r = aplicar_lote("questions", lote, plano[i:i + N], revisor="agente_ia")
        for k in tot: tot[k] += r[k]
        if r["casou"] != r["total"] or r["atualizados"] != r["casou"]: print("ATENÇÃO lote", i, r)
    print(lote, tot)
