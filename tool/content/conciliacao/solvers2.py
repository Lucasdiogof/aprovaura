"""Segundo lote de solvers por familia (mesma regra de confere_exatas.py: o enunciado e lido por regex e a conta refeita aqui, sem olhar gabarito/explicacao)."""
import math, re
from confere_exatas import f, C, MINUS


def s_moda(p):
    ps = re.findall(r"(\d+) filhos?: (\d+) fam", p)
    if ps and "moda do número de filhos" in p:
        return max(((int(b), int(a)) for a, b in ps))[1]


def s_conj_apenas(p):
    m = re.search(r"pesquisa com (\d+) estudantes, (\d+) praticam (\w+), (\d+) praticam (\w+) e (\d+) praticam os dois", p)
    if not m: return None
    t, a, na, b, nb, ab = int(m.group(1)), int(m.group(2)), m.group(3), int(m.group(4)), m.group(5), int(m.group(6))
    q = re.search(r"apenas (\w+)", p)
    if q: return a - ab if q.group(1) == na else b - ab if q.group(1) == nb else None


def s_tres(p):
    m = re.search(r"grupo de (\d+) pessoas, (\d+) usam o serviço A, (\d+) usam o B e (\d+) usam o C\. Sabe-se que (\d+) usam A e B, (\d+) usam A e C, (\d+) usam B e C, e (\d+) usam os três.*não usam nenhum", p)
    if not m: return None
    T, A, B, Cc, ab, ac, bc, abc = map(int, m.groups()); return T - (A + B + Cc - ab - ac - bc + abc)


def s_liq_seca(p):
    m = re.search(r"ativo circulante de R\$ ([\d.]+), estoques de R\$ ([\d.]+) e passivo circulante de R\$ ([\d.]+)\. Qual é o índice de liquidez seca", p)
    if m: return (f(m.group(1)) - f(m.group(2))) / f(m.group(3))


def s_res_oper(p):
    m = re.search(r"receita bruta R\$ ([\d.]+), deduções R\$ ([\d.]+), custo das mercadorias vendidas R\$ ([\d.]+) e despesas operacionais R\$ ([\d.]+)\. Qual é o resultado operacional", p)
    if m: r, d, c, o = (f(x) for x in m.groups()); return r - d - c - o


def s_sup_fin(p):
    m = re.search(r"ativo financeiro ([\d.]+), ativo permanente ([\d.]+), passivo financeiro ([\d.]+) e passivo permanente ([\d.]+)\..*qual é o superávit financeiro", p)
    if m: return f(m.group(1)) - f(m.group(3))


def s_eq_qtd(p):
    q = p.translate(MINUS)
    m = re.search(r"Qd = (\d+) - (\d+)P e a oferta é Qs = (\d+) \+ (\d+)P\. Qual é a quantidade de equilíbrio", q)
    if m:
        a, b, c, d = map(int, m.groups()); return a - b * (a - c) / (b + d)


def s_kwh(p):
    m = re.search(r"aparelho de ([\d.]+) W funciona (\d+) horas por dia durante (\d+) dias\. Qual é o consumo de energia, em kWh", p)
    if m: return f(m.group(1)) / 1000 * int(m.group(2)) * int(m.group(3))


def s_coef_ang(p):
    m = re.search(r"coeficiente angular da reta que passa pelos pontos A\((-?\d+), (-?\d+)\) e B\((-?\d+), (-?\d+)\)", p)
    if m: a, b, c, d = map(int, m.groups()); return (d - b) / (c - a)


def s_bandeirada(p):
    m = re.search(r"bandeirada fixa de R\$ (\d+) mais R\$ (\d+) por quilômetro rodado\. Uma corrida custou R\$ (\d+)\. Quantos quil", p)
    if m: a, b, c = map(int, m.groups()); return (c - a) / b


def s_cinema_inteira(p):
    m = re.search(r"(\d+) ingressos, entre inteiras \(R\$ (\d+)\) e meias-entradas \(R\$ (\d+)\), arrecadando R\$ ([\d.]+)\. Quantos ingressos do tipo inteira", p)
    if m: t, pi, pm, tot = int(m.group(1)), int(m.group(2)), int(m.group(3)), f(m.group(4)); return (tot - t * pm) / (pi - pm)


def s_impressoras(p):
    m = re.search(r"(\d+) impressoras idênticas produzem (\d+) páginas em (\d+) horas.*quantas páginas (\d+) dessas impressoras produzem em (\d+) horas", p)
    if m: a, pg, h, b, h2 = map(int, m.groups()); return pg / (a * h) * b * h2


