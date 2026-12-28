#!/usr/bin/env python3
"""Recuperação (2º passe) de rejeitadas ATUAIS de um lote, sem API e sem regenerar do zero. Gera worklists por grupo adaptativo e registra tarefas na fila.
  python preparar_recuperacao_lote.py <lote> [--prefixo rc9] [--max-itens 70] [--gravar]
Seleção: versão atual (sem filho) rejeitada, com enunciado, motivo ajustar/estrutural/rejeitar/divergência, profundidade de reparo < 2.
Profundidade >= 2 => recuperação ENCERRADA (registrada em q['recuperacao']; não se repete reparo sem evolução). `verificacao_fontes` (sem texto de dispositivo lido)
fica FORA: depende de leitura de fonte (cache/leis-mcp) e de revisão humana. Grupos adaptativos: ~max-itens por agente, por matéria, ajustar antes dos demais."""
import collections, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orquestrador as O
sys.path.insert(0, os.path.join(O.CONTENT, "pipeline")); import run, canonica

args = sys.argv[1:]; LOTE = args[0]; GRAVAR = "--gravar" in args
PRE = args[args.index("--prefixo") + 1] if "--prefixo" in args else "rc9"; MAX = int(args[args.index("--max-itens") + 1]) if "--max-itens" in args else 70
CAMPOS = ("id", "materia", "topico", "categorias", "dificuldade", "enunciado", "alternativas", "gabarito", "explicacao", "referencias", "data_referencia", "origem", "verificacao")


def motivo(q):
    m = " ".join(q.get("motivos") or []).lower()
    for k, g in (("resolucao_independente", "divergencia_cega"), ("revisao_pedagogica:rejeitar", "rejeitar_parecer"), ("verificacao_fontes", "fontes"), ("validacao_estrutural", "estrutural"), ("revisao_pedagogica", "ajustar")):
        if k in m: return g
    return "outro"


def main():
    rows = canonica.carregar(); filhos = {q["reparo_de"] for q in rows.values() if q.get("reparo_de") in rows}
    def prof(q):
        d = 0
        while q.get("reparo_de") in rows: q = rows[q["reparo_de"]]; d += 1
        return d
    est = run.load(LOTE); sel = []; enc = 0
    for q in rows.values():
        if q["_lote"] != LOTE or not q.get("enunciado") or q["id"] in filhos or q["estado"] != "rejeitada" or q.get("recuperacao"): continue
        g = motivo(q)
        if g in ("fontes", "outro"): continue
        if prof(q) >= 2:
            enc += 1
            if GRAVAR: est[q["id"]]["recuperacao"] = {"encerrada": True, "motivo": f"{prof(q)} reparos sem aprovação (último motivo: {g}); sem evolução, não repetir", "em": run.HOJE}
            continue
        sel.append((g, q))
    sel.sort(key=lambda x: (x[0] != "ajustar", x[1]["materia"], x[1]["id"]))
    grupos, cur = [], []
    for g, q in sel:
        if len(cur) >= MAX: grupos.append(cur); cur = []
        cur.append((g, q))
    if cur: grupos.append(cur)
    print(f"{LOTE}: {len(sel)} a recuperar em {len(grupos)} grupo(s) {[len(x) for x in grupos]}; encerradas por profundidade: {enc}; por motivo {dict(collections.Counter(g for g, _ in sel))}")
    if not GRAVAR: return
    run.save(LOTE, est); ts = O.fila(); ex = {t["id"] for t in ts}; novas = []
    for j, gr in enumerate(grupos, 1):
        area = f"{PRE}_g{j}"; pend = os.path.join(O.CONTENT, "batches", LOTE, "recuperacao", f"{area}_pendentes.jsonl"); os.makedirs(os.path.dirname(pend), exist_ok=True)
        with open(pend, "w", encoding="utf-8") as f:
            for g, q in gr:
                orig = {x: q.get(x) for x in CAMPOS}; orig["motivos"] = (q.get("motivos") or []) + ((q.get("revisao") or {}).get("motivos") or []); orig["grupo"] = g
                f.write(json.dumps(orig, ensure_ascii=False) + "\n")
        tid = f"{PRE}-{LOTE[-4:]}-g{j}-recup"
        if tid in ex: continue
        rel = lambda p: os.path.relpath(p, os.path.join(O.CONTENT, "..", "..")).replace("\\", "/")
        novas.append(O.nova_tarefa(tid, "recuperacao", LOTE, materia=gr[0][1]["materia"], area=area, qtd=len(gr), prioridade=2, agente=O.AGENTE_CONTEUDO, categoria=O.cat_legado(gr[0][1]["materia"]),
                    objetivo=f"recuperar {len(gr)} rejeitadas atuais (grupo {j}) sem regenerar do zero",
                    entradas=[rel(pend)], saidas=[rel(os.path.join(O.CONTENT, "batches", LOTE, "autoria", f"{area}.jsonl")), rel(os.path.join(O.CONTENT, "batches", LOTE, "recuperacao", f"{area}_descartes.jsonl"))]))
    O.salvar_fila(ts + novas) if not isinstance(ts, dict) else (ts["tarefas"].extend(novas), O.salvar_fila(ts))
    print("tarefas criadas:", [t["id"] for t in novas])


main()
