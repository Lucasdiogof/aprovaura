#!/usr/bin/env python3
"""Recuperação do lote-0006 (SEM API, idempotente): cria na fila as tarefas rc0006-* que reparam as questões rejeitadas por parecer 'ajustar'/'rejeitar'/
divergência cega/estrutural, sem regenerar do zero. Mesma cadeia do rc0005: recuperacao -> ingest -> dedupe -> herdar_resolucao -> blind_export ->
resolucao_cega -> ingest_resolution -> (revisao_fontes nas normativas) -> revisao_pedagogica -> ingest_review -> relatorio.
  python preparar_recuperacao_0006.py [--gravar] [--porgrupo 25]    sem --gravar só mostra o que criaria. Nunca altera tarefas existentes.
Não conta como questão nova: as versões corrigidas levam `reparo_de`."""
import collections, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orquestrador as O
from preparar_rodada import jl, wjl, rel, B
sys.path.insert(0, os.path.join(O.CONTENT, "pipeline")); import qc

GRAVAR = "--gravar" in sys.argv; PORGRUPO = int(sys.argv[sys.argv.index("--porgrupo") + 1]) if "--porgrupo" in sys.argv else 25
LOTE = "lote-0006"
# 2º passe: --passe2 repara só as versões recuperadas (têm `reparo_de`) que o rc0006 ainda rejeitou; ids/áreas novos (rc0006b, *_rb<n>)
PASSE2 = "--passe2" in sys.argv; P = "rc0006b" if PASSE2 else "rc0006"
CAMPOS = ("id", "materia", "topico", "categorias", "dificuldade", "enunciado", "alternativas", "gabarito", "explicacao", "referencias", "data_referencia", "verificacao", "resolucao")


def grupo(q):
    m = " ".join(q.get("motivos") or []).lower()
    if "resolucao_independente" in m: return "divergencia_cega", "gabarito divergente/ambíguo: só corrija se houver UMA resposta defensável; senão descarte (liste em descartes)"
    if "revisao_pedagogica:rejeitar" in m: return "rejeitar_parecer", "revisor pediu rejeição: recupere só se o defeito for corrigível sem mudar o conceito; senão descarte com motivo"
    if "validacao_estrutural" in m: return "estrutural", "corrija o defeito estrutural apontado"
    return "ajustar", "aplique exatamente os ajustes do parecer (dificuldade, distratores, tamanho, explicação, categoria, referência) com mudança mínima"


