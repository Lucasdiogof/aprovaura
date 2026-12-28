#!/usr/bin/env python3
"""Auditoria matéria × especialista (só leitura, zero tokens). Cruza TODAS as fontes de matéria com .claude/agents/.
  python auditoria_agentes.py [--md]   imprime lacunas; --md grava docs/content/agentes/MAPA_MATERIA_ESPECIALISTA.md e agents/mapa_materia_agente.json
Sai com código 1 se existir matéria sem especialista (próprio ou associação explícita agrupar:<slug> do currículo).
Regra permanente: matéria nova (currículo, lote, família geradora, app, plano ou fila) exige esp-<slug> ou decisão `agrupar:<slug-com-agente>`."""
import glob, json, os, re, sys
D = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(D, "..")); ROOT = os.path.abspath(os.path.join(C, "..", ".."))
AG = os.path.join(ROOT, ".claude", "agents")
# Agrupamentos só com autorização EXPRESSA do usuário: {matéria: agente}. Vazio = um especialista próprio por matéria.
AGRUPAMENTOS_AUTORIZADOS = {}
TRANSVERSAIS_MIN, TOTAL_MIN = 10, 88
TAMANHO_MAX = 7500  # bytes por agente: contexto reduzido (economia de tokens). Era 6500; subiu com o protocolo de revisão R1/R2/R3 (79aa48f), máx atual 7372


def jl(p):
    return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]


def fontes():
    f = {}
    cur = json.load(open(os.path.join(C, "curriculum", "curriculum.json"), encoding="utf-8"))
    f["curriculo"] = set(cur["existentes"]) | {m["slug"] for m in cur["novas"]}
    f["lotes"] = {q.get("materia") for p in glob.glob(os.path.join(C, "batches", "*", "estado", "questoes.jsonl")) for q in jl(p)} - {None, ""}
    lg = os.path.join(C, "state", "legacy_full.jsonl")
    f["legado"] = {q["materia"] for q in jl(lg)} if os.path.exists(lg) else set()
    sys.path.insert(0, os.path.join(C, "geradores"))
    import gerador as G
    f["geradores"] = {v[0] for v in G.FAMILIAS.values()}
    app = open(os.path.join(ROOT, "lib", "features", "subjects", "domain", "entities", "subject.dart"), encoding="utf-8").read()
    enum = re.search(r"enum Subject(?: implements \w+)? \{(.*?)(?:;|\n\})", app, re.S).group(1)
    nomes = re.findall(r"^\s{2}([a-z][A-Za-z]*)\s*,", enum + ",", re.M)
    f["app"] = {{"educacaoFisica": "educacao_fisica"}.get(n, n) for n in nomes if n != "redacao"} | {"redacao"}
    pl = set()
    for p in glob.glob(os.path.join(C, "plans", "*.json")):
        try:
            j = json.load(open(p, encoding="utf-8"))
        except Exception:
            continue
        s = json.dumps(j, ensure_ascii=False)
        pl |= {m for m in f["curriculo"] if f'"{m}"' in s}
    f["planos"] = pl
    fila = os.path.join(C, "api", "orq", "fila.json")
    # na fila `materia` é por vezes um grupo de áreas (ex.: dir_publico): o que vale é o campo `agente` de cada tarefa (checado em problemas())
    f["fila"] = set()
    f["_assoc"] = {m["slug"]: m["decisao"].split(":", 1)[1] for m in cur["novas"] if m["decisao"].startswith("agrupar:")}
    return f


try: CATALOGO = set(json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "curriculum", "disciplinas.json"), encoding="utf-8"))["disciplinas"])
except OSError: CATALOGO = set()


def mapa(f=None):
    f = f or fontes(); tem = {os.path.basename(p)[4:-3] for p in glob.glob(os.path.join(AG, "esp-*.md"))}
    todas = set().union(*[v for k, v in f.items() if k != "_assoc"])
    m, falta = {}, []
    for s in sorted(todas):
        if s in tem: m[s] = f"esp-{s}"
        elif AGRUPAMENTOS_AUTORIZADOS.get(s) in tem and f["_assoc"].get(s) == AGRUPAMENTOS_AUTORIZADOS[s]: m[s] = f"esp-{f['_assoc'][s]}"  # associação explícita
        elif s in CATALOGO and os.path.exists(os.path.join(AG, "aura-conteudo.md")): m[s] = "aura-conteudo"  # disciplina só do catálogo (E5h): coberta pelo agente único
        else: falta.append(s)
    return m, falta, f, tem


def problemas():
    m, falta, f, tem = mapa(); p = [f"matéria sem especialista: {s} (fontes: {', '.join(k for k, v in f.items() if k != '_assoc' and s in v)})" for s in falta]
    p += [f"agente órfão (matéria inexistente): esp-{a}" for a in sorted(tem - set(m))]
    fila = os.path.join(C, "api", "orq", "fila.json")
    if os.path.exists(fila):
        for t in json.load(open(fila, encoding="utf-8"))["tarefas"]:
            if t.get("agente") and not os.path.exists(os.path.join(AG, t["agente"] + ".md")): p.append(f"tarefa {t['id']} usa agente inexistente: {t['agente']}")
    for a in glob.glob(os.path.join(AG, "esp-*.md")):
        if os.path.getsize(a) > TAMANHO_MAX: p.append(f"agente grande demais ({os.path.getsize(a)} bytes): {os.path.basename(a)}")
    return p


if __name__ == "__main__":
    m, falta, f, tem = mapa(); pr = problemas()
    print(f"matérias: {len(m) + len(falta)} · com especialista: {len(m)} · associadas: {sum(1 for s, a in m.items() if a != 'esp-' + s)} · lacunas: {len(falta)}")
    for x in pr: print(" -", x)
    if "--md" in sys.argv:
        cur = json.load(open(os.path.join(C, "curriculum", "curriculum.json"), encoding="utf-8"))
        L = ["# Mapeamento matéria → especialista\n", "Gerado por `python tool/content/agents/auditoria_agentes.py --md`. Fontes cruzadas: currículo, lotes, legado, famílias geradoras, app (`Subject`), planos e fila do orquestrador. Teste permanente: `python -m unittest discover -s tool/content/agents`.\n",
             f"Matérias: **{len(m)}** · lacunas: **{len(falta)}** · associações explícitas: {', '.join(f'`{s}`→`{a}`' for s, a in m.items() if a != 'esp-' + s) or 'nenhuma'}.\n",
             "| Matéria | Agente | Currículo | Lotes | Legado | Geradores | App | Plano |", "|---|---|:-:|:-:|:-:|:-:|:-:|:-:|"]
        for s, a in m.items():
            L.append(f"| `{s}` | `{a}` | " + " | ".join("x" if s in f[k] else "" for k in ("curriculo", "lotes", "legado", "geradores", "app")) + f" | {'x' if s in f['planos'] or s in f['fila'] else ''} |")
        open(os.path.join(ROOT, "docs", "content", "agentes", "MAPA_MATERIA_ESPECIALISTA.md"), "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")
        json.dump(m, open(os.path.join(D, "mapa_materia_agente.json"), "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1, sort_keys=True)
    sys.exit(1 if pr else 0)
