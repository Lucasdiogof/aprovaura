"""Famílias v7 (ciclo 29/11): abordagens pedagógicas novas em tópicos com capacidade esgotada/lacuna.
Contrato idêntico às anteriores; nao_certificada até revisão independente. `codigo` recalcula por caminho independente."""
from familias_v2 import BR, N, RS
from familias_v3 import _fm
from familias_v5 import D


def cd(*linhas): return "\n".join(linhas)


def pct(v): return BR(v) + "%"


def fam_juros_capital_inicial(r):
    c = r.randrange(1000, 12001, 500); i = r.choice([5, 10, 20]); n = r.choice([2, 3, 4]); m = round(c * (1 + i / 100) ** n, 2)
    ctx = r.choice(["quitar uma dívida", "comprar um equipamento", "pagar uma reforma"])
    return D(f"Para {ctx}, uma pessoa precisará ter R$ {BR(m)} daqui a {n} meses. Se aplicar hoje a juros compostos de {i}% ao mês, quanto precisa investir hoje (valor presente)?", c, RS,
             [(round(m / (1 + i / 100 * n), 2), "usou juros simples para descontar o montante"), (round(m / (1 + i / 100), 2), "descontou apenas um período, ignorando o prazo"), (round(m * (1 - i / 100) ** n, 2), "aplicou o desconto da taxa diretamente sobre o montante em cada mês")],
             f"C = M/(1+i)^n = {BR(m)}/{BR((1 + i / 100) ** n, 4)} = R$ {BR(c)}.", "medio", cd(f"m={m}; i={i}; n={n}", "correta=round(m/(1+i/100)**n,2)", "valores=[VALS]"))


def fam_juros_taxa_implicita(r):
    while True:
        n = r.choice([2, 3]); c = r.randrange(1000, 12001, 500); i = r.choice([10, 20, 30, 40, 50, 60] if n == 2 else [10, 20, 30, 50, 100])
        m = round(c * (1 + i / 100) ** n, 2); tot = (m / c - 1) * 100; v = [tot / n, tot, (m - c) / m * 100 / n]
        if all(abs((x * 100) % 1 - 0.5) > 1e-6 for x in v) and abs(round(c * (1 + i / 100) ** n, 2) - c * (1 + i / 100) ** n) < 1e-9: break
    return D(f"Um capital de R$ {BR(c)} rendeu um montante de R$ {BR(m)} em {n} meses, a juros compostos. Qual foi a taxa mensal, em %?", i, pct,
             [(round(v[0], 2), f"dividiu o ganho total por {n}, como em juros simples"), (round(v[1], 2), "informou a taxa acumulada no período em vez da mensal"), (round(v[2], 2), f"tomou o montante como base de cálculo e dividiu por {n}")],
             f"(1+i)^{n} = {BR(m)}/{BR(c)} = {BR(m / c, 4)}; i = {i}%.", "dificil", cd(f"c={c}; m={m}; n={n}", "correta=round(((m/c)**(1/n)-1)*100,2)", "valores=[VALS]"))


