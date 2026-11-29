"""Famílias v14 (ciclo 29/11): 8 famílias de administração de materiais, logística, auditoria, bancário, contabilidade pública, AFO e qualidade.
Contrato idêntico às anteriores; nao_certificada até revisão cega. `codigo` recalcula a resposta por caminho independente da função."""
from fractions import Fraction
from familias_v2 import BR, N, RS
from familias_v3 import _fm
from familias_v5 import D
from familias_v7 import cd, pct


def _tres(c, pool):
    """3 primeiros distratores não negativos, distintos entre si e ≥2% afastados da correta; None se faltar."""
    out = []
    for v, w in pool:
        v = round(v, 2)
        if v >= 0 and abs(v - c) >= 0.02 * max(1, abs(c)) and all(abs(v - o[0]) > 0.01 * max(1, abs(v)) for o in out): out.append((v, w))
    return out[:3] if len(out) >= 3 else None


def _tres_posto(r, c, pool, tol=0.02, minimo=0):
    """Sorteia 3 distratores do pool para a correta ocupar um posto alvo (0..3) uniforme entre as 4 alternativas ordenadas por valor.
    Remove a pista de ordenação; tenta os demais postos se o pool não comportar o alvo; None se faltar distratores válidos."""
    val = []
    for v, w in pool:
        v = round(v, 2)
        if v >= minimo and abs(v - c) >= tol * max(1, abs(c)) and all(abs(v - o[0]) > 0.01 * max(1, abs(v)) for o in val): val.append((v, w))
    r.shuffle(val); menor = [x for x in val if x[0] < c]; maior = [x for x in val if x[0] > c]
    alvos = list(range(4)); p = r.choice(alvos); alvos.remove(p); alvos = [p] + r.sample(alvos, 3)
    for p in alvos:
        if len(menor) >= p and len(maior) >= 3 - p:
            ds = menor[:p] + maior[:3 - p]; r.shuffle(ds); return ds
    return None


def fam_abc_faixa_valor(r):
    while True:
        n = 12; qs = r.sample(range(100, 3000, 50), n); ps = [r.choice([2, 3.5, 5, 8, 12, 20, 45]) for _ in range(n)]
        vs = [round(q * p, 2) for q, p in zip(qs, ps)]; tot = sum(vs); srt = sorted(vs, reverse=True)
        if len(set(vs)) < n: continue
        cum = 0; k = None; k_estrito = 0
        for i, v in enumerate(srt, 1):
            cum += v
            if k is None and cum / tot >= 0.8 - 1e-12: k = i
            if cum / tot < 0.8 - 1e-12: k_estrito = i
        if any(abs(sum(srt[:i]) / tot - 0.8) < 1e-9 for i in range(1, n + 1)): continue
        ordem_q = sorted(range(n), key=lambda i: -qs[i]); cq = 0; kq = None
        for j, i in enumerate(ordem_q, 1):
            cq += vs[i]
            if kq is None and cq / tot >= 0.8: kq = j
        k70 = next(i for i in range(1, n + 1) if sum(srt[:i]) / tot >= 0.7 - 1e-12); k90 = next(i for i in range(1, n + 1) if sum(srt[:i]) / tot >= 0.9 - 1e-12)
        k50 = next(i for i in range(1, n + 1) if sum(srt[:i]) / tot >= 0.5 - 1e-12)
        ds = _tres_posto(r, k, [(k_estrito, "contou só os itens cujo acumulado ainda ficava abaixo de 80%, sem incluir o que atinge o limite"), (k + 1, "incluiu um item a mais depois de já atingir os 80% do valor"),
                       (kq, "ordenou os itens pela quantidade consumida e não pelo valor anual"), (round(0.2 * n), "aplicou 20% sobre o número de itens, confundindo a regra 20/80 com a definição por valor acumulado"),
                       (k70, "parou ao atingir 70% do valor acumulado, e não 80%"), (k90, "seguiu até acumular 90% do valor, e não 80%"), (k50, "parou ao atingir metade do valor total"),
                       (k + 2, "incluiu dois itens a mais depois de atingir os 80%"), (k - 2, "parou dois itens antes de atingir os 80%"), (k - 1, "parou um item antes de atingir os 80%"), (round(0.3 * n), "aplicou 30% sobre o número de itens, sem acumular valor"), (n - 1, "contou todos os itens, exceto o de menor valor")], minimo=1)
        if ds and k_estrito != k: break
    BRn = lambda x: BR(x, 2)
    linhas = "; ".join(f"P{i + 1}: {BR(q, 0)} un. × R$ {BRn(p)}" for i, (q, p) in enumerate(zip(qs, ps)))
    ctx = r.choice(["O almoxarifado de um hospital", "O estoque de peças de uma fábrica", "O depósito de materiais de uma prefeitura", "O centro de distribuição de uma rede de farmácias"])
    return D(f"{ctx} controla {n} itens, com consumo anual (quantidade × preço unitário): {linhas}. Na curva ABC, a classe A reúne os itens de maior valor anual, em ordem decrescente, necessários para acumular pelo menos 80% do valor total consumido. Quantos itens pertencem à classe A?",
             k, lambda v: f"{int(v)} " + ("item" if int(v) == 1 else "itens"), ds,
             f"Valor anual de cada item = quantidade × preço; total = R$ {BR(tot)}. Em ordem decrescente de valor, o acumulado só alcança 80% (R$ {BR(0.8 * tot)}) com {k} itens.", "medio",
             cd(f"qs={qs}; ps={ps}", "import itertools", "v=sorted((q*p for q,p in zip(qs,ps)),reverse=True)", "ac=list(itertools.accumulate(v))", "correta=next(i+1 for i,a in enumerate(ac) if a>=0.8*ac[-1]-1e-9)", "valores=[VALS]"))


