"""Famílias v2 do gerador determinístico. Cada família sorteia entre FORMULAÇÕES semanticamente distintas (pergunta e erro típico diferentes),
calcula a resposta em código e deriva os distratores de erros reais de aprendizagem. STATUS de todas: `nao_certificada` até a revisão
pedagógica independente da família (ver docs/content/GERADORES_FAMILIAS.md); questões saem com tag `familia_status:nao_certificada`.
Contrato de cada fam_*(r): dict(enunciado, correta, fmt, distratores[(valor, erro)], passos, dificuldade, codigo com placeholder VALS)."""
import math
from math import comb, perm, lcm, gcd

BR = lambda v, d=2: f"{v:,.{d}f}".replace(",", "X").replace(".", ",").replace("X", ".")
N = lambda v: BR(v, 0) if abs(v - round(v)) < 1e-9 else BR(v, 2)
RS = lambda v: "R$ " + BR(v)


def fam_juros_simples(r):
    C = r.choice([1500, 2000, 3000, 4000, 5000, 8000]); i = r.choice([2, 3, 4, 5]); n = r.choice([4, 6, 8, 10]); J = C * i / 100 * n
    if r.choice(["montante", "juros"]) == "montante":
        txt = r.choice([f"Um investidor aplica R$ {BR(C, 0)} a juros simples de {i}% ao mês durante {n} meses, sem retiradas. Qual é o montante ao final do período?",
                        f"Uma poupadora deposita R$ {BR(C, 0)} em um título que rende juros simples de {i}% ao mês. Quanto ela terá após {n} meses, somando capital e rendimento?"])
        return dict(enunciado=txt, correta=round(C + J, 2), fmt=RS, distratores=[
            (round(J, 2), "informou só os juros, sem somar o capital aplicado"),
            (round(C * (1 + i / 100) ** n, 2), "capitalizou mês a mês (juros compostos), mas o enunciado fala em juros simples"),
            (round(C * (1 + i / 100 * n / 12), 2), "tratou a taxa mensal como se fosse anual, dividindo n por 12")],
            passos=f"J = C·i·n = {BR(C, 0)}·0,{i:02d}·{n} = {BR(J)}; M = C + J = {BR(C + J)}.", dificuldade="facil",
            codigo=f"C={C}; i={i}/100; n={n}\ncorreta=round(C+C*i*n,2)\nvalores=[VALS]")
    txt = r.choice([f"Uma loja financia R$ {BR(C, 0)} a juros simples de {i}% ao mês. Qual é o total de juros pagos ao fim de {n} meses?",
                    f"Uma pessoa toma R$ {BR(C, 0)} emprestados a juros simples de {i}% ao mês e quita a dívida após {n} meses. Qual é o valor apenas dos juros cobrados?"])
    return dict(enunciado=txt, correta=round(J, 2), fmt=RS, distratores=[
        (round(C + J, 2), "informou o total pago (capital + juros) em vez de apenas os juros"),
        (round(C * ((1 + i / 100) ** n - 1), 2), "calculou os juros pelo regime composto"),
        (round(C * i / 100, 2), "calculou os juros de um único mês e não multiplicou pelo número de meses")],
        passos=f"J = C·i·n = {BR(C, 0)}·0,{i:02d}·{n} = {BR(J)}.", dificuldade="facil", codigo=f"C={C}; i={i}/100; n={n}\ncorreta=round(C*i*n,2)\nvalores=[VALS]")


def fam_percentual_sucessivo(r):
    sal = r.choice([0, 1])
    while True:  # valor final com no máx. 2 casas (sem arredondamento escondido)
        P = r.choice([1500, 1800, 2000, 2400, 3000] if sal else [80, 120, 150, 200, 240, 400]); a = r.choice([10, 20, 25, 30, 40]); b = r.choice([10, 15, 20, 25]); V = P * (1 + a / 100) * (1 - b / 100)
        if abs(V * 100 - round(V * 100)) < 1e-6: break
    if not sal:
        txt = f"Um produto custa R$ {BR(P, 0)}. A loja o remarca com aumento de {a}% e, na semana seguinte, anuncia um desconto de {b}% sobre o preço já remarcado. Qual é o preço final?"
    else:
        txt = f"O salário de R$ {BR(P, 0)} de um funcionário recebe reajuste de {a}% e, depois, um desconto de {b}% sobre o valor reajustado (contribuição). Qual é o valor final?"
    return dict(enunciado=txt, correta=round(V, 2), fmt=RS, distratores=[
        (round(P * (1 + (a - b) / 100), 2), "subtraiu os percentuais (aumento − desconto) e aplicou sobre o valor original, ignorando que o desconto incide sobre o valor já reajustado"),
        (round(P * (1 + a / 100) / (1 + b / 100), 2), "dividiu por (1 + taxa de desconto) em vez de multiplicar por (1 − taxa)"),
        (round(P * (1 - b / 100), 2), "aplicou só o desconto e esqueceu o aumento anterior")],
        passos=f"Valor final = P·(1 + {a}%)·(1 − {b}%) = {BR(P, 0)}·{BR(1 + a / 100, 2)}·{BR(1 - b / 100, 2)} = {BR(V)}.", dificuldade="medio",
        codigo=f"P={P}; a={a}/100; b={b}/100\ncorreta=round(P*(1+a)*(1-b),2)\nvalores=[VALS]")