def s_pl(p):
    m = re.search(r"ativo de R\$ ([\d.]+) e passivo exigível de R\$ ([\d.]+)\. Se ela obtiver lucro de R\$ ([\d.]+).*novo patrimônio líquido", p)
    if m: a, pa, l = (f(x) for x in m.groups()); return a - pa + l


def s_bloco(p):
    m = re.search(r"bloco de (\d+) kg é puxado por uma força horizontal de (\d+) N sobre uma superfície que exerce atrito constante de (\d+) N\. Qual é a aceleração", p)
    if m: mm, F, a = map(int, m.groups()); return (F - a) / mm


def s_elasticidade(p):
    m = re.search(r"preço de um bem sobe (\d+)%, a quantidade demandada cai (\d+)%\. Em módulo, a elasticidade", p)
    if m: return int(m.group(2)) / int(m.group(1))


def s_gas(p):
    m = re.search(r"ocupa (\d+) L a (\d+) °C e pressão constante\. Qual será o volume, em litros, quando a temperatura chegar a (\d+) °C", p)
    if m: v, t1, t2 = map(int, m.groups()); return v * (t2 + 273) / (t1 + 273)


def s_comissao2(p):
    m = re.search(r"há (\d+) \w+ e (\d+) \w+\. De quantas maneiras distintas é possível formar uma comissão de (\d+) pessoas com pelo menos uma pessoa do segundo tipo", p)
    if m: a, b, k = map(int, m.groups()); return C(a + b, k) - (C(a, k) if a >= k else 0)


def s_prob_menino(p):
    m = re.search(r"(\d+) alunos são meninos que praticam esporte, (\d+) são meninos que não praticam, (\d+) são meninas que praticam e (\d+) são meninas que não praticam\. Escolhido um aluno que pratica esporte ao acaso, qual é a probabilidade, em %, de ser menin", p)
    if m: mp, mn, fp, fn = map(int, m.groups()); return mp / (mp + fp) * 100


def s_sobra(p):
    m = re.search(r"renda líquida mensal de R\$ ([\d.]+), despesas fixas de R\$ ([\d.]+) e despesas variáveis de R\$ ([\d.]+)\. Qual é a sobra", p)
    if m: r, a, b = (f(x) for x in m.groups()); return r - a - b


def s_periodo(p):
    m = re.search(r"frequência de (\d+) Hz\. Qual é o seu período, em milissegundos", p)
    if m: return 1000 / int(m.group(1))


def s_pa_termo(p):
    m = re.search(r"tinha (\d+) alunos no primeiro mês e passou a ganhar (\d+) alunos novos a cada mês, sem perdas\. Quantos alunos terá no (\d+)º mês", p)
    if m: a, r, n = map(int, m.groups()); return a + (n - 1) * r


def s_trapezio(p):
    m = re.search(r"trapézio com bases de (\d+) m e (\d+) m e altura de (\d+) m\. Qual é a área", p)
    if m: a, b, h = map(int, m.groups()); return (a + b) * h / 2


def s_deprec_anual(p):
    m = re.search(r"custou R\$ ([\d.]+), tem vida útil de (\d+) anos e valor residual de R\$ ([\d.]+)\. Pelo método linear, qual é a depreciação anual", p)
    if m: c, v, r = f(m.group(1)), int(m.group(2)), f(m.group(3)); return (c - r) / v


def massa_molar(formula, mass):
    def parse(s, i=0):
        tot = 0.0
        while i < len(s):
            ch = s[i]
            if ch == "(":
                sub, i = parse(s, i + 1); j = i; n = ""
                while j < len(s) and s[j].isdigit(): n += s[j]; j += 1
                tot += sub * int(n or 1); i = j
            elif ch == ")": return tot, i + 1
            else:
                m = re.match(r"[A-Z][a-z]?", s[i:]); el = m.group(0); i += len(el); n = ""
                while i < len(s) and s[i].isdigit(): n += s[i]; i += 1
                tot += mass[el] * int(n or 1)
        return tot, i
    return parse(formula)[0]


def s_massa_molar(p):
    m = re.search(r"massa molar do ([^,]+), em g/mol\? \(Massas atômicas: ([^)]*)\)", p)
    if not m: return None
    sub = str.maketrans("₀₁₂₃₄₅₆₇₈₉", "0123456789"); mass = {a: float(b.replace(",", ".")) for a, b in re.findall(r"([A-Z][a-z]?) = ([\d,]+)", m.group(2))}
    return massa_molar(m.group(1).translate(sub), mass)


