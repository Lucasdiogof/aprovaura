#!/usr/bin/env python3
"""Autocorreção da AUTORIA (não substitui a revisão independente nem altera nada): confere um JSONL de questões contra os defeitos
mais recorrentes dos pareceres do lote-0006 e lista, por questão, o que corrigir ANTES de entregar.
  python autocheck.py <arquivo.jsonl> [...]      saída 1 se houver alerta (o agente corrige e roda de novo; lista vazia = pode entregar)
Heurísticas, não prova: alerta é para olhar, ausência de alerta não aprova a questão."""
import json, os, re, sys, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
try: import qc; NORM = set(qc.NORMATIVAS)
except Exception: NORM = set()

ABS = re.compile(r"\b(sempre|nunca|jamais|exclusivamente|unicamente|apenas|somente|todos|nenhum|nenhuma|em qualquer hip[óo]tese|invariavelmente)\b", re.I)
POS = re.compile(r"\b(alternativa|letra|item)\s+[a-d]\b|\b(primeira|segunda|terceira|quarta|[úu]ltima)\s+(alternativa|op[çc][ãa]o)\b|\bop[çc][ãa]o\s+[a-d]\b", re.I)
DOSS = re.compile(r"dossi[êe]|conforme o texto acima|segundo o enunciado do dossi", re.I)
ENCH = re.compile(r"[ée] importante (destacar|ressaltar|lembrar|salientar)|vale (a pena )?(destacar|ressaltar|lembrar)|de (forma|maneira) (geral|ampla)", re.I)


def palavras(s): return set(re.findall(r"\w{3,}", s.lower()))


def checar(q):
    a = q.get("alternativas") or []; g = q.get("gabarito"); f = []
    if len(a) not in (4, 5) or not isinstance(g, int) or not 0 <= g < len(a): return ["estrutura: 4 ou 5 alternativas e gabarito dentro do intervalo (0-3 com 4; 0-4 com 5)"]
    L = [len(x) for x in a]; certa = L[g]; outras = [x for i, x in enumerate(L) if i != g]
    if certa >= 1.15 * max(outras): f.append("tamanho: a correta é a mais longa por margem (encurte-a ou detalhe os distratores no mesmo nível)")
    if certa <= 0.75 * (sum(outras) / len(outras)): f.append("tamanho: a correta é bem mais curta que os distratores (viés inverso: não infle distrator com 'explicação do erro')")
    ab = [i for i, x in enumerate(a) if i != g and ABS.search(x)]
    if len(ab) >= 2 and not ABS.search(a[g]): f.append(f"distratores_absolutos: {len(ab)} distratores usam sempre/nunca/apenas...; a correta não (entrega o gabarito)")
    for i in range(len(a)):
        for j in range(i + 1, len(a)):
            A, B = palavras(a[i]), palavras(a[j])
            # alternativas curtas/numéricas diferem só pelo valor: não são duplicata
            if len(A) >= 4 and len(B) >= 4 and len(A & B) / len(A | B) >= 0.8: f.append(f"quase_duplicada: alternativas {i} e {j} dizem quase o mesmo")
    if any(x < 0.35 * certa for i, x in enumerate(L) if i != g): f.append("distrator_curto_demais: distrator com <35% do tamanho da correta (caricato/descartável)")
    e = q.get("explicacao") or ""
    if POS.search(e): f.append("explicacao_posicional: cite o CONTEÚDO da alternativa, não 'alternativa B/primeira'")
    if ENCH.search(e): f.append("explicacao_enchimento: frase genérica de enchimento")
    if DOSS.search(q.get("enunciado", "") + " " + e): f.append("dossie_no_texto: enunciado/explicação não pode depender do dossiê")
    if q.get("dificuldade") == "dificil" and len(q.get("enunciado", "")) < 160 and not re.search(r"\d", q.get("enunciado", "")): f.append("dificil_suspeita: enunciado curto, sem dados e sem etapas; é recordação? rebaixe para medio/facil")
    if "enem" in (q.get("categorias") or []) and q.get("materia") in NORM: f.append("categoria: matéria normativa ancorada em dispositivo literal => só 'concurso'")
    return f


def main(paths):
    ruim = 0
    for p in paths:
        rows = [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]; dif = collections.Counter(r.get("dificuldade") for r in rows)
        longest = sum(1 for r in rows if len(r.get("alternativas") or []) in (4, 5) and isinstance(r.get("gabarito"), int) and 0 <= r["gabarito"] < len(r["alternativas"]) and len(r["alternativas"][r["gabarito"]]) == max(map(len, r["alternativas"])) and sorted(map(len, r["alternativas"]))[-1] > sorted(map(len, r["alternativas"]))[-2])
        pos = collections.Counter(r.get("gabarito") for r in rows)
        print(f"{os.path.basename(p)}: {len(rows)} questões · dificuldade {dict(dif)} · gabarito {[pos.get(i, 0) for i in range(max([len(r.get("alternativas") or []) for r in rows] + [4]))]} · correta mais longa em {longest * 100 // max(1, len(rows))}%")
        if rows and longest / len(rows) > 0.35: print("  ALERTA arquivo: correta é a mais longa em >35% — reequilibre"); ruim += 1
        if rows and dif["dificil"] / len(rows) > 0.25: print("  ALERTA arquivo: >25% 'dificil' — dificuldade é por mérito, não por cota; revise cada uma")
        for r in rows:
            for x in checar(r): print(f"  {r.get('id')}: {x}"); ruim += 1
    print("OK: nenhum alerta" if not ruim else f"{ruim} alerta(s): corrija e rode de novo"); return 1 if ruim else 0


if __name__ == "__main__": sys.exit(main(sys.argv[1:]))
