#!/usr/bin/env python3
"""Modo ASSINATURA do orquestrador: usa a MESMA fila (orq/fila.json) com subagentes da sessão Claude Code (assinatura Max).
NÃO chama a API, NÃO lê ANTHROPIC_API_KEY, NÃO grava em orq/uso.jsonl (histórico financeiro da API fica intacto). Só biblioteca padrão.

  python assinatura.py listar [--lote L] [--tipo T] [--max N]    tarefas elegíveis (pendentes, dependências satisfeitas, não locais)
  python assinatura.py reservar <id> [<id>...]                   em_execucao/modo=assinatura + grava orq/tmp/<id>/PROMPT.md (entregue ao subagente)
  python assinatura.py prompt <id>                               imprime o prompt (com o papel do agente permanente)
  python assinatura.py entregar <id>                             valida a saída (validar_saida), conclui/falha, cria complemento se parcial, desbloqueia dependências
  python assinatura.py falhar <id> --motivo "..."                registra falha da entrega
  python assinatura.py soltar [<id>...]                          reservas de assinatura (interrompidas) voltam a pendente, sem custo e sem perder tentativas
  python assinatura.py gates                                     roda tarefas LOCAIS elegíveis (ingest/dedupe/blind-export/ingest-*/relatório) se nenhuma reserva em voo
  python assinatura.py desbloquear                               reavalia tarefas bloqueada_fonte (preflight de fontes) e libera as que passaram
  python assinatura.py status

Exclusão mútua com o modo API: (1) toda escrita na fila pega o lock orq/COORDENADOR.lock (o mesmo do `executar`); (2) `orquestrador.executar`
recusa iniciar se houver tarefa em_execucao com modo=assinatura, e marca modo=api nas suas; (3) uma tarefa só é reservada se `pendente`."""
import argparse, collections, json, os, sys, time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import orquestrador as o

USO_ASSINATURA = "uso_assinatura.jsonl"  # separado de uso.jsonl: nunca soma ao gasto de API


class Trava:
    """Lock da fila (o do coordenador), com espera curta: duas chamadas do modo assinatura se serializam; o modo API em execução bloqueia."""
    def __init__(self, espera=20): self.espera = espera
    def __enter__(self):
        fim = time.time() + self.espera
        while True:
            try: self.c = o.Coordenador(); self.c.__enter__(); return self
            except SystemExit:
                if time.time() > fim: raise SystemExit("fila travada por outro coordenador (modo API em execução ou lock órfão em orq/COORDENADOR.lock)")
                time.sleep(0.3)
    def __exit__(self, *a): self.c.__exit__(*a)


def _log_uso(t, resultado):
    with open(o.F(USO_ASSINATURA), "a", encoding="utf-8") as f:
        f.write(json.dumps({"em": o.agora(), "tarefa": t["id"], "lote": t["lote"], "materia": t["materia"], "agente": t["agente"], "modo": "assinatura",
                            "resultado": resultado, "custo_usd": 0.0}, ensure_ascii=False) + "\n")


def _exec(t, **kw): t.setdefault("execucoes", []).append({"modo": "assinatura", "em": o.agora(), **kw})


def _prompt_completo(t):
    papel = f"Leia `.claude/agents/{t['agente']}.md` e atue como esse agente permanente. " if t.get("agente") and o.agente_existe(t["agente"]) else ""
    extra = ""
    if t["tipo"] in TIPOS_AUTORIA and o.e_agente_autor(t.get("agente")):
        extra = ("\n\nFONTES LOCAIS (preflight já aprovado): rode `python tool/content/agents/ctx.py " + o.slug_do_agente(t) + (" --categoria " + t["categoria"] if t.get("categoria") else "") + "` e leia a seção FONTES LOCAIS. Consulte as normas com `python tool/content/fontes/fontes.py trecho <id> <termo|art:N>` "
                 "(cache SQLite; NÃO use WebFetch para essas normas). Em `referencias[]` use `fonte` = id do registro (ex.: cf88, lei4320, viena_tratados) e `citacao` = 'art. N ...' que exista no texto local. "
                 "Respeite a força jurídica do registro (tratado_em_vigor ≠ projeto_artigos ≠ costume ≠ doutrina): nunca atribua força de tratado a projeto de artigos. "
                 "Sem frases de enchimento nos distratores, sem letras/posições nas explicações, sem alternativa correta sistematicamente mais longa ou mais técnica que as demais; distratores plausíveis e de estrutura gramatical parecida. Ao terminar, rode `python tool/content/fontes/fontes.py verificar <sua saída>` e corrija os problemas.")
    return papel + o.prompt(t) + extra


