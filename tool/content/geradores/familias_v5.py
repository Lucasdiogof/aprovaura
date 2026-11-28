"""Famílias v5 (lote C, 28/11). Contrato idêntico a familias_v2/v3/v4; nao_certificada até revisão independente.
`codigo` recalcula a resposta por caminho independente (conferido em certificar.aplicar)."""
import math
from familias_v2 import BR, N, RS
from familias_v3 import _fm


def D(enun, correta, fmt, dist, passos, dif, codigo):
    return dict(enunciado=enun, correta=correta, fmt=fmt, distratores=dist, passos=passos, dificuldade=dif, codigo=codigo)


def fam_trigonometria(r):
    ang, h = r.choice([(30, 0.5), (45, None), (60, None)]), None
    t = r.choice(["sen30", "tan45", "cos60"]); L = r.choice([10, 12, 20, 30, 40])
    if t == "sen30":
        return D(f"Uma rampa de {L} m de comprimento forma 30° com o solo. Qual é a altura que ela atinge, em metros? (sen 30° = 0,5)", L * 0.5, _fm("m"),
                 [(L * 0.87, "usou o cosseno de 30° (0,87) em vez do seno"), (L * 2, "dividiu o comprimento por sen 30° em vez de multiplicar"), (L + 0.5, "somou o valor do seno ao comprimento")], f"altura = {L}·sen 30° = {L}·0,5 = {N(L * 0.5)} m.", "facil", f"L={L}\ncorreta=L*0.5\nvalores=[VALS]")
    if t == "tan45":
        return D(f"Um observador está a {L} m da base de um prédio e vê o topo sob um ângulo de 45° em relação ao solo. Qual é a altura do prédio, em metros? (tg 45° = 1)", L, _fm("m"),
                 [(L * 2, "dobrou a distância ao supor tg 45° = 2"), (round(L * 0.71, 2), "usou o seno de 45° (0,71) em vez da tangente"), (L * 0.5, "usou 0,5 como valor da tangente")], f"altura = {L}·tg 45° = {L} m.", "facil", f"L={L}\ncorreta=L*1\nvalores=[VALS]")
    return D(f"Um cabo de {L} m está esticado do topo de um poste até o chão, formando 60° com o solo. Qual é a distância horizontal entre a base do poste e a ponta do cabo, em metros? (cos 60° = 0,5)", L * 0.5, _fm("m"),
             [(L * 0.87, "usou o seno de 60° (0,87) em vez do cosseno"), (L * 2, "dividiu o cabo por cos 60° em vez de multiplicar"), (L - 0.5, "subtraiu o valor do cosseno do comprimento")], f"distância = {L}·cos 60° = {N(L * 0.5)} m.", "facil", f"L={L}\ncorreta=L*0.5\nvalores=[VALS]")


def fam_polinomio(r):
    a, b, c, x = r.randint(1, 3), r.randint(1, 6), r.randint(1, 9), r.randint(2, 5)
    p = a * x * x + b * x + c
    if r.choice([0, 1]):
        return D(f"Dado o polinômio P(x) = {a}x² + {b}x + {c}, qual é o valor de P({x})?", p, N,
                 [(a * x + b * x + c, "não elevou x ao quadrado no primeiro termo"), (a * x * 2 + b * x + c, "multiplicou o expoente pela base (x² = 2x)"), (a + b + c + x, "somou os coeficientes ao valor de x")], f"P({x}) = {a}·{x}² + {b}·{x} + {c} = {p}.", "facil", f"a={a}; b={b}; c={c}; x={x}\ncorreta=a*x**2+b*x+c\nvalores=[VALS]")
    r1, r2 = r.randint(1, 6), r.randint(1, 6)
    if r1 == r2: r2 += 1
    return D(f"As raízes de um polinômio do 2º grau mônico (coeficiente de x² igual a 1) são {r1} e {r2}. Qual é o valor do coeficiente de x?", -(r1 + r2), N,
             [(r1 + r2, "esqueceu o sinal negativo na soma das raízes"), (r1 * r2, "usou o produto das raízes em vez da soma"), (-(r1 * r2), "usou o produto das raízes com o sinal trocado")], f"x² − ({r1} + {r2})x + {r1 * r2} → coeficiente de x = −{r1 + r2}.", "medio", f"r1={r1}; r2={r2}\ncorreta=-(r1+r2)\nvalores=[VALS]") if False else D(
             f"As raízes de um polinômio do 2º grau mônico (coeficiente de x² igual a 1) são {r1} e {r2}. Qual é o valor do termo independente?", r1 * r2, N,
             [(r1 + r2, "usou a soma das raízes em vez do produto"), (-(r1 + r2), "usou a soma das raízes com o sinal trocado"), (r1 * r2 + r1 + r2, "somou o produto e a soma das raízes")], f"x² − ({r1 + r2})x + {r1 * r2}: termo independente = {r1}·{r2} = {r1 * r2}.", "medio", f"r1={r1}; r2={r2}\ncorreta=r1*r2\nvalores=[VALS]")


