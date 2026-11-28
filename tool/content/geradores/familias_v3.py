"""Famílias v3 (lote A de expansão, 27/11): matemática, física, química, finanças, estatística, computação, redes, custos, economia.
Mesmo contrato de familias_v2 (fam_*(r) -> dict(enunciado, correta, fmt, distratores[(valor, erro)], passos, dificuldade, codigo com VALS)).
STATUS de todas: nao_certificada até revisão independente por família + amostra (certificar.py). O campo `codigo` recalcula a resposta por caminho
independente do da família (conferência computacional em `aplicar`). Cada família sorteia entre abordagens distintas (cálculo direto, resolução inversa,
comparação de cenários, interpretação de tabela, identificação de erro)."""
import math
from familias_v2 import BR, N, RS

M = "matematica."


def _fm(u): return lambda v: N(v) + " " + u


# ---------- Matemática ----------
def fam_eq_1grau(r):
    if r.choice([0, 1]):
        b = r.choice([5, 6, 8, 10]); k = r.choice([2, 3, 4]); d = r.choice([6, 8, 10, 12, 15, 18]); T = b + k * d
        return dict(enunciado=f"Um aplicativo de transporte cobra uma bandeirada fixa de R$ {BR(b, 0)} mais R$ {BR(k, 0)} por quilômetro rodado. Uma corrida custou R$ {BR(T, 0)}. Quantos quilômetros foram percorridos?",
            correta=d, fmt=_fm("km"), distratores=[(round(T / k, 2), "dividiu o valor total pelo preço do km sem descontar a bandeirada"), (T - b, "subtraiu a bandeirada, mas não dividiu pelo preço do quilômetro"), (round(T / (b + k), 2), "somou a bandeirada ao preço do km e dividiu o total por essa soma")],
            passos=f"{BR(b, 0)} + {BR(k, 0)}·d = {BR(T, 0)} → {BR(k, 0)}·d = {BR(T - b, 0)} → d = {d} km.", dificuldade="facil", codigo=f"b={b}; k={k}; T={T}\ncorreta=(T-b)/k\nvalores=[VALS]")
    p1 = r.choice([30, 35, 40, 45]); p2 = p1 - r.choice([5, 10]); a = r.choice([40, 60, 80]); d = r.choice([3, 4, 5, 6]); b = a + (p1 - p2) * d
    return dict(enunciado=f"Duas locadoras de bicicletas cobram assim: a A cobra taxa fixa de R$ {BR(a, 0)} mais R$ {BR(p1, 0)} por dia; a B cobra taxa fixa de R$ {BR(b, 0)} mais R$ {BR(p2, 0)} por dia. Para quantos dias de aluguel o custo total é o mesmo nas duas?",
        correta=d, fmt=_fm("dias"), distratores=[(round((b + a) / (p1 + p2), 2), "somou as taxas e as diárias em vez de igualar e isolar a diferença"), (round((b - a) / p1, 2), "dividiu a diferença das taxas só pela diária da A"), (round((b - a) / p2, 2), "dividiu a diferença das taxas só pela diária da B")],
        passos=f"{a} + {p1}d = {b} + {p2}d → ({p1} − {p2})d = {b} − {a} → d = {b - a}/{p1 - p2} = {d} dias.", dificuldade="medio", codigo=f"a={a}; b={b}; p1={p1}; p2={p2}\ncorreta=(b-a)/(p1-p2)\nvalores=[VALS]")


