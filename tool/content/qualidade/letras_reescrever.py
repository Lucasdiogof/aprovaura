"""Reescreve explicações que citam LETRAS de alternativas (embaralhadas => letras obsoletas) para citar o CONTEÚDO da alternativa.
Entrada: letras.json (id, correct_index, options, explanation) + SPEC (por posição: índice real da alternativa a que cada referência aponta, na ordem de ocorrência).
Saída: final.json [{id, antes, depois}]. Nada de gabarito/ordem/ids é tocado."""
import json, re, sys

def lbl(t, n=70):
    t = t.strip().rstrip(".")
    if len(t) > n:
        t = t[:n].rsplit(" ", 1)[0].rstrip(",;: ") + "…"
    return "«" + t + "»"

PAT = re.compile(r"""
 (?P<m1>\(alternativa\ (?P<l1>[A-E])\))
|(?P<m2>\b(?P<p2>[Aa]s?)\ alternativas?\ (?P<l2>[A-E](?:(?:,\ |\ e\ )[A-E])*))
|(?P<m3>\bGabarito\ [A-E]:)
|(?P<m4>(?:^|(?<=[.;:!?]\ ))(?P<l4>[A-E])\)\ (?P<e4>errada:\ )?)
|(?P<m6>(?<![\w(])[A-E]\ está\ correta)
|(?P<m5>\b(?P<p5>[Aa])\ (?P<l5>[A-E])(?=\ [a-zà-ú]))
""", re.X)

def reescrever(e, opts, ci, spec, manual=()):
    for a, b in manual:
        assert a in e, (a, e[:60]); e = e.replace(a, b)
    it = iter(spec); used = [0]
    def nxt():
        used[0] += 1; return next(it)
    def sub(m):
        if m.group("m1"): return "(opção " + lbl(opts[nxt()]) + ")"
        if m.group("m2"):
            ls = re.findall(r"[A-E]", m.group("l2")); ix = [nxt() for _ in ls]
            pl = m.group("p2").lower() == "as"
            pre = ("As" if m.group("p2")[0] == "A" else "as") if pl else m.group("p2")
            return pre + (" opções " if pl else " opção ") + " e ".join(lbl(opts[i]) for i in ix)
        if m.group("m3"): return "Resposta correta (" + lbl(opts[ci]) + "):"
        if m.group("m4"): return lbl(opts[nxt()]) + (" está errada: " if m.group("e4") else ": ")
        if m.group("m6"): return lbl(opts[ci]) + " está correta"
        if m.group("m5"): return m.group("p5") + " opção " + lbl(opts[nxt()])
    out = PAT.sub(sub, e)
    assert next(it, None) is None, "spec com sobra"
    return out

if __name__ == "__main__": print(__doc__)