def fam_combinatoria_arranjo(r):
    t = r.choice(["perm", "arr", "comb"])
    if t == "perm":
        n = r.choice([4, 5, 6]); f = math.factorial(n)
        return D(f"De quantas maneiras diferentes {n} pessoas podem formar uma fila?", f, N, [(n * n, "elevou n ao quadrado em vez de calcular n!"), (n * 2, "multiplicou n por 2"), (f // n, "calculou (n − 1)! em vez de n!")], f"{n}! = {f}.", "facil", f"import math\nn={n}\ncorreta=math.factorial(n)\nvalores=[VALS]")
    n = r.choice([6, 7, 8, 10]); k = r.choice([2, 3])
    if t == "arr":
        v = math.perm(n, k)
        return D(f"Em uma competição com {n} atletas, quantas são as maneiras diferentes de distribuir as medalhas de ouro, prata e bronze?" if k == 3 else f"Em um clube com {n} candidatos, quantas são as formas de escolher um presidente e um vice-presidente (cargos distintos)?", v, N,
                 [(math.comb(n, k), "usou combinação, ignorando que a ordem importa"), (n ** k, "permitiu repetição de pessoas nos cargos"), (n * k, "multiplicou n por k")], f"A({n},{k}) = {v}.", "medio", f"import math\nn={n}; k={k}\ncorreta=math.perm(n,k)\nvalores=[VALS]")
    v = math.comb(n, k)
    return D(f"Em um grupo de {n} pessoas, quantas comissões de {k} integrantes podem ser formadas?", v, N,
             [(math.perm(n, k), "usou arranjo, contando a ordem dos integrantes"), (n * k, "multiplicou n por k"), (n ** k, "permitiu repetição de pessoas")], f"C({n},{k}) = {v}.", "medio", f"import math\nn={n}; k={k}\ncorreta=math.comb(n,k)\nvalores=[VALS]")


def fam_mmc_mdc(r):
    a, b = r.choice([(12, 18), (8, 12), (15, 20), (24, 36), (10, 25), (18, 30), (14, 21), (16, 24)])
    if r.choice([0, 1]):
        v = a * b // math.gcd(a, b)
        return D(f"Dois ônibus saem do mesmo ponto às 6h: um passa a cada {a} min e o outro a cada {b} min. Depois de quantos minutos eles voltam a se encontrar nesse ponto pela primeira vez?", v, _fm("min"),
                 [(math.gcd(a, b), "calculou o MDC em vez do MMC"), (a * b, "multiplicou os intervalos sem dividir pelo MDC"), (a + b, "somou os intervalos")], f"MMC({a}, {b}) = {v} min.", "medio", f"import math\na={a}; b={b}\ncorreta=a*b//math.gcd(a,b)\nvalores=[VALS]")
    g = math.gcd(a, b)
    return D(f"Deseja-se cortar duas fitas, de {a} m e de {b} m, em pedaços iguais, do maior tamanho inteiro possível, sem sobras. Qual é o comprimento de cada pedaço, em metros?", g, _fm("m"),
             [(a * b // g, "calculou o MMC em vez do MDC"), (a + b, "somou os comprimentos"), (a * b, "multiplicou os comprimentos")], f"MDC({a}, {b}) = {g} m.", "medio", f"import math\na={a}; b={b}\ncorreta=math.gcd(a,b)\nvalores=[VALS]")


def fam_probabilidade_basica(r):
    v, a, z = r.choice([(3, 5, 2), (4, 6, 5), (2, 8, 4), (5, 5, 5), (6, 4, 2)])
    tot = v + a + z; nome = r.choice(["vermelhas", "azuis", "verdes"]); n = {"vermelhas": v, "azuis": a, "verdes": z}[nome]
    return D(f"Uma urna tem {v} bolas vermelhas, {a} azuis e {z} verdes. Retirando-se uma bola ao acaso, qual é a probabilidade, em %, de ela ser {nome[:-1] + 'a'}?" if False else
             f"Uma urna tem {v} bolas vermelhas, {a} azuis e {z} verdes. Retirando-se uma bola ao acaso, qual é a probabilidade, em %, de que ela seja de cor {'vermelha' if nome == 'vermelhas' else 'azul' if nome == 'azuis' else 'verde'}?", round(n / tot * 100, 2), lambda x: BR(x) + "%",
             [(round((n + 1) / tot * 100, 2), "contou uma bola favorável a mais"), (round((tot - n) / tot * 100, 2), "informou a probabilidade do evento complementar"), (round(n / tot * 50, 2), "contou só metade dos casos favoráveis")], f"P = {n}/{tot} = {BR(n / tot * 100)}%.", "facil", f"n={n}; tot={tot}\ncorreta=round(n/tot*100,2)\nvalores=[VALS]")


def fam_mu_mruv(r):
    if r.choice([0, 1]):
        v0 = r.choice([0, 5, 10]); a = r.choice([2, 3, 4]); t = r.choice([3, 4, 5, 6]); v = v0 + a * t
        return D(f"Um carro parte com velocidade de {v0} m/s e acelera uniformemente a {a} m/s². Qual é a sua velocidade após {t} s, em m/s?", v, _fm("m/s"),
                 [(v0 + a * t * t, "elevou o tempo ao quadrado na equação da velocidade"), (v0 + a + t, "somou os três valores"), (v0 * a * t if v0 else a + t, "multiplicou os três valores")], f"v = v₀ + a·t = {v0} + {a}·{t} = {v} m/s.", "facil", f"v0={v0}; a={a}; t={t}\ncorreta=v0+a*t\nvalores=[VALS]")
    v = r.choice([36, 54, 72, 90]); t = r.choice([2, 3, 4, 5]); d = v / 3.6 * t
    return D(f"Um carro mantém velocidade constante de {v} km/h durante {t} s. Qual é a distância percorrida, em metros?", round(d, 2), _fm("m"),
             [(v * t, "não converteu km/h para m/s"), (round(v * 3.6 * t, 2), "multiplicou por 3,6 em vez de dividir"), (round(v / 3.6, 2), "informou a velocidade em m/s, sem multiplicar pelo tempo")], f"{v} km/h = {N(round(v / 3.6, 2))} m/s; d = {N(round(v / 3.6, 2))}·{t} = {N(round(d, 2))} m.", "medio", f"v={v}; t={t}\ncorreta=round(v/3.6*t,2)\nvalores=[VALS]")


def fam_energia_eletrica(r):
    P = r.choice([100, 200, 500, 1000, 1500, 2000]); h = r.choice([2, 3, 4, 5]); d = r.choice([10, 20, 30]); tar = r.choice([0.5, 0.6, 0.8, 1.0]); kwh = P / 1000 * h * d
    if r.choice([0, 1]):
        return D(f"Um aparelho de {BR(P, 0)} W funciona {h} horas por dia durante {d} dias. Qual é o consumo de energia, em kWh?", kwh, _fm("kWh"),
                 [(P * h * d, "não converteu watts em quilowatts"), (round(P / 1000 * h, 3), "considerou apenas um dia de uso"), (round(P / 1000 * d, 3), "esqueceu de multiplicar pelas horas de uso diário")], f"E = {BR(P / 1000, 2)} kW · {h} h · {d} = {N(kwh)} kWh.", "facil", f"P={P}; h={h}; d={d}\ncorreta=P/1000*h*d\nvalores=[VALS]")
    return D(f"Um aparelho de {BR(P, 0)} W funciona {h} horas por dia durante {d} dias. Sendo o preço do kWh igual a R$ {BR(tar, 2)}, qual é o custo da energia consumida?", round(kwh * tar, 2), RS,
             [(round(P * h * d * tar, 2), "não converteu watts em quilowatts"), (round(kwh, 2), "informou o consumo em kWh, sem multiplicar pela tarifa"), (round(P / 1000 * h * tar, 2), "calculou o custo de apenas um dia")], f"{N(kwh)} kWh · R$ {BR(tar, 2)} = R$ {BR(kwh * tar)}.", "medio", f"P={P}; h={h}; d={d}; tar={tar}\ncorreta=round(P/1000*h*d*tar,2)\nvalores=[VALS]")


def fam_espelhos(r):
    f = r.choice([10, 12, 15, 20, 30]); R = 2 * f
    if r.choice([0, 1]):
        return D(f"Um espelho esférico côncavo tem raio de curvatura de {R} cm. Qual é a sua distância focal, em cm?", f, _fm("cm"),
                 [(R, "confundiu o raio de curvatura com a distância focal"), (2 * R, "multiplicou o raio por 2"), (f + R, "somou raio e distância focal")], f"f = R/2 = {R}/2 = {f} cm.", "facil", f"R={R}\ncorreta=R/2\nvalores=[VALS]")
    p = f * r.choice([2, 3, 4]); q = f * p / (p - f)
    return D(f"Um espelho côncavo tem distância focal de {f} cm. Um objeto está a {p} cm do espelho. A que distância do espelho se forma a imagem, em cm? (1/f = 1/p + 1/p′)", q, _fm("cm"),
             [(p - f, "subtraiu as distâncias em vez de aplicar a equação de Gauss"), (p + f, "somou as distâncias em vez de aplicar a equação de Gauss"), (round(f * p / (p + f), 2), "usou p + f no denominador")], f"1/p′ = 1/{f} − 1/{p} → p′ = {N(q)} cm.", "dificil", f"from fractions import Fraction\nf={f}; p={p}\ncorreta=float(1/(Fraction(1,f)-Fraction(1,p)))\nvalores=[VALS]")


def fam_estrutura_atomica(r):
    el = r.choice([("sódio", "Na", 11, 23), ("cálcio", "Ca", 20, 40), ("alumínio", "Al", 13, 27), ("potássio", "K", 19, 39), ("ferro", "Fe", 26, 56), ("cloro", "Cl", 17, 35), ("oxigênio", "O", 8, 16), ("carbono", "C", 6, 12)])
    nome, sim, Z, A = el; CAT = {"Na": [1], "Ca": [2], "Al": [3], "K": [1], "Fe": [2, 3]}; ANI = {"Cl": [1], "O": [2]}
    t = r.choice(["n", "e" if sim in CAT else "ion" if sim in ANI else "n"])
    if t == "n":
        return D(f"Um átomo neutro de {nome} ({sim}) tem número atômico {Z} e número de massa {A}. Quantos nêutrons ele possui?", A - Z, N,
                 [(A, "informou o número de massa como se fosse o de nêutrons"), (Z, "informou o número de prótons"), (A + Z, "somou número de massa e número atômico")], f"n = A − Z = {A} − {Z} = {A - Z}.", "facil", f"A={A}; Z={Z}\ncorreta=A-Z\nvalores=[VALS]")
    if t == "e":
        c = r.choice(CAT[sim]); return D(f"Um cátion de {nome} ({sim}) com carga +{c} tem número atômico {Z}. Quantos elétrons ele possui?", Z - c, N,
                 [(Z + c, "somou a carga em vez de subtraí-la"), (Z, "considerou o átomo neutro"), (c, "informou a carga como se fosse o número de elétrons")], f"e⁻ = Z − carga = {Z} − {c} = {Z - c}.", "medio", f"Z={Z}; c={c}\ncorreta=Z-c\nvalores=[VALS]")
    c = r.choice(ANI[sim]); return D(f"Um ânion de {nome} ({sim}) com carga −{c} tem número atômico {Z}. Quantos elétrons ele possui?", Z + c, N,
             [(Z - c, "subtraiu a carga em vez de somá-la"), (Z, "considerou o átomo neutro"), (c, "informou a carga como se fosse o número de elétrons")], f"e⁻ = Z + carga = {Z} + {c} = {Z + c}.", "medio", f"Z={Z}; c={c}\ncorreta=Z+c\nvalores=[VALS]")


def fam_hardy_weinberg(r):
    q = r.choice([0.1, 0.2, 0.3, 0.4, 0.5]); p = round(1 - q, 1); N_ = r.choice([200, 500, 1000, 2000])
    t = r.choice(["aa", "Aa"])
    if t == "aa":
        v = round(q * q * N_, 2)
        return D(f"Em uma população em equilíbrio de Hardy-Weinberg com {N(N_)} indivíduos, a frequência do alelo recessivo a é {BR(q, 1)}. Quantos indivíduos aa são esperados?", v, _fm("indivíduos"),
                 [(round(q * N_, 2), "usou a frequência do alelo (q) em vez de q²"), (round(2 * p * q * N_, 2), "calculou o número de heterozigotos"), (round(p * p * N_, 2), "calculou o número de homozigotos dominantes")], f"q² = {BR(q * q, 2)}; {N(N_)}·{BR(q * q, 2)} = {N(v)}.", "medio", f"q={q}; N={N_}\ncorreta=round(q*q*N,2)\nvalores=[VALS]")
    v = round(2 * p * q * N_, 2)
    return D(f"Em uma população em equilíbrio de Hardy-Weinberg com {N(N_)} indivíduos, a frequência do alelo dominante A é {BR(p, 1)} e a do recessivo a é {BR(q, 1)}. Quantos heterozigotos (Aa) são esperados?", v, _fm("indivíduos"),
             [(round(p * q * N_, 2), "esqueceu o fator 2 da fórmula 2pq"), (round(q * q * N_, 2), "calculou o número de homozigotos recessivos"), (round(p * p * N_, 2), "calculou o número de homozigotos dominantes")], f"2pq = 2·{BR(p, 1)}·{BR(q, 1)} = {BR(2 * p * q, 2)}; {N(N_)}·{BR(2 * p * q, 2)} = {N(v)}.", "medio", f"p={p}; q={q}; N={N_}\ncorreta=round(2*p*q*N,2)\nvalores=[VALS]")


def fam_depreciacao(r):
    V = r.choice([60, 80, 100, 120, 200]) * 1000; vida = r.choice([5, 8, 10]); res = int(V * r.choice([0.1, 0.2])); res = res // 1000 * 1000; anos = r.choice([2, 3, 4]); ano = (V - res) / vida
    if r.choice([0, 1]):
        return D(f"Uma máquina custou R$ {BR(V, 0)}, tem vida útil de {vida} anos e valor residual de R$ {BR(res, 0)}. Pelo método linear, qual é a depreciação anual?", ano, RS,
                 [(V / vida, "não descontou o valor residual"), (res / vida, "dividiu apenas o valor residual pela vida útil"), ((V + res) / vida, "somou o valor residual ao custo")], f"({BR(V, 0)} − {BR(res, 0)})/{vida} = {BR(ano, 0)}.", "facil", f"V={V}; res={res}; vida={vida}\ncorreta=(V-res)/vida\nvalores=[VALS]")
    return D(f"Uma máquina custou R$ {BR(V, 0)}, tem vida útil de {vida} anos e valor residual de R$ {BR(res, 0)}. Pelo método linear, qual é o valor contábil (líquido) após {anos} anos de uso?", V - ano * anos, RS,
             [(ano * anos, "informou a depreciação acumulada em vez do valor contábil"), (V - V / vida * anos, "não considerou o valor residual no cálculo da depreciação"), (V - ano, "descontou apenas um ano de depreciação")], f"Depreciação anual = {BR(ano, 0)}; valor contábil = {BR(V, 0)} − {anos}·{BR(ano, 0)} = {BR(V - ano * anos, 0)}.", "medio", f"V={V}; res={res}; vida={vida}; anos={anos}\ncorreta=V-(V-res)/vida*anos\nvalores=[VALS]")


def fam_balanca_comercial(r):
    X = r.choice([220, 250, 300, 340]); M = r.choice([150, 180, 200, 280]); sal = X - M
    if sal <= 0: X, M = M + 40, X; sal = X - M
    return D(f"Em um ano, um país exportou US$ {X} bilhões em bens e importou US$ {M} bilhões. Qual foi o saldo da balança comercial, em US$ bilhões?", sal, N,
             [(X + M, "somou exportações e importações"), (X, "informou apenas as exportações"), (M, "informou apenas as importações")], f"saldo = X − M = {X} − {M} = {sal}.", "facil", f"X={X}; M={M}\ncorreta=X-M\nvalores=[VALS]")


def fam_desconto_racional(r):
    N_ = r.choice([1000, 2000, 5000, 10000]); i = r.choice([2, 3, 4, 5]); n = r.choice([2, 3, 4, 6]); Vr = N_ / (1 + i / 100 * n); Vc = N_ * (1 - i / 100 * n)
    return D(f"Um título de R$ {BR(N_, 0)} vence em {n} meses. Com desconto racional (por dentro) simples à taxa de {i}% ao mês, qual é o valor atual do título?", round(Vr, 2), RS,
             [(round(Vc, 2), "aplicou o desconto comercial (por fora) em vez do racional"), (round(N_ / (1 + i / 100) ** n, 2), "aplicou o desconto composto em vez do simples"), (round(N_ * (1 + i / 100 * n), 2), "capitalizou o valor em vez de descontá-lo")], f"Vr = N/(1 + i·n) = {BR(N_, 0)}/(1 + {BR(i / 100, 2)}·{n}) = {BR(Vr)}.", "medio", f"N_={N_}; i={i}; n={n}\ncorreta=round(N_/(1+i/100*n),2)\nvalores=[VALS]")


def fam_series_pagamentos(r):
    PMT = r.choice([100, 200, 500]); n = r.choice([3, 4, 6]); i = r.choice([1, 2, 5]) / 100
    pv = PMT * round((1 - (1 + i) ** -n) / i, 4)
    return D(f"Um bem é financiado em {n} prestações mensais iguais e postecipadas de R$ {BR(PMT, 0)}, com taxa de {BR(i * 100, 0)}% ao mês (juros compostos). Qual é o valor à vista equivalente? (Fator de valor presente a {BR(i * 100, 0)}% por {n} meses = {BR((1 - (1 + i) ** -n) / i, 4)}.)", round(pv, 2), RS,
             [(PMT * n, "somou as prestações, sem descontar os juros"), (round(PMT * ((1 + i) ** n - 1) / i, 2), "calculou o valor futuro em vez do presente"), (round(PMT / i, 2), "tratou a série como perpetuidade")], f"PV = PMT · fator = {BR(PMT, 0)} · {BR((1 - (1 + i) ** -n) / i, 4)} = {BR(pv)}.", "dificil", f"PMT={PMT}; n={n}; i={i}\ncorreta=round(PMT*round((1-(1+i)**-n)/i,4),2)\nvalores=[VALS]")


def fam_variacao_percentual(r):
    p0 = r.choice([50, 80, 120, 200, 250]); a = r.choice([10, 20, 25, 30]); b = r.choice([10, 20, 25])
    if r.choice([0, 1]):
        pf = p0 * (1 + a / 100) * (1 - b / 100); v = round((pf / p0 - 1) * 100, 2)
        return D(f"O preço de um produto, R$ {BR(p0, 0)}, sofreu aumento de {a}% e, depois, desconto de {b}%. Qual foi a variação percentual total do preço, em %?", v, lambda x: BR(x) + "%",
                 [(a - b, "subtraiu os percentuais diretamente"), (round(-(a * b) / 100, 2), "considerou apenas o produto dos percentuais, com sinal trocado"), (round((1 + a / 100) * (1 - b / 100) * 100, 2), "informou o fator acumulado em percentual, sem subtrair 100%")], f"fator = {BR(1 + a / 100, 2)}·{BR(1 - b / 100, 2)} = {BR((1 + a / 100) * (1 - b / 100), 4)} → variação = {BR(v)}%.", "medio", f"a={a}; b={b}\ncorreta=round(((1+a/100)*(1-b/100)-1)*100,2)\nvalores=[VALS]")
    pf = p0 * (1 + a / 100)
    return D(f"Após um aumento de {a}%, o preço de um produto passou a ser R$ {BR(pf, 2)}. Qual era o preço antes do aumento?", p0, RS,
             [(round(pf * (1 - a / 100), 2), "descontou {}% do preço final em vez de dividir pelo fator".format(a)), (round(pf - a, 2), "subtraiu o percentual como se fosse valor em reais"), (round(pf / (1 + a / 100) + a, 2), "somou o percentual ao preço original calculado")], f"preço inicial = {BR(pf, 2)}/{BR(1 + a / 100, 2)} = {BR(p0, 2)}.", "medio", f"a={a}; pf={pf}\ncorreta=round(pf/(1+a/100),2)\nvalores=[VALS]")


def fam_la_contagem(r):
    t = r.choice(["soma", "pares", "cont"]); n = r.randint(5, 12)
    if t == "soma":
        cod = f"s = 0\npara i de 1 até {n}:\n    s = s + i\nescreva(s)"; v = n * (n + 1) // 2
        return D(f"Considere o pseudocódigo abaixo.\n\n{cod}\n\nQual valor é escrito?", v, N, [(v - n, "parou uma iteração antes do último valor"), (n * n, "elevou n ao quadrado em vez de somar de 1 a n"), (v + n, "somou o último valor duas vezes")], f"1 + 2 + ... + {n} = {v}.", "facil", f"n={n}\ncorreta=sum(range(1,n+1))\nvalores=[VALS]")
    if t == "pares":
        cod = f"c = 0\npara i de 1 até {n}:\n    se i mod 2 == 0:\n        c = c + 1\nescreva(c)"; v = n // 2
        return D(f"Considere o pseudocódigo abaixo.\n\n{cod}\n\nQual valor é escrito?", v, N, [(n - v, "contou os números ímpares"), (n, "contou todas as iterações"), (v + 1, "contou uma iteração a mais")], f"Pares de 1 a {n}: {v}.", "facil", f"n={n}\ncorreta=sum(1 for i in range(1,n+1) if i%2==0)\nvalores=[VALS]")
    k = r.randint(2, 4); cod = f"x = 1\nenquanto x < {2 ** n}:\n    x = x * 2\n    c = c + 1"; 
    cod = f"x = 1\nc = 0\nenquanto x < {2 ** n}:\n    x = x * 2\n    c = c + 1\nescreva(c)"
    return D(f"Considere o pseudocódigo abaixo.\n\n{cod}\n\nQual valor é escrito?", n, N, [(2 ** n, "informou o valor final de x"), (n - 1, "contou uma iteração a menos"), (n + 1, "contou uma iteração a mais")], f"x dobra até chegar a {2 ** n}: {n} iterações.", "medio", f"n={n}\nx=1; c=0\nwhile x<2**n:\n    x*=2; c+=1\ncorreta=c\nvalores=[VALS]")


def fam_complexidade(r):
    n = r.choice([100, 1000, 10000]); t = r.choice(["lin", "quad", "busca_bin"])
    if t == "lin":
        return D(f"Um algoritmo percorre uma lista de {N(n)} itens uma única vez, executando uma operação por item. Quantas operações são feitas no total?", n, N, [(n * n, "supôs complexidade quadrática"), (n // 2, "considerou apenas metade dos itens"), (n + 1, "contou uma operação extra")], f"Complexidade O(n): {N(n)} operações.", "facil", f"n={n}\ncorreta=n\nvalores=[VALS]")
    if t == "quad":
        m = r.choice([10, 20, 50, 100])
        return D(f"Um algoritmo compara cada item de uma lista de {m} itens com todos os itens da lista (laços aninhados completos). Quantas comparações são feitas?", m * m, N, [(m, "supôs um único laço"), (m * (m - 1) // 2, "contou cada par apenas uma vez"), (2 * m, "somou os dois laços em vez de multiplicar")], f"Dois laços completos: {m}·{m} = {m * m}.", "medio", f"m={m}\ncorreta=m*m\nvalores=[VALS]")
    k = r.choice([8, 16, 64, 256, 1024]); v = int(math.log2(k)) + 1
    return D(f"No pior caso, quantas comparações a busca binária faz em uma lista ordenada de {N(k)} elementos? (Considere ⌊log₂ n⌋ + 1.)", v, N, [(k, "supôs busca linear"), (k // 2, "supôs que a busca verifica metade dos itens"), (int(math.log2(k)), "esqueceu de somar 1")], f"⌊log₂ {N(k)}⌋ + 1 = {int(math.log2(k))} + 1 = {v}.", "medio", f"import math\nk={k}\ncorreta=int(math.log2(k))+1\nvalores=[VALS]")


def fam_sequencia_padrao(r):
    t = r.choice(["pa", "pg", "quad"]); a0 = r.randint(1, 6)
    if t == "pa":
        d = r.randint(2, 7); s = [a0 + d * i for i in range(5)]; v = a0 + d * 5
        return D(f"Qual é o próximo termo da sequência {', '.join(map(str, s))}, ...?", v, N, [(v + d, "pulou um termo da sequência"), (s[-1] * 2, "supôs crescimento por multiplicação"), (v - 1, "errou a razão da progressão em uma unidade")], f"Razão {d}; próximo = {s[-1]} + {d} = {v}.", "facil", f"a0={a0}; d={d}\ncorreta=a0+d*5\nvalores=[VALS]")
    if t == "pg":
        q = r.choice([2, 3]); s = [a0 * q ** i for i in range(5)]; v = a0 * q ** 5
        return D(f"Qual é o próximo termo da sequência {', '.join(map(str, s))}, ...?", v, N, [(s[-1] + s[-1] - s[-2], "supôs progressão aritmética"), (s[-1] * (q + 1), "usou razão errada (q + 1)"), (s[-1] + q, "somou a razão ao último termo")], f"Razão {q}; próximo = {s[-1]}·{q} = {v}.", "medio", f"a0={a0}; q={q}\ncorreta=a0*q**5\nvalores=[VALS]")
    s = [(i + a0) ** 2 for i in range(5)]; v = (5 + a0) ** 2
    return D(f"Qual é o próximo termo da sequência {', '.join(map(str, s))}, ...?", v, N, [(s[-1] + (s[-1] - s[-2]), "supôs progressão aritmética"), (s[-1] * 2, "supôs que cada termo dobra"), ((5 + a0) ** 2 + 1, "somou 1 ao quadrado correto")], f"Quadrados perfeitos consecutivos: {a0 + 5}² = {v}.", "medio", f"a0={a0}\ncorreta=(5+a0)**2\nvalores=[VALS]")


def fam_planilha(r):
    v = [r.randint(2, 30) for _ in range(5)]; t = r.choice(["soma", "media", "maior"])
    cel = "A1:A5"; col = "\n".join(f"A{i + 1} = {x}" for i, x in enumerate(v))
    if t == "soma":
        return D(f"Em uma planilha, as células têm os valores:\n{col}\nQual é o resultado de =SOMA({cel})?", sum(v), N, [(sum(v) / 5, "calculou a média em vez da soma"), (max(v), "retornou o maior valor"), (sum(v) - v[0], "omitiu a primeira célula")], f"{' + '.join(map(str, v))} = {sum(v)}.", "facil", f"v={v}\ncorreta=sum(v)\nvalores=[VALS]")
    if t == "media":
        return D(f"Em uma planilha, as células têm os valores:\n{col}\nQual é o resultado de =MÉDIA({cel})?", sum(v) / 5, lambda x: BR(x, 2) if x != int(x) else N(x), [(sum(v), "calculou a soma em vez da média"), (max(v), "retornou o maior valor"), (round(sum(v) / 4, 2), "dividiu a soma por 4 em vez de 5")], f"({' + '.join(map(str, v))})/5 = {BR(sum(v) / 5, 2)}.", "facil", f"v={v}\ncorreta=sum(v)/5\nvalores=[VALS]")
    th = r.choice([10, 15, 20]); c = sum(1 for x in v if x > th)
    return D(f"Em uma planilha, as células têm os valores:\n{col}\nQual é o resultado de =CONT.SE({cel};\">{th}\")?", c, N, [(5 - c, "contou os valores que NÃO são maiores que o limite"), (sum(x for x in v if x > th), "somou apenas os valores maiores que o limite, em vez de contá-los"), (c + 1, "contou um valor a mais")], f"Valores maiores que {th}: {c}.", "medio", f"v={v}; th={th}\ncorreta=sum(1 for x in v if x>th)\nvalores=[VALS]")


def fam_dispersao(r):
    xs = r.choice([[2, 4, 4, 4, 5, 5, 7, 9], [1, 3, 5, 7], [6, 8, 10, 12], [2, 4, 6, 8, 10], [3, 5, 7, 9, 11], [10, 12, 14, 16, 18]]); n = len(xs); m = sum(xs) / n; var = sum((x - m) ** 2 for x in xs) / n
    t = r.choice(["var", "amp"])
    if t == "amp":
        return D(f"Os valores de um conjunto são {', '.join(map(str, xs))}. Qual é a amplitude do conjunto?", max(xs) - min(xs), N, [(max(xs), "informou o maior valor"), (round(m, 2), "informou a média"), (max(xs) + min(xs), "somou o maior e o menor valor")], f"{max(xs)} − {min(xs)} = {max(xs) - min(xs)}.", "facil", f"x={xs}\ncorreta=max(x)-min(x)\nvalores=[VALS]")
    return D(f"Os valores de um conjunto são {', '.join(map(str, xs))}. Qual é a variância populacional do conjunto?", round(var, 2), lambda x: BR(x, 2),
             [(round(var ** 0.5, 2), "informou o desvio padrão em vez da variância"), (round(sum((x - m) ** 2 for x in xs) / (n - 1), 2), "dividiu por n − 1 (variância amostral) em vez de n"), (round(sum(abs(x - m) for x in xs) / n, 2), "calculou o desvio médio absoluto")], f"Média = {BR(m, 2)}; variância = Σ(x − média)²/n = {BR(var, 2)}.", "medio", f"x={xs}\nm=sum(x)/len(x)\ncorreta=round(sum((a-m)**2 for a in x)/len(x),2)\nvalores=[VALS]")


def fam_leitura_grafico(r):
    anos = ["2020", "2021", "2022", "2023"]; v = [r.choice([40, 50, 60, 80, 100]) for _ in range(4)]
    tab = "; ".join(f"{a}: {x}" for a, x in zip(anos, v)); i = r.randrange(1, 4); var = round((v[i] - v[i - 1]) / v[i - 1] * 100, 2)
    if var == 0: v[i] += 10; tab = "; ".join(f"{a}: {x}" for a, x in zip(anos, v)); var = round((v[i] - v[i - 1]) / v[i - 1] * 100, 2)
    return D(f"O gráfico de barras de vendas (em milhares de unidades) mostra: {tab}. Qual foi a variação percentual das vendas de {anos[i - 1]} para {anos[i]}, em %?", var, lambda x: BR(x) + "%",
             [(v[i] - v[i - 1], "informou a variação absoluta, não a percentual"), (round((v[i] - v[i - 1]) / v[i] * 100, 2), "usou o ano final como base de comparação"), (round(v[i] / v[i - 1] * 100, 2), "informou a razão em percentual, sem subtrair 100%")], f"({v[i]} − {v[i - 1]})/{v[i - 1]} = {BR(var)}%.", "medio", f"a={v[i - 1]}; b={v[i]}\ncorreta=round((b-a)/a*100,2)\nvalores=[VALS]")


def fam_cinematica_media(r):
    d1, v1 = r.choice([60, 90, 120]), r.choice([30, 60, 90]); d2, v2 = r.choice([60, 90, 120]), r.choice([30, 60, 120])
    t1, t2 = d1 / v1, d2 / v2; vm = (d1 + d2) / (t1 + t2)
    return D(f"Um veículo percorre {d1} km a {v1} km/h e, em seguida, {d2} km a {v2} km/h. Qual é a velocidade média em todo o percurso, em km/h?", round(vm, 2), _fm("km/h"),
             [(round((v1 + v2) / 2, 2), "calculou a média aritmética das velocidades"), (round(d1 + d2 / (t1 + t2) if False else (d1 + d2) / 2, 2), "dividiu a distância total por 2 (nº de trechos)"), (round(v1 * t1 + v2 * t2, 2), "informou a soma de v·t por trecho, que não é a velocidade média")], f"t₁ = {BR(t1, 2)} h; t₂ = {BR(t2, 2)} h; vₘ = {d1 + d2}/{BR(t1 + t2, 2)} = {BR(vm)} km/h.", "medio", f"d1={d1}; v1={v1}; d2={d2}; v2={v2}\ncorreta=round((d1+d2)/(d1/v1+d2/v2),2)\nvalores=[VALS]")


def fam_diluicao(r):
    C1 = r.choice([2, 4, 6, 8]); V1 = r.choice([50, 100, 200]); f = r.choice([2, 4, 5]); V2 = V1 * f; C2 = C1 / f
    if r.choice([0, 1]):
        return D(f"Uma solução de {C1} mol/L e volume {V1} mL é diluída com água até {V2} mL. Qual é a nova concentração, em mol/L?", C2, lambda x: BR(x, 2) + " mol/L",
                 [(C1 * f, "multiplicou a concentração pelo fator de diluição"), (C1 * V1 / 1000, "calculou a quantidade de matéria em mol, não a concentração"), (round(C1 / (f + 1), 2), "dividiu a concentração pelo fator de diluição mais um")], f"C₁V₁ = C₂V₂ → C₂ = {C1}·{V1}/{V2} = {BR(C2, 2)} mol/L.", "medio", f"C1={C1}; V1={V1}; V2={V2}\ncorreta=C1*V1/V2\nvalores=[VALS]")
    return D(f"Deseja-se preparar {V2} mL de solução {BR(C2, 2)} mol/L a partir de uma solução-estoque de {C1} mol/L. Que volume da solução-estoque deve ser usado, em mL?", V1, _fm("mL"),
             [(V2 - V1, "informou o volume de água a adicionar"), (V2 * f, "multiplicou o volume final pelo fator de diluição"), (V2 // 2, "usou metade do volume final")], f"C₁V₁ = C₂V₂ → V₁ = {BR(C2, 2)}·{V2}/{C1} = {V1} mL.", "medio", f"C1={C1}; C2={C2}; V2={V2}\ncorreta=C2*V2/C1\nvalores=[VALS]")


FAMILIAS_V5 = {
    "trigonometria_triangulo": ("matematica", "matematica.Trigonometria", ["enem", "vestibular"], fam_trigonometria),
    "polinomio": ("matematica", "matematica.Polinômios", ["vestibular"], fam_polinomio),
    "combinatoria_arranjo": ("matematica", "matematica.Análise combinatória", ["enem", "vestibular", "concurso"], fam_combinatoria_arranjo),
    "mmc_mdc": ("matematica", "matematica.Divisibilidade", ["enem", "concurso"], fam_mmc_mdc),
    "probabilidade_basica": ("matematica", "matematica.Probabilidade", ["enem", "vestibular", "concurso"], fam_probabilidade_basica),
    "mu_mruv": ("fisica", "fisica.Cinemática", ["enem", "vestibular"], fam_mu_mruv),
    "energia_eletrica": ("fisica", "fisica.Eletricidade", ["enem", "vestibular"], fam_energia_eletrica),
    "espelhos": ("fisica", "fisica.Espelhos esféricos", ["vestibular"], fam_espelhos),
    "estrutura_atomica": ("quimica", "quimica.Estrutura atômica", ["enem", "vestibular"], fam_estrutura_atomica),
    "hardy_weinberg": ("biologia", "biologia.Evolução", ["vestibular", "enem"], fam_hardy_weinberg),
    "depreciacao": ("contabilidade_geral", "contabilidade_geral.depreciacao_ativos", ["concurso"], fam_depreciacao),
    "balanca_comercial": ("economia", "economia.setor_externo", ["concurso", "vestibular"], fam_balanca_comercial),
    "desconto_racional": ("matematica_financeira", "matematica_financeira.descontos", ["concurso"], fam_desconto_racional),
    "series_pagamentos": ("matematica_financeira", "matematica_financeira.series_pagamentos", ["concurso"], fam_series_pagamentos),
    "variacao_percentual": ("matematica_financeira", "matematica_financeira.porcentagem_variacao", ["enem", "concurso"], fam_variacao_percentual),
    "laco_contagem": ("logica_programacao", "logica_programacao.estruturas_controle", ["concurso"], fam_la_contagem),
    "complexidade": ("logica_programacao", "logica_programacao.complexidade", ["concurso"], fam_complexidade),
    "sequencia_padrao": ("raciocinio_logico", "raciocinio_logico.sequencias_padroes", ["concurso", "enem"], fam_sequencia_padrao),
    "planilha": ("informatica", "informatica.planilhas", ["concurso"], fam_planilha),
    "dispersao": ("estatistica", "estatistica.dispersao", ["enem", "concurso"], fam_dispersao),
    "leitura_grafico": ("estatistica", "estatistica.leitura_graficos", ["enem", "concurso"], fam_leitura_grafico),
    "velocidade_media": ("fisica", "fisica.Cinemática", ["enem", "vestibular"], fam_cinematica_media),
    "diluicao": ("quimica", "quimica.Soluções", ["enem", "vestibular"], fam_diluicao),
}