def fam_ponto_pedido_seguranca(r):
    while True:
        d = r.choice([20, 30, 40, 50, 60, 80, 100]); L = r.choice([4, 9, 16]); sg = r.choice([4, 5, 8, 10, 12, 15]); z, nc = r.choice([(1.28, "90%"), (1.65, "95%"), (2.33, "99%")])
        es = round(z * sg * L ** 0.5, 2); pp = round(d * L + es, 2); modo = r.choice(["es", "pp"])
        if modo == "es":
            c = es; pool = [(z * sg * L, "multiplicou pelo prazo de reposição em vez de pela raiz quadrada do prazo"), (sg * L ** 0.5, "omitiu o fator z do nível de serviço"), (z * sg, "ignorou o prazo de reposição"), (d * L, "informou a demanda durante o prazo, sem a parte de segurança"),
                  (z * d * L ** 0.5, "usou a demanda média diária no lugar do desvio padrão"), (z * sg / L ** 0.5, "dividiu pela raiz do prazo em vez de multiplicar"), (sg * L, "omitiu z e multiplicou o desvio padrão pelo prazo")]
        else:
            c = pp; pool = [(d * L, "considerou só a demanda durante o prazo, sem estoque de segurança"), (d * L + z * sg * L, "calculou o estoque de segurança multiplicando pelo prazo e não pela raiz do prazo"), (d * L + sg * L ** 0.5, "omitiu o fator z do nível de serviço"), (es, "informou só o estoque de segurança"),
                  (d * L + z * d * L ** 0.5, "usou a demanda média no lugar do desvio padrão no estoque de segurança"), (d * L + 2 * es, "somou o estoque de segurança em duplicidade"), (d * L + z * sg, "ignorou o prazo ao calcular o estoque de segurança")]
        ds = _tres_posto(r, c, pool)
        if ds: break
    item = r.choice(["um medicamento", "um componente eletrônico", "um insumo de limpeza", "uma peça de reposição"])
    base = f"A demanda diária de {item} tem média de {d} unidades e desvio padrão de {sg} unidades; o prazo de reposição é de {L} dias, constante. Para nível de serviço de {nc} adote z = {BR(z)}, e estoque de segurança = z·σ·√L (σ diário)."
    if modo == "es":
        return D(base + " Qual é o estoque de segurança, em unidades?", c, _fm("unidades"), ds, f"ES = z·σ·√L = {BR(z)}·{sg}·√{L} = {BR(c)} unidades.", "medio",
                 cd(f"d={d}; L={L}; s={sg}; z={z}", "import math", "correta=round(z*s*math.sqrt(L),2)", "valores=[VALS]"))
    return D(base + " Qual é o ponto de pedido (demanda no prazo + estoque de segurança), em unidades?", c, _fm("unidades"), ds,
             f"Demanda no prazo = {d}·{L} = {d * L}; ES = {BR(z)}·{sg}·√{L} = {BR(es)}; PP = {BR(pp)} unidades.", "dificil",
             cd(f"d={d}; L={L}; s={sg}; z={z}", "import math", "correta=round(d*L+z*s*L**0.5,2)", "valores=[VALS]"))


