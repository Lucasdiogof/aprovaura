#!/usr/bin/env python3
"""Embaralhamento determinístico das alternativas (zero tokens). Vale para legado, autorais, geradas, recuperadas e traduzidas.
Regras: a permutação depende SÓ do id-raiz (sem sufixo de idioma) e do nº de alternativas, via SHA-256 → PT/EN/ES de uma mesma questão ficam na mesma ordem;
posição da correta e ordem dos distratores saem do hash (uniforme em grandes amostras, sem sequência previsível, sem quota forçada em grupos pequenos).
Questões que dependem de posição ("todas as anteriores", "A e B", "alternativa C"...) NÃO são embaralhadas: ficam como estão e são sinalizadas.
Letras citadas na explicação ("alternativa B", "letras A e C", "(D)") são remapeadas. `ordem_original[i]` = índice original da alternativa hoje na posição i (id estável).
O estado do pipeline não muda (resolução cega e revisões usam o índice original): o embaralhamento é aplicado na VISÃO exportada (export-sql) e nos relatórios.
  python embaralhar.py legado     proposta p/ o legado (state/embaralhamento_legado.jsonl; NÃO altera produção)"""
import hashlib, json, os, random, re, sys

SAL = "aura-embaralhar-v1"
LETRAS = "ABCDE"
POSICIONAL = re.compile(
    r"\b(todas|nenhuma|nenhum|ambas|as duas|as tr[eê]s)\s+(d?[aeo]s\s+)?(anteriores|alternativas|op[cç][oõ]es|acima|abaixo)\b|"
    r"\b(alternativas?|letras?|op[cç](?:[aã]o|[oõ]es))\s+(?-i:[A-E])\b|^\s*\(?(?-i:[A-E])\)\s|\b(?-i:[A-E])\s*(?:e|ou|,)\s*(?-i:[A-E])\s*$|"
    r"\b(item|alternativa|afirmativa)s?\s+(anterior|seguinte)|\bas\s+anteriores\b", re.I)
REF_LETRAS = re.compile(r"\b((?i:alternativas?|letras?|op[cç](?:[aã]o|[oõ]es)|itens?))(\s+)((?:[A-E](?:\s*(?:,|e|ou|/|a)\s*)?)+)\b")
REF_PAREN = re.compile(r"\(([A-E])\)")


def raiz_id(i):
    return re.sub(r"[-_.](en|es|pt|pt-br)$", "", str(i), flags=re.I)


def dependente_de_posicao(alts):
    return any(POSICIONAL.search(a or "") for a in alts)


def permutacao(q):
    """new[i] = old[perm[i]]; None se a questão depende de posição ou tem <3 alternativas."""
    alts = q.get("alternativas") or q.get("options") or []; n = len(alts)
    if n < 3 or n > 5 or dependente_de_posicao(alts): return None
    rng = random.Random(int(hashlib.sha256(f"{SAL}|{raiz_id(q['id'])}|{n}".encode()).hexdigest(), 16))
    c = q.get("gabarito", q.get("correct_index"))
    t = rng.randrange(n); outros = [i for i in range(n) if i != c]; rng.shuffle(outros)
    perm = outros[:t] + [c] + outros[t:]
    return perm


def remapear_letras(txt, perm):
    inv = {old: new for new, old in enumerate(perm)}
    troca = lambda m: LETRAS[inv[LETRAS.index(m.group(0))]] if LETRAS.index(m.group(0)) < len(perm) else m.group(0)
    txt = REF_LETRAS.sub(lambda m: m.group(1) + m.group(2) + re.sub(r"\b[A-E]\b", troca, m.group(3)), txt)
    return REF_PAREN.sub(lambda m: "(" + troca(re.match(".", m.group(1))) + ")", txt)


def aplicar(q):
    """Cópia da questão com alternativas/gabarito/explicação coerentes; sem efeito se já embaralhada ou posicional."""
    if q.get("embaralhada"): return q
    if q.get("preserve_option_order"): return dict(q, embaralhada=False, embaralhar_motivo="ordem_fixa")  # a ordem faz parte da questão (ex.: "I e II apenas")
    perm = permutacao(q)
    if perm is None: return dict(q, embaralhada=False, embaralhar_motivo="dependente_de_posicao" if (q.get("alternativas") or q.get("options")) else "n_alternativas")
    k = "alternativas" if "alternativas" in q else "options"; gk = "gabarito" if "gabarito" in q else "correct_index"; ek = "explicacao" if "explicacao" in q else "explanation"
    out = dict(q); out[k] = [q[k][i] for i in perm]; out[gk] = perm.index(q[gk])
    if q.get(ek): out[ek] = remapear_letras(q[ek], perm)
    out["ordem_original"] = perm; out["embaralhada"] = True
    return out


def letra(q):
    return LETRAS[q.get("gabarito", q.get("correct_index"))]


def legado():
    D = os.path.dirname(os.path.abspath(__file__)); src = os.path.join(D, "..", "state", "legacy_full.jsonl"); dst = os.path.join(D, "..", "state", "embaralhamento_legado.jsonl")
    import collections
    a, d, nao = collections.Counter(), collections.Counter(), 0
    with open(dst, "w", encoding="utf-8", newline="\n") as f:
        for l in open(src, encoding="utf-8"):
            if not l.strip(): continue
            q = json.loads(l); p = permutacao(q); a[q["correct_index"]] += 1
            if p is None: nao += 1; d[q["correct_index"]] += 1; continue
            d[p.index(q["correct_index"])] += 1; f.write(json.dumps({"id": q["id"], "ordem_original": p}) + "\n")
    print("legado antes:", dict(sorted(a.items())), "depois:", dict(sorted(d.items())), "posicionais (mantidas):", nao, "->", os.path.relpath(dst))


if __name__ == "__main__":
    if sys.argv[1:] == ["legado"]: legado()
    else: print(__doc__)