def main():
    ts = O.fila(); ex = {t["id"] for t in ts}; novas = []
    def add(t):
        if t["id"] not in ex and t["id"] not in {n["id"] for n in novas}: novas.append(t)
        return t["id"]
    estado = jl(B(LOTE, "estado", "questoes.jsonl")); por = collections.defaultdict(list)
    for q in estado:
        if q["estado"] == "rejeitada" and (not PASSE2 or (q.get("reparo_de") and str(q["id"]).startswith("L6-rc0006-"))): por[q["materia"]].append(q)
    faltam = set(); recs = []; areas = {}
    for m, qs in sorted(por.items()):
        a = O.AGENTE_CONTEUDO
        if not O.agente_existe(a): faltam.add(a)
        qs.sort(key=lambda q: q["id"])
        for k in range(0, len(qs), PORGRUPO):
            ch = qs[k:k + PORGRUPO]; n = k // PORGRUPO + 1; area = f"{m}_{'rb' if PASSE2 else 'rec'}{n}"; pend = B(LOTE, "recuperacao", f"{area}_pendentes.jsonl" if PASSE2 else f"{m}_p{n}.jsonl")
            rows = []
            for q in ch:
                g, nota = grupo(q)
                rows.append({**{x: q.get(x) for x in CAMPOS}, "motivos": (q.get("motivos") or []) + ((q.get("revisao") or {}).get("motivos") or []), "grupo": g, "acao_sugerida": nota})
            if GRAVAR: wjl(pend, rows)
            recs.append(add(O.nova_tarefa(f"{P}-{area}", "recuperacao", LOTE, materia=m, area=area, qtd=len(ch), prioridade=2, agente=a, categoria=O.cat_legado(m),
                           objetivo=f"recuperar {len(ch)} questões rejeitadas de {m} (parte {n}) sem regenerar do zero; dificuldade por mérito, distratores = erros plausíveis, explicação por conteúdo",
                           entradas=[rel(pend)], saidas=[rel(B(LOTE, "autoria", f"{area}.jsonl")), rel(B(LOTE, "recuperacao", f"{area}_descartes.jsonl"))])))
            areas[area] = (m, len(ch))
    ing = add(O.nova_tarefa(f"{P}-ingest", "ingest", LOTE, depende_de=recs, prioridade=2)); dd = add(O.nova_tarefa(f"{P}-dedupe", "dedupe", LOTE, depende_de=[ing], prioridade=2))
    he = add(O.nova_tarefa(f"{P}-herdar", "herdar_resolucao", LOTE, depende_de=[dd], prioridade=2, objetivo="herdar resolução cega só quando enunciado/alternativas/gabarito são idênticos ao original"))
    be = add(O.nova_tarefa(f"{P}-blind", "blind_export", LOTE, depende_de=[he], prioridade=2))
    grp, cur, tot = [], [], 0
    for a_, (m_, n_) in areas.items():
        if cur and tot + n_ > 50: grp.append(cur); cur, tot = [], 0
        cur.append(a_); tot += n_
    if cur: grp.append(cur)
    cegas = [add(O.nova_tarefa(f"{P}-g{j}-cega", "resolucao_cega", LOTE, materia=areas[g[0]][0], area=g[0], qtd=sum(areas[a_][1] for a_ in g), prioridade=2, agente="valida-gabaritos", depende_de=[be],
             objetivo=f"resolver cegamente {len(g)} áreas: {', '.join(g)}", entradas=[rel(B(LOTE, "resolucao", f"{a_}_cego.jsonl")) for a_ in g], saidas=[rel(B(LOTE, "resolucao", f"g{j}_{P}_respostas.jsonl"))]))
             for j, g in enumerate(grp, 1)]
    ir = add(O.nova_tarefa(f"{P}-ingres", "ingest_resolution", LOTE, depende_de=cegas, prioridade=2))
    fn = [add(O.nova_tarefa(f"{P}-{a}-fontes", "revisao_fontes", LOTE, materia=m, area=a, qtd=n, prioridade=2, agente="auditor-legislacao", depende_de=[dd],
          objetivo=f"conferir por WebFetch (fonte original, dispositivo, vigência, correspondência) as referências das versões corrigidas de {a}", entradas=[rel(B(LOTE, "autoria", f"{a}.jsonl"))],
          saidas=[rel(B(LOTE, "revisao_reforcada", f"{a}_{P}_fontes.jsonl"))])) for a, (m, n) in areas.items() if m in qc.NORMATIVAS]
    rvs = [add(O.nova_tarefa(f"{P}-g{j}-rev", "revisao_pedagogica", LOTE, materia=areas[g[0]][0], area=g[0], qtd=sum(areas[a_][1] for a_ in g), prioridade=2, depende_de=[ir],
           objetivo=f"revisão independente de {len(g)} áreas: {', '.join(g)}", entradas=[rel(B(LOTE, "autoria", f"{a_}.jsonl")) for a_ in g] + [rel(B(LOTE, "estado", "questoes.jsonl"))],
           saidas=[rel(B(LOTE, "revisao", f"g{j}_{P}_revisao.jsonl"))])) for j, g in enumerate(grp, 1)]
    irv = add(O.nova_tarefa(f"{P}-ingrev", "ingest_review", LOTE, depende_de=rvs + fn, prioridade=2)); add(O.nova_tarefa(f"{P}-rel", "relatorio", LOTE, depende_de=[irv], prioridade=2))
    print(f"{len(novas)} tarefas novas ({dict(collections.Counter(t['tipo'] for t in novas))}); questões a recuperar: {sum(n for _, n in areas.values())}; agentes ausentes: {sorted(faltam) or 'nenhum'}")
    if GRAVAR: O.salvar_fila(ts + novas); print("fila gravada (nenhuma chamada de API).")


if __name__ == "__main__": main()
