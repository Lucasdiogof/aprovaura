#!/usr/bin/env python3
"""Auditoria de pistas de redação nas alternativas (só leitura; zero tokens) -> docs/content/VIES_ALTERNATIVAS.md e state/vies_auditoria.json
  python vies_alternativas.py
Mede, por recorte (legado/novas, origem, lote, matéria, família): correta mais longa (vs taxa-base esperada), correta mais técnica (palavras longas),
absolutos nos distratores (sempre/nunca/apenas...), hedge na correta (em regra/geralmente...), distratores caricaturais, enchimento repetido
(sufixos idênticos em muitas alternativas), estrutura (vírgulas/abertura) e sobreposição lexical com o enunciado. NÃO propõe igualar comprimentos.
Alerta só com n>=40, z>3,3 E efeito >= 8 pontos percentuais. O que corrigir: a CAUSA (template/protocolo), não cada questão do legado."""
import collections, json, math, os, re, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
import gabaritos as G
DOCS = G.DOCS
ABS = re.compile(r"\b(sempre|nunca|jamais|apenas|somente|s[oó]|exclusivamente|unicamente|invariavelmente|totalmente|todos|todas|qualquer|nenhum[a]?|em nenhuma hip[oó]tese|necessariamente|absolutamente)\b", re.I)
HEDGE = re.compile(r"\b(em regra|geralmente|em princ[ií]pio|costuma|pode|podem|normalmente|em geral|tende|tendem|desde que|salvo|em certos casos|conforme)\b", re.I)
CARIC = re.compile(r"\b(absurd[oa]|rid[ií]cul[oa]|in[uú]til|sem qualquer (rela[cç][aã]o|fundamento|import[aâ]ncia)|nenhuma import[aâ]ncia|nada tem a ver|por mero capricho|aleatori[ao]|obrigatoriamente em todos os casos)\b", re.I)
PALAVRA = re.compile(r"[\wÀ-ÿ]+", re.U)
MIN_N, Z, EFEITO = 40, 3.3, 0.08


def palavras(s): return [w.lower() for w in PALAVRA.findall(s)]
def long_pal(s): return sum(1 for w in palavras(s) if len(w) >= 12)


def unica_maior(vals, c):
    m = max(vals); return vals.count(m) == 1 and vals[c] == m


def tem_unica_maior(vals):
    return vals.count(max(vals)) == 1


def medir(rows):
    """Taxas por questão (4 ou 5 alternativas; a base esperada usa 1/n de cada questão) com base esperada sob ausência de viés."""
    r = collections.Counter(); r["n"] = 0
    for x in rows:
        alt, c = x["alt"], x["g"]
        k = len(alt)
        if k not in (4, 5): continue
        r["n"] += 1; L = [len(a) for a in alt]; dist = [a for i, a in enumerate(alt) if i != c]
        for nome, vals in (("len", L), ("pal", [long_pal(a) for a in alt]), ("virg", [a.count(",") + a.count(";") for a in alt])):
            r[f"base_{nome}"] += (1 / k) if tem_unica_maior(vals) else 0  # P(correta = única maior) sob aleatoriedade
            r[f"obs_{nome}"] += 1 if unica_maior(vals, c) else 0
        enun = set(palavras(x["q"].get("enunciado", ""))); ov = [len(enun & set(palavras(a))) / (len(set(palavras(a))) or 1) for a in alt]
        r["base_ov"] += (1 / k) if tem_unica_maior(ov) else 0; r["obs_ov"] += 1 if unica_maior(ov, c) else 0
        # absolutos/hedge/caricatura: taxa por alternativa, correta x distratores
        for chave, rx in (("abs", ABS), ("hedge", HEDGE), ("caric", CARIC)):
            r[f"{chave}_c"] += 1 if rx.search(alt[c]) else 0; r[f"{chave}_d"] += sum(1 for a in dist if rx.search(a))
        # abertura diferente: todos os distratores começam com a mesma palavra e a correta não (ou vice-versa)
        ab = [(palavras(a) or [""])[0] for a in alt]; r["abert_dif"] += 1 if len({ab[i] for i in range(k) if i != c}) == 1 and ab[c] not in {ab[i] for i in range(k) if i != c} else 0
    return r


def z(obs, n, p): return (obs - n * p) / math.sqrt(n * p * (1 - p)) if n and 0 < p < 1 else 0.0