def fam_regra_tres_composta(r):
    q = r.choice([10, 12, 15, 20]); m1, m2 = r.sample([2, 3, 4, 5, 6, 8], 2); h1, h2 = r.sample([2, 3, 4, 5, 6], 2); p1 = q * m1 * h1; x = q * m2 * h2
    while not all(abs(v - round(v)) < 1e-9 for v in (p1 * (m1 / m2) * (h2 / h1), p1 * (m2 / m1) * (h1 / h2), p1 * m2 / m1)):
        q = r.choice([10, 12, 15, 20, 24, 30, 60]); m1, m2 = r.sample([2, 3, 4, 5, 6, 8], 2); h1, h2 = r.sample([2, 3, 4, 5, 6], 2); p1 = q * m1 * h1; x = q * m2 * h2
    obj = r.choice([("máquinas", "peças"), ("impressoras", "páginas"), ("costureiras", "camisas")])
    txt = f"{m1} {obj[0]} idênticas produzem {p1} {obj[1]} em {h1} horas de trabalho. Nas mesmas condições, quantas {obj[1]} {m2} dessas {obj[0]} produzem em {h2} horas?"
    return dict(enunciado=txt, correta=x, fmt=N, distratores=[
        (round(p1 * (m1 / m2) * (h2 / h1)), "inverteu a proporção do número de máquinas (mais máquinas produzem mais, não menos)"),
        (round(p1 * (m2 / m1) * (h1 / h2)), "inverteu a proporção das horas (mais horas produzem mais, não menos)"),
        (round(p1 * m2 / m1), "considerou só a variação do número de máquinas e ignorou a mudança no tempo")],
        passos=f"Produção por unidade e por hora = {p1}/({m1}·{h1}) = {q}; resultado = {q}·{m2}·{h2} = {x}.", dificuldade="medio",
        codigo=f"p1={p1}; m1={m1}; h1={h1}; m2={m2}; h2={h2}\ncorreta=p1/(m1*h1)*m2*h2\nvalores=[VALS]")


def fam_prob_urna(r):
    n = r.choice([10, 12, 15, 20]); a = r.choice([3, 4, 5]); P = a / n * (a - 1) / (n - 1) * 100
    if r.choice([0, 1]):
        txt = f"Uma urna tem {n} bolas, das quais {a} são vermelhas. Retiram-se duas bolas ao acaso, uma após a outra e sem reposição. Qual é a probabilidade de as duas serem vermelhas?"
    else:
        txt = f"Em um lote de {n} peças, {a} apresentam defeito. Duas peças são escolhidas ao acaso, sem reposição. Qual é a probabilidade de ambas serem defeituosas?"
    return dict(enunciado=txt, correta=round(P, 2), fmt=lambda v: BR(v) + "%", distratores=[
        (round((a / n) ** 2 * 100, 2), "tratou a segunda retirada como se houvesse reposição (mesma probabilidade nas duas)"),
        (round((a / n + (a - 1) / (n - 1)) * 100, 2), "somou as probabilidades em vez de multiplicá-las (eventos em sequência pedem o produto)"),
        (round(a / n * (n - a) / (n - 1) * 100, 2), "calculou a probabilidade de um elemento do tipo pedido e outro de tipo diferente")],
        passos=f"P = ({a}/{n})·({a - 1}/{n - 1}) = {BR(P)}%.", dificuldade="medio",
        codigo=f"n={n}; a={a}\ncorreta=round(a/n*(a-1)/(n-1)*100,2)\nvalores=[VALS]")


def fam_comb_arranjo(r):
    n = r.choice([6, 7, 8, 9, 10]); k = r.choice([2, 3])
    if r.choice([0, 1]):
        txt = f"De um grupo de {n} pessoas, deve-se formar uma comissão de {k} membros, todos com a mesma função. Quantas comissões distintas são possíveis?"; c, d1, why = comb(n, k), perm(n, k), "contou arranjos (a ordem importa), mas todos os membros têm a mesma função"
    else:
        cargos = {2: "presidente e vice-presidente", 3: "presidente, secretário e tesoureiro"}[k]
        txt = f"De um grupo de {n} pessoas, devem ser escolhidas {k} para ocupar os cargos de {cargos}, cada pessoa em um cargo. De quantas maneiras isso pode ser feito?"; c, d1, why = perm(n, k), comb(n, k), "contou combinações (ordem irrelevante), mas cargos diferentes tornam a ordem relevante"
    return dict(enunciado=txt, correta=c, fmt=N, distratores=[(d1, why), (n ** k, "permitiu repetir a mesma pessoa em mais de uma vaga"), (comb(n + k - 1, k), "usou combinação com repetição, que permite escolher a mesma pessoa mais de uma vez")],
        passos=(f"Todos têm a mesma função, logo a ordem da escolha não importa: C({n},{k}) = {c}." if c == comb(n, k) else f"Cada pessoa ocupa um cargo diferente, logo a ordem importa: A({n},{k}) = {c}."), dificuldade="medio",
        codigo=f"from math import comb, perm\nn={n}; k={k}\ncorreta={'comb' if c == comb(n, k) else 'perm'}(n,k)\nvalores=[VALS]")