def listar(lote=None, tipo=None, maxn=None):
    ts = o.fila(); em_voo = {s for t in ts if t["estado"] == "em_execucao" for s in t["saidas"]}
    r = [t for t in o.elegiveis(ts, lote) if not o.TIPOS[t["tipo"]][2] and (tipo is None or t["tipo"] == tipo) and not (set(t["saidas"]) & em_voo)]
    for t in r[:maxn]: print(f"{t['id']:46}{t['tipo']:20}{t['lote']:10}{(t['agente'] or '-'):26}qtd={t['qtd']}")
    loc = [t for t in o.elegiveis(ts, lote) if o.TIPOS[t["tipo"]][2]]
    print(f"{len(r)} elegíveis (agentes) · {len(loc)} locais elegíveis (rode `gates`)"); return r


TIPOS_AUTORIA = ("producao", "teoria", "trilha", "reparo", "recuperacao", "teoria_compl")


def bloqueio_fonte(t):
    """Preflight de fontes ANTES de gastar tokens com autoria normativa: devolve motivos (lista) se as fontes exigidas não estão prontas, senão []."""
    if t["tipo"] not in TIPOS_AUTORIA or not o.e_agente_autor(t.get("agente")): return []
    sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "fontes")); import fontes as F
    slug = o.slug_do_agente(t)
    if slug not in json.load(open(F.EXIG, encoding="utf-8")): return []  # matéria sem exigência = não normativa
    ok, mot = F.preflight(slug); return [] if ok else mot


def desbloquear():
    """Reavalia as tarefas `bloqueada_fonte`: as que passaram no preflight voltam a pendente."""
    with Trava():
        ts = o.fila(); n = 0
        for t in ts:
            if t["estado"] == "bloqueada_fonte" and not bloqueio_fonte(t): o.mudar(t, "pendente", "preflight de fontes passou"); n += 1
        o.salvar_fila(ts); print(f"{n} tarefas desbloqueadas")


def reservar(ids):
    with Trava():
        ts = o.fila(); por = {t["id"]: t for t in ts}; ok = []
        em_voo = {s for t in ts if t["estado"] == "em_execucao" for s in t["saidas"]}
        for i in ids:
            t = por.get(i)
            if not t: print(f"{i}: inexistente"); continue
            if t["estado"] != "pendente": print(f"{i}: estado {t['estado']} (só pendente é reservável)"); continue
            if o.TIPOS[t["tipo"]][2]: print(f"{i}: tarefa local; use `gates`"); continue
            if not o.dep_ok(t, por): print(f"{i}: dependências não concluídas"); continue
            if set(t["saidas"]) & em_voo: print(f"{i}: saída em uso por outra tarefa em voo"); continue
            mot = bloqueio_fonte(t)
            if mot: o.mudar(t, "bloqueada_fonte", "preflight de fontes: " + "; ".join(mot)[:600]); print(f"{i}: BLOQUEADA POR FONTE (sem gasto de tokens): {'; '.join(mot)[:200]}"); continue
            if o.triagem(t, ts): print(f"{i}: já resolvida sem agente -> {t['estado']}"); continue
            if t["agente"] and not o.agente_existe(t["agente"]): print(f"{i}: agente {t['agente']} inexistente"); continue
            t["estado"] = "em_execucao"; t["modo"] = "assinatura"; t["tentativas"] += 1; em_voo |= set(t["saidas"]); _exec(t, evento="reservada")
            d = os.path.join(o.ORQ, "tmp", t["id"]); os.makedirs(d, exist_ok=True)
            open(os.path.join(d, "PROMPT.md"), "w", encoding="utf-8", newline="\n").write(_prompt_completo(t)); ok.append(i)
            print(f"{i}: reservada -> {os.path.relpath(os.path.join(d, 'PROMPT.md'), o.ROOT)}")
        o.salvar_fila(ts)
    return ok


def _tarefa_assinatura(ts, i):
    t = next((x for x in ts if x["id"] == i), None)
    if not t: raise SystemExit(f"{i}: inexistente")
    if t["estado"] != "em_execucao" or t.get("modo") != "assinatura": raise SystemExit(f"{i}: não está reservada no modo assinatura (estado {t['estado']}, modo {t.get('modo')})")
    return t


