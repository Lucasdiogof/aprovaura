#!/usr/bin/env python3
"""Plano reversível de migração da fila para a E6 (aposentadoria dos esp-*). SOMENTE leitura: não grava orq/fila.json nem uso.jsonl.
  python migrar_fila_e6.py [--plano-out arquivo.json]   resumo do que mudaria; com --plano-out grava o plano (id -> agente original, agente novo, categoria sugerida)
`aplicar` e `reverter` são funções puras (listas em memória); a E6 só as usará depois da autorização do dono. Tarefas `esp-*` ficam com `agente_legado` e voltam idênticas."""
import copy, json, os, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
FILA = os.path.join(AQUI, "orq", "fila.json"); DISC = os.path.join(AQUI, "..", "curriculum", "disciplinas.json")
NOVO = "aura-conteudo"


def _catalogo():
    with open(DISC, encoding="utf-8") as f: return json.load(f)["disciplinas"]


def e_legado(t): return str(t.get("agente") or "").startswith("esp-")


def plano(ts, cat=None):
    """Uma entrada por tarefa esp-*; categoria só quando a disciplina tem uma categoria única (senão fica None: tarefa antiga sem categoria)."""
    cat = cat if cat is not None else _catalogo(); out = []
    for t in ts:
        if not e_legado(t): continue
        d = cat.get(t.get("materia") or t["agente"][4:]); cs = d["categorias"] if d else []
        out.append({"id": t["id"], "estado": t["estado"], "agente_original": t["agente"], "agente_novo": NOVO, "materia": t.get("materia") or t["agente"][4:],
                    "categoria_sugerida": cs[0] if len(cs) == 1 else None, "disciplina_no_catalogo": bool(d)})
    return out


def aplicar(ts, pl):
    por = {p["id"]: p for p in pl}; novo = copy.deepcopy(ts)
    for t in novo:
        p = por.get(t["id"])
        if not p or t.get("agente") != p["agente_original"]: continue
        t["agente_legado"] = t["agente"]; t["agente"] = p["agente_novo"]
        if p["categoria_sugerida"] and not t.get("categoria"): t["categoria"] = p["categoria_sugerida"]; t["categoria_via_e6"] = True
    return novo


def reverter(ts):
    novo = copy.deepcopy(ts)
    for t in novo:
        if "agente_legado" in t:
            t["agente"] = t.pop("agente_legado")
            if t.pop("categoria_via_e6", False): t.pop("categoria", None)
    return novo


def main(argv):
    with open(FILA, encoding="utf-8") as f: ts = json.load(f)["tarefas"]
    pl = plano(ts); sem = [p["id"] for p in pl if not p["disciplina_no_catalogo"]]
    print(f"fila: {len(ts)} tarefas · esp-*: {len(pl)} · agentes distintos: {len({p['agente_original'] for p in pl})} · estados: {dict(sorted({e: sum(1 for p in pl if p['estado'] == e) for e in {p['estado'] for p in pl}}.items()))}")
    print(f"categoria única inferível: {sum(1 for p in pl if p['categoria_sugerida'])} · sem categoria única (ficam sem): {sum(1 for p in pl if not p['categoria_sugerida'])} · fora do catálogo: {len(sem)}")
    if "--plano-out" in argv:
        out = argv[argv.index("--plano-out") + 1]
        with open(out, "w", encoding="utf-8", newline="\n") as f: json.dump({"tarefas": pl}, f, ensure_ascii=False, indent=1)
        print("plano gravado em", out, "(a fila NÃO foi alterada)")


if __name__ == "__main__":
    main(sys.argv[1:])