def fam_sistema_2x2(r):
    n = r.choice([40, 60, 80, 100]); x = r.choice([n // 4, n // 2 - 5, n // 2 + 5, 3 * n // 4 - 5]); y = n - x; a = r.choice([20, 30, 40]); T = a * x + (a // 2) * y
    ask = r.choice(["inteira", "meia"])
    ans, other = (x, y) if ask == "inteira" else (y, x)
    return dict(enunciado=f"Em uma sessão de cinema foram vendidos {n} ingressos, entre inteiras (R$ {BR(a, 0)}) e meias-entradas (R$ {BR(a // 2, 0)}), arrecadando R$ {BR(T, 0)}. Quantos ingressos do tipo {'inteira' if ask == 'inteira' else 'meia-entrada'} foram vendidos?",
        correta=ans, fmt=_fm("ingressos"), distratores=[(other, "calculou a quantidade do outro tipo de ingresso"), (n // 2, "supôs que metade dos ingressos era de cada tipo"), (int(T // a), "dividiu a arrecadação pelo preço da inteira, ignorando as meias")],
        passos=f"x + y = {n} e {a}x + {a // 2}y = {T}. Substituindo y = {n} − x: {a // 2}x = {T} − {a // 2 * n} → x = {x} inteiras e y = {y} meias.", dificuldade="medio",
        codigo=f"n={n}; a={a}; T={T}\nx=(T-(a/2)*n)/(a/2)\ncorreta=x if {ask!r}=='inteira' else n-x\nvalores=[VALS]")


def fam_funcao_afim(r):
    F = r.choice([200, 300, 500, 800]); v = r.choice([4, 5, 6, 8]); q = r.choice([20, 30, 50, 80, 100]); C = F + v * q
    if r.choice([0, 1]):
        return dict(enunciado=f"O custo mensal de uma pequena confecção é dado por C(q) = {F} + {v}q reais, em que q é o número de peças produzidas. Qual é o custo de produzir {q} peças?",
            correta=C, fmt=RS, distratores=[(v * q, "ignorou o custo fixo"), (F + q, "somou o custo fixo e a quantidade de peças, sem multiplicar pelo custo unitário"), (F + v + q, "somou os três números do enunciado")],
            passos=f"C({q}) = {F} + {v}·{q} = {C}.", dificuldade="facil", codigo=f"F={F}; v={v}; q={q}\ncorreta=F+v*q\nvalores=[VALS]")
    return dict(enunciado=f"O custo mensal de uma pequena confecção é dado por C(q) = {F} + {v}q reais, em que q é o número de peças produzidas. Com um orçamento de R$ {BR(C, 0)}, quantas peças podem ser produzidas?",
        correta=q, fmt=_fm("peças"), distratores=[(round(C / v), "dividiu o orçamento total pelo custo unitário sem descontar o custo fixo"), (C - F, "descontou o custo fixo mas não dividiu pelo custo unitário"), (round((C + F) / v), "somou o custo fixo em vez de subtraí-lo")],
        passos=f"{F} + {v}q = {C} → q = ({C} − {F})/{v} = {q}.", dificuldade="medio", codigo=f"F={F}; v={v}; C={C}\ncorreta=(C-F)/v\nvalores=[VALS]")


def fam_geometria_plana(r):
    t = r.choice(["ret", "trap", "coroa"])
    if t == "ret":
        l = r.choice([6, 8, 10, 12, 15]); d = r.choice([2, 4, 6]); P = 2 * (l + l + d)
        return dict(enunciado=f"O perímetro de um terreno retangular é {P} m e o comprimento excede a largura em {d} m. Qual é a área do terreno, em m²?", correta=l * (l + d), fmt=_fm("m²"),
            distratores=[(round((P / 4) ** 2, 2), "tratou o terreno como quadrado de lado igual a P/4"), ((P // 2) * d, "multiplicou o semiperímetro pela diferença entre os lados"), (l + l + d, "informou a soma dos lados (semiperímetro) em vez da área")],
            passos=f"Largura x e comprimento x + {d}: 2(2x + {d}) = {P} → x = {l}. Área = {l}·{l + d} = {l * (l + d)} m².", dificuldade="medio", codigo=f"P={P}; d={d}\nx=(P/2-d)/2\ncorreta=x*(x+d)\nvalores=[VALS]")
    if t == "trap":
        B = r.choice([12, 14, 16, 20]); b = r.choice([6, 8, 10]); h = r.choice([4, 5, 6, 8])
        return dict(enunciado=f"Um canteiro tem formato de trapézio com bases de {B} m e {b} m e altura de {h} m. Qual é a área do canteiro, em m²?", correta=(B + b) * h / 2, fmt=_fm("m²"),
            distratores=[((B + b) * h, "esqueceu de dividir por 2"), (B * b * h / 2, "multiplicou as bases em vez de somá-las"), ((B + b) / 2 + h, "somou a média das bases com a altura em vez de multiplicar")],
            passos=f"A = (B + b)·h/2 = ({B} + {b})·{h}/2 = {(B + b) * h // 2} m².", dificuldade="facil", codigo=f"B={B}; b={b}; h={h}\ncorreta=(B+b)*h/2\nvalores=[VALS]")
    R = r.choice([5, 6, 8, 10]); rr = r.choice([2, 3, 4]); A = 3.14 * (R * R - rr * rr)
    return dict(enunciado=f"Uma praça circular de raio {R} m tem, no centro, um lago também circular de raio {rr} m. Usando π = 3,14, qual é a área do gramado ao redor do lago, em m²?", correta=round(A, 2), fmt=_fm("m²"),
        distratores=[(round(3.14 * (R - rr) ** 2, 2), "elevou ao quadrado a diferença dos raios em vez de subtrair os quadrados"), (round(3.14 * R * R, 2), "calculou a área da praça inteira, sem descontar o lago"), (round(3.14 * rr * rr, 2), "calculou apenas a área do lago")],
        passos=f"A = π(R² − r²) = 3,14·({R * R} − {rr * rr}) = {BR(A)} m².", dificuldade="medio", codigo=f"R={R}; r={rr}\ncorreta=round(3.14*(R**2-r**2),2)\nvalores=[VALS]")


def fam_pitagoras_trig(r):
    if r.choice([0, 1]):
        a, b, c = r.choice([(3, 4, 5), (6, 8, 10), (9, 12, 15), (12, 16, 20), (5, 12, 13), (8, 15, 17)]); ask = r.choice(["altura", "base"])
        if ask == "altura":
            return dict(enunciado=f"Uma escada de {c} m de comprimento está apoiada em uma parede vertical, com o pé a {a} m da parede. A que altura da parede a escada toca, em metros?", correta=b, fmt=_fm("m"),
                distratores=[(c - a, "subtraiu as medidas em vez de aplicar o teorema de Pitágoras"), (c + a, "somou as medidas em vez de aplicar o teorema de Pitágoras"), (round(math.sqrt(c * c + a * a), 2), "somou os quadrados em vez de subtraí-los (tratou a escada como cateto)")],
                passos=f"h² = {c}² − {a}² = {c * c - a * a} → h = {b} m.", dificuldade="facil", codigo=f"L={c}; d={a}\ncorreta=(L**2-d**2)**0.5\nvalores=[VALS]")
        return dict(enunciado=f"Uma escada de {c} m de comprimento toca uma parede vertical a {b} m de altura. A que distância da parede está o pé da escada, em metros?", correta=a, fmt=_fm("m"),
            distratores=[(c - b, "subtraiu as medidas em vez de aplicar o teorema de Pitágoras"), (c + b, "somou as medidas em vez de aplicar o teorema de Pitágoras"), (round(math.sqrt(c * c + b * b), 2), "somou os quadrados em vez de subtraí-los")],
            passos=f"d² = {c}² − {b}² = {c * c - b * b} → d = {a} m.", dificuldade="facil", codigo=f"L={c}; h={b}\ncorreta=(L**2-h**2)**0.5\nvalores=[VALS]")
    c = r.choice([10, 12, 16, 20, 30]); asked = r.choice(["altura", "horizontal"])
    ans = c * 0.5 if asked == "altura" else round(c * 0.87, 2)
    return dict(enunciado=f"Uma rampa de {c} m de comprimento forma 30° com o chão. Dados: sen 30° = 0,5 e cos 30° = 0,87. Qual é {'a altura que a rampa atinge' if asked == 'altura' else 'a distância horizontal que a rampa cobre'}, em metros?", correta=ans, fmt=_fm("m"),
        distratores=[(round(c * 0.87, 2) if asked == "altura" else c * 0.5, "trocou seno por cosseno"), (round(c / (0.5 if asked == "altura" else 0.87), 2), "dividiu o comprimento pela razão trigonométrica em vez de multiplicar"), (c, "tomou o comprimento da rampa como a medida pedida")],
        passos=(f"altura = c·sen 30° = {c}·0,5 = {BR(c * 0.5)} m." if asked == "altura" else f"distância = c·cos 30° = {c}·0,87 = {BR(c * 0.87)} m."), dificuldade="medio", codigo=f"c={c}\ncorreta={'c*0.5' if asked == 'altura' else 'round(c*0.87,2)'}\nvalores=[VALS]")


def fam_progressoes(r):
    t = r.choice(["pa_termo", "pa_soma", "pg"])
    if t == "pa_termo":
        a1 = r.choice([5, 8, 12, 20]); q = r.choice([3, 4, 6]); n = r.choice([10, 12, 15, 20])
        return dict(enunciado=f"Uma academia tinha {a1} alunos no primeiro mês e passou a ganhar {q} alunos novos a cada mês, sem perdas. Quantos alunos terá no {n}º mês?", correta=a1 + (n - 1) * q, fmt=_fm("alunos"),
            distratores=[(a1 + n * q, "contou n razões em vez de n − 1"), (a1 * n, "multiplicou o termo inicial por n"), (a1 + (n - 2) * q, "contou n − 2 razões")], passos=f"aₙ = a₁ + (n − 1)r = {a1} + {n - 1}·{q} = {a1 + (n - 1) * q}.", dificuldade="facil", codigo=f"a1={a1}; r={q}; n={n}\ncorreta=sum([a1]+[r]*(n-1))\nvalores=[VALS]")
    if t == "pa_soma":
        a1 = r.choice([50, 100, 150]); q = r.choice([10, 20, 30]); n = r.choice([6, 10, 12]); an = a1 + (n - 1) * q
        return dict(enunciado=f"Uma pessoa guarda R$ {BR(a1, 0)} no primeiro mês e, a cada mês seguinte, guarda R$ {BR(q, 0)} a mais que no mês anterior. Quanto terá guardado ao todo ao final do {n}º mês?", correta=(a1 + an) * n // 2, fmt=RS,
            distratores=[(an, "informou só o último depósito"), ((a1 + an) * n, "esqueceu de dividir por 2 na fórmula da soma"), (a1 * n + q * n, "somou a razão n vezes em vez de usar a soma da progressão")], passos=f"aₙ = {an}; Sₙ = (a₁ + aₙ)·n/2 = ({a1} + {an})·{n}/2 = {(a1 + an) * n // 2}.", dificuldade="medio", codigo=f"a1={a1}; r={q}; n={n}\ncorreta=sum(a1+r*i for i in range(n))\nvalores=[VALS]")
    P = r.choice([100, 200, 500]); k = r.choice([2, 3]); n = r.choice([4, 5, 6])
    return dict(enunciado=f"Uma cultura de bactérias tem {P} indivíduos e seu número multiplica por {k} a cada hora. Quantos indivíduos haverá após {n} horas?", correta=P * k ** n, fmt=_fm("indivíduos"),
        distratores=[(P * k * n, "multiplicou por k·n em vez de elevar k a n"), (P * (k ** n - 1), "subtraiu 1 do fator, calculando apenas o acréscimo"), (P * k ** (n - 1), "elevou k a n − 1 (contou um período a menos)")], passos=f"P·kⁿ = {P}·{k}^{n} = {P * k ** n}.", dificuldade="medio", codigo=f"P={P}; k={k}; n={n}\ncorreta=P\nfor _ in range(n): correta*=k\nvalores=[VALS]")


def fam_matriz(r):
    a = [r.randint(1, 5) for _ in range(4)]; b = [r.randint(1, 5) for _ in range(4)]
    if r.choice([0, 1]):
        a = [r.randint(2, 7), r.randint(1, 4), r.randint(1, 4), r.randint(2, 7)]
        while a[0] * a[3] <= a[1] * a[2] + 1: a[0] += 1
        det = a[0] * a[3] - a[1] * a[2]
        return dict(enunciado=f"Qual é o determinante da matriz A = [[{a[0]}, {a[1]}], [{a[2]}, {a[3]}]]?", correta=det, fmt=N,
            distratores=[(a[0] * a[3] + a[1] * a[2], "somou os produtos das diagonais em vez de subtrair"), (a[0] * a[3], "usou apenas o produto da diagonal principal"), (a[0] + a[3] - a[1] - a[2], "somou e subtraiu os elementos em vez de multiplicar")],
            passos=f"det = {a[0]}·{a[3]} − {a[1]}·{a[2]} = {det}.", dificuldade="facil", codigo=f"a={a}; \ncorreta=a[0]*a[3]-a[1]*a[2]\nvalores=[VALS]")
    i, j = r.choice([(0, 0), (0, 1), (1, 0), (1, 1)]); A = [[a[0], a[1]], [a[2], a[3]]]; B = [[b[0], b[1]], [b[2], b[3]]]; c = A[i][0] * B[0][j] + A[i][1] * B[1][j]
    return dict(enunciado=f"Dadas A = [[{a[0]}, {a[1]}], [{a[2]}, {a[3]}]] e B = [[{b[0]}, {b[1]}], [{b[2]}, {b[3]}]], qual é o elemento da linha {i + 1} e coluna {j + 1} da matriz produto A·B?", correta=c, fmt=N,
        distratores=[(A[i][0] * B[0][j], "multiplicou apenas o primeiro par de elementos, esquecendo o segundo termo da soma"), (A[i][0] * B[j][0] + A[i][1] * B[j][1], "multiplicou a linha de A pela LINHA de B em vez de pela coluna"), ((A[i][0] + A[i][1]) * (B[0][j] + B[1][j]), "somou os elementos antes de multiplicar")],
        passos=f"c{i + 1}{j + 1} = a{i + 1}1·b1{j + 1} + a{i + 1}2·b2{j + 1} = {A[i][0]}·{B[0][j]} + {A[i][1]}·{B[1][j]} = {c}.", dificuldade="medio", codigo=f"A={A}; B={B}\ncorreta=sum(A[{i}][k]*B[k][{j}] for k in range(2))\nvalores=[VALS]")


def fam_conjuntos(r):
    ab = r.choice([8, 10, 12, 15]); a = ab + r.choice([10, 14, 20]); b = ab + r.choice([6, 12, 18]); U = a + b - ab + r.choice([5, 10, 15]); t = r.choice(["so_a", "uniao", "nenhum"])
    base = f"Em uma pesquisa com {U} estudantes, {a} praticam futebol, {b} praticam vôlei e {ab} praticam os dois esportes. "
    if t == "so_a": q, ans, ds, ps = "Quantos praticam apenas futebol?", a - ab, [(a, "contou todos os que jogam futebol, inclusive os que praticam os dois"), (a + b - ab, "informou os que praticam pelo menos um esporte"), (a - b, "subtraiu as quantidades dos dois esportes em vez de descontar a interseção")], f"Apenas futebol = {a} − {ab} = {a - ab}."
    elif t == "uniao": q, ans, ds, ps = "Quantos praticam pelo menos um dos dois esportes?", a + b - ab, [(a + b, "somou os dois grupos sem descontar a interseção (contou duas vezes quem pratica ambos)"), (U - (a + b - ab), "informou os que não praticam nenhum dos esportes"), (a + b - 2 * ab, "descontou a interseção duas vezes")], f"n(A ∪ B) = {a} + {b} − {ab} = {a + b - ab}."
    else: q, ans, ds, ps = "Quantos não praticam nenhum dos dois esportes?", U - (a + b - ab), [(U - a - b, "descontou os dois grupos do total sem devolver a interseção, contada duas vezes"), (a + b - ab, "informou os que praticam pelo menos um esporte"), (U - a, "descontou apenas os que jogam futebol")], f"Nenhum = {U} − ({a} + {b} − {ab}) = {U - (a + b - ab)}."
    return dict(enunciado=base + q, correta=ans, fmt=_fm("estudantes"), distratores=ds, passos=ps, dificuldade="medio", codigo=f"U={U}; a={a}; b={b}; ab={ab}\nuniao=len(set(range(a))|set(range(a-ab,a-ab+b)))\ncorreta={ {'so_a': 'a-ab', 'uniao': 'uniao', 'nenhum': 'U-uniao'}[t] }\nvalores=[VALS]")


# ---------- Física ----------
def fam_dinamica(r):
    m = r.choice([4, 5, 8, 10]); a = r.choice([2, 3, 4, 5]); t = r.choice(["F", "a", "atrito"])
    if t == "F":
        return dict(enunciado=f"Um bloco de {m} kg sofre aceleração de {a} m/s² sob a ação de uma única força horizontal. Qual é o módulo dessa força, em N?", correta=m * a, fmt=_fm("N"),
            distratores=[(round(m / a, 2), "dividiu a massa pela aceleração"), (m + a, "somou massa e aceleração"), (m * a + 10 * m, "somou o peso do bloco à força resultante")], passos=f"F = m·a = {m}·{a} = {m * a} N.", dificuldade="facil", codigo=f"m={m}; a={a}\ncorreta=m*a\nvalores=[VALS]")
    if t == "a":
        F = m * a
        return dict(enunciado=f"Uma força resultante de {F} N atua sobre um carrinho de {m} kg. Qual é a aceleração adquirida, em m/s²?", correta=a, fmt=_fm("m/s²"),
            distratores=[(round(m / F, 3), "dividiu a massa pela força (inverteu a razão)"), (F + m, "somou força e massa"), (F - m, "subtraiu a massa da força")], passos=f"a = F/m = {F}/{m} = {a} m/s².", dificuldade="facil", codigo=f"F={F}; m={m}\ncorreta=F/m\nvalores=[VALS]")
    fat = r.choice([4, 6, 10]); F = m * a + fat
    return dict(enunciado=f"Um bloco de {m} kg é puxado por uma força horizontal de {F} N sobre uma superfície que exerce atrito constante de {fat} N. Qual é a aceleração do bloco, em m/s²?", correta=a, fmt=_fm("m/s²"),
        distratores=[(round(F / m, 2), "ignorou o atrito"), (round((F + fat) / m, 2), "somou o atrito à força aplicada em vez de subtraí-lo"), (F - fat, "informou a força resultante, sem dividir pela massa")], passos=f"Fᵣ = {F} − {fat} = {F - fat} N; a = Fᵣ/m = {F - fat}/{m} = {a} m/s².", dificuldade="medio", codigo=f"F={F}; fat={fat}; m={m}\ncorreta=(F-fat)/m\nvalores=[VALS]")


def fam_trabalho_energia(r):
    t = r.choice(["W", "Ec", "P"])
    if t == "W":
        F = r.choice([20, 30, 50, 80]); d = r.choice([4, 5, 10, 12])
        return dict(enunciado=f"Uma força constante de {F} N desloca um objeto por {d} m na mesma direção e sentido da força. Qual é o trabalho realizado, em J?", correta=F * d, fmt=_fm("J"),
            distratores=[(round(F / d, 2), "dividiu a força pela distância"), (F + d, "somou força e distância"), (F * d * d, "elevou a distância ao quadrado")], passos=f"W = F·d = {F}·{d} = {F * d} J.", dificuldade="facil", codigo=f"F={F}; d={d}\ncorreta=F*d\nvalores=[VALS]")
    if t == "Ec":
        m = r.choice([4, 5, 10, 20]); v = r.choice([3, 4, 5, 10])
        return dict(enunciado=f"Uma caixa de {m} kg desliza sobre uma superfície lisa com velocidade de {v} m/s. Qual é a sua energia cinética, em J?", correta=m * v * v / 2, fmt=_fm("J"),
            distratores=[(m * v * v, "esqueceu o fator 1/2"), (m * v / 2, "não elevou a velocidade ao quadrado"), ((m * v) ** 2 / 2, "elevou ao quadrado o produto massa·velocidade")], passos=f"Ec = m·v²/2 = {m}·{v}²/2 = {N(m * v * v / 2)} J.", dificuldade="medio", codigo=f"m={m}; v={v}\ncorreta=0.5*m*v**2\nvalores=[VALS]")
    W = r.choice([600, 900, 1200, 1800]); tt = r.choice([3, 6, 10, 12]); P = W / tt
    return dict(enunciado=f"Um motor realiza um trabalho de {W} J em {tt} s. Qual é a potência média desenvolvida, em W?", correta=P, fmt=_fm("W"),
        distratores=[(W * tt, "multiplicou trabalho e tempo"), (W - tt, "subtraiu o tempo do trabalho"), (round(W / (tt * tt), 2), "elevou o tempo ao quadrado no denominador")], passos=f"P = W/Δt = {W}/{tt} = {N(P)} W.", dificuldade="facil", codigo=f"W={W}; t={tt}\ncorreta=W/t\nvalores=[VALS]")


def fam_hidrostatica(r):
    if r.choice([0, 1]):
        rho, nome, hs = r.choice([(1000, "água doce", [2, 5, 10, 20]), (1030, "água do mar", [2, 5, 10, 20]), (800, "óleo", [2, 5, 10]), (13600, "mercúrio", [1, 2])]); h = r.choice(hs); p = rho * 10 * h
        return dict(enunciado=f"Em um reservatório com {nome} (densidade {BR(rho, 0)} kg/m³), qual é a pressão exercida apenas pelo líquido (sem contar a pressão atmosférica), em pascal, a {h} m de profundidade? Use g = 10 m/s².", correta=p, fmt=_fm("Pa"),
            distratores=[(rho * h, "esqueceu de multiplicar pela aceleração da gravidade"), (rho * 10 * h * h, "elevou a profundidade ao quadrado"), (round(rho * 10 / h, 2), "dividiu pela profundidade em vez de multiplicar")], passos=f"p = ρ·g·h = {BR(rho, 0)}·10·{h} = {BR(p, 0)} Pa.", dificuldade="medio", codigo=f"rho={rho}; h={h}; g=10\ncorreta=rho*g*h\nvalores=[VALS]")
    V = r.choice([2, 5, 10, 20]); E = 1000 * 10 * V / 1000
    return dict(enunciado=f"Um objeto totalmente submerso na água (densidade 1.000 kg/m³) desloca {V} litros de água. Qual é o empuxo sobre ele, em newtons? Use g = 10 m/s² e 1 L = 0,001 m³.", correta=E, fmt=_fm("N"),
        distratores=[(1000 * 10 * V, "usou o volume em litros sem convertê-lo para m³"), (1000 * V / 1000, "esqueceu de multiplicar pela aceleração da gravidade"), (round(10 * V / 1000, 4), "esqueceu a densidade do líquido")], passos=f"V = {V}·0,001 = {BR(V / 1000, 3)} m³; E = ρ·g·V = 1.000·10·{BR(V / 1000, 3)} = {N(E)} N.", dificuldade="medio", codigo=f"V={V}\ncorreta=1000*10*(V*0.001)\nvalores=[VALS]")


def fam_circuitos(r):
    if r.choice([0, 1]):
        R1, R2 = r.choice([(6, 3), (12, 4), (20, 5), (30, 6), (12, 6)]); eq = R1 * R2 // (R1 + R2)
        return dict(enunciado=f"Dois resistores de {R1} Ω e {R2} Ω são ligados em paralelo. Qual é a resistência equivalente, em ohms?", correta=eq, fmt=_fm("Ω"),
            distratores=[(R1 + R2, "somou as resistências (associação em série)"), ((R1 + R2) / 2, "calculou a média aritmética das resistências"), (R1 * R2, "usou apenas o produto, sem dividir pela soma")], passos=f"Req = R₁·R₂/(R₁ + R₂) = {R1}·{R2}/{R1 + R2} = {eq} Ω.", dificuldade="medio", codigo=f"R1={R1}; R2={R2}\ncorreta=1/(1/R1+1/R2)\nvalores=[VALS]")
    R1 = r.choice([10, 20, 30]); R2 = r.choice([10, 20, 30]); V = r.choice([60, 90, 120]); i = V / (R1 + R2)
    return dict(enunciado=f"Dois resistores de {R1} Ω e {R2} Ω estão ligados em série a uma fonte de {V} V. Qual é a corrente elétrica no circuito, em ampères?", correta=round(i, 3), fmt=lambda v: BR(v, 2) + " A",
        distratores=[(round(V / R1, 3), "usou apenas o primeiro resistor"), (round(V / R2, 3), "usou apenas o segundo resistor"), (round(V / (R1 * R2 / (R1 + R2)), 3), "usou a resistência equivalente de uma associação em paralelo")], passos=f"Req = {R1 + R2} Ω; i = V/Req = {V}/{R1 + R2} = {BR(i, 2)} A.", dificuldade="medio", codigo=f"R1={R1}; R2={R2}; V={V}\ncorreta=round(V/(R1+R2),3)\nvalores=[VALS]")


# ---------- Química ----------
def fam_gases(r):
    if r.choice([0, 1]):
        P1 = r.choice([1, 2, 3, 4]); V1 = r.choice([6, 8, 12, 20]); k = r.choice([2, 4]); P2 = P1 * k; V2 = V1 / k
        return dict(enunciado=f"Um gás ideal ocupa {V1} L sob pressão de {P1} atm, a temperatura constante. Se a pressão passa a {P2} atm, qual será o novo volume, em litros?", correta=V2, fmt=_fm("L"),
            distratores=[(V1 * k, "multiplicou o volume pelo fator (relação direta em vez de inversa)"), (V1 + P2 - P1, "somou a variação de pressão ao volume"), (round(V1 * P2 / 2, 2), "multiplicou volume e pressão final e dividiu por 2")], passos=f"P₁V₁ = P₂V₂ → {P1}·{V1} = {P2}·V₂ → V₂ = {N(V2)} L.", dificuldade="facil", codigo=f"P1={P1}; V1={V1}; P2={P2}\ncorreta=P1*V1/P2\nvalores=[VALS]")
    V1 = r.choice([40, 60, 120]); T1, T2 = r.choice([(27, 327), (27, 177), (127, 327), (127, 227)]); V2 = V1 * (T2 + 273) / (T1 + 273)
    return dict(enunciado=f"Um gás ideal ocupa {V1} L a {T1} °C e pressão constante. Qual será o volume, em litros, quando a temperatura chegar a {T2} °C? Use T(K) = T(°C) + 273.", correta=round(V2, 2), fmt=_fm("L"),
        distratores=[(round(V1 * T2 / T1, 2), "usou as temperaturas em °C em vez de kelvin"), (round(V1 * (T1 + 273) / (T2 + 273), 2), "inverteu a razão entre as temperaturas"), (round(V1 + (T2 - T1), 2), "somou a variação de temperatura ao volume")], passos=f"V₁/T₁ = V₂/T₂ com T em kelvin: V₂ = {V1}·{T2 + 273}/{T1 + 273} = {BR(V2)} L.", dificuldade="medio", codigo=f"V1={V1}; T1={T1}; T2={T2}\ncorreta=round(V1*(T2+273)/(T1+273),2)\nvalores=[VALS]")


def fam_estequiometria(r):
    rx = r.choice([("2 H₂ + O₂ → 2 H₂O", "H₂", 2, "H₂O", 18, 1, 1), ("2 Mg + O₂ → 2 MgO", "Mg", 24, "MgO", 40, 1, 1), ("CaCO₃ → CaO + CO₂", "CaCO₃", 100, "CaO", 56, 1, 1), ("N₂ + 3 H₂ → 2 NH₃", "H₂", 2, "NH₃", 17, 3, 2), ("CH₄ + 2 O₂ → CO₂ + 2 H₂O", "CH₄", 16, "H₂O", 18, 1, 2)])
    eq, rea, mmr, pro, mmp, cr, cp = rx; n = r.choice([2, 3, 5]) * cr; m = n * mmr; nprod = n * cp / cr; mp = nprod * mmp
    err_prop = (round(n * mmp, 2), "desconsiderou a proporção estequiométrica entre reagente e produto") if cp != cr else (round(nprod * mmr, 2), "usou a massa molar do reagente em vez da do produto")
    if r.choice([0, 1]):
        return dict(enunciado=f"Considere a reação balanceada {eq}. Que massa de {pro}, em gramas, é obtida a partir de {BR(m, 0)} g de {rea}, com rendimento de 100%? (Massas molares: {rea} = {mmr} g/mol; {pro} = {mmp} g/mol.)", correta=round(mp, 2), fmt=_fm("g"),
            distratores=[err_prop, (round(m + mp, 2), "somou as massas do reagente e do produto"), (round(m * mmp / mmr * (cr / cp), 2), "inverteu a razão entre os coeficientes")], passos=f"n({rea}) = {BR(m, 0)}/{mmr} = {N(n)} mol; razão {cr}:{cp} → n({pro}) = {N(nprod)} mol; m = {N(nprod)}·{mmp} = {N(mp)} g.", dificuldade="medio", codigo=f"m={m}; mmr={mmr}; mmp={mmp}; cr={cr}; cp={cp}\ncorreta=round(m/mmr*cp/cr*mmp,2)\nvalores=[VALS]")
    rend = r.choice([50, 80, 90]); real = mp * rend / 100
    return dict(enunciado=f"Considere a reação balanceada {eq}. Partindo de {BR(m, 0)} g de {rea} e com rendimento real de {rend}%, que massa de {pro}, em gramas, é efetivamente obtida? (Massas molares: {rea} = {mmr} g/mol; {pro} = {mmp} g/mol.)", correta=round(real, 2), fmt=_fm("g"),
        distratores=[(round(mp, 2), "informou o rendimento teórico, sem aplicar o rendimento real"), (round(mp / (rend / 100), 2), "dividiu pelo rendimento em vez de multiplicar"), (round(err_prop[0] * rend / 100, 2), err_prop[1] + ", mesmo aplicando o rendimento")], passos=f"Rendimento teórico = {N(mp)} g; real = {N(mp)}·{rend}% = {N(real)} g.", dificuldade="medio", codigo=f"m={m}; mmr={mmr}; mmp={mmp}; cr={cr}; cp={cp}; rend={rend}\ncorreta=round(m/mmr*cp/cr*mmp*rend/100,2)\nvalores=[VALS]")


# ---------- Matemática financeira / economia ----------
def fam_taxas_equivalentes(r):
    if r.choice([0, 1]):
        i = r.choice([1, 1.5, 2, 2.5, 3, 4, 5]); f = round((1 + i / 100) ** 12, 4); A = round((f - 1) * 100, 2)
        return dict(enunciado=f"Uma aplicação rende {BR(i, 1)}% ao mês, em juros compostos. Dado: (1 + {BR(i / 100, 3)})¹² = {BR(f, 4)}. Qual é a taxa anual equivalente, em %?", correta=A, fmt=lambda v: BR(v) + "%",
            distratores=[(round(12 * i, 2), "multiplicou a taxa mensal por 12 (regime simples)"), (round(f * 100, 2), "informou o fator de capitalização em percentual, sem subtrair 100%"), (round(((1 + i / 100) ** 6 - 1) * 100, 2), "capitalizou por 6 períodos em vez de 12")], passos=f"i anual = (1 + {BR(i / 100, 3)})¹² − 1 = {BR(f, 4)} − 1 = {BR(f - 1, 4)} → {BR(A)}% ao ano.", dificuldade="medio", codigo=f"i={i}; f={f}\ncorreta=round((f-1)*100,2)\nvalores=[VALS]")
    I = r.choice([6, 8, 10, 12, 15, 20, 26]); g = round((1 + I / 100) ** (1 / 12), 4); m = round((g - 1) * 100, 2)
    return dict(enunciado=f"Um título rende {I}% ao ano, em juros compostos. Dado: (1 + {BR(I / 100, 2)})^(1/12) = {BR(g, 4)}. Qual é a taxa mensal equivalente, em %?", correta=m, fmt=lambda v: BR(v) + "%",
        distratores=[(round(I / 12, 2), "dividiu a taxa anual por 12 (regime simples)"), (round(((1 + I / 100) ** 12 - 1) * 100, 2), "elevou a 12 em vez de extrair a raiz de índice 12"), (round(g * 100, 2), "extraiu a raiz de índice 12 mas esqueceu de subtrair 1 (100%)")], passos=f"i mensal = (1 + {BR(I / 100, 2)})^(1/12) − 1 = {BR(g, 4)} − 1 = {BR(g - 1, 4)} → {BR(m)}% ao mês.", dificuldade="medio", codigo=f"I={I}; g={g}\ncorreta=round((g-1)*100,2)\nvalores=[VALS]")


def fam_amortizacao_sac(r):
    PV = r.choice([12000, 24000, 36000]); n = r.choice([12, 24, 36]); i = r.choice([1, 2]); k = r.choice([2, 3, 4, 6]); A = PV / n; saldo = PV - (k - 1) * A; J = saldo * i / 100
    base = f"Um financiamento de R$ {BR(PV, 0)} é pago em {n} parcelas mensais pelo Sistema de Amortização Constante (SAC), com juros de {i}% ao mês sobre o saldo devedor; a 1ª parcela vence um mês após a contratação. "
    if r.choice([0, 1]):
        return dict(enunciado=base + f"Qual é o valor da {k}ª parcela?", correta=round(A + J, 2), fmt=RS,
            distratores=[(round(A + PV * i / 100, 2), "calculou os juros sobre o saldo inicial (valor da 1ª parcela)"), (round(A, 2), "informou apenas a amortização, sem os juros"), (round(PV * (i / 100) / (1 - (1 + i / 100) ** (-n)), 2), "usou a parcela fixa do sistema Price")], passos=f"Amortização = {BR(PV, 0)}/{n} = {BR(A)}; saldo antes da parcela {k} = {BR(saldo)}; juros = {BR(J)}; parcela = {BR(A + J)}.", dificuldade="dificil", codigo=f"PV={PV}; n={n}; i={i}; k={k}\nA=PV/n\ncorreta=round(A+(PV-(k-1)*A)*i/100,2)\nvalores=[VALS]")
    return dict(enunciado=base + f"Qual é o saldo devedor imediatamente antes do pagamento da {k}ª parcela?", correta=round(saldo, 2), fmt=RS,
        distratores=[(round(saldo - A, 2), "descontou também a amortização da própria parcela k"), (float(PV), "manteve o saldo inicial (não descontou as amortizações já pagas)"), (round(PV - (k - 2) * A, 2), "descontou uma amortização a menos")], passos=f"Amortização = {BR(A)}; já foram pagas {k - 1} parcelas → saldo = {BR(PV)} − {k - 1}·{BR(A)} = {BR(saldo)}.", dificuldade="medio", codigo=f"PV={PV}; n={n}; k={k}\ncorreta=round(PV-(k-1)*PV/n,2)\nvalores=[VALS]")


def fam_inflacao(r):
    if r.choice([0, 1]):
        inf = r.choice([3, 4, 5, 6]); r1 = inf + r.choice([2, 3, 4, 5]); g = ((1 + r1 / 100) / (1 + inf / 100) - 1) * 100
        return dict(enunciado=f"Um trabalhador teve reajuste salarial de {r1}% em um ano em que a inflação foi de {inf}%. Qual foi o ganho real do salário, em %? (Arredonde para duas casas decimais.)", correta=round(g, 2), fmt=lambda v: BR(v) + "%",
            distratores=[(r1 - inf, "subtraiu as taxas em vez de dividir os fatores de correção"), (round(r1 / (1 + inf / 100), 2), "dividiu a taxa de reajuste pelo fator de inflação sem subtrair 1"), (round(((1 + r1 / 100) * (1 + inf / 100) - 1) * 100, 2), "multiplicou os fatores de correção em vez de dividi-los")], passos=f"(1 + {BR(r1 / 100, 2)})/(1 + {BR(inf / 100, 2)}) − 1 = {BR(g / 100, 4)} → {BR(g)}%.", dificuldade="medio", codigo=f"r={r1}; inf={inf}\ncorreta=round(((1+r/100)/(1+inf/100)-1)*100,2)\nvalores=[VALS]")
    X = r.choice([1000, 2000, 5000]); pi = r.choice([10, 20, 25]); v = X / (1 + pi / 100)
    return dict(enunciado=f"Um salário de R$ {BR(X, 0)} ficou sem reajuste durante um período em que os preços subiram {pi}% (inflação acumulada). Em reais do início do período, qual passou a ser o poder de compra desse salário?", correta=round(v, 2), fmt=RS,
        distratores=[(round(X * (1 - pi / 100), 2), "descontou a inflação diretamente do valor (X·(1 − i))"), (round(X * (1 + pi / 100), 2), "aumentou o valor em vez de deflacioná-lo"), (round(X - pi, 2), "subtraiu a taxa, em pontos, do valor monetário")], passos=f"valor real = {BR(X, 0)}/(1 + {BR(pi / 100, 2)}) = {BR(v)}.", dificuldade="medio", codigo=f"X={X}; pi={pi}\ncorreta=round(X/(1+pi/100),2)\nvalores=[VALS]")


def fam_oferta_demanda(r):
    P = r.choice([4, 5, 6, 8, 10]); b = r.choice([2, 3, 4]); d = r.choice([1, 2, 3]); Q = r.choice([30, 40, 50]); a = Q + b * P; c = Q - d * P
    if c <= 0: c = 5; a = c + (b + d) * P; Q = c + d * P
    base = f"Em um mercado, com o preço P em reais por unidade e as quantidades em unidades, a demanda é Qd = {a} − {b}P e a oferta é Qs = {c} + {d}P. "
    if r.choice([0, 1]):
        return dict(enunciado=base + "Qual é o preço de equilíbrio?", correta=P, fmt=RS,
            distratores=[(round((a + c) / (b + d), 2), "somou os interceptos em vez de subtraí-los"), (a - c, "igualou apenas os interceptos, sem dividir pela soma dos coeficientes"), (round((a - c) / b, 2), "dividiu apenas pelo coeficiente da demanda, esquecendo o da oferta")], passos=f"{a} − {b}P = {c} + {d}P → {a - c} = {b + d}P → P = {P}.", dificuldade="medio", codigo=f"a={a}; b={b}; c={c}; d={d}\ncorreta=(a-c)/(b+d)\nvalores=[VALS]")
    return dict(enunciado=base + "Qual é a quantidade de equilíbrio?", correta=Q, fmt=_fm("unidades"),
        distratores=[(a, "informou a quantidade demandada a preço zero (intercepto da demanda)"), (a - b, "calculou a quantidade demandada ao preço de R$ 1"), (P, "informou o preço de equilíbrio em vez da quantidade")], passos=f"P = ({a} − {c})/({b} + {d}) = {P}; Q = {a} − {b}·{P} = {Q}.", dificuldade="medio", codigo=f"a={a}; b={b}; c={c}; d={d}\nP=(a-c)/(b+d)\ncorreta=a-b*P\nvalores=[VALS]")


# ---------- Estatística ----------
def fam_tabela_frequencia(r):
    xs = [0, 1, 2, 3, 4]
    while True:
        fs = [r.choice([2, 4, 5, 6, 8, 9]) for _ in xs]
        if fs.count(max(fs)) == 1 and fs.count(min(fs)) == 1: break
    tot = sum(fs); soma = sum(x * f for x, f in zip(xs, fs)); media = soma / tot; moda = xs[fs.index(max(fs))]
    tab = "; ".join(f"{x} {'filho' if x == 1 else 'filhos'}: {f} famílias" for x, f in zip(xs, fs)); t = r.choice(["media", "pct", "moda"])
    if t == "media":
        return dict(enunciado=f"Uma pesquisa com {tot} famílias registrou o número de filhos: {tab}. Qual é o número médio de filhos por família?", correta=round(media, 2), fmt=lambda v: BR(v),
            distratores=[(2.0, "calculou a média simples dos valores 0 a 4, ignorando as frequências"), (round(soma / 5, 2), "dividiu a soma ponderada por 5 (número de linhas) em vez do total de famílias"), (float(moda), "informou a moda (valor mais frequente) em vez da média")], passos=f"Σ(x·f) = {soma}; média = {soma}/{tot} = {BR(media)}.", dificuldade="medio", codigo=f"xs={xs}; fs={fs}\ncorreta=round(sum(x*f for x,f in zip(xs,fs))/sum(fs),2)\nvalores=[VALS]")
    if t == "moda":
        return dict(enunciado=f"Uma pesquisa com {tot} famílias registrou o número de filhos: {tab}. Qual é a moda do número de filhos?", correta=moda, fmt=N,
            distratores=[(max(fs), "informou a maior frequência em vez do valor que a possui"), (round(media), "informou a média arredondada em vez da moda"), (xs[fs.index(min(fs))], "informou o valor menos frequente")], passos=f"A maior frequência é {max(fs)}, do valor {moda}; a moda é {moda}.", dificuldade="facil", codigo=f"xs={xs}; fs={fs}\ncorreta=xs[fs.index(max(fs))]\nvalores=[VALS]")
    k = r.choice([0, 1, 2, 3, 4]); f = fs[k]; pct = f / tot * 100
    return dict(enunciado=f"Uma pesquisa com {tot} famílias registrou o número de filhos: {tab}. Qual é o percentual de famílias com exatamente {k} {'filho' if k == 1 else 'filhos'}?", correta=round(pct, 2), fmt=lambda v: BR(v) + "%",
        distratores=[(float(f), "informou a frequência absoluta como se fosse percentual"), (round(f / (tot - f) * 100, 2), "dividiu pelo número das demais famílias em vez do total"), (round(f / max(fs) * 100, 2), "dividiu pela maior frequência em vez do total")], passos=f"{f}/{tot} = {BR(pct / 100, 4)} → {BR(pct)}%.", dificuldade="facil", codigo=f"fs={fs}; k={k}\ncorreta=round(fs[k]/sum(fs)*100,2)\nvalores=[VALS]")


# ---------- Computação ----------
def fam_sistemas_numericos(r):
    t = r.choice(["hex", "bin", "and", "oct"])
    if t == "hex":
        h = r.choice(["1A", "2F", "3C", "4B", "5D", "7E", "A5", "B3", "C7", "D4"]); v = int(h, 16); a, b = int(h[0], 16), int(h[1], 16)
        return dict(enunciado=f"Qual é o valor decimal do número hexadecimal {h}?", correta=v, fmt=N, distratores=[(a * 10 + b, "tratou os dígitos hexadecimais como decimais"), (a + b, "somou os dígitos em vez de ponderar pelas potências de 16"), (a * 8 + b, "usou a base 8 em vez de 16")], passos=f"{h}₁₆ = {a}·16 + {b} = {v}.", dificuldade="facil", codigo=f"h={h!r}\ncorreta=int(h,16)\nvalores=[VALS]")
    if t == "oct":
        o = r.choice(["57", "73", "124", "205", "341", "46"]); v = int(o, 8)
        return dict(enunciado=f"Qual é o valor decimal do número octal {o}?", correta=v, fmt=N, distratores=[(int(o), "leu os dígitos como se o número já fosse decimal"), (int(o, 16), "interpretou o número como hexadecimal"), (sum(int(c) for c in o), "somou os dígitos em vez de ponderar pelas potências de 8")], passos=f"{o}₈ → soma dos dígitos vezes potências de 8 = {v}.", dificuldade="facil", codigo=f"o={o!r}\ncorreta=int(o,8)\nvalores=[VALS]")
    if t == "bin":
        n = r.choice([37, 53, 58, 41, 29, 43, 51, 38]); s = bin(n)[2:]
        return dict(enunciado=f"Qual é o valor decimal do número binário {s}?", correta=n, fmt=N, distratores=[(int(s, 8), "interpretou o número como base 8"), (int(s[::-1], 2), "leu os bits da direita para a esquerda"), (int(s, 2) + 2 ** (len(s) - 1), "somou o peso do bit mais significativo duas vezes")], passos=f"Somando as potências de 2 dos bits 1: {n}.", dificuldade="facil", codigo=f"s={s!r}\ncorreta=int(s,2)\nvalores=[VALS]")
    a, b = r.choice([(12, 10), (13, 7), (14, 11), (15, 9), (11, 6), (13, 6)])
    return dict(enunciado=f"Em uma linguagem de programação, qual é o resultado da operação bit a bit {a} AND {b}, em decimal?", correta=a & b, fmt=N, distratores=[(a | b, "aplicou OR em vez de AND"), (a ^ b, "aplicou XOR em vez de AND"), (a + b, "somou os valores em vez de operar bit a bit")], passos=f"{a} = {bin(a)[2:].zfill(4)}, {b} = {bin(b)[2:].zfill(4)}; AND bit a bit = {bin(a & b)[2:].zfill(4)} = {a & b}.", dificuldade="medio", codigo=f"a={a}; b={b}\ncorreta=int(''.join('1' if x=='1' and y=='1' else '0' for x,y in zip(format(a,'04b'),format(b,'04b'))),2)\nvalores=[VALS]")


def fam_vetores(r):
    while True:
        v = [r.randint(2, 9) for _ in range(6)]; i0 = r.choice([0, 1]); f = r.choice([3, 4])
        if len(set(v)) >= 5: break
    if r.choice([0, 1]):
        s = sum(v[i0:f + 1])
        cod = f"v = [{', '.join(map(str, v))}]   // índices começam em 0\nsoma = 0\npara i de {i0} até {f}:\n    soma = soma + v[i]\nescreva(soma)"
        return dict(enunciado=f"Considere o pseudocódigo abaixo (o laço inclui os dois extremos).\n\n{cod}\n\nQual valor é escrito?", correta=s, fmt=N,
            distratores=[(sum(v[i0:f]), "excluiu o último índice do laço"), (sum(v[i0 + 1:f + 2]), "deslocou o intervalo do laço uma posição para a frente"), (sum(v), "somou todos os elementos do vetor")], passos=f"Soma de v[{i0}] até v[{f}] = {' + '.join(str(x) for x in v[i0:f + 1])} = {s}.", dificuldade="medio", codigo=f"v={v}\ncorreta=sum(v[i] for i in range({i0},{f}+1))\nvalores=[VALS]")
    lim = r.choice([4, 5, 6]); s = sum(x for x in v if x > lim)
    cod = f"v = [{', '.join(map(str, v))}]\nsoma = 0\npara cada x em v:\n    se x > {lim}:\n        soma = soma + x\nescreva(soma)"
    return dict(enunciado=f"Considere o pseudocódigo abaixo.\n\n{cod}\n\nQual valor é escrito?", correta=s, fmt=N,
        distratores=[(sum(x for x in v if x >= lim), f"incluiu os elementos iguais a {lim} (usou ≥ em vez de >)"), (sum(x for x in v if x <= lim), "somou os elementos que NÃO satisfazem a condição"), (len([x for x in v if x > lim]), "contou os elementos em vez de somá-los")], passos=f"Elementos maiores que {lim}: {[x for x in v if x > lim]}; soma = {s}.", dificuldade="medio", codigo=f"v={v}; lim={lim}\ncorreta=sum(x for x in v if x>lim)\nvalores=[VALS]")


def fam_sql_agregacao(r):
    regs = ["Norte", "Sul", "Leste"]
    while True:
        rows = [(i + 1, r.choice(regs), r.choice([50, 80, 100, 120, 150, 200])) for i in range(7)]; reg = r.choice(regs); sel = [x[2] for x in rows if x[1] == reg]
        if len(sel) >= 2 and len(set(sel)) >= 2 and len(sel) < len(rows) - 1: break
    tab = "; ".join(f"({a}, '{b}', {c})" for a, b, c in rows); fn = r.choice(["SUM", "COUNT", "MAX", "AVG"])
    val = {"SUM": sum(sel), "COUNT": len(sel), "MAX": max(sel), "AVG": round(sum(sel) / len(sel), 2)}[fn]
    alt = {"SUM": [(sum(x[2] for x in rows), "somou todas as linhas, ignorando o filtro WHERE"), (len(sel), "contou as linhas em vez de somar os valores"), (max(sel), "tomou o maior valor em vez da soma")],
           "COUNT": [(len(rows), "contou todas as linhas, ignorando o filtro WHERE"), (sum(sel), "somou os valores em vez de contar as linhas"), (len(sel) + 1, "contou uma linha a mais (de outra região)")],
           "MAX": [(max(x[2] for x in rows), "tomou o maior valor de toda a tabela, ignorando o filtro WHERE"), (sum(sel), "somou os valores filtrados em vez de tomar o maior"), (min(sel), "tomou o menor valor em vez do maior")],
           "AVG": [(round(sum(x[2] for x in rows) / len(rows), 2), "calculou a média de toda a tabela, ignorando o filtro WHERE"), (round(sum(sel) / len(rows), 2), "dividiu a soma filtrada pelo total de linhas da tabela"), (sum(sel), "informou a soma em vez da média")]}[fn]
    col = "valor" if fn != "COUNT" else "*"
    return dict(enunciado=f"A tabela vendas(id, regiao, valor) contém as linhas: {tab}. Qual é o resultado de SELECT {fn}({col}) FROM vendas WHERE regiao = '{reg}'?", correta=val, fmt=N, distratores=alt,
        passos=f"Linhas com regiao = '{reg}': valores {sel}; {fn} = {N(val)}.", dificuldade="facil", codigo=f"rows={rows}\nsel=[x[2] for x in rows if x[1]=={reg!r}]\ncorreta={ {'SUM': 'sum(sel)', 'COUNT': 'len(sel)', 'MAX': 'max(sel)', 'AVG': 'round(sum(sel)/len(sel),2)'}[fn] }\nvalores=[VALS]")


def fam_redes_hosts(r):
    t = r.choice(["hosts", "prefixo", "sub_hosts", "n_sub"])
    if t == "hosts":
        p = r.choice([20, 22, 23, 24, 25, 26, 27, 28, 29, 30]); h = 2 ** (32 - p) - 2
        return dict(enunciado=f"Uma rede IPv4 usa a máscara /{p}. Quantos endereços podem ser atribuídos a dispositivos (hosts) nessa rede, descontando os endereços de rede e de broadcast?", correta=h, fmt=N,
            distratores=[(2 ** (32 - p), "não descontou os endereços de rede e de broadcast"), (2 ** (32 - p) - 1, "descontou só um dos dois endereços reservados"), (2 ** (31 - p) - 2 if p < 30 else 4, "usou um bit de host a menos")], passos=f"Bits de host = 32 − {p} = {32 - p}; hosts = 2^{32 - p} − 2 = {h}.", dificuldade="medio", codigo=f"p={p}\ncorreta=2**(32-p)-2\nvalores=[VALS]")
    k = r.choice([1, 2, 3, 4])
    if t == "prefixo":
        return dict(enunciado=f"Deseja-se dividir uma rede /24 em {2 ** k} sub-redes de mesmo tamanho. Qual deve ser o comprimento do prefixo (o número após a barra) das sub-redes?", correta=24 + k, fmt=lambda v: "/" + N(v),
            distratores=[(32 - k, "contou os bits emprestados a partir do prefixo /32"), (24 - k, "reduziu o prefixo em vez de aumentá-lo"), (24 + k + 1, "emprestou um bit a mais que o necessário")], passos=f"2^k = {2 ** k} → k = {k} bits emprestados; novo prefixo = 24 + {k} = {24 + k}.", dificuldade="medio", codigo=f"n={2 ** k}\ncorreta=24+(n.bit_length()-1)\nvalores=[VALS]")
    if t == "sub_hosts":
        return dict(enunciado=f"Uma rede /24 é dividida em {2 ** k} sub-redes de mesmo tamanho. Quantos endereços utilizáveis para hosts existem em cada sub-rede (descontando rede e broadcast)?", correta=2 ** (8 - k) - 2, fmt=N,
            distratores=[(2 ** (8 - k), "não descontou os endereços de rede e de broadcast"), (254 // 2 ** k, "dividiu os 254 hosts da rede original pelo número de sub-redes (parte inteira)"), (2 ** (8 + k) - 2, "somou os bits emprestados aos bits de host em vez de subtraí-los")], passos=f"Prefixo novo = /{24 + k}; bits de host = {8 - k}; hosts = 2^{8 - k} − 2 = {2 ** (8 - k) - 2}.", dificuldade="dificil", codigo=f"n={2 ** k}\nk=n.bit_length()-1\ncorreta=2**(8-k)-2\nvalores=[VALS]")
    return dict(enunciado=f"Ao dividir uma rede /24 em sub-redes com prefixo /{24 + k}, quantas sub-redes de mesmo tamanho são obtidas?", correta=2 ** k, fmt=N,
        distratores=[(k, "informou o número de bits emprestados em vez da quantidade de sub-redes"), (2 ** k - 2, "descontou dois endereços como se fossem de hosts (confundiu sub-rede com host)"), (2 ** (8 - k), "informou o tamanho de cada sub-rede em endereços")], passos=f"Bits emprestados = {24 + k} − 24 = {k}; sub-redes = 2^{k} = {2 ** k}.", dificuldade="facil", codigo=f"k={k}\ncorreta=2**k\nvalores=[VALS]")


# ---------- Contabilidade / custos ----------
def fam_margem_contribuicao(r):
    p = r.choice([40, 50, 60, 80]); cv = r.choice([15, 20, 25, 30]); cf = r.choice([2000, 3000, 5000]); mc = p - cv
    if r.choice([0, 1]):
        return dict(enunciado=f"Uma empresa vende cada unidade a R$ {BR(p, 0)}, com custo variável de R$ {BR(cv, 0)} por unidade e custos fixos de R$ {BR(cf, 0)} por mês. Qual é a margem de contribuição unitária?", correta=mc, fmt=RS,
            distratores=[(cv, "informou o custo variável unitário em vez da margem"), (p, "informou o preço de venda em vez da margem"), (round(mc / p * 100, 2), "informou o percentual da margem em vez do valor unitário")], passos=f"MC = preço − custo variável = {p} − {cv} = {mc}.", dificuldade="facil", codigo=f"p={p}; cv={cv}\ncorreta=p-cv\nvalores=[VALS]")
    q = (cf // mc // 50 + 2 + r.choice([0, 1, 2])) * 50; res = mc * q - cf
    return dict(enunciado=f"Uma empresa vende {q} unidades por mês a R$ {BR(p, 0)}, com custo variável de R$ {BR(cv, 0)} por unidade e custos fixos de R$ {BR(cf, 0)} por mês. Qual é o resultado (lucro) mensal pelo custeio variável?", correta=res, fmt=RS,
        distratores=[(mc * q, "informou a margem de contribuição total, sem descontar os custos fixos"), (p * q - cf, "não deduziu os custos variáveis"), (res + 2 * cf, "somou os custos fixos em vez de subtraí-los")], passos=f"MC total = ({p} − {cv})·{q} = {mc * q}; resultado = {mc * q} − {cf} = {res}.", dificuldade="medio", codigo=f"p={p}; cv={cv}; cf={cf}; q={q}\ncorreta=p*q-cv*q-cf\nvalores=[VALS]")


def fam_liquidez(r):
    PC = r.choice([40, 50, 80, 100, 200]) * 1000; rz = r.choice([0.6, 0.8, 1.2, 1.5, 1.8, 2.0, 2.5]); sh = r.choice([0.1, 0.2, 0.3]); AC = round(PC * rz); est = round(PC * sh); t = r.choice(["corrente", "seca", "ccl"])
    base = f"Uma empresa tem ativo circulante de R$ {BR(AC, 0)}, estoques de R$ {BR(est, 0)} e passivo circulante de R$ {BR(PC, 0)}. "
    if t == "corrente": q, ans, ds, ps = "Qual é o índice de liquidez corrente?", round(AC / PC, 2), [(round(PC / AC, 2), "inverteu a razão (passivo sobre ativo)"), (round((AC - est) / PC, 2), "descontou os estoques (calculou a liquidez seca)"), (round(AC / (PC + est), 2), "somou os estoques ao passivo circulante")], f"AC/PC = {BR(AC, 0)}/{BR(PC, 0)} = {BR(AC / PC)}."
    elif t == "seca": q, ans, ds, ps = "Qual é o índice de liquidez seca?", round((AC - est) / PC, 2), [(round(AC / PC, 2), "não descontou os estoques"), (round(PC / (AC - est), 2), "inverteu a razão"), (round(est / PC, 2), "dividiu apenas os estoques pelo passivo circulante")], f"(AC − estoques)/PC = ({BR(AC, 0)} − {BR(est, 0)})/{BR(PC, 0)} = {BR((AC - est) / PC)}."
    else: q, ans, ds, ps = "Qual é o capital circulante líquido, em reais?", AC - PC, [(AC - est - PC, "descontou também os estoques do capital circulante"), (AC + PC, "somou os valores em vez de subtrair"), (AC - est, "descontou os estoques do ativo circulante em vez de descontar o passivo circulante")], f"CCL = AC − PC = {BR(AC, 0)} − {BR(PC, 0)} = {BR(AC - PC, 0)}."
    if t == "ccl" and AC <= PC: ans, ds = None, None
    if ans is None: return fam_liquidez(r)
    return dict(enunciado=base + q, correta=ans, fmt=(BR if t != "ccl" else RS), distratores=ds, passos=ps, dificuldade="medio", codigo=f"AC={AC}; est={est}; PC={PC}\ncorreta={ {'corrente': 'round(AC/PC,2)', 'seca': 'round((AC-est)/PC,2)', 'ccl': 'AC-PC'}[t] }\nvalores=[VALS]")


FAMILIAS_V3 = {
    "eq_1grau": ("matematica", M + "Equações", ["enem", "vestibular", "concurso"], fam_eq_1grau),
    "sistema_2x2": ("matematica", M + "Sistemas de equações", ["enem", "vestibular", "concurso"], fam_sistema_2x2),
    "funcao_afim": ("matematica", M + "Funções", ["enem", "vestibular", "concurso"], fam_funcao_afim),
    "geometria_plana": ("matematica", M + "Geometria plana", ["enem", "vestibular", "concurso"], fam_geometria_plana),
    "pitagoras_trig": ("matematica", M + "Trigonometria", ["enem", "vestibular"], fam_pitagoras_trig),
    "progressoes": ("matematica", M + "Sequências e progressões", ["enem", "vestibular", "concurso"], fam_progressoes),
    "matriz": ("matematica", M + "Conteúdos avançados", ["vestibular", "concurso"], fam_matriz),
    "conjuntos": ("matematica", M + "Conjuntos", ["enem", "vestibular", "concurso"], fam_conjuntos),
    "dinamica": ("fisica", "fisica.Dinâmica", ["enem", "vestibular"], fam_dinamica),
    "trabalho_energia": ("fisica", "fisica.Trabalho e energia", ["enem", "vestibular"], fam_trabalho_energia),
    "hidrostatica": ("fisica", "fisica.Fluidos", ["enem", "vestibular"], fam_hidrostatica),
    "circuitos": ("fisica", "fisica.Eletricidade", ["enem", "vestibular"], fam_circuitos),
    "gases": ("quimica", "quimica.Físico-Química", ["enem", "vestibular"], fam_gases),
    "estequiometria": ("quimica", "quimica.Estequiometria", ["enem", "vestibular"], fam_estequiometria),
    "taxas_equivalentes": ("matematica_financeira", "matematica_financeira.taxas_equivalentes", ["concurso", "enem"], fam_taxas_equivalentes),
    "amortizacao_sac": ("matematica_financeira", "matematica_financeira.sistemas_amortizacao", ["concurso"], fam_amortizacao_sac),
    "inflacao": ("matematica_financeira", "matematica_financeira.porcentagem_variacao", ["concurso", "enem"], fam_inflacao),
    "oferta_demanda": ("economia", "economia.oferta_demanda", ["concurso", "vestibular"], fam_oferta_demanda),
    "tabela_frequencia": ("estatistica", "estatistica.leitura_graficos", ["enem", "vestibular", "concurso"], fam_tabela_frequencia),
    "sistemas_numericos": ("arquitetura_computadores", "arquitetura_computadores.representacao_numerica", ["concurso"], fam_sistemas_numericos),
    "vetores": ("logica_programacao", "logica_programacao.estruturas_dados", ["concurso"], fam_vetores),
    "sql_agregacao": ("banco_dados", "banco_dados.sql_basico", ["concurso"], fam_sql_agregacao),
    "redes_hosts": ("redes", "redes.enderecamento_ip", ["concurso"], fam_redes_hosts),
    "margem_contribuicao": ("contabilidade_custos", "contabilidade_custos.custeio_absorcao_variavel", ["concurso"], fam_margem_contribuicao),
    "liquidez": ("contabilidade_geral", "contabilidade_geral.analise_balancos", ["concurso"], fam_liquidez),
}
