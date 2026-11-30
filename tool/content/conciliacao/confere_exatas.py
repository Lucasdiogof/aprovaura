"""Conferencia INDEPENDENTE POR CODIGO do gabarito das questoes numericas/logicas em producao (somente leitura; NAO altera gabarito).
Camadas:
  A (todas): A1 duas alternativas numericamente equivalentes (duas corretas); A2 'O valor correto e X' da explicacao x alternativa marcada;
             A3 igualdades aritmeticas da explicacao (lhs = rhs) avaliadas por codigo.
  B (familias): o enunciado e lido por regex, a conta e refeita aqui (math/fractions/sympy) SEM olhar gabarito nem explicacao e comparada com a alternativa marcada.
Saida: C:\\dev\\aura-backups\\20261201_conciliacao\\conferencia_exatas.json (divergencias + cobertura). Nada e escrito no banco.
  python confere_exatas.py"""
import collections, itertools, json, math, os, re, sys
from fractions import Fraction
OUT = r"C:\dev\aura-backups\20261201_conciliacao"
NUM = re.compile(r"-?\d{1,3}(?:\.\d{3})+(?:,\d+)?|-?\d+(?:,\d+)?")
MINUS = str.maketrans({"\u2212": "-", "\u2013": "-"})


def f(s):
    s = s.replace(".", "") if re.fullmatch(r"-?\d{1,3}(?:\.\d{3})+(?:,\d+)?", s) else s
    return float(s.replace(",", "."))


def nums(t): return [f(x) for x in NUM.findall(t.translate(MINUS))]


def decimals(s):
    m = NUM.search(s.translate(MINUS)); return len(m.group(0).split(",")[1]) if m and "," in m.group(0) else 0


def optval(o):
    o = o.translate(MINUS); m = re.search(r"(-?\d+)\s*/\s*(\d+)", o)
    if m and not re.search(r"\d,\d", o): return int(m.group(1)) / int(m.group(2)), 0
    m = NUM.search(o)
    return (f(m.group(0)), decimals(o)) if m else (None, 0)


def bate(calc, o):
    v, d = optval(o)
    return v is not None and abs(calc - v) <= 0.5 * 10 ** (-d) + 1e-9


# ---------------- camada B: solvers por familia (retornam float ou None) ----------------
def C(n, k): return math.comb(int(n), int(k))


def s_filhos(p):
    ps = re.findall(r"(\d+) filhos?: (\d+) fam", p)
    if not ps: return None
    N = sum(int(b) for _, b in ps); q = p.split("?")[0].split(". ")[-1] if "?" in p else p
    if "médio de filhos" in p: return sum(int(a) * int(b) for a, b in ps) / N
    m = re.search(r"exatamente (\d+) filhos?", p)
    if m and "percentual" in p: return dict((int(a), int(b)) for a, b in ps)[int(m.group(1))] / N * 100
    return None


def s_regressao(p):
    m = re.search(r"\((-?\d+), (-?\d+)\) e \((-?\d+), (-?\d+)\)\. Qual é o valor previsto de y para x = (-?\d+)", p)
    if not m: return None
    x1, y1, x2, y2, x = map(int, m.groups()); return y1 + (y2 - y1) / (x2 - x1) * (x - x1)