def entregar(i):
    with Trava():
        ts = o.fila(); t = _tarefa_assinatura(ts, i); v = o.validar_saida(t); t["validacao"] = v
        if v["ok"]:
            o.mudar(t, "concluida", "entrega por assinatura validada (autoria ≠ aprovação pedagógica)"); _exec(t, evento="entregue", linhas=v.get("linhas"))
            if v.get("parcial"): o._complemento(t, ts, v["parcial"])
            _log_uso(t, "concluida")
        else:
            esg = t["tentativas"] >= o.cfg()["max_tentativas"]
            o.mudar(t, "falha" if esg else "pendente", "entrega por assinatura inválida: " + v["motivo"]); _exec(t, evento="entrega_invalida", motivo=v["motivo"]); _log_uso(t, "falha")
        o.salvar_fila(ts); print(i, t["estado"], v)


def falhar(i, motivo):
    with Trava():
        ts = o.fila(); t = _tarefa_assinatura(ts, i); esg = t["tentativas"] >= o.cfg()["max_tentativas"]
        o.mudar(t, "falha" if esg else "pendente", "assinatura: " + motivo); _exec(t, evento="falha", motivo=motivo); _log_uso(t, "falha"); o.salvar_fila(ts); print(i, t["estado"])


def soltar(ids=None):
    with Trava():
        ts = o.fila(); n = 0
        for t in ts:
            if t["estado"] == "em_execucao" and t.get("modo") == "assinatura" and (not ids or t["id"] in ids):
                o.mudar(t, "pendente", "reserva de assinatura liberada (sem custo; tentativa mantida)"); _exec(t, evento="solta"); n += 1
        o.salvar_fila(ts); print(f"{n} reservas liberadas")


def gates():
    with Trava():
        ts = o.fila()
        if any(t["estado"] == "em_execucao" for t in ts): raise SystemExit("há tarefas em_execucao: entregue/solte antes de rodar gates locais (evita corrida com subagentes)")
        n = o.reconciliar(ts); o.salvar_fila(ts); feitos = []
        while True:
            por = {x["id"]: x for x in ts}
            loc = [t for t in ts if t["estado"] == "pendente" and o.TIPOS[t["tipo"]][2] and o.dep_ok(t, por)]
            if not loc: break
            t = sorted(loc, key=lambda x: (x["prioridade"], x["id"]))[0]; t["tentativas"] += 1; ok = o.rodar_local(t)
            t["estado"] = "concluida" if ok else "falha"; t.setdefault("execucoes", []).append({"modo": "local", "em": o.agora(), "ok": ok}); o.salvar_fila(ts); feitos.append((t["id"], t["estado"]))
            if not ok: break
        print(f"reconciliadas {n}; gates: {feitos}")


def status():
    ts = o.fila(); c = collections.Counter(t["estado"] for t in ts)
    ass = sum(1 for t in ts if any(e.get("modo") == "assinatura" and e.get("evento") == "entregue" for e in t.get("execucoes", [])))
    print(dict(c), f"· concluídas por assinatura: {ass} · em voo (assinatura): {[t['id'] for t in ts if t['estado'] == 'em_execucao' and t.get('modo') == 'assinatura']}")
    print(f"gasto de API registrado (não alterado por este modo): US$ {o.gasto()['total']:.4f}")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("cmd", choices=["listar", "reservar", "prompt", "entregar", "falhar", "soltar", "gates", "status", "desbloquear"]); ap.add_argument("ids", nargs="*")
    ap.add_argument("--lote"); ap.add_argument("--tipo"); ap.add_argument("--max", type=int); ap.add_argument("--motivo", default="")
    a = ap.parse_args(argv)
    if a.cmd == "listar": listar(a.lote, a.tipo, a.max)
    elif a.cmd == "reservar": reservar(a.ids)
    elif a.cmd == "prompt": print(_prompt_completo(next(t for t in o.fila() if t["id"] == a.ids[0])))
    elif a.cmd == "entregar": entregar(a.ids[0])
    elif a.cmd == "falhar": falhar(a.ids[0], a.motivo or "sem motivo informado")
    elif a.cmd == "soltar": soltar(a.ids)
    elif a.cmd == "gates": gates()
    elif a.cmd == "desbloquear": desbloquear()
    else: status()


if __name__ == "__main__": main()