def s_custo_medio_pond(p):
    m = re.search(r"comprou (\d+) unidades a R\$ ([\d,.]+) cada e, depois, (\d+) unidades a R\$ ([\d,.]+) cada\. Vendeu (\d+) unidades\. Pelo método do custo médio ponderado", p)
    if m: q1, p1, q2, p2, v = (f(x) for x in m.groups()); return v * (q1 * p1 + q2 * p2) / (q1 + q2)


def s_reajuste(p):
    m = re.search(r"salário de R\$ ([\d.]+) de um funcionário recebe reajuste de (\d+)% e, depois, um desconto de (\d+)% sobre o valor reajustado", p)
    if m: return f(m.group(1)) * (1 + int(m.group(2)) / 100) * (1 - int(m.group(3)) / 100)


def s_pib(p):
    m = re.search(r"consumo das famílias é (\d+), o investimento é (\d+), os gastos do governo são (\d+), as exportações são (\d+) e as importações são (\d+)\. Qual é o PIB pela ótica da despesa", p)
    if m: c, i, g, x, mm = map(int, m.groups()); return c + i + g + x - mm


def s_binomial(p):
    m = re.search(r"moeda honesta é lançada (\d+) vezes\. Qual é a probabilidade, em %, de saírem exatamente (\d+) caras", p)
    if m: n, k = map(int, m.groups()); return C(n, k) / 2 ** n * 100


def s_vp(p):
    m = re.search(r"em (\d+) prestações mensais iguais e postecipadas de R\$ ([\d.]+), com taxa de (\d+)% ao mês \(juros compostos\)\. Qual é o valor à vista equivalente\? \(Fator de valor presente a \d+% por \d+ meses = ([\d,]+)\)", p)
    if m: return f(m.group(2)) * f(m.group(4))


def s_sda(p):
    m = re.search(r"R\$ ([\d.]+), com vida útil de (\d+) anos e valor residual de R\$ ([\d.]+)\. Pelo método da soma dos dígitos dos anos, qual é a quota de depreciação do (\d+)º ano", p)
    if m: c, n, r, y = f(m.group(1)), int(m.group(2)), f(m.group(3)), int(m.group(4)); return (c - r) * (n - y + 1) / (n * (n + 1) / 2)


def s_mc(p):
    m = re.search(r"vende ([\d.]+) unidades por período, com margem de contribuição de R\$ ([\d,.]+) por unidade e custos fixos de R\$ ([\d.]+)\. Se as vendas aumentarem (\d+)%", p)
    if m: u, mc, cf, pc = f(m.group(1)), f(m.group(2)), f(m.group(3)), int(m.group(4)); return u * (1 + pc / 100) * mc - cf


def s_divida(p):
    m = re.search(r"dívida de R\$ ([\d.]+) no cartão de crédito rotativo é paga só após (\d+) meses, com juros compostos de (\d+)% ao mês", p)
    if m:
        tot = f(m.group(1)) * (1 + int(m.group(3)) / 100) ** int(m.group(2))
        if "pagou de juros" in p: return tot - f(m.group(1))
        return tot if "valor a pagar" in p else None


def s_poupar_pct(p):
    m = re.search(r"renda mensal de R\$ ([\d.]+) decide poupar (\d+)% da renda todo mês, sem rendimentos\. Quanto terá poupado em (\d+) meses", p)
    if m: return f(m.group(1)) * int(m.group(2)) / 100 * int(m.group(3))


def s_soma_vetor(p):
    m = re.search(r"v = \[([\d, ]+)\].*?soma = 0\npara i de (\d+) até (\d+):\n\s*soma = soma \+ v\[i\]", p, re.S)
    if m: v = [int(x) for x in m.group(1).split(",")]; return sum(v[int(m.group(2)):int(m.group(3)) + 1])


def s_soma_binaria(p):
    m = re.search(r"soma dos números binários ([01]+) e ([01]+)", p)
    if m: return int(m.group(1), 2) + int(m.group(2), 2)


def s_laco_passo(p):
    m = re.search(r"s ← (\d+); para i de (\d+) até (\d+) com passo (\d+), faça s ← s \+ i", p)
    if m: s0, a, b, st = map(int, m.groups()); return s0 + sum(range(a, b + 1, st))


def s_soma_maior(p):
    m = re.search(r"v = \[([\d, ]+)\]\nsoma = 0\npara cada x em v:\n\s*se x > (\d+):\n\s*soma = soma \+ x", p)
    if m: return sum(x for x in (int(y) for y in m.group(1).split(",")) if x > int(m.group(2)))


SOLVERS2 = {k[2:]: v for k, v in globals().items() if k.startswith("s_")}