def fam_frete_modal_economia(r):
    while True:
        t = r.randrange(200, 1001, 50); dist = r.randrange(400, 1501, 100); a = r.choice([0.22, 0.25, 0.28, 0.30]); b = r.choice([0.10, 0.12, 0.14, 0.16]); f = r.choice([10, 15, 20, 25, 30])
        c = round(t * (dist * (a - b) - f), 2)
        if c <= 0: continue
        ds = _tres_posto(r, c, [(dist * (a - b) - f, "informou a economia por tonelada, sem multiplicar pela carga"), (t * (dist * (a - b) - 2 * f), "descontou o transbordo em dobro (carga e descarga)"), (t * dist * b, "informou o custo ferroviário sem o transbordo"),
                          (t * (dist * (a - b) - f) / 2, "dividiu a economia pela metade, supondo carga de retorno"), (t * dist * (a - b), "ignorou o custo de transbordo por tonelada"), (t * (dist * (a - b) + f), "somou o transbordo à economia em vez de descontá-lo"), (t * (dist * b + f), "informou o custo do modal ferroviário, não a economia"), (t * dist * a, "informou o custo rodoviário total, não a economia")])
        if ds: break
    carga = r.choice(["soja", "fertilizante", "milho", "cimento", "açúcar"])
    return D(f"Uma empresa transporta {t} toneladas de {carga} por {dist} km. O frete rodoviário custa R$ {BR(a)} por tonelada-quilômetro; o ferroviário custa R$ {BR(b)} por tonelada-quilômetro, mais R$ {BR(f, 0)} por tonelada de transbordo entre os modais. Qual é a economia total, em reais, ao optar pela ferrovia em vez da rodovia?",
             c, RS, ds, f"Rodovia = {t}·{dist}·{BR(a)} = R$ {BR(t * dist * a)}; ferrovia = {t}·({dist}·{BR(b)} + {f}) = R$ {BR(t * (dist * b + f))}; economia = R$ {BR(c)}.", "medio",
             cd(f"t={t}; km={dist}; a={a}; b={b}; f={f}", "rodo=t*km*a", "ferro=t*km*b+t*f", "correta=round(rodo-ferro,2)", "valores=[VALS]"))


def fam_risco_auditoria(r):
    while True:
        modo = r.choice(["ra", "rd"]); RI = r.choice([50, 60, 70, 80, 90, 100]); RC = r.choice([40, 50, 60, 80]); RD = r.choice([10, 20, 25, 40, 50])
        RA = round(RI * RC * RD / 1e4, 2)
        if modo == "ra" and RA > 10: continue
        if modo == "ra":
            c = RA; pool = [((RI + RC + RD) / 3, "calculou a média aritmética dos três riscos em vez de multiplicá-los"), (RI * RC / 100, "omitiu o risco de detecção do produto"), (RC * RD / 100, "omitiu o risco inerente do produto"), (float(min(RI, RC, RD)), "adotou o menor dos três riscos"),
                    (RA * RD / 100, "aplicou o risco de detecção em duplicidade (RI × RC × RD²)"), (RA * RC / 100, "aplicou o risco de controle em duplicidade (RI × RC² × RD)"), (RA * RI / 100, "aplicou o risco inerente em duplicidade (RI² × RC × RD)"), (RA / 3, "dividiu o produto por 3, confundindo-o com uma média")]
        else:
            RA = r.choice([2, 4, 5, 8, 10]); c = round(RA * 1e4 / (RI * RC), 2)
            if c > 100: continue
            pool = [(RA * RI * RC / 1e4, "multiplicou o risco-alvo pelos demais em vez de isolar o risco de detecção"), (RA * 100 / RI, "ignorou o risco de controle ao isolar o risco de detecção"), (RA * 100 / RC, "ignorou o risco inerente ao isolar o risco de detecção"), (100 - RA, "tomou o complemento do risco de auditoria"),
                    (RA * 100 / (RI + RC), "somou os riscos inerente e de controle em vez de multiplicá-los"), (RA * 100 / (RI * RC), "esqueceu de converter os percentuais ao dividir (escala errada)"), (c * RA / 100, "aplicou o risco de auditoria em duplicidade")] + [x for x in [(c * 100 / RC, "dividiu em duplicidade pelo risco de controle"), (c * 100 / RI, "dividiu em duplicidade pelo risco inerente"), (c * 1.5, "somou 50% de folga ao risco de detecção calculado")] if x[0] <= 100]
        ds = _tres_posto(r, c, pool)
        if ds: break
    ent = r.choice(["uma autarquia", "uma indústria de bebidas", "uma cooperativa de crédito", "uma rede de supermercados"])
    if modo == "ra":
        return D(f"Ao planejar a auditoria das demonstrações de {ent}, o auditor avaliou o risco inerente em {RI}%, o risco de controle em {RC}% e o risco de detecção em {RD}%. Pelo modelo RA = RI × RC × RD, qual é o risco de auditoria, em %?", c, pct, ds,
                 f"RA = {RI}% × {RC}% × {RD}% = {BR(c)}%.", "medio", cd(f"RI={RI}/100; RC={RC}/100; RD={RD}/100", "correta=round(RI*RC*RD*100,2)", "valores=[VALS]"))
    return D(f"Para a auditoria das demonstrações de {ent}, o risco de auditoria aceitável é de {RA}%. O auditor avalia o risco inerente em {RI}% e o risco de controle em {RC}%. Pelo modelo RA = RI × RC × RD, qual é o risco de detecção máximo admissível, em %?", c, pct, ds,
             f"RD = RA/(RI × RC) = {RA}%/({RI}% × {RC}%) = {BR(c)}%.", "dificil", cd(f"RA={RA}/100; RI={RI}/100; RC={RC}/100", "correta=round(RA/(RI*RC)*100,2)", "valores=[VALS]"))


