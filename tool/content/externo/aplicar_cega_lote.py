"""Aplica a resolução cega independente a um lote externo: python aplicar_cega_lote.py lote02. Divergência/ambígua/problema => retida_para_revisao; concordância limpa => verificacao_cega_independente='concorda'."""
import json, os, sys
ST = os.path.join(os.path.dirname(os.path.abspath(__file__)), "staging"); n = sys.argv[1]
ch = json.load(open(os.path.join(ST, f"_chave_{n}.json"))); rs = [json.loads(l) for l in open(os.path.join(ST, f"{n}_cego_respostas.jsonl"), encoding="utf-8") if l.strip()]
bad = {r["id"]: ("divergencia_gabarito" if r["resposta"] != ch[r["id"]] else "ambigua_ou_problema") for r in rs if r["resposta"] != ch[r["id"]] or r.get("ambigua") or (r.get("problema") or "").strip()}
P = [json.loads(l) for l in open(os.path.join(ST, f"objetivas_{n}_processado.jsonl"), encoding="utf-8") if l.strip()]
for r in P:
    i = r["original"]["id"]
    if i in bad and r["estado_externo"] == "candidata_aprovada_ia": r["estado_externo"] = "retida_para_revisao"; r["motivo_retencao"] = "cega independente: " + bad[i]
    elif r["estado_externo"] == "candidata_aprovada_ia": r["verificacao_cega_independente"] = "concorda"
open(os.path.join(ST, f"objetivas_{n}_processado.jsonl"), "w", encoding="utf-8", newline="\n").write("\n".join(json.dumps(r, ensure_ascii=False) for r in P) + "\n")
import collections; print(n, len(rs), "retidas pela cega:", len(bad), dict(collections.Counter(r["estado_externo"] for r in P)))
