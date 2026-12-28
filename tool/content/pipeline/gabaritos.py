#!/usr/bin/env python3
"""Relatório da distribuição de gabaritos (só leitura; zero tokens) -> docs/content/DISTRIBUICAO_GABARITOS.md
  python gabaritos.py     compara o ESTADO bruto (como autorado/gerado) com a VISÃO EXPORTADA (após embaralhar.py)
População: legado (state/legacy_full.jsonl) + questões novas atuais não rejeitadas nem desatualizadas.
Recortes: acervo, origem, lote, matéria, tópico, dificuldade, categoria, família geradora, idioma. Alertas: qui-quadrado (gl=3, n>=40), sequências longas,
padrão cíclico A→B→C→D, repetição imediata e correta-mais-longa. Não força 25% em grupo pequeno."""
import collections, glob, json, math, os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import embaralhar as E
C = os.path.join(D, ".."); DOCS = os.path.join(D, "..", "..", "..", "docs", "content")
CHI_P01, CHI_P001 = 11.34, 16.27  # gl=3 (4 alternativas)
CHI_5 = {CHI_P01: 13.28, CHI_P001: 18.47}  # mesmos níveis com gl=4 (5 alternativas)
LETRAS = "ABCDE"
RUIDO_MIN = 40


def carregar():
    rows = []
    for l in open(os.path.join(C, "state", "legacy_full.jsonl"), encoding="utf-8"):
        if l.strip():
            q = json.loads(l)
            rows.append(dict(id=q["id"], alt=q["options"], g=q["correct_index"], lote="(legado)", origem="legado", materia=q["materia"],
                             topico=f"{q['materia']}.{q.get('topico', '')}", dif=q.get("difficulty"), cats=[], familia="", idioma="pt-BR", q=q, raw=True))
    for p in sorted(glob.glob(os.path.join(C, "batches", "lote-*", "estado", "questoes.jsonl"))):
        lote = p.split(os.sep)[-3]
        for l in open(p, encoding="utf-8"):
            if not l.strip(): continue
            q = json.loads(l)
            if not q.get("enunciado") or q.get("estado") in ("rejeitada", "desatualizada") or len(q.get("alternativas", [])) < 2: continue
            fam = next((t[7:] for t in q.get("tags", []) if t.startswith("gerador:")), "")
            rows.append(dict(id=q["id"], alt=q["alternativas"], g=q["gabarito"], lote=lote, origem=q.get("origem", "?"), materia=q.get("materia", "?"),
                             topico=q.get("topico", "?"), dif=q.get("dificuldade"), cats=q.get("categorias", []), familia=fam, idioma=q.get("idioma", "pt-BR"), q=q, raw=False))
    return rows


def exportada(r):
    """Índice da correta após embaralhar (mesma função usada no export-sql)."""
    q = dict(r["q"], id=r["id"])
    return E.aplicar(q)["correct_index" if r["raw"] else "gabarito"]


def chi2(cont, k=4):
    n = sum(cont.values()); e = n / k
    return sum((cont.get(i, 0) - e) ** 2 / e for i in range(k)) if n else 0.0


def maior_corrida(seq):
    m = c = 0; prev = None
    for x in seq:
        c = c + 1 if x == prev else 1; prev = x; m = max(m, c)
    return m


def zscore(obs, n, p):
    return (obs - n * p) / math.sqrt(n * p * (1 - p)) if n else 0.0


def alertas(seq4, mais_longa_n, limiar, k=4):
    n4 = len(seq4); a = []; limiar = limiar if k == 4 else CHI_5[limiar]
    if n4 < RUIDO_MIN: return a
    cont = collections.Counter(seq4)
    if chi2(cont, k) > limiar: a.append(f"desvio χ²={chi2(cont, k):.1f}")
    lim = max(7, math.ceil(math.log(n4, k)) + 3)
    if maior_corrida(seq4) >= lim: a.append(f"corrida {maior_corrida(seq4)}")
    ciclo = sum(1 for x, y in zip(seq4, seq4[1:]) if y == (x + 1) % k); rep = sum(1 for x, y in zip(seq4, seq4[1:]) if x == y)
    if abs(zscore(ciclo, n4 - 1, 1 / k)) > 3.3: a.append(f"ciclo ABCD z={zscore(ciclo, n4 - 1, 1 / k):.1f}")
    if abs(zscore(rep, n4 - 1, 1 / k)) > 3.3: a.append(f"repetição z={zscore(rep, n4 - 1, 1 / k):.1f}")
    if zscore(mais_longa_n, n4, 1 / k) > 3.3: a.append(f"correta+longa {100 * mais_longa_n / n4:.0f}%")
    return a