def fam_cdb_ir_regressivo(r):
    aliq = lambda d: 22.5 if d <= 180 else 20 if d <= 360 else 17.5 if d <= 720 else 15
    while True:
        C = r.randrange(5000, 100001, 2500); dias = r.choice([120, 180, 240, 360, 540, 720, 900]); i = r.choice([9, 10, 11, 12, 13]); g = round(i * dias / 360, 2)
        a = aliq(dias); rend = C * g / 100; c = round(rend * (1 - a / 100), 2)
        if Fraction(C) * Fraction(str(g)) * (1000 - Fraction(str(a)) * 10) / 100000 * 100 % 1 == Fraction(1, 2): continue  # meio-centavo: round() do float e o do gerador divergiriam
        outras = [x for x in (22.5, 20, 17.5, 15) if x != a]
        pool = [(rend * (1 - x / 100), f"aplicou a alíquota de {BR(x, 1)}% de outra faixa de prazo") for x in outras] + [(rend, "ignorou o imposto de renda"), (rend - (C + rend) * a / 100, "aplicou o IR sobre o montante total, e não só sobre o rendimento"),
                (rend * (1 - a / 100) ** 2, "descontou o IR duas vezes sobre o rendimento"), (rend * (1 - 2 * a / 100), "aplicou o dobro da alíquota da faixa"), (C * (g - a) / 100, "subtraiu a alíquota (em pontos) da taxa bruta, em vez de aplicá-la sobre o rendimento"), (rend * (1 + a / 100), "somou o imposto ao rendimento em vez de deduzi-lo")]
        ds = _tres_posto(r, c, pool)
        if ds: break
    return D(f"Um investidor aplica R$ {BR(C, 0)} em um CDB e resgata no vencimento, após {dias} dias, com rendimento bruto de {BR(g)}% no período. O IR incide só sobre o rendimento, pela tabela regressiva: até 180 dias, 22,5%; de 181 a 360 dias, 20%; de 361 a 720 dias, 17,5%; acima de 720 dias, 15%. Qual é o rendimento líquido, em reais?",
             c, RS, ds, f"Rendimento bruto = {BR(C, 0)}·{BR(g)}% = R$ {BR(rend)}; prazo de {dias} dias → alíquota de {BR(a, 1)}%; líquido = {BR(rend)}·{BR(1 - a / 100, 3)} = R$ {BR(c)}.", "medio",
             cd(f"C={C}; g={g}; dias={dias}", "if dias<=180: a=0.225", "elif dias<=360: a=0.20", "elif dias<=720: a=0.175", "else: a=0.15", "correta=round(C*g/100-C*g/100*a,2)", "valores=[VALS]"))


