#!/usr/bin/env python3
"""Prontidão offline para um lote real pequeno (padrão: medicina/ENADE). Só leitura: sem API, sem banco, sem tocar em orq/fila.json nem uso.jsonl.
  python prontidao_lote.py [disciplina] [categoria]   -> tabela de itens OK/BLOQUEIO e veredito"""
import json, os, sys, tempfile, io, contextlib
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
sys.path.insert(0, AQUI); sys.path.insert(0, os.path.join(AQUI, "..", "pipeline"))
import orquestrador as o, qc  # noqa: E402

EXP = ("Paciente com dor torácica. A alternativa A) está errada porque ignora o risco; a alternativa B) está correta pois segue a diretriz; C) e D) falham por conduta "
       "inadequada ao caso apresentado. Explicação longa o bastante para passar de duzentos caracteres, sem enchimento, só contextualizando o raciocínio clínico adotado.")


def _topico(disc):
    t = sorted(qc.carregar_topicos_servidor().get(disc, []))
    return f"{disc}.{t[0]}" if t else f"{disc}.tema"


def _qc(disc, cat, n):
    q = dict(id="p-001", materia=disc, topico=_topico(disc), categorias=[cat], dificuldade="medio", gabarito=1, explicacao=EXP, origem="autoral", data_referencia="2026-12-28",
             enunciado="Homem de 58 anos, hipertenso e tabagista, procura a unidade com dor torácica opressiva ao esforço. Qual a conduta inicial mais adequada neste cenário?",
             alternativas=[f"Conduta clínica número {i} com descrição própria {i * 13}" for i in range(n)])
    return [e for e in qc.estrutura(q)[0] if not e.startswith("sem_referencia")]


def _dry(disc, cat):
    old = (o.ROOT, o.CONTENT, o.ORQ); d = tempfile.mkdtemp()
    try:
        o.ROOT = d; o.CONTENT = os.path.join(d, "content"); o.ORQ = os.path.join(d, "orq"); ag = os.path.join(d, ".claude", "agents"); os.makedirs(ag)
        for n in os.listdir(os.path.join(RAIZ, ".claude", "agents")): open(os.path.join(ag, n), "w").write("a")
        o.gravar_json(o.F("orcamento.json"), {"consumo_externo_usd": 0.0, "teto_global_usd": 10.0, "teto_lote_usd": {"padrao": 5.0}})
        L = "lote-9007"; B = f"tool/content/batches/{L}"
        ts = [o.nova_tarefa("a", "producao", L, materia=disc, agente="aura-conteudo", categoria=cat, qtd=5, saidas=[f"{B}/autoria/{disc}.jsonl"], objetivo="piloto"),
              o.nova_tarefa("c", "resolucao_cega", L, materia=disc, qtd=5, depende_de=["a"], entradas=[f"{B}/resolucao/{disc}_cego.jsonl"], saidas=[f"{B}/resolucao/{disc}_respostas.jsonl"]),
              o.nova_tarefa("r", "revisao_enade" if cat == "enade" else "revisao_pedagogica", L, materia=disc, qtd=5, depende_de=["c"], entradas=[f"{B}/autoria/{disc}.jsonl"], saidas=[f"{B}/revisao/{disc}_revisao.jsonl"])]
        o.salvar_fila(ts)
        with contextlib.redirect_stdout(io.StringIO()): o.dry_run()
        return [(t["id"], t["agente"]) for t in o.fila()]
    finally:
        o.ROOT, o.CONTENT, o.ORQ = old


def avaliar(disc="medicina", cat="enade"):
    it = []; add = lambda nome, ok, det: it.append((nome, ok, det))
    cat_d = qc.carregar_catalogo().get(disc)
    add("disciplina e categoria no catálogo", bool(cat_d) and cat in cat_d["categorias"], f"{disc}/{cat}")
    falta = [a for a in ("aura-conteudo", "valida-gabaritos", "revisor-pedagogico", "revisor-enade") if not os.path.exists(os.path.join(RAIZ, ".claude", "agents", a + ".md"))]
    add("agentes do lote existem", not falta, ", ".join(falta) or "aura-conteudo, valida-gabaritos, revisor-pedagogico, revisor-enade")
    e4, e5 = _qc(disc, cat, 4), _qc(disc, cat, 5)
    add("qc aceita 4 e 5 alternativas", not e4 and not e5, f"4alt={e4} 5alt={e5}")
    try: ag = _dry(disc, cat); add("orquestrador monta autoria→cega→revisão (dry-run)", [a for _, a in ag][0] == "aura-conteudo", str(ag))
    except Exception as x: add("orquestrador monta autoria→cega→revisão (dry-run)", False, repr(x))
    tp = json.load(open(os.path.join(RAIZ, "tool", "content", "curriculum", "topicos_novas_local.json"), encoding="utf-8"))
    if cat_d and cat_d["origem_cuidados"] == "perfil_da_area":
        srv = qc.carregar_topicos_servidor().get(disc)
        n = len(tp["disciplinas"].get(disc, []))
        add("matriz de tópicos da disciplina em arquivo", bool(srv) or n > 0,
            f"{len(srv)} tópicos completos (leitura do servidor, topicos_servidor.json)" if srv else f"{n} tópicos locais (foto parcial); a matriz completa está no servidor")
    human = disc in qc.ESPECIALISTA
    add("revisão humana especializada prevista", True, "obrigatória (conselho profissional) antes de 'publicavel'" if human else "não exigida pelo qc")
    add("decisão do dono para gastar API neste lote", False, "orq/AUTORIZADO existe (créditos promocionais), mas cada lote pago precisa do OK explícito do dono")
    return it


def main():
    disc, cat = (sys.argv[1:3] + ["medicina", "enade"][len(sys.argv[1:3]):])
    it = avaliar(disc, cat)
    print(f"Prontidão do lote {disc}/{cat}\n\n| Item | Status | Detalhe |\n|---|---|---|")
    for n, ok, d in it: print(f"| {n} | {'OK' if ok else 'BLOQUEIO'} | {d} |")
    b = [n for n, ok, _ in it if not ok]
    print("\nVeredito:", "PRONTO para lote real pequeno" if not b else f"tecnicamente pronto, com {len(b)} bloqueio(s): " + "; ".join(b))
    return b


if __name__ == "__main__":
    main()