def fam_rendimento_real(r):
    i = r.randint(6, 30); p = r.randint(2, i // 2); real = ((1 + i / 100) / (1 + p / 100) - 1) * 100
    return D(f"Um investimento rendeu {i}% no ano, em que a inflação foi de {p}%. Qual foi o rendimento real, em %?", round(real, 2), pct,
             [(float(i - p), "subtraiu a inflação da taxa nominal, sem deflacionar"), (round(i * (1 - p / 100), 2), "reduziu a taxa nominal pela inflação como porcentagem dela"), (round((1 + i / 100) * (1 + p / 100) * 100 - 100, 2), "multiplicou os fatores em vez de dividir")],
             f"1+r = {BR(1 + i / 100, 2)}/{BR(1 + p / 100, 2)} = {BR(1 + real / 100, 4)}; r = {BR(real)}%.", "medio", cd(f"i={i}; p={p}", "correta=round(((1+i/100)/(1+p/100)-1)*100,2)", "valores=[VALS]"))


def fam_sql_filtro_agregacao(r):
    nomes = ["Ana", "Bruno", "Carla", "Dani", "Edu", "Flávia"]; r.shuffle(nomes)
    linhas = [(nomes[k], r.choice([120, 250, 300, 80, 450, 90]), r.choice(["pago", "aberto"])) for k in range(6)]
    if all(s == linhas[0][2] for _, _, s in linhas): linhas[0] = (linhas[0][0], linhas[0][1], "pago" if linhas[0][2] == "aberto" else "aberto")
    st = r.choice(["pago", "aberto"]); outro = "aberto" if st == "pago" else "pago"; tab = "; ".join(f"({n}, {v}, '{s}')" for n, v, s in linhas)
    t = r.choice(["count", "sum"]); sel = [v for _, v, s in linhas if s == st]; non = [v for _, v, s in linhas if s == outro]
    if t == "count":
        q = f"SELECT COUNT(*) FROM pedidos WHERE status = '{st}';"; ok = len(sel); d = [(len(linhas), "ignorou o filtro WHERE e contou todas as linhas"), (len(non), "contou o outro status"), (sum(sel), "somou o valor em vez de contar as linhas")]
    else:
        q = f"SELECT SUM(valor) FROM pedidos WHERE status = '{st}';"; ok = sum(sel); d = [(sum(v for _, v, _ in linhas), "ignorou o filtro WHERE e somou todas as linhas"), (sum(non), "somou o outro status"), (len(sel), "contou as linhas em vez de somar o valor")]
    return D(f"A tabela pedidos(cliente, valor, status) contém as linhas: {tab}. Qual é o resultado da consulta {q}", ok, N, d,
             f"Linhas com status '{st}': valores {sel}; resultado = {ok}.", "facil", cd(f"linhas={linhas}; st={st!r}; t={t!r}", "sel=[v for _,v,s in linhas if s==st]", "correta=len(sel) if t=='count' else sum(sel)", "valores=[VALS]"))


def fam_codigo_laco(r):
    while True:
        a = r.randint(1, 5); b = r.randint(10, 40); p = r.randint(2, 6); seq = list(range(a, b, p)); s = sum(seq)
        if s > 10 and len(seq) not in seq: break
    return D(f"Considere o algoritmo: s ← 0; para i de {a} até {b - 1} com passo {p}, faça s ← s + i. Qual é o valor final de s?", s, N,
             [(s + seq[-1] + p, "somou um termo a mais da progressão, além do último executado"), (len(seq), "informou o número de iterações em vez da soma"), (sum(range(a, b)), "usou passo 1 em vez do passo indicado")],
             f"i assume {seq}; s = {s}.", "facil", cd(f"a={a}; b={b}; p={p}", "correta=sum(range(a,b,p))", "valores=[VALS]"))


def fam_elasticidade_preco(r):
    dp = r.choice([4, 5, 8, 10, 12, 15, 20, 25]); dq = r.randint(2, 60)
    el = dq / dp
    while el == 1 or el == dp / dq or round(el * 100) != el * 100 or abs((dp / dq * 100) % 1 - 0.5) < 1e-6: dq += 1; el = dq / dp
    return D(f"O preço de um produto subiu {dp}% e a quantidade demandada caiu {dq}%. Qual é o módulo da elasticidade-preço da demanda?", round(el, 2), lambda v: BR(v),
             [(round(dp / dq, 2), "inverteu o quociente (variação do preço sobre a da quantidade)"), (float(dq - dp), "subtraiu as variações percentuais"), (float(dq + dp), "somou as variações percentuais")],
             f"|E| = {dq}/{dp} = {BR(el)}.", "medio", cd(f"dp={dp}; dq={dq}", "correta=round(dq/dp,2)", "valores=[VALS]"))


def fam_regressao_reta(r):
    while True:
        x1, x2 = 2, r.choice([4, 6, 8]); b = r.choice([2, 3, 4, 5, 6, 7, 9]); a = r.randint(1, 15); y1 = a + b * x1; y2 = a + b * x2; x3 = r.choice([10, 12, 15])
        if x3 not in (b * x3, round(y1 + (x2 - x1) / (y2 - y1) * (x3 - x1), 2), y2 + b * (x3 - x1)) and 1 / b * 10 != x3 and x3 not in (a, b, y1, y2): break
    return D(f"Dois pontos de uma reta de regressão são ({x1}, {y1}) e ({x2}, {y2}). Qual é o valor previsto de y para x = {x3}?", a + b * x3, N,
             [(b * x3, "esqueceu o intercepto da reta"), (round(y1 + (x2 - x1) / (y2 - y1) * (x3 - x1), 2), "usou a razão Δx/Δy como coeficiente angular"), (y2 + b * (x3 - x1), "partiu de y₂ mas contou a distância desde x₁")],
             f"b = ({y2}-{y1})/({x2}-{x1}) = {b}; a = {y1}-{b}·{x1} = {a}; y = {a}+{b}·{x3} = {a + b * x3}.", "medio", cd(f"x1={x1}; y1={y1}; x2={x2}; y2={y2}; x3={x3}", "b=(y2-y1)/(x2-x1); a=y1-b*x1", "correta=a+b*x3", "valores=[VALS]"))


def fam_somase_planilha(r):
    cats = ["A", "B"]; linhas = [(r.choice(cats), r.choice([10, 15, 20, 25, 30, 40])) for _ in range(6)]
    if len({c for c, _ in linhas}) < 2: linhas[0] = ("A", linhas[0][1]); linhas[1] = ("B", linhas[1][1])
    k = r.choice(cats); o = "B" if k == "A" else "A"; sel = [v for c, v in linhas if c == k]; tab = "; ".join(f"{c}={v}" for c, v in linhas)
    t = r.choice(["somase", "cont.se"])
    if t == "somase":
        return D(f"Em uma planilha, as linhas (categoria=valor) são: {tab}. Qual é o resultado de uma fórmula SOMASE que soma os valores da categoria {k}?", sum(sel), N,
                 [(sum(v for _, v in linhas), "somou todas as categorias"), (sum(v for c, v in linhas if c == o), "somou a outra categoria"), (len(sel), "contou as linhas (CONT.SE) em vez de somar")],
                 f"Valores da categoria {k}: {sel}; soma = {sum(sel)}.", "facil", cd(f"linhas={linhas}; k={k!r}", "correta=sum(v for c,v in linhas if c==k)", "valores=[VALS]"))
    return D(f"Em uma planilha, as linhas (categoria=valor) são: {tab}. Qual é o resultado de uma fórmula CONT.SE que conta as linhas da categoria {k}?", len(sel), N,
             [(len(linhas), "contou todas as linhas"), (len(linhas) - len(sel), "contou a outra categoria"), (sum(sel), "somou os valores (SOMASE) em vez de contar")],
             f"Há {len(sel)} {'linha' if len(sel) == 1 else 'linhas'} da categoria {k}.", "facil", cd(f"linhas={linhas}; k={k!r}", "correta=sum(1 for c,v in linhas if c==k)", "valores=[VALS]"))


FAMILIAS_V7 = {
    "juros_capital_inicial": ("matematica_financeira", "matematica_financeira.juros_compostos", ["enem", "concurso"], fam_juros_capital_inicial),
    "juros_taxa_implicita": ("matematica_financeira", "matematica_financeira.juros_compostos", ["concurso"], fam_juros_taxa_implicita),
    "rendimento_real": ("matematica_financeira", "matematica_financeira.porcentagem_variacao", ["enem", "concurso"], fam_rendimento_real),
    "sql_filtro_agregacao": ("banco_dados", "banco_dados.sql_basico", ["concurso"], fam_sql_filtro_agregacao),
    "codigo_laco": ("logica_programacao", "logica_programacao.estruturas_controle", ["concurso"], fam_codigo_laco),
    "elasticidade_preco": ("economia", "economia.oferta_demanda", ["concurso", "vestibular"], fam_elasticidade_preco),
    "regressao_reta": ("estatistica", "estatistica.correlacao_regressao", ["enem", "concurso"], fam_regressao_reta),
    "somase_planilha": ("informatica", "informatica.planilhas", ["concurso"], fam_somase_planilha),
}