def fam_superavit_financeiro(r):
    while True:
        PF = r.randrange(100, 701, 50); AF = PF + r.randrange(250, 851, 50); AP = r.randrange(300, 1801, 100); PP = r.randrange(50, 251, 50); c = AF - PF
        ds = _tres_posto(r, c, [(AF + AP - PF - PP, "calculou o saldo patrimonial (todo o ativo menos todo o passivo)"), (AF - PF - PP, "deduziu também o passivo permanente"), (AF + AP - PF, "somou o ativo permanente ao financeiro"), (AF - PP, "confundiu o passivo financeiro com o permanente"),
                       (AF - 2 * PF, "deduziu o passivo financeiro em duplicidade"), (AF - PF + PP, "somou o passivo permanente ao superávit"), (AF - PF - PP / 2, "deduziu metade do passivo permanente"), (AF + PF, "somou o passivo financeiro ao ativo financeiro"), (AF, "ignorou o passivo financeiro"), (AF + AP, "tomou todo o ativo, sem deduzir passivos"),
                       (AF - PF - PP - PF / 2, "deduziu, além dos passivos, mais metade do passivo financeiro"), (AF - PF - PP * 2, "deduziu o passivo permanente em dobro"), (AF - PF - PF / 2, "deduziu uma vez e meia o passivo financeiro"), (c - PF, "deduziu o passivo financeiro duas vezes sobre o superávit")], minimo=1)
        if ds: break
    ent, un = r.choice([("o Estado", "milhões"), ("o Distrito Federal", "milhões"), ("o Município", "mil"), ("uma autarquia municipal", "mil")])
    return D(f"No balanço patrimonial do exercício anterior, {ent} apresenta (em R$ {un}): ativo financeiro {BR(AF, 0)}, ativo permanente {BR(AP, 0)}, passivo financeiro {BR(PF, 0)} e passivo permanente {BR(PP, 0)}. Conforme a Lei 4.320/1964, art. 43, § 2º, qual é o superávit financeiro disponível como fonte para abertura de crédito adicional, em R$ {un}? (Desconsidere créditos adicionais transferidos e operações de crédito vinculadas.)",
             c, lambda v: f"R$ {N(v)} {un}", ds, f"Superávit financeiro = ativo financeiro − passivo financeiro = {AF} − {PF} = {c}.", "medio",
             cd(f"af={AF}; pf={PF}; ap={AP}; pp={PP}", "correta=af-pf", "valores=[VALS]"))


def fam_excesso_arrecadacao(r):
    while True:
        m = r.choice([3, 4, 5, 6]); pv = [r.randrange(100, 501, 50) for _ in range(m)]; dl = [r.randrange(-30, 151, 10) for _ in range(m)]; rl = [p + d for p, d in zip(pv, dl)]
        ex = sum(rl) - sum(pv); E = r.randrange(10, 151, 10); c = ex - E
        if ex <= 0 or c <= 0: continue
        pos = sum(d for d in dl if d > 0)
        ds = _tres_posto(r, c, [(ex, "não deduziu os créditos extraordinários abertos no exercício"), (pos - E, "somou só os meses com arrecadação acima da previsão, ignorando os meses deficitários"), (sum(rl) - E, "deduziu os extraordinários da arrecadação total, não do excesso"), (ex + E, "somou os créditos extraordinários em vez de deduzi-los"),
                       (ex - 2 * E, "deduziu os créditos extraordinários em duplicidade"), (ex / m - E, "tomou a média mensal dos desvios, e não o acumulado do exercício"), (max(dl) - E, "considerou só o mês de maior excesso, sem acumular os demais"), (dl[-1] - E, "considerou só o último mês, sem acumular o exercício"), (sum(dl[-3:]) - E, "acumulou só os três últimos meses do exercício"), (sum(dl[:2]) - E, "acumulou só os dois primeiros meses do exercício"), ((ex - E) / m, "dividiu o excesso líquido pelo número de meses")])
        if ds: break
    mes = ["jan.", "fev.", "mar.", "abr.", "mai.", "jun."][:m]
    tab = "; ".join(f"{a}: previsto {BR(p, 0)}, realizado {BR(q, 0)}" for a, p, q in zip(mes, pv, rl))
    return D(f"A receita de um ente tem a seguinte execução mensal (R$ mil): {tab}. No exercício foram abertos R$ {BR(E, 0)} mil em créditos extraordinários. Conforme a Lei 4.320/1964, art. 43, §§ 3º e 4º, e desconsiderando a tendência do exercício, qual é o valor utilizável como fonte de crédito suplementar por excesso de arrecadação, em R$ mil?",
             c, lambda v: f"R$ {N(v)} mil", ds, f"Excesso = diferenças acumuladas entre realizado e previsto = {sum(rl)} − {sum(pv)} = {ex}; deduzidos os extraordinários ({E}): {c}.", "dificil",
             cd(f"pv={pv}; rl={rl}; E={E}", "import itertools", "ac=list(itertools.accumulate(b-a for a,b in zip(pv,rl)))", "correta=ac[-1]-E", "valores=[VALS]"))