def alertas(r):
    n = r["n"]; a = []
    if n < MIN_N: return a
    for nome, rot in (("len", "correta+longa"), ("pal", "correta+técnica"), ("virg", "correta+complexa (vírgulas)"), ("ov", "correta+próxima do enunciado")):
        p = r[f"base_{nome}"] / n; o = r[f"obs_{nome}"] / n
        if z(r[f"obs_{nome}"], n, p) > Z and o - p >= EFEITO: a.append(f"{rot} {100 * o:.0f}% (esperado {100 * p:.0f}%)")
    for chave, rot, inverso in (("abs", "absolutos só nos distratores", True), ("hedge", "hedge só na correta", False), ("caric", "distratores caricaturais", True)):
        c, d = r[f"{chave}_c"] / n, r[f"{chave}_d"] / (3 * n)
        if inverso and d > 2 * c + 0.03 and d >= 0.08: a.append(f"{rot}: {100 * d:.0f}% dos distratores × {100 * c:.0f}% das corretas")
        if not inverso and c > 2 * d + 0.03 and c >= 0.08: a.append(f"{rot}: {100 * c:.0f}% das corretas × {100 * d:.0f}% dos distratores")
    if r["abert_dif"] / n > 0.1: a.append(f"abertura da correta destoa dos distratores em {100 * r['abert_dif'] / n:.0f}%")
    return a


def enchimento(rows, k=5, minimo=8):
    """Sufixos de k palavras repetidos em >= `minimo` alternativas de questões diferentes (frase de enchimento/modelo); devolve {sufixo: (n_dist, n_corretas)}."""
    cont = collections.defaultdict(lambda: [0, 0])
    for x in rows:
        for i, a in enumerate(x["alt"]):
            p = palavras(a)
            if len(p) > k + 3: cont[" ".join(p[-k:])][0 if i != x["g"] else 1] += 1
    return {s: v for s, v in cont.items() if sum(v) >= minimo}


def tabela(rows, chave, titulo, so_alerta=False, limite=60):
    g = collections.defaultdict(list)
    for x in rows: g[chave(x) or "(vazio)"].append(x)
    L = [f"### {titulo}\n", "| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |", "|---|--:|--:|--:|--:|--:|---|"]; nal = 0; linhas = []
    for k, v in sorted(g.items(), key=lambda kv: -len(kv[1])):
        r = medir(v); n = r["n"]
        if n == 0: continue
        al = alertas(r); nal += bool(al)
        if so_alerta and not al: continue
        linhas.append(f"| {k}{' _(n<40)_' if n < MIN_N else ''} | {n} | {100 * r['obs_len'] / n:.0f}% | {100 * r['base_len'] / n:.0f}% | {100 * r['obs_pal'] / n:.0f}% | {100 * r['abs_d'] / (3 * n):.0f}%×{100 * r['abs_c'] / n:.0f}% | {'; '.join(al) or '-'} |")
    return L + linhas[:limite], nal, len(g)


NUM = re.compile(r"-?\d{1,3}(?:\.\d{3})*(?:,\d+)?|-?\d+(?:,\d+)?")


def valor(a):
    m = NUM.search(a)
    try: return float(m.group(0).replace(".", "").replace(",", ".")) if m else None
    except ValueError: return None


def ranks_numericos(rows):
    """Por família geradora: distribuição do posto da correta na ordem numérica das alternativas (0=menor..3=maior). Posto fixo = pista que o embaralhamento NÃO remove."""
    g = collections.defaultdict(collections.Counter)
    for x in rows:
        k = len(x["alt"])
        if not x["familia"] or k not in (4, 5): continue
        v = [valor(a) for a in x["alt"]]
        if None in v or len(set(v)) < k: continue
        g[(x["familia"], k)][sorted(v).index(v[x["g"]])] += 1
    out = []
    for (f, k), c in g.items():
        n = sum(c.values())
        if n < MIN_N: continue
        chi = G.chi2(c, k); out.append((f if k == 4 else f"{f} (5 alt.)", n, [c.get(i, 0) for i in range(k)], chi, k))
    return sorted(out, key=lambda t: -t[3])


