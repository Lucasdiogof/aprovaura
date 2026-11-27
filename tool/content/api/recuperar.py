#!/usr/bin/env python3
"""Auditoria SOMENTE LEITURA das entregas de autoria de um lote (nada é gravado em batches/ nem no estado).
  python recuperar.py lote-0005 [--md docs/content/RECUPERACAO_LOTE_0005.md]
Confere por arquivo: existência, JSONL, ids únicos (no arquivo, no lote e nos outros lotes), schema/tópico/categoria (qc.estrutura),
gabarito, explicação, duplicidade (dedupe.Index contra acervo+outros lotes+lote) e teoria correspondente."""
import collections, glob, json, os, re, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); CONTENT = os.path.abspath(os.path.join(AQUI, "..")); ROOT = os.path.abspath(os.path.join(CONTENT, "..", ".."))
sys.path.insert(0, os.path.join(CONTENT, "pipeline"))
import qc
from dedupe import Index

TEORIA_CAMPOS = ("id", "materia", "topico", "titulo", "conteudo")
# frases-enchimento típicas (explicação/distrator inflado só para bater tamanho mínimo)
ENCHIMENTO = re.compile(r"(é importante (destacar|ressaltar|lembrar|salientar)|vale (a pena )?(destacar|ressaltar|lembrar)|como (é )?(sabido|visto)|de (forma|maneira) (geral|ampla)|em (linhas|termos) gerais|conforme (a )?(literatura|teoria) (da área|especializada))", re.I)

def ler(p):
    """(linhas, erros_json): JSONL tolerante, indica as linhas inválidas sem abortar."""
    ok, bad = [], []
    for i, l in enumerate(open(p, encoding="utf-8"), 1):
        if not l.strip(): continue
        try: ok.append(json.loads(l))
        except Exception: bad.append(i)
    return ok, bad

def teoria_de(path):
    """Valida o arquivo de teoria (ou None se ausente)."""
    if not os.path.exists(path) or not os.path.getsize(path): return None
    rows, bad = ler(path); mats = qc.carregar_curriculo()
    falhas = [r.get("id") for r in rows if any(not r.get(k) for k in TEORIA_CAMPOS) or r.get("topico") not in mats.get(r.get("materia"), {"topicos": ()})["topicos"]]
    return {"fichas": len(rows), "json_invalido": bad, "fichas_invalidas": falhas}

def auditar(lote):
    base = os.path.join(CONTENT, "batches", lote, "autoria"); mats = qc.carregar_curriculo(); fontes = qc.fontes_texto_oficial()
    ix = Index(); p = os.path.join(CONTENT, "state", "existing_questions.jsonl")
    for l in (open(p, encoding="utf-8") if os.path.exists(p) else []):
        r = json.loads(l); ix.add("acervo:" + r["id"], r["prompt"], r.get("options") or [])
    outros = set()
    for f in glob.glob(os.path.join(CONTENT, "batches", "*", "estado", "questoes.jsonl")):
        for r in map(json.loads, open(f, encoding="utf-8")):
            outros.add(r["id"])
            if r["estado"] != "rejeitada" and f.split(os.sep)[-3] != lote: ix.add("lote:" + r["id"], r["enunciado"], r["alternativas"])
    vistos = collections.Counter(); out = {}
    arqs = sorted(f for f in glob.glob(os.path.join(base, "*.jsonl")) if not f.endswith(("_teoria.jsonl",)) and os.path.basename(f) not in ("teoria.jsonl", "redacao_propostas.jsonl"))
    for f in arqs:
        area = os.path.basename(f)[:-6]; rows, bad = ler(f)
        r = {"questoes": len(rows), "json_invalido": bad, "validas": 0, "motivos": collections.Counter(), "avisos": collections.Counter(), "ids_repetidos": 0, "ids_ja_no_estado": 0,
             "duplicadas": [], "gabarito_mais_longa": 0, "expl_enchimento": 0, "topicos": set(), "materias": set()}
        for q in rows:
            q = qc.normalizar(dict(q)); vistos[q.get("id")] += 1
            if vistos[q.get("id")] > 1: r["ids_repetidos"] += 1
            if q.get("id") in outros: r["ids_ja_no_estado"] += 1
            e, w = qc.estrutura(q, mats, fontes); r["avisos"].update(w)
            r["topicos"].add(q.get("topico")); r["materias"].add(q.get("materia"))
            if not e:
                hit, s, tipo = ix.query(q["enunciado"], q["alternativas"], skip="lote:" + q["id"])
                if hit: e = [f"duplicada:{tipo}:{hit}"]; r["duplicadas"].append(q["id"])
                else: ix.add("lote:" + q["id"], q["enunciado"], q["alternativas"]); r["validas"] += 1; r["gabarito_mais_longa"] += bool(qc.gabarito_mais_longa(q))
            r["motivos"].update(m.split(":")[0] + (":" + m.split(":")[1] if m.startswith(("topico", "materia")) else "") for m in e)
            if ENCHIMENTO.search(q.get("explicacao", "") + " ".join(map(str, q.get("alternativas", [])))): r["expl_enchimento"] += 1
        r["pct_mais_longa"] = round(100 * r["gabarito_mais_longa"] / r["validas"]) if r["validas"] else None
        r["teoria"] = teoria_de(os.path.join(base, area + "_teoria.jsonl"))
        out[area] = r
    return out

def md(lote, a):
    L = [f"# Recuperação de entregas — {lote}", "", "Auditoria somente leitura (`tool/content/api/recuperar.py`). `válidas` = passam em `qc.estrutura` e não são duplicadas; **não** significa aprovadas pedagogicamente.", "",
         "| Área | questões | válidas | rejeitáveis (motivos) | ids rep. | dupl. | %correta=mais longa | enchimento | teoria |", "|---|---:|---:|---|---:|---:|---:|---:|---|"]
    for k, r in a.items():
        t = r["teoria"]; ts = "ausente" if t is None else f"{t['fichas']} fichas" + (f" ({len(t['fichas_invalidas'])} inválidas)" if t["fichas_invalidas"] else "")
        L.append(f"| {k} | {r['questoes']} | {r['validas']} | {dict(r['motivos']) or '-'} | {r['ids_repetidos']} | {len(r['duplicadas'])} | {r['pct_mais_longa'] if r['pct_mais_longa'] is not None else 'n/d'} | {r['expl_enchimento']} | {ts} |")
    tot = lambda k: sum(r[k] for r in a.values())
    L += ["", f"**Total:** {tot('questoes')} questões em {len(a)} arquivos · {tot('validas')} válidas estruturalmente · {sum(1 for r in a.values() if r['teoria'])} teorias existentes · {sum(1 for r in a.values() if r['teoria'] is None)} ausentes."]
    return "\n".join(L) + "\n"

if __name__ == "__main__":
    lote = sys.argv[1]; a = auditar(lote)
    s = md(lote, a); print(s)
    if "--md" in sys.argv: open(os.path.join(ROOT, sys.argv[sys.argv.index("--md") + 1]), "w", encoding="utf-8", newline="\n").write(s)
    json.dump({k: {**v, "motivos": dict(v["motivos"]), "avisos": dict(v["avisos"]), "topicos": sorted(map(str, v["topicos"])), "materias": sorted(map(str, v["materias"]))} for k, v in a.items()},
              open(os.path.join(CONTENT, "state", f"recuperacao_{lote}.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