def fam_oee_equipamento(r):
    while True:
        mq, cis = r.choice([("uma linha de envase", [2, 2.5, 3, 4, 5]), ("uma injetora de plástico", [20, 25, 30, 40, 45]), ("uma prensa de estamparia", [6, 7.5, 10, 12]), ("uma máquina de embalagem", [3, 4, 5, 6])])
        T = r.choice([420, 450, 480, 540]); par = r.randrange(30, 121, 10); op = T - par; ci = r.choice(cis); prod = int(op * 60 / ci * r.choice([0.80, 0.85, 0.90, 0.95]))
        boas = int(prod * r.choice([0.90, 0.94, 0.96, 0.98])); c = round(ci * boas / (T * 60) * 100, 2)
        if abs(Fraction(str(ci)) * boas / (T * 60) * 10000 % 1 - Fraction(1, 2)) < Fraction(1, 10**6): continue  # meio-centavo: arredondamento do float divergiria do codigo
        A = op / T * 100; P = ci * prod / (op * 60) * 100; Q = boas / prod * 100
        ds = _tres_posto(r, c, [(c * Q / 100, "aplicou o índice de qualidade em duplicidade"), (c * A / 100, "aplicou a disponibilidade em duplicidade"), (c * P / 100, "aplicou o desempenho em duplicidade"),
                          (ci * prod / (60 * T) * A * Q / 100, "calculou o desempenho sobre o turno inteiro, e não sobre o tempo em operação"), ((A + P + Q) / 3, "calculou a média aritmética dos três indicadores em vez do produto"), (P * Q / 100, "esqueceu a disponibilidade (paradas)"), (A * P / 100, "esqueceu o índice de qualidade (peças defeituosas)"), (A * Q / 100, "esqueceu o desempenho (velocidade abaixo do ciclo ideal)")], tol=0.03)
        if ds: break
    return D(f"Em um turno de {T} minutos, {mq} ficou parada {par} minutos. O tempo de ciclo ideal é de {BR(ci, 1)} segundos por unidade; foram produzidas {BR(prod, 0)} unidades, das quais {BR(boas, 0)} estavam conformes. Qual é o OEE (disponibilidade × desempenho × qualidade) do turno, em %?",
             c, pct, ds, f"Disponibilidade = {op}/{T} = {BR(A)}%; desempenho = {BR(ci, 1)}·{prod}/({op}·60) = {BR(P)}%; qualidade = {boas}/{prod} = {BR(Q)}%; OEE = {BR(c)}%.", "dificil",
             cd(f"T={T}; par={par}; ci={ci}; prod={prod}; boas={boas}", "disp=(T-par)/T", "desemp=ci*prod/((T-par)*60)", "qual=boas/prod", "correta=round(disp*desemp*qual*100,2)", "valores=[VALS]"))


FAMILIAS_V14 = {
    "abc_faixa_valor": ("adm_materiais", "adm_materiais.classificacao_abc", ["concurso"], fam_abc_faixa_valor),
    "ponto_pedido_seguranca": ("adm_materiais", "adm_materiais.gestao_estoques", ["concurso"], fam_ponto_pedido_seguranca),
    "frete_modal_economia": ("logistica", "logistica.transportes_modais", ["concurso"], fam_frete_modal_economia),
    "risco_auditoria": ("auditoria", "auditoria.planejamento_riscos", ["concurso"], fam_risco_auditoria),
    "cdb_ir_regressivo": ("conhecimentos_bancarios", "conhecimentos_bancarios.produtos_bancarios", ["concurso"], fam_cdb_ir_regressivo),
    "superavit_financeiro": ("contabilidade_publica", "contabilidade_publica.demonstracoes_setor_publico", ["concurso"], fam_superavit_financeiro),
    "excesso_arrecadacao": ("afo", "afo.creditos_adicionais", ["concurso"], fam_excesso_arrecadacao),
    "oee_equipamento": ("gestao_processos_qualidade", "gestao_processos_qualidade.indicadores_melhoria", ["concurso"], fam_oee_equipamento),
}