def main():
    rows = G.carregar(); res = {}
    L = ["# Viés de redação das alternativas\n",
         "Gerado por `python tool/content/pipeline/vies_alternativas.py` (só leitura). O embaralhamento corrige a posição da correta, **não** pistas de redação. "
         "Medidas: *correta+longa* = correta é a única mais longa (esperado ≈ 25% × fração de questões com maior única); *correta+técnica* = mais palavras de ≥12 letras; "
         "*absolutos* = sempre/nunca/apenas/somente… (taxa por distrator × por correta); hedge, caricatura, enchimento repetido, estrutura e sobreposição com o enunciado. "
         "Alerta: n≥40, z>3,3 e efeito ≥ 8 p.p. **Não** se corrige igualando comprimentos nem acrescentando palavras inúteis: corrige-se a causa (template/protocolo).\n"]
    tot = medir(rows); n = tot["n"]; al = alertas(tot)
    L.append(f"Questões analisadas (4 ou 5 alternativas): **{n:,}**. Acervo: correta+longa {100 * tot['obs_len'] / n:.0f}% (esperado {100 * tot['base_len'] / n:.0f}%); correta+técnica {100 * tot['obs_pal'] / n:.0f}% (esperado {100 * tot['base_pal'] / n:.0f}%); alertas: {'; '.join(al) or '-'}.\n")
    secoes = [("Legado × novas", lambda x: "legado" if x["raw"] else "novas", False), ("Origem", lambda x: x["origem"], False), ("Matéria (todas)", lambda x: x["materia"], False),
              ("Lote", lambda x: x["lote"], False), ("Família geradora (só com alerta)", lambda x: x["familia"] or None, True), ("Dificuldade", lambda x: x["dif"], False)]
    nal = 0
    for t, ch, so in secoes:
        sub = [x for x in rows if ch(x) is not None]; tb, na, _ = tabela(sub, ch, t, so); L += tb + [""]; nal += na; res[t] = na
    rk = ranks_numericos(rows); ruins = [t for t in rk if t[3] > (G.CHI_P001 if t[4] == 4 else G.CHI_5[G.CHI_P001])]
    L.append("### Posto numérico da correta (famílias geradoras; menor→maior; χ² p<0,001: 16,3 com 4 alternativas, 18,5 com 5)\n"); L.append("| Família | n | menor | 2º | 3º | 4º | maior | χ² |\n|---|--:|--:|--:|--:|--:|--:|--:|")
    for f, n_, c, chi, k_ in ruins[:40]: L.append(f"| {f} | {n_} | " + " | ".join(f"{100 * v / n_:.0f}%" for v in c[:-1]) + (" | -" if k_ == 4 else "") + f" | {100 * c[-1] / n_:.0f}% | {chi:.0f} |")
    if not ruins: L.append("| (nenhuma com posto fixo) | - | - | - | - | - | - | - |")
    L.append(f"\n{len(ruins)} de {len(rk)} famílias com posto numérico previsível (o embaralhamento corrige a letra, não o posto: corrigir no `distratores` da família).\n")
    ench = enchimento([x for x in rows if not x["raw"]]); L.append("### Enchimento repetido (sufixo de 5 palavras em ≥8 alternativas de questões diferentes; apenas questões novas)\n")
    L.append("| Sufixo | nos distratores | na correta |\n|---|--:|--:|")
    for s, v in sorted(ench.items(), key=lambda kv: -sum(kv[1]))[:25]: L.append(f"| …{s} | {v[0]} | {v[1]} |")
    if not ench: L.append("| (nenhum) | - | - |")
    L.append(f"\n**Grupos com alerta: {nal}**. Causas e correções: ver `PROTOCOLO_ESPECIALISTA.md` (seção Alternativas naturais) e `pipeline/qc.py` (aviso `pista_comprimento` no ingest).")
    os.makedirs(DOCS, exist_ok=True); open(os.path.join(DOCS, "VIES_ALTERNATIVAS.md"), "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")
    json.dump({"questoes": n, "grupos_com_alerta": nal, "acervo": {k: tot[k] for k in tot}, "enchimento": len(ench)}, open(os.path.join(G.C, "state", "vies_auditoria.json"), "w", encoding="utf-8"), indent=1)
    print(f"vies: {n} questões; grupos com alerta: {nal}; sufixos de enchimento: {len(ench)}"); return nal


if __name__ == "__main__":
    main()
