"""Dry-run por grupo de trabalho (sem API). Estimativa = custo real recalibrado + reserva de 25%; 'pior caso' = soma dos tetos por tarefa. Uso: python estimativa_grupos.py [--md arquivo]"""
import sys, collections
import orquestrador as O

def grupo(t):
    i, tp = t["id"], t["tipo"]
    if TIPO_LOCAL(t): return "0. locais (ingest/dedupe/herdar/blind/relatório) — sem custo"
    if i.startswith("rc") and tp == "revisao_fontes": return "1. verificação de fontes por WebFetch (recuperação)"
    if i.startswith("rc") and tp == "recuperacao": return "2. recuperação por reescrita (esp-* ou aura-conteudo)"
    if i.startswith("rc"): return "3. validação das recuperadas (cega + revisão pedagógica)"
    if i.startswith("T-") and tp == "trilha": return "8. trilhas de aprendizagem"
    if tp == "revisao_teoria": return "7a. revisão independente das 117 fichas existentes"
    if i.startswith("T-") or tp == "teoria": return "7b. teoria (fichas + complementos)"
    if tp == "fontes_dossie": return "4. dossiês de fontes oficiais (lote-0006)"
    if tp == "producao": return "5. lote-0006 — autoria 900 questões"
    if tp == "revisao_fontes": return "6a. lote-0006 — verificação de fontes"
    return "6. lote-0006 — validação (cega + revisão)"

def TIPO_LOCAL(t): return O.TIPOS[t["tipo"]][2]

def main():
    ts = O.fila(); c = O.cfg(); pend = [t for t in ts if t["estado"] == "pendente"]
    for t in pend: O.estimar_tarefa(t, c)
    g = collections.defaultdict(lambda: [0, 0.0, 0.0, 0]); lote = collections.defaultdict(float)
    for t in pend:
        x = g[grupo(t)]; x[0] += 1; x[1] += t["estimativa_usd"]; x[2] += t["orcamento_usd"]; x[3] += t["qtd"] if t["tipo"] in ("producao", "recuperacao") else 0; lote[t["lote"]] += t["estimativa_usd"]
    gs = O.gasto(); L = ["| grupo | tarefas | itens | estimativa US$ | pior caso (tetos) US$ |", "|---|---:|---:|---:|---:|"]
    for k in sorted(g): L.append(f"| {k} | {g[k][0]} | {g[k][3] or ''} | {g[k][1]:.2f} | {g[k][2]:.2f} |")
    te = sum(v[1] for v in g.values()); tp = sum(v[2] for v in g.values())
    L.append(f"| **total** | {len(pend)} | | **{te:.2f}** | {tp:.2f} |")
    disp = c["teto_global_usd"] * (1 - c["margem"]) - gs["total"] - (c["consumo_externo_usd"] or 0) - c["saldo_nao_pago_usd"]
    L += ["", f"Disponível sob o teto global efetivo: US$ {disp:.2f} (gasto registrado {gs['total']:.4f} preservado; externo {c['consumo_externo_usd']}). Estimativa total = {te / disp:.0%} do disponível.", "",
          "| lote | gasto real | estimativa pendente | teto do lote | situação |", "|---|---:|---:|---:|---|"]
    for l in sorted(lote):
        tl = c["teto_lote_usd"].get(l, c["teto_lote_usd"]["padrao"]); tot = gs["lote"].get(l, 0) + lote[l]
        L.append(f"| {l} | {gs['lote'].get(l, 0):.2f} | {lote[l]:.2f} | {tl:.2f} | {'EXCEDE (o executor para ao atingir o teto; decisão do dono)' if tot > tl else 'dentro'} |")
    print("\n".join(L))
    if "--md" in sys.argv: open(sys.argv[sys.argv.index("--md") + 1], "w", encoding="utf-8").write("\n".join(L) + "\n")

if __name__ == "__main__": main()