def tabela(rows, chave, titulo, limiar, min_linha=1):
    g = collections.defaultdict(list)
    for r in rows:
        k = chave(r)
        for kk in (k if isinstance(k, list) else [k]): g[kk or "(vazio)"].append(r)
    L = [f"### {titulo}\n", "| Grupo | alt. | n | A | B | C | D | E | χ² | correta+longa | alertas (bruto) | alertas (exportada) |", "|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|---|---|"]
    n_alerta = n_longa = 0
    for k, v in sorted(g.items(), key=lambda kv: -len(kv[1])):
      for na in (4, 5):  # 4 e 5 alternativas têm distribuição esperada diferente: nunca misturar
        v4 = sorted((r for r in v if len(r["alt"]) == na), key=lambda r: r["id"])
        if len(v4) < min_linha or not v4: continue
        bruto = [r["g"] for r in v4]; exp = [exportada(r) for r in v4]
        ml = sum(1 for r in v4 if max(range(na), key=lambda i: len(r["alt"][i])) == r["g"])
        ab, ae = alertas(bruto, ml, limiar, na), alertas(exp, ml, limiar, na)
        n_alerta += any(not x.startswith('correta+longa') for x in ae); n_longa += any(x.startswith('correta+longa') for x in ae)
        c = collections.Counter(exp); n = len(v4)
        pc = lambda i: f"{100 * c.get(i, 0) / n:.0f}%" if i < na else "-"
        peq = " _(amostra pequena)_" if n < RUIDO_MIN else ""
        L.append(f"| {k}{peq} | {na} | {n} | {pc(0)} | {pc(1)} | {pc(2)} | {pc(3)} | {pc(4)} | {chi2(c, na):.1f} | {100 * ml / n:.0f}% | {', '.join(ab) or '-'} | {', '.join(ae) or '-'} |")
    return L, n_alerta, n_longa


def main():
    rows = carregar(); tot = tl = 0
    L = ["# Distribuição dos gabaritos\n",
         "Gerado por `python tool/content/pipeline/gabaritos.py`. Colunas A–E (E só nas de 5 alternativas; as de 4 e 5 ficam em linhas separadas) = % de respostas corretas na **visão exportada** (após `embaralhar.py`); \"alertas (bruto)\" mostra o estado autorado/gerado antes do embaralhamento. Esperado em amostras grandes: ≈25% cada. Grupos com n<40 só informam (sem alerta). Só questões com 4 alternativas entram nas tabelas; outras quantidades são tratadas por `embaralhar.py`.\n"]
    x = collections.Counter(len(r["alt"]) for r in rows)
    L.append(f"Questões analisadas: **{len(rows):,}** (legado {sum(1 for r in rows if r['raw']):,} + novas {sum(1 for r in rows if not r['raw']):,}); por nº de alternativas: {dict(sorted(x.items()))}.")
    L.append(f"Questões dependentes de posição (não embaralhadas, sinalizadas): **{sum(1 for r in rows if E.dependente_de_posicao(r['alt']))}**.\n")
    for titulo, chave, lim, mn in [("Acervo completo", lambda r: "todas", CHI_P01, 1), ("Legado × novas", lambda r: "legado" if r["raw"] else "novas", CHI_P01, 1),
                                   ("Origem", lambda r: r["origem"], CHI_P01, 1), ("Dificuldade", lambda r: r["dif"], CHI_P01, 1), ("Categoria", lambda r: r["cats"] or ["(legado)"], CHI_P01, 1),
                                   ("Idioma", lambda r: r["idioma"], CHI_P01, 1), ("Lote", lambda r: r["lote"], CHI_P01, 1), ("Matéria", lambda r: r["materia"], CHI_P001, 1),
                                   ("Família geradora", lambda r: r["familia"] or None, CHI_P001, RUIDO_MIN), ("Tópico (só n ≥ 40)", lambda r: r["topico"], CHI_P001, RUIDO_MIN)]:
        t, na, nl = tabela([r for r in rows if chave(r) is not None], chave, titulo, lim, mn); tot += na; tl += nl; L += t + [""]
    L.append(f"**Grupos com alerta de posição (χ², corrida, ciclo, repetição) na visão exportada: {tot}. Grupos em que a correta tende a ser a mais longa: {tl}** (vieses herdados do legado/autoria; tratados por `tool/content/vies.py`, não por embaralhamento). Com muitos grupos (matéria, tópico, família) algum χ² alto pode ser acaso; os limiares são p<0,01 (grandes recortes) e p<0,001 (matéria/tópico/família). Investigar só se persistir.")
    os.makedirs(DOCS, exist_ok=True)
    open(os.path.join(DOCS, "DISTRIBUICAO_GABARITOS.md"), "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")
    print(f"gabaritos: {len(rows)} questões; alertas de posição (exportada): {tot}; correta+longa: {tl}")
    return tot, tl


if __name__ == "__main__":
    main()