def fam_mediana(r):
    ctxm = r.choice([0, 1]); n = r.choice([5, 6, 7, 8]); xs = r.sample(range(18, 36) if ctxm == 0 else range(20, 45), n); s = sorted(xs); par = n % 2 == 0; med = (s[n // 2 - 1] + s[n // 2]) / 2 if par else float(s[n // 2]); m = sum(xs) / n
    txt = (f"As idades, em anos, de {n} atletas de uma equipe são, na ordem de inscrição: {', '.join(map(str, xs))}. Qual é a mediana dessas idades?" if ctxm == 0 else
           f"Os tempos (em minutos) de {n} corredores em uma prova de 5 km foram registrados na ordem em que foram cronometrados: {', '.join(map(str, xs))}. Qual é a mediana desses tempos?")
    return dict(enunciado=txt, correta=med, fmt=lambda v: BR(v, 1), distratores=[
        (round(m, 1), "calculou a média aritmética em vez da mediana"),
        (((xs[n // 2 - 1] + xs[n // 2]) / 2 if par else float(xs[n // 2])), "tomou o(s) valor(es) central(is) da lista na ordem dada, sem ordená-la antes"),
        ((float(s[n // 2]) if par else float(s[n // 2 - 1])), "usou só o valor central superior, sem tirar a média dos dois centrais (n é par)" if par else "escolheu um valor vizinho ao central da lista ordenada")],
        passos=f"Ordenando: {', '.join(map(str, s))}. " + (f"Como n = {n} é par, mediana = média dos dois centrais = {BR(med, 1)}." if par else f"Como n = {n} é ímpar, mediana = valor central = {BR(med, 1)}."), dificuldade="facil",
        codigo=f"x={xs}\ns=sorted(x); n=len(s)\ncorreta=(s[n//2-1]+s[n//2])/2 if n%2==0 else float(s[n//2])\nvalores=[VALS]")


def fam_mruv(r):
    v0 = r.choice([2, 4, 5, 10]); a = r.choice([2, 3, 4]); t = r.choice([4, 5, 6]); obj = r.choice(["automóvel", "caminhão", "trem"])
    if r.choice(["v", "d"]) == "v":
        v = v0 + a * t
        return dict(enunciado=f"Um {obj} move-se em linha reta com velocidade de {v0} m/s e passa a acelerar uniformemente a {a} m/s². Qual é a sua velocidade, em m/s, {t} s depois?",
            correta=v, fmt=lambda x: N(x) + " m/s", distratores=[(a * t, "ignorou a velocidade inicial"), (v0 + a * t * t, "elevou o tempo ao quadrado na equação da velocidade"), ((v0 + a * t) / 2, "dividiu por dois, confundindo com velocidade média")],
            passos=f"v = v0 + a·t = {v0} + {a}·{t} = {v} m/s.", dificuldade="facil", codigo=f"v0={v0}; a={a}; t={t}\ncorreta=v0+a*t\nvalores=[VALS]")
    d = v0 * t + a * t * t / 2
    return dict(enunciado=f"Um {obj} move-se em linha reta com velocidade de {v0} m/s e passa a acelerar uniformemente a {a} m/s². Que distância, em metros, ele percorre nos {t} s seguintes?",
        correta=d, fmt=lambda x: N(x) + " m", distratores=[(v0 * t + a * t * t, "esqueceu o fator 1/2 do termo da aceleração"), (v0 * t + a * t / 2, "usou t em vez de t² no termo da aceleração"), (a * t * t / 2, "ignorou o deslocamento causado pela velocidade inicial")],
        passos=f"d = v0·t + a·t²/2 = {v0}·{t} + {a}·{t}²/2 = {N(d)} m.", dificuldade="medio", codigo=f"v0={v0}; a={a}; t={t}\ncorreta=v0*t+a*t*t/2\nvalores=[VALS]")


def fam_energia_eletrica(r):
    ap = r.choice([("chuveiro elétrico", 4500, 20), ("ferro de passar", 1200, 30), ("ar-condicionado", 1400, 120), ("forno elétrico", 2000, 45)]); d = r.choice([20, 26, 30]); tar = r.choice([0.6, 0.8, 0.9])
    kwh = ap[1] / 1000 * ap[2] / 60 * d
    if r.choice(["kwh", "custo"]) == "kwh":
        return dict(enunciado=f"Um {ap[0]} de {ap[1]} W é usado {ap[2]} minutos por dia durante {d} dias no mês. Qual é o consumo mensal de energia, em kWh?", correta=round(kwh, 2), fmt=lambda v: BR(v) + " kWh", distratores=[
            (round(ap[1] / 1000 * ap[2] * d, 2), "usou os minutos como se fossem horas"), (round(ap[1] * ap[2] / 60 * d, 2), "esqueceu de converter watts em quilowatts"), (round(ap[1] / 1000 * ap[2] / 60, 2), "calculou só o consumo de um dia")],
            passos=f"E = P·t = {BR(ap[1] / 1000, 2)} kW · ({ap[2]}/60) h · {d} dias = {BR(kwh)} kWh.", dificuldade="medio", codigo=f"P={ap[1]}; m={ap[2]}; d={d}\ncorreta=round(P/1000*m/60*d,2)\nvalores=[VALS]")
    c = kwh * tar
    return dict(enunciado=f"Um {ap[0]} de {ap[1]} W é usado {ap[2]} minutos por dia durante {d} dias no mês. Com a tarifa de R$ {BR(tar)} por kWh, qual é o custo mensal desse uso?", correta=round(c, 2), fmt=RS, distratores=[
        (round(ap[1] / 1000 * ap[2] * d * tar, 2), "usou os minutos como se fossem horas"), (round(ap[1] * ap[2] / 60 * d * tar, 2), "esqueceu de converter watts em quilowatts"), (round(ap[1] / 1000 * ap[2] / 60 * tar, 2), "calculou só o custo de um dia")],
        passos=f"Consumo = {BR(ap[1] / 1000, 2)} kW · ({ap[2]}/60) h · {d} = {BR(kwh)} kWh; custo = {BR(kwh)} · {BR(tar)} = {BR(c)}.", dificuldade="medio", codigo=f"P={ap[1]}; m={ap[2]}; d={d}; t={tar}\ncorreta=round(P/1000*m/60*d*t,2)\nvalores=[VALS]")


def fam_diluicao(r):
    V1 = r.choice([100, 200, 250, 400]); k = r.choice([2, 4, 5]); C1 = r.choice([1.0, 2.0, 3.0]); sub = r.choice(["ácido clorídrico", "cloreto de sódio", "hidróxido de sódio"])
    base = f"Dispõe-se de {V1} mL de solução de {sub} {BR(C1, 1)} mol/L, que será diluída com água até a concentração de {BR(C1 / k, 3)} mol/L. "
    if r.choice([0, 1]):
        return dict(enunciado=base + "Qual deve ser o volume final da solução, em mL?", correta=V1 * k, fmt=lambda v: N(v) + " mL", distratores=[
            (V1 * (k - 1), "informou só o volume de água adicionado, não o volume final"), (round(V1 / k, 2), "inverteu a relação: concentração menor exige volume maior, não menor"), (V1 * (k + 1), "somou uma unidade a mais ao fator de diluição")],
            passos=f"C1·V1 = C2·V2 → V2 = {BR(C1, 1)}·{V1}/{BR(C1 / k, 3)} = {V1 * k} mL.", dificuldade="medio", codigo=f"C1={C1}; V1={V1}; C2={C1 / k}\ncorreta=round(C1*V1/C2,2)\nvalores=[VALS]")
    return dict(enunciado=base + "Que volume de água, em mL, deve ser adicionado?", correta=V1 * (k - 1), fmt=lambda v: N(v) + " mL", distratores=[
        (V1 * k, "informou o volume final da solução, não o volume de água a adicionar"), (round(V1 / k, 2), "inverteu a relação entre concentração e volume"), (V1 * (k + 1), "somou uma unidade a mais ao fator de diluição")],
        passos=f"V2 = C1·V1/C2 = {V1 * k} mL; água = V2 − V1 = {V1 * (k - 1)} mL.", dificuldade="medio", codigo=f"C1={C1}; V1={V1}; C2={C1 / k}\ncorreta=round(C1*V1/C2-V1,2)\nvalores=[VALS]")


def fam_ph_estequiometria(r):
    c = r.choice([0.0001, 0.001, 0.01, 0.1]); ac = r.choice([True, False]); L2 = 0.30
    k = round(-math.log10(c)); h = -(math.log10(2 * c)); pot = h  # -log(2c)
    ctx = r.choice(["uma amostra", "uma solução preparada em laboratório"]); dado = " Dado: log 2 = 0,30."  # c é potência de 10: todo valor/distrator usa só log 2
    if ac:
        p = round(h, 2)
        return dict(enunciado=f"Considere {ctx} de ácido sulfúrico (H₂SO₄) {BR(c, 4)} mol/L a 25 °C, admitindo ionização total nas duas etapas.{dado} Qual é o pH da solução?", correta=p, fmt=lambda v: BR(v, 2), distratores=[
            (round(-math.log10(c), 2), "considerou [H⁺] igual à concentração do ácido, esquecendo que cada mol libera 2 mol de H⁺"), (round(14 - p, 2), "calculou o pOH e o tomou como pH"), (round(-math.log10(c / 2), 2), "dividiu a concentração por 2 em vez de multiplicar")],
            passos=f"[H⁺] = 2·{BR(c, 4)} = {BR(2 * c, 4)} mol/L; como [H⁺] = 2·10^−{k}, pH = {k} − log 2 = {k} − 0,30 = {BR(p, 2)}.", dificuldade="medio", codigo=f"import math\nc={c}\ncorreta=round(-math.log10(2*c),2)\nvalores=[VALS]")
    p = round(14 - h, 2)
    return dict(enunciado=f"Considere {ctx} de hidróxido de bário (Ba(OH)₂) {BR(c, 4)} mol/L a 25 °C, admitindo dissociação total.{dado} Qual é o pH da solução?", correta=p, fmt=lambda v: BR(v, 2), distratores=[
        (round(14 + math.log10(c), 2), "considerou [OH⁻] igual à concentração da base, esquecendo que cada mol libera 2 mol de OH⁻"), (round(h, 2), "calculou o pOH e o tomou como pH"), (round(14 + math.log10(c / 2), 2), "dividiu a concentração por 2 em vez de multiplicar")],
        passos=f"[OH⁻] = 2·{BR(c, 4)} = {BR(2 * c, 4)} mol/L; como [OH⁻] = 2·10^−{k}, pOH = {k} − log 2 = {k} − 0,30 = {BR(h, 2)}; pH = 14 − pOH = {BR(p, 2)}.", dificuldade="medio", codigo=f"import math\nc={c}\ncorreta=round(14+math.log10(2*c),2)\nvalores=[VALS]")


def fam_depreciacao(r):
    C = r.choice([60000, 90000, 120000, 150000]); n = r.choice([5, 8, 10]); R = C * r.choice([0.1, 0.2]); q = (C - R) / n; t = r.choice([2, 3, 4])
    if r.choice([0, 1]):
        return dict(enunciado=f"Uma máquina foi adquirida por R$ {BR(C, 0)}, com vida útil de {n} anos e valor residual de R$ {BR(R, 0)}. Pelo método linear, qual é a quota anual de depreciação?", correta=round(q, 2), fmt=RS, distratores=[
            (round(C / n, 2), "ignorou o valor residual (depreciou o custo total)"), (round((C + R) / n, 2), "somou o valor residual ao custo em vez de subtraí-lo"), (round((C - R) / (12 * n), 2), "calculou a quota mensal (dividiu pela vida útil em meses)")],
            passos=f"Quota = (custo − residual)/vida útil = ({BR(C, 0)} − {BR(R, 0)})/{n} = {BR(q)}.", dificuldade="facil", codigo=f"C={C}; R={R}; n={n}\ncorreta=round((C-R)/n,2)\nvalores=[VALS]")
    vc = C - t * q
    return dict(enunciado=f"Uma máquina foi adquirida por R$ {BR(C, 0)}, com vida útil de {n} anos e valor residual de R$ {BR(R, 0)}. Pelo método linear, qual é o valor contábil após {t} anos de uso?", correta=round(vc, 2), fmt=RS, distratores=[
        (round(t * q, 2), "informou a depreciação acumulada, não o valor contábil que resta"), (round(C - t * C / n, 2), "ignorou o valor residual no cálculo da quota"), (round(C - q, 2), "descontou só a depreciação de um ano")],
        passos=f"Quota anual = {BR(q)}; depreciação acumulada = {BR(t * q)}; valor contábil = {BR(C)} − {BR(t * q)} = {BR(vc)}.", dificuldade="medio", codigo=f"C={C}; R={R}; n={n}; t={t}\ncorreta=round(C-t*(C-R)/n,2)\nvalores=[VALS]")


def fam_ponto_equilibrio(r):
    mc = r.choice([10, 15, 20, 25]); cv = r.choice([30, 40, 50]); P = cv + mc; Q = r.choice([200, 250, 400, 500]); CF = Q * mc
    if r.choice([0, 1]):
        return dict(enunciado=f"Uma empresa vende cada unidade a R$ {BR(P, 0)}, com custo variável de R$ {BR(cv, 0)} por unidade e custos fixos de R$ {BR(CF, 0)} por período. Quantas unidades precisa vender para atingir o ponto de equilíbrio?", correta=Q, fmt=N, distratores=[
            (round(CF / P, 2), "dividiu os custos fixos pelo preço, ignorando o custo variável"), (round(CF / cv, 2), "dividiu os custos fixos pelo custo variável, em vez de pela margem de contribuição"), (round(CF / (P + cv), 2), "somou preço e custo variável no denominador")],
            passos=f"Margem de contribuição = {P} − {cv} = {mc}; PE = CF/MC = {BR(CF, 0)}/{mc} = {Q} unidades.", dificuldade="medio", codigo=f"P={P}; cv={cv}; CF={CF}\ncorreta=CF/(P-cv)\nvalores=[VALS]")
    return dict(enunciado=f"Uma empresa vende cada unidade a R$ {BR(P, 0)}, com custo variável de R$ {BR(cv, 0)} por unidade e custos fixos de R$ {BR(CF, 0)} por período. Qual é a receita total no ponto de equilíbrio?", correta=Q * P, fmt=RS, distratores=[
        (float(Q), "informou a quantidade de equilíbrio em vez da receita correspondente"), (float(CF), "tomou os custos fixos como se fossem a receita de equilíbrio"), (float(Q * cv), "multiplicou a quantidade pelo custo variável, obtendo o custo variável total")],
        passos=f"PE = {BR(CF, 0)}/({P} − {cv}) = {Q} unidades; receita = {Q}·{P} = {BR(Q * P, 0)}.", dificuldade="medio", codigo=f"P={P}; cv={cv}; CF={CF}\ncorreta=CF/(P-cv)*P\nvalores=[VALS]")


def fam_binario(r):
    f = r.choice(["conv", "contagem", "soma"]); nb = r.choice([6, 7, 8])
    if f == "conv":
        while True:
            b = "1" + "".join(r.choice("01") for _ in range(nb - 1))
            if b != b[::-1] and b.count("1") >= 3: break
        v = int(b, 2)
        return dict(enunciado=f"Qual é o valor decimal do número binário {b}?", correta=v, fmt=N, distratores=[(int(b[::-1], 2), "leu os bits da direita para a esquerda, invertendo o peso das posições"), (2 * v, "começou a contagem das potências em 2¹ em vez de 2⁰"), (b.count("1"), "contou quantos bits valem 1 em vez de somar suas potências de 2")],
            passos=f"Soma das potências de 2 nas posições com bit 1 = {v}.", dificuldade="facil", codigo=f"b='{b}'\ncorreta=int(b,2)\nvalores=[VALS]")
    if f == "contagem":
        return dict(enunciado=f"Quantos valores distintos podem ser representados por um registrador de {nb} bits (sem sinal, incluindo o zero)?", correta=2 ** nb, fmt=N, distratores=[(2 ** nb - 1, "informou o maior valor representável, não a quantidade de valores"), (nb * nb, "elevou o número de bits ao quadrado em vez de usar 2 elevado a n"), (2 * nb, "multiplicou o número de bits por 2")],
            passos=f"Cada bit tem 2 estados: 2^{nb} = {2 ** nb} combinações.", dificuldade="facil", codigo=f"n={nb}\ncorreta=2**n\nvalores=[VALS]")
    x = "1" + "".join(r.choice("01") for _ in range(nb - 2)) + "1"; y = "1" + "".join(r.choice("01") for _ in range(nb - 3)) + "0"
    X, Y = int(x, 2), int(y, 2)
    return dict(enunciado=f"Qual é, em decimal, o resultado da soma dos números binários {x} e {y}?", correta=X + Y, fmt=N,
        distratores=[(X ^ Y, "somou bit a bit sem propagar o vai-um (resultado de XOR)"), (X | Y, "combinou os bits com OU em vez de somar os valores"), (X * 2 if X != Y else X + Y + 1, "dobrou o primeiro operando")],
        passos=f"{x}₂ = {X} e {y}₂ = {Y}; a soma vale {X + Y}.", dificuldade="medio", codigo=f"x='{x}'; y='{y}'\ncorreta=int(x,2)+int(y,2)\nvalores=[VALS]")


def fam_laco_condicional(r):
    a = r.choice([1, 2]); b = r.choice([12, 15, 18, 20]); m = r.choice([3, 4, 5]); xs = [i for i in range(a, b + 1) if i % m == 0]; s = sum(xs)
    cod = f"soma = 0\npara i de {a} até {b}:\n    se i mod {m} = 0:\n        soma = soma + i\nescreva(soma)"
    ns = sum(i for i in range(a, b + 1) if i % m)
    return dict(enunciado=f"No pseudocódigo abaixo, 'mod' é o resto da divisão inteira.\n\n{cod}\n\nQual valor é escrito ao final da execução?", correta=s, fmt=N, distratores=[
        (sum(range(a, b + 1)), "somou todos os valores de i, ignorando a condição do 'se'"), (len(xs), "contou quantas vezes a condição é verdadeira em vez de somar os valores"), (ns, "somou os valores que NÃO satisfazem a condição (inverteu o teste)")],
        passos=f"A condição é verdadeira para i = {', '.join(map(str, xs))}; a soma vale {s}.", dificuldade="medio", codigo=f"s=sum(i for i in range({a},{b + 1}) if i%{m}==0)\ncorreta=s\nvalores=[VALS]")


def fam_sql_contagem(r):
    f = r.choice(["cross", "group", "union"])
    if f == "cross":
        a, b = r.sample([4, 5, 6, 8, 10, 12], 2)
        return dict(enunciado=f"A tabela CLIENTE tem {a} linhas e a tabela PRODUTO tem {b} linhas. Quantas linhas retorna a consulta SELECT * FROM CLIENTE, PRODUTO; (sem cláusula WHERE nem JOIN com condição)?", correta=a * b, fmt=N,
            distratores=[(a + b, "somou as linhas das tabelas (comportamento de UNION ALL, não de produto cartesiano)"), (max(a, b), "supôs que só as linhas da maior tabela são retornadas"), (min(a, b), "supôs que só as linhas da menor tabela são retornadas")],
            passos=f"Sem condição, cada linha de uma tabela combina com todas da outra: {a}·{b} = {a * b}.", dificuldade="facil", codigo=f"a={a}; b={b}\ncorreta=a*b\nvalores=[VALS]")
    if f == "group":
        n = r.choice([20, 30, 40, 50]); k = r.choice([4, 5, 6, 7])
        return dict(enunciado=f"A tabela PEDIDO tem {n} linhas e a coluna cidade assume {k} valores distintos (sem nulos). Quantas linhas retorna SELECT cidade, COUNT(*) FROM PEDIDO GROUP BY cidade;?", correta=k, fmt=N,
            distratores=[(n, "supôs que o GROUP BY mantém uma linha por registro"), (k - 1, "descontou um grupo sem motivo"), (n - k, "subtraiu o número de grupos do total de linhas")],
            passos=f"O GROUP BY produz uma linha por valor distinto de cidade: {k}.", dificuldade="medio", codigo=f"k={k}\ncorreta=k\nvalores=[VALS]")
    a, b = r.sample([10, 12, 15, 20, 25], 2); d = r.choice([2, 3, 4])
    return dict(enunciado=f"A consulta SELECT nome FROM A UNION SELECT nome FROM B; combina duas tabelas com {a} e {b} linhas, entre as quais há {d} nomes em comum (sem duplicatas internas em cada tabela). Quantas linhas retorna?", correta=a + b - d, fmt=N,
        distratores=[(a + b, "supôs UNION ALL, que mantém as duplicatas"), (max(a, b), "supôs que o resultado tem o tamanho da maior tabela"), (a + b - 2 * d, "subtraiu os nomes em comum duas vezes")],
        passos=f"UNION elimina duplicatas: {a} + {b} − {d} = {a + b - d}.", dificuldade="medio", codigo=f"a={a}; b={b}; d={d}\ncorreta=a+b-d\nvalores=[VALS]")


def fam_elasticidade(r):
    P0 = r.choice([10, 20, 50]); dp = r.choice([10, 20, 25]); Q0 = r.choice([100, 200, 400]); dq = r.choice([10, 30, 40, 50]); P1 = P0 * (1 + dp / 100); Q1 = Q0 * (1 - dq / 100); E = dq / dp
    return dict(enunciado=f"Quando o preço de um bem sobe de R$ {BR(P0, 0)} para R$ {BR(P1, 2)}, a quantidade demandada cai de {Q0} para {N(Q1)} unidades. Qual é o módulo da elasticidade-preço da demanda (variação percentual da quantidade ÷ variação percentual do preço, calculadas sobre os valores iniciais)?",
        correta=round(E, 2), fmt=lambda v: BR(v), distratores=[
            (round(dp / dq, 2), "inverteu a razão (variação do preço sobre variação da quantidade)"), (round(Q0 - Q1, 2) / round(P1 - P0, 2) if P1 != P0 else 0.0, "dividiu as variações absolutas (unidades ÷ reais) em vez das variações percentuais"), (float(abs(dq - dp)), "subtraiu os percentuais em vez de dividi-los")],
        passos=f"ΔQ% = {dq}%; ΔP% = {dp}%; |E| = {dq}/{dp} = {BR(E)}.", dificuldade="medio", codigo=f"dq={dq}; dp={dp}\ncorreta=round(dq/dp,2)\nvalores=[VALS]")


def fam_multiplicador(r):
    c = r.choice([0.6, 0.75, 0.8, 0.9]); m = 1 / (1 - c); dG = r.choice([100, 200, 500]); ctx = r.choice(["os gastos do governo", "os investimentos privados"])
    return dict(enunciado=f"Em uma economia sem tributos e sem comércio exterior, a propensão marginal a consumir é {BR(c)}. Se {ctx} aumentam em R$ {BR(dG, 0)} milhões, em quanto aumenta a renda de equilíbrio, em milhões de reais, segundo o multiplicador keynesiano simples?",
        correta=round(m * dG, 2), fmt=lambda v: "R$ " + N(v) + " milhões", distratores=[
            (round(dG / c, 2), "usou 1/c em vez de 1/(1 − c)"), (round(c / (1 - c) * dG, 2), "usou c/(1 − c) (multiplicador da variação do consumo, não da renda)"), (float(dG), "supôs que a renda sobe apenas o valor do aumento inicial, sem efeito multiplicador")],
        passos=f"Multiplicador = 1/(1 − c) = 1/{BR(1 - c)} = {BR(m)}; variação da renda = {BR(m)}·{dG} = {BR(m * dG)} milhões.", dificuldade="medio", codigo=f"c={c}; dG={dG}\ncorreta=round(dG/(1-c),2)\nvalores=[VALS]")


def fam_pa(r):
    a1 = r.choice([10, 12, 15, 20]); d = r.choice([2, 3, 4, 5]); n = r.choice([8, 10, 12, 15]); an = a1 + (n - 1) * d
    if r.choice(["termo", "soma"]) == "termo":
        return dict(enunciado=f"Em um auditório, a primeira fileira tem {a1} poltronas e cada fileira seguinte tem {d} poltronas a mais que a anterior. Quantas poltronas tem a {n}ª fileira?", correta=an, fmt=N, distratores=[
            (a1 + n * d, "somou n·r em vez de (n − 1)·r (contou uma diferença a mais)"), (a1 + (n - 2) * d, "usou n − 2 diferenças"), (n * d, "multiplicou o número da fileira pela razão, esquecendo o primeiro termo")],
            passos=f"a_n = a_1 + (n − 1)·r = {a1} + {n - 1}·{d} = {an}.", dificuldade="facil", codigo=f"a1={a1}; r={d}; n={n}\ncorreta=a1+(n-1)*r\nvalores=[VALS]")
    S = n * (a1 + an) // 2
    return dict(enunciado=f"Em um auditório, a primeira fileira tem {a1} poltronas e cada fileira seguinte tem {d} poltronas a mais que a anterior. Quantas poltronas há no total em {n} fileiras?", correta=S, fmt=N, distratores=[
        (n * an, "multiplicou o número de fileiras pelo tamanho da última, como se todas fossem iguais a ela"), (n * (a1 + an), "esqueceu de dividir por 2 na fórmula da soma"), (S - an, "esqueceu de contar a última fileira")],
        passos=f"a_{n} = {an}; S = n·(a_1 + a_n)/2 = {n}·({a1} + {an})/2 = {S}.", dificuldade="medio", codigo=f"a1={a1}; r={d}; n={n}\nan=a1+(n-1)*r\ncorreta=n*(a1+an)//2\nvalores=[VALS]")


def fam_mmc(r):
    a, b = r.choice([(6, 8), (12, 18), (10, 15), (9, 12), (20, 30), (8, 12)]); l = lcm(a, b); g = gcd(a, b)
    txt = r.choice([f"Dois faróis piscam juntos agora. Um pisca a cada {a} segundos e o outro, a cada {b} segundos. Depois de quantos segundos voltarão a piscar juntos pela primeira vez?",
                    f"Duas linhas de ônibus saem juntas do terminal às 6h. Uma sai a cada {a} minutos e a outra a cada {b} minutos. Após quantos minutos as saídas voltam a coincidir pela primeira vez?"])
    return dict(enunciado=txt, correta=l, fmt=N, distratores=[(a * b, "multiplicou os períodos, que só dá o MMC quando eles são primos entre si"), (g, "calculou o MDC em vez do MMC"), (a + b, "somou os períodos")],
        passos=f"Coincidem nos múltiplos comuns; o primeiro é o MMC({a}, {b}) = {l}.", dificuldade="facil", codigo=f"from math import lcm\ncorreta=lcm({a},{b})\nvalores=[VALS]")


M = "matematica."
FAMILIAS_V2 = {
    "juros_simples": ("matematica_financeira", "matematica_financeira.juros_simples", ["concurso", "enem"], fam_juros_simples),
    "percentual_sucessivo": ("matematica_financeira", "matematica_financeira.porcentagem_variacao", ["concurso", "enem"], fam_percentual_sucessivo),
    "regra_tres_composta": ("matematica", M + "Razão, proporção e porcentagem", ["enem", "vestibular", "concurso"], fam_regra_tres_composta),
    "prob_urna": ("estatistica", "estatistica.probabilidade_basica", ["enem", "vestibular", "concurso"], fam_prob_urna),
    "comb_arranjo": ("raciocinio_logico", "raciocinio_logico.analise_combinatoria", ["concurso"], fam_comb_arranjo),
    "mediana": ("estatistica", "estatistica.media_mediana_moda", ["enem", "vestibular", "concurso"], fam_mediana),
    "mruv": ("fisica", "fisica.Cinemática", ["enem", "vestibular"], fam_mruv),
    "energia_eletrica": ("fisica", "fisica.Eletricidade", ["enem", "vestibular"], fam_energia_eletrica),
    "diluicao": ("quimica", "quimica.Soluções", ["enem", "vestibular"], fam_diluicao),
    "ph_estequiometria": ("quimica", "quimica.Físico-Química", ["vestibular"], fam_ph_estequiometria),
    "depreciacao": ("contabilidade_geral", "contabilidade_geral.depreciacao_ativos", ["concurso"], fam_depreciacao),
    "ponto_equilibrio": ("contabilidade_custos", "contabilidade_custos.ponto_equilibrio", ["concurso"], fam_ponto_equilibrio),
    "binario": ("logica_programacao", "logica_programacao.variaveis_tipos", ["concurso"], fam_binario),
    "laco_condicional": ("logica_programacao", "logica_programacao.estruturas_controle", ["concurso"], fam_laco_condicional),
    "sql_contagem": ("banco_dados", "banco_dados.sql_basico", ["concurso"], fam_sql_contagem),
    "elasticidade": ("economia", "economia.oferta_demanda", ["enem", "vestibular", "concurso"], fam_elasticidade),
    "multiplicador": ("economia", "economia.politica_monetaria_fiscal", ["concurso"], fam_multiplicador),
    "pa_fileiras": ("raciocinio_logico", "raciocinio_logico.sequencias_padroes", ["concurso"], fam_pa),
    "mmc_periodos": ("matematica", M + "Divisibilidade", ["enem", "vestibular", "concurso"], fam_mmc),
}
