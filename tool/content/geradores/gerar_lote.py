"""Gera um lote de famílias certificadas COM preflight (não toca gerador.py/famílias: hash de certificação).
  python gerar_lote.py --lote L --area A [--familias a,b|todas] --por-familia N --seed S --saida arq.jsonl
Famílias de matéria normativa só entram se (1) preflight de fontes da matéria OK e (2) existe mapa de referências em referencias_familias.REFS;
senão são puladas ANTES de gerar (zero tokens, zero questões que o gate sem_referencia_normativa rejeitaria). Anexa as referências no fim."""
import argparse, json, os, sys
H = os.path.dirname(os.path.abspath(__file__)); C = os.path.join(H, "..")
for p in (H, os.path.join(C, "pipeline"), os.path.join(C, "fontes")): sys.path.insert(0, p)
import gerador as G, qc, referencias_familias as R, fontes as F, certificar as Z

ap = argparse.ArgumentParser(); ap.add_argument("--lote", required=True); ap.add_argument("--area", required=True); ap.add_argument("--familias", default="todas")
ap.add_argument("--por-familia", type=int, default=4); ap.add_argument("--seed", type=int, default=1); ap.add_argument("--saida", required=True); a = ap.parse_args()
reg = json.load(open(Z.REG, encoding="utf-8")); fs = list(G.FAMILIAS) if a.familias == "todas" else a.familias.split(","); ok = []; pul = {}
for f in fs:
    mat = G.FAMILIAS[f][0]
    if not Z.certificada(f, reg): pul[f] = "não certificada"
    elif mat in qc.NORMATIVAS and f not in R.REFS: pul[f] = f"normativa ({mat}) sem mapa de referências"
    elif mat in qc.NORMATIVAS and not F.preflight(mat)[0]: pul[f] = f"preflight de fontes bloqueado ({mat})"
    else: ok.append(f)
for f, m in pul.items(): print("PULADA", f, "—", m)
qs = G.gerar(a.lote, a.area, ok, a.por_familia, a.seed)
with open(a.saida, "w", encoding="utf-8", newline="\n") as o:
    for q in qs:
        r = R.refs_de(q)
        if r: q["referencias"] = r
        o.write(json.dumps(q, ensure_ascii=False) + "\n")
print(f"{len(qs)} questões de {len(ok)} famílias; {len(pul)} puladas")
