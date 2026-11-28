"""Famílias v4 (lote B de expansão, 28/11). Mesmo contrato de familias_v2/v3; STATUS: nao_certificada até revisão independente por família + amostra.
O campo `codigo` recalcula a resposta por caminho independente (conferência computacional em certificar.aplicar)."""
import math
from math import comb
from familias_v2 import BR, N, RS
from familias_v3 import _fm

M = "matematica."


def fam_inequacao(r):
    a = r.choice([12, 15, 18, 20, 25]); b = r.choice([40, 60, 80, 100]); lim = r.choice([240, 300, 360, 420, 500]); x = (lim - b) // a
    if (lim - b) % a == 0: lim += r.choice([1, 2, 3])
    x = (lim - b) // a
    return dict(enunciado=f"Um serviço de entregas cobra uma taxa fixa de R$ {BR(b, 0)} mais R$ {BR(a, 0)} por pacote. Com um orçamento máximo de R$ {BR(lim, 0)}, qual é o maior número inteiro de pacotes que pode ser enviado?", correta=x, fmt=_fm("pacotes"),
        distratores=[(x + 1, "arredondou o resultado para cima, ultrapassando o orçamento"), (lim // a, "dividiu o orçamento total pelo preço por pacote, sem descontar a taxa fixa (parte inteira)"), (lim - b, "descontou a taxa fixa mas não dividiu pelo preço por pacote")],
        passos=f"{b} + {a}x ≤ {lim} → x ≤ {BR((lim - b) / a, 2)} → maior inteiro: {x}.", dificuldade="medio", codigo=f"a={a}; b={b}; lim={lim}\nx=0\nwhile b+a*(x+1)<=lim: x+=1\ncorreta=x\nvalores=[VALS]")


def fam_geometria_espacial(r):
    t = r.choice(["litros", "razao", "cilindro"])
    if t == "litros":
        a, b, c = r.choice([2, 3, 4]), r.choice([2, 3, 5]), r.choice([1, 2, 3]); V = a * b * c
        return dict(enunciado=f"Uma caixa-d'água tem formato de paralelepípedo com {a} m de comprimento, {b} m de largura e {c} m de altura. Quantos litros de água ela comporta quando cheia? (1 m³ = 1.000 L)", correta=V * 1000, fmt=_fm("L"),
            distratores=[(V, "informou o volume em m³, sem converter para litros"), (2 * (a * b + a * c + b * c) * 1000, "calculou a área da superfície em vez do volume"), (V * 100, "converteu m³ em litros multiplicando por 100")], passos=f"V = {a}·{b}·{c} = {V} m³ = {BR(V * 1000, 0)} L.", dificuldade="facil", codigo=f"a={a}; b={b}; c={c}\ncorreta=a*b*c*1000\nvalores=[VALS]")
    if t == "razao":
        L = r.choice([2, 3, 4, 5]); k = r.choice([2, 3])
        return dict(enunciado=f"Um cubo tem aresta de {L} cm. Se a aresta for multiplicada por {k}, quantas vezes o volume do cubo fica maior?", correta=k ** 3, fmt=_fm("vezes"),
            distratores=[(k, "supôs que o volume cresce na mesma razão da aresta"), (k ** 2, "usou a razão das áreas (k²) em vez da dos volumes"), (k * 3, "multiplicou o fator por 3 em vez de elevá-lo ao cubo")], passos=f"V = a³; (k·a)³ = k³·a³ → o volume fica {k ** 3} vezes maior.", dificuldade="medio", codigo=f"k={k}\ncorreta=k**3\nvalores=[VALS]")
    R = r.choice([2, 3, 5]); h = r.choice([4, 6, 10]); V = 3 * R * R * h
    return dict(enunciado=f"Um reservatório cilíndrico tem raio da base de {R} m e altura de {h} m. Usando π = 3, qual é o seu volume, em m³?", correta=V, fmt=_fm("m³"),
        distratores=[(3 * R * h, "esqueceu de elevar o raio ao quadrado"), (3 * (2 * R) * h, "usou o diâmetro como se fosse o raio, sem elevar ao quadrado"), (V // 3, "esqueceu de multiplicar por π")], passos=f"V = π·R²·h = 3·{R}²·{h} = {V} m³.", dificuldade="medio", codigo=f"R={R}; h={h}\ncorreta=3*R**2*h\nvalores=[VALS]")


def fam_geometria_analitica(r):
    dx, dy = r.choice([(3, 4), (6, 8), (5, 12), (8, 6), (9, 12), (12, 16), (8, 15), (15, 20), (4, 3), (12, 5)]); x1, y1 = r.randint(0, 9), r.randint(0, 9); x2, y2 = x1 + dx, y1 + dy; t = r.choice(["dist", "medio", "coef"])
    if t == "dist":
        d = int(math.hypot(dx, dy))
        return dict(enunciado=f"Em um plano cartesiano, qual é a distância entre os pontos A({x1}, {y1}) e B({x2}, {y2})?", correta=d, fmt=N,
            distratores=[(dx + dy, "somou as diferenças das coordenadas, sem aplicar Pitágoras"), (dx * dx + dy * dy, "esqueceu de extrair a raiz quadrada"), (max(dx, dy), "tomou apenas a maior diferença de coordenadas")], passos=f"d = √(({x2} − {x1})² + ({y2} − {y1})²) = √({dx * dx} + {dy * dy}) = {d}.", dificuldade="medio", codigo=f"import math\nx1={x1}; y1={y1}; x2={x2}; y2={y2}\ncorreta=math.hypot(x2-x1,y2-y1)\nvalores=[VALS]")
    if t == "medio":
        xm = (x1 + x2) / 2
        return dict(enunciado=f"Qual é a abscissa (coordenada x) do ponto médio do segmento de extremos A({x1}, {y1}) e B({x2}, {y2})?", correta=xm, fmt=N,
            distratores=[(x1 + x2, "somou as abscissas sem dividir por 2"), (dx, "informou a diferença entre as abscissas"), ((y1 + y2) / 2, "calculou a ordenada do ponto médio")], passos=f"xₘ = ({x1} + {x2})/2 = {N(xm)}.", dificuldade="facil", codigo=f"x1={x1}; x2={x2}\ncorreta=(x1+x2)/2\nvalores=[VALS]")
    m = dy / dx
    return dict(enunciado=f"Qual é o coeficiente angular da reta que passa pelos pontos A({x1}, {y1}) e B({x2}, {y2})?", correta=round(m, 3), fmt=lambda v: BR(v, 2),
        distratores=[(round(dx / dy, 3), "inverteu a razão (Δx/Δy)"), (dy - dx, "subtraiu as diferenças em vez de dividir"), (dy + dx, "somou as diferenças em vez de dividir")], passos=f"m = Δy/Δx = {dy}/{dx} = {BR(m, 2)}.", dificuldade="medio", codigo=f"x1={x1}; y1={y1}; x2={x2}; y2={y2}\ncorreta=round((y2-y1)/(x2-x1),3)\nvalores=[VALS]")


def fam_funcao_quadratica(r):
    a = r.choice([1, 2]); xv = r.choice([2, 3, 4, 5, 6]); b = 2 * a * xv; c = r.choice([0, 10, 20]); t = r.choice(["xv", "yv"])
    yv = -a * xv * xv + b * xv - c
    base = f"O lucro, em reais, de uma banca de doces em função do preço x (em reais) é L(x) = −{a if a > 1 else ''}x² + {b}x{' − ' + str(c) if c else ''}. "
    if t == "xv":
        return dict(enunciado=base + "Para qual preço o lucro é máximo?", correta=xv, fmt=RS, distratores=[(b, "informou o coeficiente b em vez do vértice"), (xv * 2, "usou −b/a em vez de −b/(2a)"), (yv, "informou o lucro máximo em vez do preço")],
            passos=f"xᵥ = −b/(2a) = {b}/(2·{a}) = {xv}.", dificuldade="medio", codigo=f"a={a}; b={b}\ncorreta=b/(2*a)\nvalores=[VALS]")
    return dict(enunciado=base + "Qual é o lucro máximo?", correta=yv, fmt=RS, distratores=[(xv, "informou o preço ótimo em vez do lucro máximo"), (b * xv - c, "ignorou o termo quadrado ao calcular o lucro"), (a * xv * xv + b * xv - c, "trocou o sinal do termo quadrado")],
        passos=f"xᵥ = {xv}; L({xv}) = −{a}·{xv}² + {b}·{xv} − {c} = {yv}.", dificuldade="dificil", codigo=f"a={a}; b={b}; c={c}\nxv=b/(2*a)\ncorreta=-a*xv**2+b*xv-c\nvalores=[VALS]")


def fam_escala_proporcao(r):
    if r.choice([0, 1]):
        esc = r.choice([100000, 250000, 500000, 1000000]); cm = r.choice([4, 6, 8, 12]); km = cm * esc / 100000
        return dict(enunciado=f"Em um mapa com escala 1:{BR(esc, 0)}, a distância entre duas cidades é {cm} cm. Qual é a distância real, em quilômetros? (1 km = 100.000 cm)", correta=km, fmt=_fm("km"),
            distratores=[(cm * esc / 1000, "converteu centímetros em quilômetros dividindo por 1.000 em vez de 100.000"), (cm * esc, "informou a distância em centímetros, sem converter"), (cm * esc / 10000, "errou uma casa decimal na conversão (dividiu por 10.000 em vez de 100.000)")], passos=f"{cm}·{BR(esc, 0)} = {BR(cm * esc, 0)} cm = {N(km)} km.", dificuldade="medio", codigo=f"esc={esc}; cm={cm}\ncorreta=cm*esc/100000\nvalores=[VALS]")
    p = r.choice([4, 6, 8]); f = r.choice([300, 450, 600]); n = r.choice([10, 14, 16]); g = f // 3 * 1  # g de farinha por pessoa: f/p
    while n == p * p: n = r.choice([10, 14, 16, 18])
    por = f / p; tot = por * n
    return dict(enunciado=f"Uma receita para {p} pessoas usa {BR(f, 0)} g de farinha. Quantos gramas são necessários para {n} pessoas, mantendo a proporção?", correta=tot, fmt=_fm("g"),
        distratores=[(f + n, "somou o número de pessoas à quantidade de farinha"), (round(f * p / n, 2), "inverteu a proporção (regra de três inversa indevida)"), (f * n, "multiplicou a quantidade pela nova quantidade de pessoas")], passos=f"{BR(f, 0)}/{p} = {N(por)} g por pessoa; {N(por)}·{n} = {N(tot)} g.", dificuldade="facil", codigo=f"p={p}; f={f}; n={n}\ncorreta=f/p*n\nvalores=[VALS]")


def fam_prob_condicional(r):
    a, b, c, d = [r.choice([10, 15, 20, 25, 30]) for _ in range(4)]; tot = a + b + c + d
    return dict(enunciado=f"Em uma turma, {a} alunos são meninos que praticam esporte, {b} são meninos que não praticam, {c} são meninas que praticam e {d} são meninas que não praticam. Escolhido um aluno que pratica esporte ao acaso, qual é a probabilidade, em %, de ser menino?", correta=round(a / (a + c) * 100, 2), fmt=lambda v: BR(v) + "%",
        distratores=[(round(a / tot * 100, 2), "dividiu pelo total da turma em vez do total de praticantes"), (round(a / (a + b) * 100, 2), "dividiu pelo total de meninos (probabilidade de praticar, dado que é menino)"), (round((a + c) / tot * 100, 2), "informou a probabilidade de um aluno qualquer praticar esporte")],
        passos=f"Praticantes = {a} + {c} = {a + c}; P(menino | pratica) = {a}/{a + c} = {BR(a / (a + c) * 100)}%.", dificuldade="medio", codigo=f"a={a}; b={b}; c={c}; d={d}\ncorreta=round(a/(a+c)*100,2)\nvalores=[VALS]")


def fam_binomial(r):
    n = r.randint(3, 10); k = r.randint(1, n - 1)
    while abs(comb(n, k) / 2 ** n * 10000 % 1 - 0.5) < 1e-9: k = r.randint(1, n - 1)
    p = comb(n, k) / 2 ** n * 100
    return dict(enunciado=f"Uma moeda honesta é lançada {n} vezes. Qual é a probabilidade, em %, de saírem exatamente {k} cara{'s' if k > 1 else ''}?", correta=round(p, 2), fmt=lambda v: BR(v) + "%",
        distratores=[(round(1 / 2 ** n * 100, 2), "considerou apenas uma sequência, sem contar as combinações possíveis"), (round(k / n * 100, 2), "informou a proporção k/n em vez da probabilidade binomial"), (round(comb(n, k) / 2 ** k * 100, 2), "dividiu as combinações por 2^k em vez de 2^n")], passos=f"P = C({n},{k})/2^{n} = {comb(n, k)}/{2 ** n} = {BR(p)}%.", dificuldade="medio", codigo=f"from math import comb\nn={n}; k={k}\ncorreta=round(comb(n,k)/2**n*100,2)\nvalores=[VALS]")


def fam_regressao(r):
    a = r.choice([2, 4, 6, 8]); b10 = r.choice([5, 6, 7, 8]); x = r.choice([20, 30, 40, 50, 60]); y = a + b10 * x // 10; b = b10 / 10
    eq = f"ŷ = {a} + {BR(b, 1)}x"
    ctx = f"Uma regressão linear estimou o gasto mensal y com lazer (em R$ mil) em função da renda mensal x (em R$ mil) de uma família: {eq}. "
    if r.choice([0, 1]):
        return dict(enunciado=ctx + f"Qual é o gasto previsto para uma renda de {x}?", correta=y, fmt=N,
            distratores=[(b * x, "ignorou o intercepto da reta"), (a * x + b, "trocou os papéis do intercepto e do coeficiente angular"), (a + b + x, "somou os três números sem multiplicar")], passos=f"ŷ = {a} + {BR(b, 1)}·{x} = {y}.", dificuldade="facil", codigo=f"a={a}; b={b}; x={x}\ncorreta=a+b*x\nvalores=[VALS]")
    return dict(enunciado=ctx + f"Para qual renda o gasto previsto é {y}?", correta=x, fmt=N,
        distratores=[(round(y / b, 2), "dividiu o gasto pelo coeficiente sem descontar o intercepto"), (y - a, "descontou o intercepto mas não dividiu pelo coeficiente"), (round((y + a) / b, 2), "somou o intercepto em vez de subtraí-lo")], passos=f"{a} + {BR(b, 1)}x = {y} → x = ({y} − {a})/{BR(b, 1)} = {x}.", dificuldade="medio", codigo=f"a={a}; b={b}; y={y}\ncorreta=round((y-a)/b,6)\nvalores=[VALS]")


def fam_amostragem(r):
    n = r.choice([100, 120, 200]); grupos = r.choice([(500, 300, 200), (600, 300, 100), (400, 400, 200)]); N_ = sum(grupos); k = r.randrange(3); nh = n * grupos[k] / N_
    nome = ["Ensino Fundamental", "Ensino Médio", "Ensino Superior"][k]
    return dict(enunciado=f"Uma escola tem {grupos[0]} alunos no Ensino Fundamental, {grupos[1]} no Ensino Médio e {grupos[2]} no Ensino Superior. Em uma amostra estratificada proporcional de {n} alunos, quantos devem ser do {nome}?", correta=nh, fmt=_fm("alunos"),
        distratores=[(n / 3, "dividiu a amostra igualmente entre os três estratos"), (grupos[k] / 10, "tomou 10% do estrato sem relação com o tamanho da amostra"), (n - nh, "informou a quantidade dos demais estratos")], passos=f"{n}·{grupos[k]}/{N_} = {N(nh)} alunos.", dificuldade="medio", codigo=f"n={n}; g={grupos}; k={k}\ncorreta=n*g[k]/sum(g)\nvalores=[VALS]")


def fam_lentes(r):
    f = r.choice([5, 6, 8, 10, 12, 15, 20, 24, 30]); p = f * r.choice([2, 3, 4]) if r.random() < .5 else f + r.choice([2, 4, 5, 6, 10]); q = f * p / (p - f)
    return dict(enunciado=f"Uma lente convergente tem distância focal de {f} cm. Um objeto é colocado a {p} cm da lente. A que distância da lente se forma a imagem, em cm? (Use 1/f = 1/p + 1/p′.)", correta=q, fmt=_fm("cm"),
        distratores=[(round(p - f, 2), "subtraiu as distâncias em vez de aplicar a equação de Gauss"), (round(f + p, 2), "somou as distâncias em vez de aplicar a equação de Gauss"), (round(f * p / (p + f), 2), "somou os inversos com o sinal trocado (usou p + f no denominador)")], passos=f"1/p′ = 1/{f} − 1/{p} → p′ = {f}·{p}/({p} − {f}) = {N(q)} cm.", dificuldade="dificil", codigo=f"f={f}; p={p}\nfrom fractions import Fraction\ncorreta=float(1/(Fraction(1,f)-Fraction(1,p)))\nvalores=[VALS]")


def fam_ondulatoria(r):
    t = r.choice(["v", "lambda", "T"]); f = r.choice([2, 5, 10, 20, 50]); lam = r.choice([2, 3, 4, 6])
    if t == "v":
        return dict(enunciado=f"Uma onda tem frequência de {f} Hz e comprimento de onda de {lam} m. Qual é a sua velocidade de propagação, em m/s?", correta=f * lam, fmt=_fm("m/s"),
            distratores=[(round(f / lam, 2), "dividiu a frequência pelo comprimento de onda"), (f + lam, "somou frequência e comprimento de onda"), (round(lam / f, 3), "dividiu o comprimento de onda pela frequência")], passos=f"v = λ·f = {lam}·{f} = {f * lam} m/s.", dificuldade="facil", codigo=f"f={f}; lam={lam}\ncorreta=lam*f\nvalores=[VALS]")
    if t == "lambda":
        v = f * lam
        return dict(enunciado=f"Uma onda se propaga a {v} m/s com frequência de {f} Hz. Qual é o seu comprimento de onda, em metros?", correta=lam, fmt=_fm("m"),
            distratores=[(round(f / v, 3), "dividiu a frequência pela velocidade"), (v * f, "multiplicou velocidade e frequência"), (v - f, "subtraiu a frequência da velocidade")], passos=f"λ = v/f = {v}/{f} = {lam} m.", dificuldade="facil", codigo=f"v={v}; f={f}\ncorreta=v/f\nvalores=[VALS]")
    return dict(enunciado=f"Uma onda tem frequência de {f} Hz. Qual é o seu período, em milissegundos?", correta=1000 / f, fmt=_fm("ms"),
        distratores=[(1 / f, "informou o período em segundos, sem converter para milissegundos"), (float(f), "confundiu período com frequência"), (f * 1000, "multiplicou a frequência por 1.000")], passos=f"T = 1/f = 1/{f} s = {N(1000 / f)} ms.", dificuldade="medio", codigo=f"f={f}\ncorreta=1/f*1000\nvalores=[VALS]")


def fam_calorimetria(r):
    if r.choice([0, 1]):
        m = r.choice([100, 200, 500, 1000]); dT = r.choice([10, 20, 30, 40]); Q = m * 1 * dT
        return dict(enunciado=f"Quantas calorias são necessárias para aquecer {m} g de água (calor específico = 1 cal/g·°C) em {dT} °C?", correta=Q, fmt=_fm("cal"),
            distratores=[(m + dT, "somou massa e variação de temperatura"), (round(m / dT, 2), "dividiu a massa pela variação de temperatura"), (Q // 1000, "dividiu por 1.000, convertendo indevidamente para quilocalorias")], passos=f"Q = m·c·ΔT = {m}·1·{dT} = {Q} cal.", dificuldade="facil", codigo=f"m={m}; dT={dT}\ncorreta=m*1*dT\nvalores=[VALS]")
    m1, m2 = r.choice([(100, 100), (200, 100), (100, 300), (300, 100)]); T1 = r.choice([20, 30]); T2 = r.choice([60, 70, 80, 90]); Te = (m1 * T1 + m2 * T2) / (m1 + m2)
    return dict(enunciado=f"Misturam-se {m1} g de água a {T1} °C com {m2} g de água a {T2} °C, em um recipiente isolado. Qual é a temperatura final de equilíbrio, em °C?", correta=Te, fmt=_fm("°C"),
        distratores=[((T1 + T2) / 2, "calculou a média simples das temperaturas, ignorando as massas"), (T1 + T2, "somou as temperaturas"), (round((m1 * T2 + m2 * T1) / (m1 + m2), 2), "trocou as massas ao ponderar as temperaturas")], passos=f"T = ({m1}·{T1} + {m2}·{T2})/({m1} + {m2}) = {N(Te)} °C.", dificuldade="medio", codigo=f"m1={m1}; m2={m2}; T1={T1}; T2={T2}\ncorreta=(m1*T1+m2*T2)/(m1+m2)\nvalores=[VALS]")


def fam_queda_livre(r):
    t = r.randint(1, 9); h = 5 * t * t
    if r.choice([0, 1]):
        return dict(enunciado=f"Um objeto é abandonado do repouso de uma altura de {h} m, em queda livre (g = 10 m/s², sem resistência do ar). Quanto tempo leva para atingir o solo, em segundos?", correta=t, fmt=_fm("s"),
            distratores=[(round(h / 10, 2), "dividiu a altura por g, sem usar h = g·t²/2"), (round(2 * h / 10, 2), "esqueceu de extrair a raiz quadrada"), (h, "informou a altura como se fosse o tempo")], passos=f"h = g·t²/2 → t² = 2·{h}/10 = {t * t} → t = {t} s.", dificuldade="medio", codigo=f"h={h}; g=10\ncorreta=(2*h/g)**0.5\nvalores=[VALS]")
    return dict(enunciado=f"Um objeto é abandonado do repouso e cai por {t} s em queda livre (g = 10 m/s², sem resistência do ar). Qual é a sua velocidade ao final da queda, em m/s?", correta=10 * t, fmt=_fm("m/s"),
        distratores=[(5 * t * t, "informou a distância percorrida em vez da velocidade"), (10 * t * t, "elevou o tempo ao quadrado na equação da velocidade"), (round(10 / t, 2), "dividiu g pelo tempo")], passos=f"v = g·t = 10·{t} = {10 * t} m/s.", dificuldade="facil", codigo=f"t={t}\ncorreta=10*t\nvalores=[VALS]")


def fam_equilibrio_kc(r):
    C = r.choice([2, 4, 6]); A = r.choice([1, 2]); B = r.choice([1, 2, 4]); Kc = C * C / (A * B)
    return dict(enunciado=f"Para o equilíbrio A + B ⇌ 2 C, as concentrações no equilíbrio são [A] = {A} mol/L, [B] = {B} mol/L e [C] = {C} mol/L. Qual é o valor da constante de equilíbrio Kc?", correta=Kc, fmt=lambda v: BR(v, 2),
        distratores=[(round(C / (A * B), 3), "esqueceu de elevar [C] ao seu coeficiente estequiométrico"), (round((A * B) / (C * C), 3), "inverteu a razão (reagentes sobre produtos)"), (round(C * C / (A + B), 3), "somou [A] e [B] no denominador em vez de multiplicá-las")], passos=f"Kc = [C]²/([A]·[B]) = {C}²/({A}·{B}) = {BR(Kc, 2)}.", dificuldade="medio", codigo=f"A={A}; B={B}; C={C}\ncorreta=C**2/(A*B)\nvalores=[VALS]")


def fam_termoquimica(r):
    a = r.choice([100, 200, 300, 400]); lib = r.choice([50, 80, 120, 150]); b = a + lib
    return dict(enunciado=f"Em uma reação, a entalpia dos reagentes é −{a} kJ e a entalpia dos produtos é −{b} kJ. Qual é a quantidade de energia liberada pela reação (|ΔH|), em kJ?", correta=lib, fmt=lambda v: BR(v, 0) + " kJ",
        distratores=[(a + b, "somou as entalpias em vez de calcular a diferença"), (b, "informou a entalpia dos produtos como se fosse a energia liberada"), (a, "informou a entalpia dos reagentes como se fosse a energia liberada")], passos=f"ΔH = H(produtos) − H(reagentes) = −{b} − (−{a}) = −{lib} kJ; reação exotérmica, libera {lib} kJ.", dificuldade="medio", codigo=f"a={a}; b={b}\ncorreta=abs((-b)-(-a))\nvalores=[VALS]")


def fam_mistura_solucoes(r):
    C1, C2 = r.choice([(1.0, 3.0), (2.0, 4.0), (0.5, 1.5), (1.0, 2.0)]); V1, V2 = r.choice([(100, 100), (200, 100), (100, 300), (300, 100), (200, 200)]); C = (C1 * V1 + C2 * V2) / (V1 + V2)
    return dict(enunciado=f"Misturam-se {V1} mL de uma solução de NaCl {BR(C1, 1)} mol/L com {V2} mL de uma solução de NaCl {BR(C2, 1)} mol/L. Qual é a concentração final, em mol/L?", correta=round(C, 3), fmt=lambda v: BR(v, 2) + " mol/L",
        distratores=[((C1 + C2) / 2, "calculou a média simples das concentrações, ignorando os volumes"), (C1 + C2, "somou as concentrações"), (round((C1 * V2 + C2 * V1) / (V1 + V2), 3), "trocou os volumes ao ponderar as concentrações")], passos=f"C = (C₁V₁ + C₂V₂)/(V₁ + V₂) = ({BR(C1, 1)}·{V1} + {BR(C2, 1)}·{V2})/{V1 + V2} = {BR(C, 3)} mol/L.", dificuldade="medio", codigo=f"C1={C1}; C2={C2}; V1={V1}; V2={V2}\ncorreta=round((C1*V1+C2*V2)/(V1+V2),3)\nvalores=[VALS]")


def fam_massa_molar(r):
    AT = {"H": 1, "C": 12, "N": 14, "O": 16, "Na": 23, "Mg": 24, "Al": 27, "S": 32, "Cl": 35.5, "K": 39, "Ca": 40}
    F = [("H₂SO₄", ["H", "S", "O"], [2, 1, 4]), ("Ca(OH)₂", ["Ca", "O", "H"], [1, 2, 2]), ("Al₂(SO₄)₃", ["Al", "S", "O"], [2, 3, 12]), ("CaCO₃", ["Ca", "C", "O"], [1, 1, 3]), ("NaOH", ["Na", "O", "H"], [1, 1, 1]),
         ("C₆H₁₂O₆", ["C", "H", "O"], [6, 12, 6]), ("HNO₃", ["H", "N", "O"], [1, 1, 3]), ("Mg(OH)₂", ["Mg", "O", "H"], [1, 2, 2]), ("K₂SO₄", ["K", "S", "O"], [2, 1, 4]), ("NH₄Cl", ["N", "H", "Cl"], [1, 4, 1]),
         ("C₂H₆O", ["C", "H", "O"], [2, 6, 1]), ("CaCl₂", ["Ca", "Cl"], [1, 2]), ("Na₂CO₃", ["Na", "C", "O"], [2, 1, 3]), ("Al(OH)₃", ["Al", "O", "H"], [1, 3, 3]), ("C₃H₈", ["C", "H"], [3, 8])]
    nome, ordem, cont = r.choice(F)
    mm = sum(AT[e] * c for e, c in zip(ordem, cont)); soma_at = sum(AT[e] for e in ordem); ult = AT[ordem[-1]] * cont[-1]
    fm = lambda v: BR(v, 1 if v != int(v) else 0) + " g/mol"
    return dict(enunciado=f"Qual é a massa molar do {nome}, em g/mol? (Massas atômicas: {', '.join(f'{e} = {BR(AT[e], 1) if AT[e] != int(AT[e]) else int(AT[e])}' for e in ordem)}.)", correta=mm, fmt=fm,
        distratores=[(soma_at, "somou as massas atômicas sem multiplicar pelos índices da fórmula"), (mm - ult + AT[ordem[-1]], "contou apenas um átomo do último elemento"), (mm + AT[ordem[0]] * cont[0], "contou o primeiro elemento duas vezes")],
        passos=" + ".join(f"{c}·{BR(AT[e], 1) if AT[e] != int(AT[e]) else int(AT[e])}" for e, c in zip(ordem, cont)) + f" = {BR(mm, 1) if mm != int(mm) else int(mm)} g/mol.", dificuldade="facil", codigo=f"AT={ {e: AT[e] for e in ordem} }; ordem={ordem}; cont={cont}\ncorreta=sum(AT[e]*c for e,c in zip(ordem,cont))\nvalores=[VALS]")


def fam_mendel(r):
    N_ = r.choice([80, 120, 160, 200, 400]); t = r.choice(["rec", "het", "dom"])
    if t == "rec":
        return dict(enunciado=f"Do cruzamento Aa × Aa (A dominante sobre a), nasceram {N_} descendentes. Quantos, em média, são esperados com fenótipo recessivo?", correta=N_ / 4, fmt=_fm("descendentes"),
            distratores=[(N_ / 2, "esperou metade da prole (confundiu com os heterozigotos)"), (3 * N_ / 4, "informou os de fenótipo dominante"), (N_ / 3, "dividiu por 3, aplicando a proporção 1:2 incorreta")], passos="Aa × Aa → 1 AA : 2 Aa : 1 aa; recessivos (aa) = 1/4 de " + f"{N_} = {N(N_ / 4)}.", dificuldade="facil", codigo=f"N={N_}\ncorreta=N/4\nvalores=[VALS]")
    if t == "het":
        return dict(enunciado=f"Do cruzamento Aa × Aa, nasceram {N_} descendentes. Quantos, em média, são esperados heterozigotos?", correta=N_ / 2, fmt=_fm("descendentes"),
            distratores=[(N_ / 4, "esperou apenas 1/4 da prole (confundiu com os homozigotos)"), (3 * N_ / 4, "informou os de fenótipo dominante"), (N_ / 3, "dividiu por 3, aplicando a proporção 1:2 incorreta")], passos=f"Aa × Aa → 1 AA : 2 Aa : 1 aa; heterozigotos = 1/2 de {N_} = {N(N_ / 2)}.", dificuldade="facil", codigo=f"N={N_}\ncorreta=N/2\nvalores=[VALS]")
    return dict(enunciado=f"Do cruzamento Aa × Aa (A dominante sobre a), nasceram {N_} descendentes. Quantos, em média, são esperados com fenótipo dominante?", correta=3 * N_ / 4, fmt=_fm("descendentes"),
        distratores=[(N_ / 4, "informou os de fenótipo recessivo"), (N_ / 2, "esperou só os heterozigotos, esquecendo os homozigotos dominantes"), (N_ / 3, "dividiu por 3, aplicando a proporção 1:2 incorreta")], passos=f"Fenótipo dominante = AA + Aa = 3/4 de {N_} = {N(3 * N_ / 4)}.", dificuldade="medio", codigo=f"N={N_}\ncorreta=3*N/4\nvalores=[VALS]")


def fam_recursao(r):
    t = r.choice(["fat", "fib", "soma"])
    if t == "fat":
        n = r.choice([4, 5, 6]); f = math.factorial(n)
        cod = f"funcao f(n):\n    se n <= 1: retorne 1\n    retorne n * f(n - 1)\n\nescreva(f({n}))"
        return dict(enunciado=f"Considere o pseudocódigo recursivo abaixo.\n\n{cod}\n\nQual valor é escrito?", correta=f, fmt=N, distratores=[(sum(range(1, n + 1)), "somou os números em vez de multiplicá-los"), (f // n, "parou uma chamada antes (omitiu o fator n)"), (f * n, "multiplicou uma vez a mais pelo valor de n")], passos=f"f({n}) = {' · '.join(str(i) for i in range(n, 0, -1))} = {f}.", dificuldade="medio", codigo=f"import math\nn={n}\ncorreta=math.factorial(n)\nvalores=[VALS]")
    if t == "fib":
        n = r.choice([6, 7, 8]); a, b = 0, 1; fibs = [0, 1]
        for _ in range(n): a, b = b, a + b
        for _ in range(n): fibs.append(fibs[-1] + fibs[-2])
        cod = f"funcao g(n):\n    se n <= 1: retorne n\n    retorne g(n - 1) + g(n - 2)\n\nescreva(g({n}))"
        return dict(enunciado=f"Considere o pseudocódigo recursivo abaixo.\n\n{cod}\n\nQual valor é escrito?", correta=a, fmt=N, distratores=[(b, "informou o termo seguinte da sequência"), (b - a, "informou o termo anterior da sequência"), (n * 2, "tratou a função como se fosse linear em n")], passos="Sequência g(0), g(1), ...: " + ", ".join(str(x) for x in fibs[:n + 1]) + f"; g({n}) = {a}.", dificuldade="medio", codigo=f"n={n}\na,b=0,1\nfor _ in range(n): a,b=b,a+b\ncorreta=a\nvalores=[VALS]")
    n = r.choice([4, 5, 6, 7]); s = n * (n + 1) // 2
    cod = f"funcao h(n):\n    se n == 0: retorne 0\n    retorne n + h(n - 1)\n\nescreva(h({n}))"
    return dict(enunciado=f"Considere o pseudocódigo recursivo abaixo.\n\n{cod}\n\nQual valor é escrito?", correta=s, fmt=N, distratores=[(math.factorial(n), "multiplicou em vez de somar"), (s - n, "omitiu a primeira chamada (parou em n − 1)"), (s + n, "somou n uma vez a mais")], passos=f"h({n}) = {' + '.join(str(i) for i in range(n, 0, -1))} = {s}.", dificuldade="medio", codigo=f"n={n}\ncorreta=sum(range(n+1))\nvalores=[VALS]")


def fam_estoque_custo(r):
    q1, p1 = r.choice([(100, 10), (200, 8), (50, 12)]); q2, p2 = r.choice([(100, 12), (100, 14), (150, 11)]); v = r.choice([60, 80, 120])
    v = min(v, q1 + q2 - 10); m = r.choice(["PEPS", "media"]); peps = (min(v, q1) * p1 + max(0, v - q1) * p2); media = v * (q1 * p1 + q2 * p2) / (q1 + q2)
    corr = peps if m == "PEPS" else media; outro = media if m == "PEPS" else peps
    if v > q1 and m == "PEPS": v = q1 - 10 if q1 > 20 else q1; peps = v * p1; corr = peps; media = v * (q1 * p1 + q2 * p2) / (q1 + q2); outro = media
    ult = v * p2 if v <= q2 else None
    return dict(enunciado=f"Uma loja comprou {q1} unidades a R$ {BR(p1, 0)} cada e, depois, {q2} unidades a R$ {BR(p2, 0)} cada. Vendeu {v} unidades. Pelo método {'PEPS (primeiro a entrar, primeiro a sair)' if m == 'PEPS' else 'do custo médio ponderado'}, qual é o custo das mercadorias vendidas?", correta=round(corr, 2), fmt=RS,
        distratores=[(round(outro, 2), "aplicou o outro método de avaliação de estoques"), (round(v * (p1 + p2), 2), "somou os dois preços unitários e multiplicou pela quantidade vendida"), (round((q1 * p1 + q2 * p2), 2), "informou o custo total das compras, não o das vendas")], passos=("PEPS: saem primeiro as unidades da 1ª compra: " + f"{v}·{p1} = {BR(peps)}." if m == "PEPS" else f"Custo médio = ({q1}·{p1} + {q2}·{p2})/{q1 + q2} = {BR(media / v)}; CMV = {v}·{BR(media / v)} = {BR(media)}."), dificuldade="medio",
        codigo=f"q1={q1}; p1={p1}; q2={q2}; p2={p2}; v={v}\ncorreta=round({'v*p1' if m == 'PEPS' else 'v*(q1*p1+q2*p2)/(q1+q2)'},2)\nvalores=[VALS]")


def fam_equacao_patrimonial(r):
    A = r.choice([200, 300, 450, 600]) * 1000; P = int(A * r.choice([0.3, 0.4, 0.5, 0.6])) // 1000 * 1000; PL = A - P
    if r.choice([0, 1]):
        return dict(enunciado=f"Uma empresa tem ativo total de R$ {BR(A, 0)} e passivo exigível (obrigações com terceiros) de R$ {BR(P, 0)}. Qual é o seu patrimônio líquido?", correta=PL, fmt=RS,
            distratores=[(A + P, "somou ativo e passivo"), (P, "informou o passivo como se fosse o patrimônio líquido"), (round(PL / 2), "dividiu o patrimônio líquido por 2")], passos=f"A = P + PL → PL = {BR(A, 0)} − {BR(P, 0)} = {BR(PL, 0)}.", dificuldade="facil", codigo=f"A={A}; P={P}\ncorreta=A-P\nvalores=[VALS]")
    L = r.choice([20, 30, 50]) * 1000
    return dict(enunciado=f"Uma empresa tem ativo de R$ {BR(A, 0)} e passivo exigível de R$ {BR(P, 0)}. Se ela obtiver lucro de R$ {BR(L, 0)} no período, sem distribuí-lo, qual será o novo patrimônio líquido?", correta=PL + L, fmt=RS,
        distratores=[(PL - L, "subtraiu o lucro em vez de somá-lo ao patrimônio líquido"), (PL, "ignorou o lucro do período"), (L, "informou apenas o lucro")], passos=f"PL inicial = {BR(A - P, 0)}; PL final = {BR(PL, 0)} + {BR(L, 0)} = {BR(PL + L, 0)}.", dificuldade="medio", codigo=f"A={A}; P={P}; L={L}\ncorreta=(A-P)+L\nvalores=[VALS]")


def fam_dre(r):
    rb = r.choice([200, 300, 400, 500]) * 1000; ded = int(rb * r.choice([0.1, 0.15, 0.2])); rl = rb - ded; cmv = int(rl * r.choice([0.5, 0.6])); lb = rl - cmv; desp = int(lb * r.choice([0.3, 0.4])); ll = lb - desp
    base = f"Uma empresa apresenta: receita bruta R$ {BR(rb, 0)}, deduções R$ {BR(ded, 0)}, custo das mercadorias vendidas R$ {BR(cmv, 0)} e despesas operacionais R$ {BR(desp, 0)}. "
    if r.choice([0, 1]):
        return dict(enunciado=base + "Qual é o lucro bruto?", correta=lb, fmt=RS, distratores=[(rb - cmv, "partiu da receita bruta, sem descontar as deduções"), (ll, "descontou também as despesas operacionais (calculou o resultado operacional)"), (rl, "informou a receita líquida")], passos=f"Receita líquida = {BR(rb, 0)} − {BR(ded, 0)} = {BR(rl, 0)}; lucro bruto = {BR(rl, 0)} − {BR(cmv, 0)} = {BR(lb, 0)}.", dificuldade="medio", codigo=f"rb={rb}; ded={ded}; cmv={cmv}\ncorreta=(rb-ded)-cmv\nvalores=[VALS]")
    return dict(enunciado=base + "Qual é o resultado operacional (desconsidere impostos sobre o lucro)?", correta=ll, fmt=RS, distratores=[(lb, "parou no lucro bruto, sem descontar as despesas operacionais"), (rb - ded - desp, "não deduziu o custo das mercadorias vendidas"), (rb - cmv - desp, "partiu da receita bruta, sem descontar as deduções")], passos=f"Lucro bruto = {BR(lb, 0)}; resultado = {BR(lb, 0)} − {BR(desp, 0)} = {BR(ll, 0)}.", dificuldade="medio", codigo=f"rb={rb}; ded={ded}; cmv={cmv}; desp={desp}\ncorreta=(rb-ded)-cmv-desp\nvalores=[VALS]")


def fam_pib(r):
    C = r.choice([600, 700, 800]); I = r.choice([150, 200, 250]); G = r.choice([200, 250, 300]); X = r.choice([100, 150, 200]); Mi = r.choice([80, 120, 160]); pib = C + I + G + X - Mi
    return dict(enunciado=f"Em uma economia (valores em bilhões de reais), o consumo das famílias é {C}, o investimento é {I}, os gastos do governo são {G}, as exportações são {X} e as importações são {Mi}. Qual é o PIB pela ótica da despesa?", correta=pib, fmt=N,
        distratores=[(C + I + G + X + Mi, "somou as importações em vez de subtraí-las"), (C + I + G, "ignorou o setor externo (exportações líquidas)"), (C + I + G + X, "somou as exportações mas esqueceu de descontar as importações")], passos=f"PIB = C + I + G + (X − M) = {C} + {I} + {G} + ({X} − {Mi}) = {pib}.", dificuldade="medio", codigo=f"C={C}; I={I}; G={G}; X={X}; Mi={Mi}\ncorreta=C+I+G+(X-Mi)\nvalores=[VALS]")


def fam_comparacao_investimentos(r):
    C = r.choice([1000, 2000, 5000]); i1 = r.choice([5, 10]); i2 = r.choice([3, 4, 5]) if False else r.choice([4, 5, 6]); n = r.choice([2, 3]); MA = C * (1 + i1 / 100 * n); MB = C * (1 + i2 / 100) ** n
    if abs(MA - MB) < 0.02 * C: i1 += 5; MA = C * (1 + i1 / 100 * n)
    dif = abs(MA - MB); melhor = max(MA, MB)
    return dict(enunciado=f"Um investidor compara duas aplicações de R$ {BR(C, 0)} por {n} meses: A rende {i1}% ao mês em juros simples; B rende {i2}% ao mês em juros compostos. Qual é o montante da aplicação que rende mais ao final do período?", correta=round(melhor, 2), fmt=RS,
        distratores=[(round(min(MA, MB), 2), "informou o montante da aplicação que rende menos"), (round(C * (1 + i2 / 100 * n), 2) if abs(C * (1 + i2 / 100 * n) - melhor) > 1 else round(C * (1 + (i1 + i2) / 100 * n), 2), "aplicou o regime simples à taxa composta"), (round(C * (1 + i1 / 100) ** n if MA >= MB else C * (1 + i1 / 100) ** n + 50, 2), "aplicou o regime composto à taxa simples")], passos=f"A: {BR(C, 0)}·(1 + {BR(i1 / 100, 2)}·{n}) = {BR(MA)}; B: {BR(C, 0)}·(1 + {BR(i2 / 100, 2)})^{n} = {BR(MB)}; maior = {BR(melhor)}.", dificuldade="dificil", codigo=f"C={C}; i1={i1}; i2={i2}; n={n}\nMA=C*(1+i1/100*n)\nMB=C*(1+i2/100)**n\ncorreta=round(max(MA,MB),2)\nvalores=[VALS]")


def fam_vpl(r):
    I = r.choice([1000, 2000, 5000]); i = r.choice([10, 20]); n = r.choice([1, 2]); F = round(I * (1 + i / 100) ** n * r.choice([1.05, 1.1, 1.2])); vpl = F / (1 + i / 100) ** n - I
    return dict(enunciado=f"Um projeto exige investimento inicial de R$ {BR(I, 0)} e gera um único retorno de R$ {BR(F, 0)} daqui a {n} {'ano' if n == 1 else 'anos'}. Com taxa de desconto de {i}% ao ano, qual é o valor presente líquido (VPL)?", correta=round(vpl, 2), fmt=RS,
        distratores=[(round(F - I, 2), "não descontou o retorno a valor presente"), (round(F / (1 + i / 100 * n), 2) - I, "descontou o retorno pelo regime simples"), (round(F * (1 + i / 100) ** n - I, 2), "capitalizou o retorno em vez de descontá-lo")], passos=f"VPL = F/(1 + i)^n − I = {BR(F, 0)}/(1 + {BR(i / 100, 2)})^{n} − {BR(I, 0)} = {BR(vpl)}.", dificuldade="dificil", codigo=f"I={I}; F={F}; i={i}; n={n}\ncorreta=round(F/(1+i/100)**n-I,2)\nvalores=[VALS]")


def fam_tabela_verdade(r):
    t = r.choice(["linhas", "conjuncao", "disjuncao"]); n = r.randint(2, 8)
    if t == "linhas":
        return dict(enunciado=f"Quantas linhas tem a tabela-verdade de uma proposição composta formada por {n} proposições simples distintas?", correta=2 ** n, fmt=N, distratores=[(n * 2, "multiplicou o número de proposições por 2"), (n ** 2, "elevou o número de proposições ao quadrado"), (2 ** n - 1, "descontou uma linha")], passos=f"Número de linhas = 2^{n} = {2 ** n}.", dificuldade="facil", codigo=f"n={n}\ncorreta=2**n\nvalores=[VALS]")
    if t == "conjuncao":
        return dict(enunciado=f"Na tabela-verdade da conjunção de {n} proposições simples distintas (p ∧ q ∧ ...), em quantas linhas o resultado é verdadeiro?", correta=1, fmt=N, distratores=[(2 ** n - 1, "contou as linhas com resultado falso"), (n, "informou o número de proposições"), (2 ** (n - 1), "contou metade das linhas")], passos="A conjunção só é verdadeira quando TODAS as proposições são verdadeiras: 1 linha.", dificuldade="facil", codigo=f"n={n}\ncorreta=sum(1 for i in range(2**n) if i==2**n-1)\nvalores=[VALS]")
    return dict(enunciado=f"Na tabela-verdade da disjunção de {n} proposições simples distintas (p ∨ q ∨ ...), em quantas linhas o resultado é verdadeiro?", correta=2 ** n - 1, fmt=N, distratores=[(1, "contou apenas a linha em que todas são verdadeiras"), (2 ** n, "contou todas as linhas, inclusive a de resultado falso"), (2 ** (n - 1), "contou metade das linhas")], passos=f"A disjunção só é falsa quando TODAS são falsas (1 linha): 2^{n} − 1 = {2 ** n - 1}.", dificuldade="medio", codigo=f"n={n}\ncorreta=sum(1 for i in range(2**n) if i>0)\nvalores=[VALS]")


def fam_tempo_download(r):
    mb = r.choice([50, 100, 200, 400, 800]); v = r.choice([10, 20, 40, 50, 100]); t = mb * 8 / v
    return dict(enunciado=f"Um arquivo de {mb} MB (megabytes) é baixado em uma conexão estável de {v} Mbps (megabits por segundo). Quanto tempo leva o download, em segundos? (1 byte = 8 bits)", correta=t, fmt=_fm("s"),
        distratores=[(mb / v, "dividiu megabytes por megabits sem converter bytes em bits"), (mb * v, "multiplicou o tamanho pela velocidade"), (mb * 8 * v, "multiplicou o tamanho em bits pela velocidade em vez de dividir")], passos=f"{mb} MB = {mb * 8} Mb; tempo = {mb * 8}/{v} = {N(t)} s.", dificuldade="medio", codigo=f"mb={mb}; v={v}\ncorreta=mb*8/v\nvalores=[VALS]")


def fam_armazenamento(r):
    gb = r.choice([4, 8, 16, 32, 64]); mb = r.choice([4, 5, 8, 10, 16]); n = gb * 1000 // mb
    return dict(enunciado=f"Um pen drive de {gb} GB está vazio. Quantas fotos de {mb} MB cada podem ser armazenadas, no máximo? (Considere 1 GB = 1.000 MB.)", correta=n, fmt=_fm("fotos"),
        distratores=[(gb // mb if gb >= mb else gb * 100 // mb, "dividiu gigabytes por megabytes sem converter as unidades"), (gb * 1024 // mb, "usou 1 GB = 1.024 MB, contrariando o enunciado"), (gb * mb, "multiplicou capacidade e tamanho da foto")], passos=f"{gb} GB = {BR(gb * 1000, 0)} MB; {BR(gb * 1000, 0)}/{mb} = {n} fotos.", dificuldade="facil", codigo=f"gb={gb}; mb={mb}\ncorreta=gb*1000//mb\nvalores=[VALS]")


FAMILIAS_V4 = {
    "inequacao": ("matematica", M + "Inequações", ["enem", "vestibular", "concurso"], fam_inequacao),
    "geometria_espacial": ("matematica", M + "Geometria espacial", ["enem", "vestibular"], fam_geometria_espacial),
    "geometria_analitica": ("matematica", M + "Geometria analítica", ["vestibular", "concurso"], fam_geometria_analitica),
    "funcao_quadratica": ("matematica", M + "Funções", ["enem", "vestibular"], fam_funcao_quadratica),
    "escala_proporcao": ("matematica", M + "Razão, proporção e porcentagem", ["enem", "vestibular", "concurso"], fam_escala_proporcao),
    "prob_condicional": ("estatistica", "estatistica.probabilidade_condicional", ["enem", "vestibular", "concurso"], fam_prob_condicional),
    "binomial": ("estatistica", "estatistica.distribuicoes", ["vestibular", "concurso"], fam_binomial),
    "regressao": ("estatistica", "estatistica.correlacao_regressao", ["concurso", "enem"], fam_regressao),
    "amostragem": ("estatistica", "estatistica.amostragem_inferencia", ["concurso", "enem"], fam_amostragem),
    "lentes": ("fisica", "fisica.Lentes", ["vestibular"], fam_lentes),
    "ondulatoria": ("fisica", "fisica.Ondulatória", ["enem", "vestibular"], fam_ondulatoria),
    "calorimetria": ("fisica", "fisica.Termologia e Termodinâmica", ["enem", "vestibular"], fam_calorimetria),
    "queda_livre": ("fisica", "fisica.Cinemática", ["enem", "vestibular"], fam_queda_livre),
    "equilibrio_kc": ("quimica", "quimica.Físico-Química", ["vestibular"], fam_equilibrio_kc),
    "termoquimica": ("quimica", "quimica.Físico-Química", ["enem", "vestibular"], fam_termoquimica),
    "mistura_solucoes": ("quimica", "quimica.Soluções", ["enem", "vestibular"], fam_mistura_solucoes),
    "massa_molar": ("quimica", "quimica.Estequiometria", ["enem", "vestibular"], fam_massa_molar),
    "mendel": ("biologia", "biologia.Leis de Mendel e padrões de herança", ["enem", "vestibular"], fam_mendel),
    "recursao": ("logica_programacao", "logica_programacao.funcoes_recursao", ["concurso"], fam_recursao),
    "estoque_custo": ("contabilidade_geral", "contabilidade_geral.estoques_inventario", ["concurso"], fam_estoque_custo),
    "equacao_patrimonial": ("contabilidade_geral", "contabilidade_geral.patrimonio_equacao", ["concurso"], fam_equacao_patrimonial),
    "dre": ("contabilidade_geral", "contabilidade_geral.demonstracoes", ["concurso"], fam_dre),
    "pib": ("economia", "economia.contas_nacionais", ["concurso", "vestibular"], fam_pib),
    "comparacao_investimentos": ("matematica_financeira", "matematica_financeira.juros_compostos", ["concurso", "enem"], fam_comparacao_investimentos),
    "vpl": ("matematica_financeira", "matematica_financeira.vpl_tir", ["concurso"], fam_vpl),
    "tabela_verdade": ("raciocinio_logico", "raciocinio_logico.tabela_verdade", ["concurso"], fam_tabela_verdade),
    "tempo_download": ("informatica", "informatica.internet_navegadores", ["concurso"], fam_tempo_download),
    "armazenamento": ("informatica", "informatica.hardware_software", ["concurso"], fam_armazenamento),
}