def mediana(v):
    v = sorted(v); n = len(v); return v[n // 2] if n % 2 else (v[n // 2 - 1] + v[n // 2]) / 2


def lista(p):
    m = re.search(r"(?:são|foram|:)\s*(\d+(?:, \d+)+)", p.replace(" e ", ", "))
    return [int(x) for x in m.group(1).split(", ")] if m else None


def s_iqr(p):
    if "amplitude interquartil" not in p: return None
    v = lista(p.split("Calcule")[0]); v = sorted(v); n = len(v); h = n // 2
    lo, hi = v[:h], v[h + (n % 2):]; return mediana(hi) - mediana(lo)


def s_mediana(p):
    if "mediana" not in p.split("?")[0].split(". ")[-1]: return None
    v = lista(p); return mediana(v) if v else None


def s_dp_var(p):
    q = p.split(". ")[-1]
    v = lista(p)
    if not v: return None
    mu = sum(v) / len(v)
    if "variância populacional" in q: return sum((x - mu) ** 2 for x in v) / len(v)
    if "desvio padrão" in q and "população" in p: return math.sqrt(sum((x - mu) ** 2 for x in v) / len(v))
    if "desvio padrão" in q and "amostra" in p: return math.sqrt(sum((x - mu) ** 2 for x in v) / (len(v) - 1))
    return None


def s_juros_taxa(p):
    m = re.search(r"capital de R\$ ([\d.,]+) rendeu um montante de R\$ ([\d.,]+) em (\d+) meses, a juros compostos\. Qual foi a taxa mensal", p)
    if not m: return None
    c, mo, n = f(m.group(1)), f(m.group(2)), int(m.group(3)); return ((mo / c) ** (1 / n) - 1) * 100


def s_real(p):
    m = re.search(r"rendeu (\d+(?:,\d+)?)% no ano, em que a inflação foi de (\d+(?:,\d+)?)%\. Qual foi o rendimento real", p)
    if not m: return None
    return ((1 + f(m.group(1)) / 100) / (1 + f(m.group(2)) / 100) - 1) * 100


def s_desconto(p):
    m = re.search(r"duplicata de R\$ ([\d.,]+) é descontada (\d+) meses antes do vencimento em uma operação de desconto comercial simples, com taxa de (\d+(?:,\d+)?)% ao mês\. Qual é o valor líquido", p)
    if not m: return None
    return f(m.group(1)) * (1 - f(m.group(3)) / 100 * int(m.group(2)))


def s_polinomio(p):
    m = re.search(r"P\(x\) = ([^,]+), qual é o valor de P\((-?\d+)\)", p)
    if not m: return None
    e = m.group(1).translate(MINUS).replace("²", "**2").replace("³", "**3").replace("^", "**")
    e = re.sub(r"(\d)x", r"\1*x", e); e = re.sub(r"(?<![\d*])x", "x", e)
    x = int(m.group(2)); return float(eval(e, {"x": x}))


def s_conjuntos(p):
    m = re.search(r"pesquisa com (\d+) estudantes, (\d+) praticam \w+, (\d+) praticam \w+ e (\d+) praticam os dois", p)
    if not m: return None
    t, a, b, ab = map(int, m.groups())
    if "pelo menos um" in p: return a + b - ab
    if "nenhum" in p: return t - (a + b - ab)
    return None


def s_equilibrio(p):
    m = re.search(r"Qd = (\d+) [−-] (\d+)P e a oferta é Qs = (\d+) \+ (\d+)P", p.translate(MINUS).replace("-", "-"))
    q = p.translate(MINUS)
    m = re.search(r"Qd = (\d+) - (\d+)P e a oferta é Qs = (\d+) \+ (\d+)P\. Qual é o preço de equilíbrio", q)
    if not m: return None
    a, b, c, d = map(int, m.groups()); return (a - c) / (b + d)


def s_sequencia(p):
    m = re.search(r"próximo termo da sequência ([\d, -]+), \.\.\.", p)
    if not m: return None
    v = [int(x) for x in m.group(1).split(", ")]
    d = {b - a for a, b in zip(v, v[1:])}
    if len(d) == 1: return v[-1] + d.pop()
    if 0 not in v and len({Fraction(b, a) for a, b in zip(v, v[1:])}) == 1: return float(v[-1] * Fraction(v[1], v[0]))
    return None


def s_det(p):
    m = re.search(r"determinante da matriz A = \[\[(-?\d+), (-?\d+)\], \[(-?\d+), (-?\d+)\]\]", p)
    if not m: return None
    a, b, c, d = map(int, m.groups()); return a * d - b * c


def s_lucro_bruto(p):
    m = re.search(r"receita bruta R\$ ([\d.]+), deduções R\$ ([\d.]+), custo das mercadorias vendidas R\$ ([\d.]+)", p)
    if not m or "lucro bruto" not in p: return None
    r, d, c = (f(x) for x in m.groups()); return r - d - c


def reta(p):
    q = p.translate(MINUS).replace(" ", "")
    m = re.search(r"(-?\d*)x([+-]\d*)y([+-]\d+)=0", q)
    pt = re.findall(r"\((-?\d+),(-?\d+)\)", q)
    if not m or not pt: return None
    cf = lambda s: -1 if s == "-" else 1 if s in ("", "+") else int(s)
    return cf(m.group(1)), cf(m.group(2)), int(m.group(3)), int(pt[-1][0]), int(pt[-1][1])


def s_dist_pr(p):
    if "distância" not in p or "reta" not in p and "estrada" not in p and "cerca" not in p: return None
    r = reta(p)
    if not r: return None
    a, b, c, x, y = r; return abs(a * x + b * y + c) / math.hypot(a, b)


def s_dist_pp(p):
    m = re.search(r"distância entre os pontos A\((-?\d+), (-?\d+)\) e B\((-?\d+), (-?\d+)\)", p)
    if not m: return None
    a, b, c, d = map(int, m.groups()); return math.hypot(a - c, b - d)


def s_energia(p):
    m = re.search(r"aparelho de ([\d.]+) W funciona (\d+) horas por dia durante (\d+) dias\. Sendo o preço do kWh igual a R\$ ([\d,]+), qual é o custo", p)
    if not m: return None
    return f(m.group(1)) / 1000 * int(m.group(2)) * int(m.group(3)) * f(m.group(4))


def s_deprec(p):
    m = re.search(r"custou R\$ ([\d.]+), tem vida útil de (\d+) anos e valor residual de R\$ ([\d.]+)\. Pelo método linear, qual é o valor contábil \(líquido\) após (\d+) anos", p)
    if not m: return None
    c, v, r, n = f(m.group(1)), int(m.group(2)), f(m.group(3)), int(m.group(4)); return c - (c - r) / v * n


def s_var_pct(p):
    m = re.search(r"mostra: ((?:\d{4}: \d+(?:; )?)+)\. Qual foi a variação percentual das vendas de (\d{4}) para (\d{4})", p)
    if not m: return None
    d = {a: int(b) for a, b in re.findall(r"(\d{4}): (\d+)", m.group(1))}; return (d[m.group(3)] / d[m.group(2)] - 1) * 100


def s_cinema(p):
    m = re.search(r"(\d+) ingressos, entre inteiras \(R\$ (\d+)\) e meias-entradas \(R\$ (\d+)\), arrecadando R\$ ([\d.]+)\. Quantos ingressos do tipo meia", p)
    if not m: return None
    t, pi, pm, tot = int(m.group(1)), int(m.group(2)), int(m.group(3)), f(m.group(4)); return (t * pi - tot) / (pi - pm)


def s_ponderada(p):
    m = re.search(r"prova \(peso (\d+)\), trabalho \(peso (\d+)\) e participação \(peso (\d+)\)\. Um aluno obteve (\d+), (\d+) e (\d+)", p)
    if not m: return None
    w, n = list(map(int, m.groups()[:3])), list(map(int, m.groups()[3:])); return sum(a * b for a, b in zip(w, n)) / sum(w)


def s_cosseno(p):
    m = re.search(r"formam (\d+)°.*?(?:percorre|estão a) (\d+) km e o outro (\d+) km|formam (\d+)° entre si\. Após algumas horas, estão a (\d+) km e (\d+) km", p)
    if not m: return None
    g = [x for x in m.groups() if x is not None]; th, a, b = int(g[0]), int(g[1]), int(g[2])
    return math.sqrt(a * a + b * b - 2 * a * b * math.cos(math.radians(th)))


def s_pa_soma(p):
    m = re.search(r"primeira fileira tem (\d+) poltronas e cada fileira seguinte tem (\d+) poltronas a mais que a anterior\. Quantas poltronas há no total em (\d+) fileiras", p)
    if not m: return None
    a, r, n = map(int, m.groups()); return n * (2 * a + (n - 1) * r) / 2


def s_matprod(p):
    m = re.search(r"Dadas A = (\[\[.*?\]\]) e B = (\[\[.*?\]\]), qual é o elemento da linha (\d) e coluna (\d) da matriz produto", p)
    if not m: return None
    A, B = json.loads(m.group(1)), json.loads(m.group(2)); i, j = int(m.group(3)) - 1, int(m.group(4)) - 1
    return sum(A[i][k] * B[k][j] for k in range(len(B)))


def s_ccl(p):
    m = re.search(r"ativo circulante de R\$ ([\d.]+), estoques de R\$ ([\d.]+) e passivo circulante de R\$ ([\d.]+)\. Qual é o capital circulante líquido", p)
    if not m: return None
    return f(m.group(1)) - f(m.group(3))


def s_quimica(p):
    q = p.translate(MINUS)
    m = re.findall(r"\[A\] = ([\d,]+)(?: mol/L)?(?: e|,)? \[B\] = ([\d,]+)(?: mol/L)?, v = ([\d,]+)", q)
    fin = re.search(r"quando \[A\] = ([\d,]+) mol/L e \[B\] = ([\d,]+) mol/L", q)
    if len(m) != 3 or not fin: return None
    (a1, b1, v1), (a2, b2, v2), (a3, b3, v3) = [tuple(f(x) for x in t) for t in m]
    ordA = math.log(v2 / v1) / math.log(a2 / a1); ordB = math.log(v3 / v1) / math.log(b3 / b1)
    ordA, ordB = round(ordA, 6), round(ordB, 6); a, b = f(fin.group(1)), f(fin.group(2))
    return v1 * (a / a1) ** ordA * (b / b1) ** ordB


def s_custo_medio(p):
    m = re.search(r"custo fixo de R\$ ([\d.]+) e custo variável de R\$ ([\d.]+) por unidade\. Qual é o custo médio de produzir (\d+) unidades", p)
    if not m: return None
    cf, cv, q = (f(x) for x in m.groups()); return (cf + cv * q) / q


def s_peps(p):
    m = re.search(r"comprou (\d+) unidades a R\$ ([\d,.]+) cada e, depois, (\d+) unidades a R\$ ([\d,.]+) cada\. Vendeu (\d+) unidades\. Pelo método (PEPS|UEPS|custo médio)", p)
    if not m: return None
    q1, p1, q2, p2, v = f(m.group(1)), f(m.group(2)), f(m.group(3)), f(m.group(4)), f(m.group(5)); mt = m.group(6)
    if mt == "PEPS": return min(v, q1) * p1 + max(0, v - q1) * p2
    if mt == "UEPS": return min(v, q2) * p2 + max(0, v - q2) * p1
    return v * (q1 * p1 + q2 * p2) / (q1 + q2)


def s_pacotes(p):
    m = re.search(r"taxa fixa de R\$ (\d+) mais R\$ (\d+) por pacote\. Com um orçamento máximo de R\$ (\d+), qual é o maior número inteiro", p)
    if not m: return None
    a, b, c = map(int, m.groups()); return (c - a) // b


def s_escala(p):
    m = re.search(r"escala 1:([\d.]+), a distância entre duas cidades é ([\d,]+) cm\. Qual é a distância real, em quilômetros", p)
    if not m: return None
    return f(m.group(2)) * f(m.group(1)) / 100000


def s_ponto_medio(p):
    m = re.search(r"(abscissa|ordenada) \(coordenada [xy]\) do ponto médio do segmento de extremos A\((-?\d+), (-?\d+)\) e B\((-?\d+), (-?\d+)\)", p)
    if not m: return None
    a, b, c, d = map(int, m.groups()[1:]); return (a + c) / 2 if m.group(1) == "abscissa" else (b + d) / 2


def s_poupanca(p):
    m = re.search(r"guarda R\$ ([\d.]+) por mês, sem rendimento, durante (\d+) meses\. Quanto terá ao final", p)
    if m: return f(m.group(1)) * int(m.group(2))
    m = re.search(r"Para juntar R\$ ([\d.]+), sem rendimento, guardando R\$ ([\d.]+) por mês, quantos meses", p)
    if m: return math.ceil(f(m.group(1)) / f(m.group(2)))
    return None


def s_custo_linear(p):
    m = re.search(r"C\(q\) = (\d+) \+ (\d+)q reais.*orçamento de R\$ (\d+), quantas peças", p)
    if not m: return None
    a, b, c = map(int, m.groups()); return (c - a) // b


def s_meia_vida(p):
    m = re.search(r"tem ([\d.]+) g de um isótopo cuja meia-vida é de (\d+) dias\. Quantos gramas restam após (\d+) dias", p)
    if not m: return None
    return f(m.group(1)) / 2 ** (int(m.group(3)) / int(m.group(2)))


def s_vmedia(p):
    m = re.search(r"percorre (\d+) km a (\d+) km/h e, em seguida, (\d+) km a (\d+) km/h\. Qual é a velocidade média", p)
    if not m: return None
    d1, v1, d2, v2 = map(int, m.groups()); return (d1 + d2) / (d1 / v1 + d2 / v2)


def s_escada(p):
    m = re.search(r"escada de (\d+) m de comprimento.*pé a (\d+) m da parede\. A que altura", p)
    if not m: return None
    L, d = map(int, m.groups()); return math.sqrt(L * L - d * d)


def s_fila_pilha(p):
    m = re.match(r"Uma (fila \(FIFO\)|pilha \(LIFO\)) começa vazia e recebe as operações, em ordem: (.*?)\. Qual valor é retornado pela última operação de remoção", p)
    if not m: return None
    q, last = [], None
    for op in m.group(2).split(", "):
        if op == "remover":
            if not q: return None
            last = q.pop(0) if "FIFO" in m.group(1) else q.pop()
        else: q.append(int(op.split()[-1]))
    return last


def s_comissao(p):
    m = re.search(r"há (\d+) (\w+) e (\d+) (\w+)\. De quantas maneiras distintas é possível formar uma? \w+(?: \w+)* de (\d+) pessoas com pelo menos um[a]? (\w+)", p)
    if not m: return None
    a, na, b, nb, k, alvo = int(m.group(1)), m.group(2), int(m.group(3)), m.group(4), int(m.group(5)), m.group(6)
    if alvo[:4] == nb[:4]: excl = a
    elif alvo[:4] == na[:4]: excl = b
    else: return None
    return C(a + b, k) - (C(excl, k) if excl >= k else 0)


def s_resistores(p):
    m = re.search(r"Dois resistores de (\d+) Ω e (\d+) Ω estão ligados em (série|paralelo) a uma fonte de (\d+) V\. Qual é a corrente elétrica no circuito", p)
    if not m: return None
    r1, r2, mod, v = int(m.group(1)), int(m.group(2)), m.group(3), int(m.group(4)); return v / (r1 + r2 if mod == "série" else r1 * r2 / (r1 + r2))


SOLVERS = {"filhos": s_filhos, "regressao": s_regressao, "iqr": s_iqr, "mediana": s_mediana, "dp_var": s_dp_var, "juros_taxa": s_juros_taxa, "rendimento_real": s_real, "desconto": s_desconto,
           "polinomio": s_polinomio, "conjuntos": s_conjuntos, "equilibrio": s_equilibrio, "sequencia": s_sequencia, "determinante": s_det, "lucro_bruto": s_lucro_bruto, "dist_ponto_reta": s_dist_pr,
           "dist_pontos": s_dist_pp, "energia": s_energia, "depreciacao": s_deprec, "variacao_pct": s_var_pct, "cinema": s_cinema, "ponderada": s_ponderada, "lei_cossenos": s_cosseno,
           "pa_soma": s_pa_soma, "matriz_produto": s_matprod, "ccl": s_ccl, "cinetica": s_quimica, "custo_medio": s_custo_medio, "peps": s_peps, "pacotes": s_pacotes, "escala": s_escala,
           "ponto_medio": s_ponto_medio, "poupanca": s_poupanca, "custo_linear": s_custo_linear, "meia_vida": s_meia_vida, "vel_media": s_vmedia, "escada": s_escada, "fila_pilha": s_fila_pilha,
           "comissao": s_comissao, "resistores": s_resistores}


# ---------------- camada A: checagens genericas ----------------
SAFE = re.compile(r"^[\d\s.,+\-*/()^]+$")


def avaliar(expr):
    e = expr.translate(MINUS).replace("×", "*").replace("·", "*").replace("÷", "/").replace("^", "**")
    e = re.sub(r"(?<=\d)\.(?=\d{3}(?!\d))", "", e).replace(",", ".")  # milhar BR; virgula decimal
    e = re.sub(r"\s+", "", e)
    if not re.fullmatch(r"[\d.+\-*/()]+", e) or "**" in e and len(e) > 30: return None
    try: return float(eval(e, {"__builtins__": {}}, {}))
    except Exception: return None


EQ = re.compile(r"((?:[\d.,]+\s*(?:[+\-\u2212*/\u00d7\u00b7\u00f7]|\^)\s*)+[\d.,]+(?:\s*\))?)\s*=\s*(-?[\d.]*\d(?:,\d+)?)(?![\d,]*\s*[\u00d7\u00b7*/^+\-])")


def checa_explicacao(r):
    e = (r["explanation"] or "").translate(MINUS); out = []
    for m in EQ.finditer(e):
        lhs, rhs = m.group(1), m.group(2)
        if re.search(r"[\d)]\s*[a-zA-Z(]", lhs): continue
        v = avaliar(lhs); w = avaliar(rhs)
        if v is None or w is None: continue
        d = len(rhs.split(",")[1]) if "," in rhs else 0
        if abs(v - w) > 0.5 * 10 ** (-d) + 1e-9 and abs(v - w) > 1e-6 * abs(w): out.append(f"{lhs.strip()} = {rhs} (codigo: {round(v, 6)})")
    return out


def valor_correto_explicacao(r):
    m = re.search(r"O valor correto é ([^.]*?(?:\d[\d.]*(?:,\d+)?[^.]*?))\.(?: |$)", r["explanation"] or "")
    return m.group(1) if m else None


def main():
    import solvers2; SOLVERS.update({"2_" + k: v for k, v in solvers2.SOLVERS2.items()})
    R = [json.loads(l) for l in open(os.path.join(OUT, "exatas.jsonl"), encoding="utf-8") if l.strip()]
    cob = collections.Counter(); tot = collections.Counter(); div = []; a1 = []; a2 = []; a3 = []; sem_alt = []
    for r in R:
        tot[r["subject"]] += 1; ops = r["options"]; ci = r["ci"]; cor = ops[ci]
        vals = [optval(o)[0] for o in ops]
        # A1: duas alternativas com o mesmo valor numerico
        if all(v is not None for v in vals) and len({round(v, 6) for v in vals}) < len(vals) and len({o.strip().lower() for o in ops}) == len(ops):
            a1.append({"id": r["id"], "sk": r["sk"], "prompt": r["prompt"][:200], "options": ops, "ci": ci})
        # A2: valor correto citado na explicacao x alternativa marcada
        vc = valor_correto_explicacao(r)
        if vc is not None:
            ve, dv = optval(vc); vo, do = optval(cor)
            if ve is not None and vo is not None and abs(ve - vo) > 0.5 * 10 ** (-max(dv, do)) + 1e-9: a2.append({"id": r["id"], "sk": r["sk"], "explicado": vc, "marcada": cor, "prompt": r["prompt"][:160]})
        # A3: aritmetica da explicacao
        bad = checa_explicacao(r)
        if bad: a3.append({"id": r["id"], "sk": r["sk"], "contas": bad[:3], "prompt": r["prompt"][:120]})
        # B: familia
        for nome, fn in SOLVERS.items():
            try: calc = fn(r["prompt"])
            except Exception: calc = None
            if calc is None: continue
            cob[nome] += 1
            if not bate(calc, cor):
                idx = [i for i, o in enumerate(ops) if bate(calc, o)]
                div.append({"id": r["id"], "sk": r["sk"], "familia": nome, "subject": r["subject"], "calculado": calc, "marcada": cor, "indices_que_batem": idx, "prompt": r["prompt"], "options": ops, "ci": ci})
            break
    json.dump({"total": len(R), "por_materia": tot, "cobertura_familias": cob, "divergencias_B": div, "A1_duas_corretas": a1, "A2_explicacao_x_marcada": a2, "A3_aritmetica_explicacao": a3},
              open(os.path.join(OUT, "conferencia_exatas.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("questoes", len(R), "| cobertas por solver:", sum(cob.values())); print(dict(cob)); print("B divergencias", len(div), "| A1", len(a1), "| A2", len(a2), "| A3", len(a3))


if __name__ == "__main__":
    main()
