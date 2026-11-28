#!/usr/bin/env python3
"""Indicadores de cobertura curricular (só leitura; zero tokens) a partir da contagem canônica.
  python cobertura_curricular.py [--md docs/content/COBERTURA_CURRICULAR.md]
Mede, além do total: tópicos com ao menos K questões aprovadas, matérias com piso mínimo, fração da meta por matéria, distribuição por categoria/dificuldade/idioma/família geradora/estado.
Aprovada = publicável + aguardando revisão humana (aprovação AUTOMATIZADA); publicável = pronta no pipeline, NADA publicado em produção."""
import collections, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import canonica, qc  # noqa: E402

K = 3  # piso por tópico para contar como "coberto"
GRUPO = {"publicavel": "publicavel", "revisao_especializada_pendente": "humana", "rejeitada": "rejeitada"}


def main(md=None):
    rows = canonica.carregar(); leg = canonica.legado(); tot, *_ = canonica.contar(rows, leg)
    # reaplica a seleção canônica para obter as questões únicas
    reais = {i: q for i, q in rows.items() if q.get("enunciado")}; filhos = {q.get("reparo_de") for q in reais.values()}
    def raiz(i):
        s = set()
        while reais[i].get("reparo_de") in reais and i not in s: s.add(i); i = reais[i]["reparo_de"]
        return i
    lin = collections.defaultdict(list)
    for i in reais: lin[raiz(i)].append(i)
    atual = [max([i for i in ids if i not in filhos] or ids) for ids in lin.values()]
    vivas = [reais[a] for a in atual if reais[a]["estado"] != "desatualizada"]; vistos = {}; unicas = []
    for q in sorted(vivas, key=lambda q: ({"publicavel": 0, "revisao_especializada_pendente": 1}.get(q["estado"], 4), q["id"])):
        n = canonica.norm(q["enunciado"])
        if n in leg or n in vistos: continue
        vistos[n] = 1; unicas.append(q)
    cur = qc.carregar_curriculo(); c = json.load(open(os.path.join(canonica.RAIZ, "..", "curriculum", "curriculum.json"), encoding="utf-8"))
    meta = {s: v.get("meta") for s, v in c["existentes"].items()}
    for m in c["novas"]:
        if m["decisao"].startswith("incluir"): meta[m["slug"]] = m.get("meta")
    apro = [q for q in unicas if q["estado"] in ("publicavel", "revisao_especializada_pendente")]
    por_mat = collections.Counter(q["materia"] for q in apro); por_top = collections.Counter((q["materia"], q.get("topico")) for q in apro)
    cats = collections.Counter(c_ for q in apro for c_ in q.get("categorias", [])); dif = collections.Counter(q.get("dificuldade") for q in apro)
    idi = collections.Counter(q.get("idioma", "pt-BR") for q in apro); fam = collections.Counter(next((t[8:] for t in q.get("tags", []) if t.startswith("gerador:")), "(autoral/agente)") for q in apro)
    est = collections.Counter(GRUPO.get(q["estado"], "em_aberto") for q in unicas)
    topicos_total = sum(len(v["topicos"]) for v in cur.values()); cobertos = sum(1 for m, v in cur.items() for t in v["topicos"] if por_top[(m, t)] >= K)
    zero = [m for m in cur if por_mat[m] == 0]; piso = [m for m in cur if 0 < por_mat[m] < 20]
    L = ["# Cobertura curricular (gerada por `tool/content/pipeline/cobertura_curricular.py`)", "",
         f"Fonte de verdade: contagem canônica ({len(unicas)} questões únicas; aprovadas AUTOMATIZADAS = {len(apro)}: publicável + aguardando revisão humana). Nada publicado em produção. Legado ({len(leg)} enunciados) fora, só para dedupe.", "",
         "## Indicadores", "", f"- Matérias no currículo: **{len(cur)}**; com ao menos 1 questão aprovada: **{len(cur) - len(zero)}**; sem nenhuma: **{len(zero)}** {sorted(zero)[:15]}",
         f"- Matérias abaixo de 20 aprovadas: **{len(piso)}**", f"- Tópicos cobertos (≥{K} aprovadas): **{cobertos}/{topicos_total}** ({cobertos * 100 // max(topicos_total, 1)}%)",
         f"- Avanço sobre a meta de 20.000 únicas: **{len(apro)} aprovadas ({len(apro) * 100 / 20000:.1f}%)**; únicas totais {len(unicas)}", "",
         "## Estado (únicas)", "", "| estado | n |", "|---|---|"] + [f"| {k} | {v} |" for k, v in est.most_common()]
    L += ["", "## Categoria (aprovadas)", "", "| categoria | n |", "|---|---|"] + [f"| {k} | {v} |" for k, v in cats.most_common()]
    L += ["", "## Dificuldade (aprovadas)", "", "| dificuldade | n |", "|---|---|"] + [f"| {k} | {v} |" for k, v in dif.most_common()]
    L += ["", "## Idioma (aprovadas)", "", "| idioma | n |", "|---|---|"] + [f"| {k} | {v} |" for k, v in idi.most_common()]
    L += ["", "## Família geradora (aprovadas)", "", "| família | n |", "|---|---|"] + [f"| {k} | {v} |" for k, v in fam.most_common(40)]
    L += ["", "## Matéria: aprovadas × meta, tópicos cobertos", "", "| matéria | aprovadas | meta | % meta | tópicos cobertos |", "|---|---|---|---|---|"]
    for m in sorted(cur, key=lambda m: por_mat[m] / max(meta.get(m) or 1, 1)):
        tp = cur[m]["topicos"]; cb = sum(1 for t in tp if por_top[(m, t)] >= K); mt = meta.get(m) or 0
        L.append(f"| {m} | {por_mat[m]} | {mt or '—'} | {por_mat[m] * 100 // mt if mt else '—'}% | {cb}/{len(tp)} |")
    L += ["", "## Tópicos sem nenhuma questão aprovada (matérias com ≤ 40 tópicos; prioridade de produção)", ""]
    vazios = [(m, t) for m, v in cur.items() if len(v["topicos"]) <= 40 for t in sorted(v["topicos"]) if por_top[(m, t)] == 0]
    L += [f"- {m} · {t}" for m, t in vazios[:120]] + ([f"- … (+{len(vazios) - 120})"] if len(vazios) > 120 else [])
    out = "\n".join(L) + "\n"
    if md: open(md, "w", encoding="utf-8", newline="\n").write(out)
    print(f"únicas {len(unicas)} · aprovadas {len(apro)} · matérias sem aprovadas {len(zero)} · tópicos cobertos {cobertos}/{topicos_total} · tópicos vazios (≤40 tóp.) {len(vazios)}")


if __name__ == "__main__":
    a = sys.argv[1:]; main(a[a.index("--md") + 1] if "--md" in a else None)
