"""Famílias v9 (ciclo 29/11): tópicos novos de física, economia, contabilidade, TI e gestão. Contrato idêntico às anteriores;
nao_certificada até revisão cega. `codigo` recalcula por caminho independente."""
import itertools, math
from familias_v2 import BR, N, RS
from familias_v3 import _fm
from familias_v5 import D
from familias_v7 import cd, pct


def fam_dilatacao_linear(r):
    l0 = r.choice([10, 20, 50, 100]); a = r.choice([11, 12, 17, 23]); dt = r.choice([20, 30, 40, 50, 60]); dl = l0 * a * dt / 1000
    return D(f"Uma barra metálica de {l0} m a 0 °C tem coeficiente de dilatação linear de {a}·10⁻⁶ °C⁻¹. Quanto ela se alonga, em milímetros, quando aquecida em {dt} °C?", round(dl, 2), _fm("mm"),
             [(round(l0 * a / 1000, 2), "esqueceu de multiplicar pela variação de temperatura"), (round(dl * 10, 2), "errou uma casa decimal na conversão de unidades (×10)"), (round(l0 * 1000 + dl, 2), "informou o comprimento final em milímetros, não o alongamento")],
             f"ΔL = L₀·α·ΔT = {l0}·{a}·10⁻⁶·{dt} = {BR(dl / 1000, 5)} m = {BR(dl)} mm.", "medio", cd(f"l0={l0}; a={a}; dt={dt}", "correta=round(l0*a*1e-6*dt*1000,2)", "valores=[VALS]"))


def fam_decaimento_meia_vida(r):
    n0 = r.choice([800, 1600, 3200, 6400]); t = r.choice([2, 3, 5, 10]); k = r.choice([2, 3, 4]); rest = n0 / 2 ** k
    return D(f"Uma amostra radioativa tem {BR(n0, 0)} g de um isótopo cuja meia-vida é de {t} dias. Quantos gramas restam após {k * t} dias?", rest, _fm("g"),
             [(round(n0 / k, 2), "dividiu a massa pelo número de meias-vidas em vez de dividir por 2 a cada uma"), (n0 / 2, "considerou apenas uma meia-vida"), (n0 / 2 ** (k + 1), "contou uma meia-vida a mais")],
             f"{k * t} dias = {k} meias-vidas; {BR(n0, 0)}/2^{k} = {BR(rest)} g.", "medio", cd(f"n0={n0}; t={t}; k={k}", "correta=n0/2**((k*t)/t)", "valores=[VALS]"))


def fam_atrito_horizontal(r):
    while True:
        m = r.choice([2, 4, 5, 10]); f = r.choice([20, 30, 40, 50]); mu = r.choice([0.1, 0.2, 0.25, 0.3]); at = mu * m * 10
        if f > at and abs(round((f - at) / m, 2) - (f - at) / m) < 1e-9: break
    a = (f - at) / m
    return D(f"Um bloco de {m} kg está sobre uma superfície horizontal com coeficiente de atrito cinético {BR(mu)}. Uma força horizontal constante de {f} N o puxa. Qual é a aceleração do bloco, em m/s²? (g = 10 m/s²)", round(a, 2), _fm("m/s²"),
             [(round(f / m, 2), "ignorou o atrito"), (round((f + at) / m, 2), "somou a força de atrito à força aplicada"), (round(f - at, 2), "informou a força resultante sem dividir pela massa")],
             f"Atrito = {BR(mu)}·{m}·10 = {BR(at)} N; a = ({f} − {BR(at)})/{m} = {BR(a)} m/s².", "medio", cd(f"m={m}; f={f}; mu={mu}", "correta=round((f-mu*m*10)/m,2)", "valores=[VALS]"))


def fam_indices_endividamento(r):
    pc = r.choice([100, 150, 200, 300]); elp = r.choice([50, 100, 150, 200]); pl = r.choice([200, 250, 300, 400, 500]); at = pc + elp + pl; v = (pc + elp) / at * 100
    while abs((v * 100) % 1 - 0.5) < 1e-6: pl += 50; at = pc + elp + pl; v = (pc + elp) / at * 100
    return D(f"O balanço de uma empresa mostra passivo circulante de R$ {pc} mil, passivo não circulante de R$ {elp} mil e patrimônio líquido de R$ {pl} mil. Qual é o endividamento geral (capital de terceiros sobre o ativo total), em %?", round(v, 2), pct,
             [(round(pc / at * 100, 2), "considerou só o passivo circulante"), (round((pc + elp) / pl * 100, 2), "dividiu pelo patrimônio líquido em vez do ativo total"), (round(pl / at * 100, 2), "informou a participação do capital próprio")],
             f"Ativo total = {pc} + {elp} + {pl} = {at}; ({pc} + {elp})/{at} = {BR(v)}%.", "medio", cd(f"pc={pc}; elp={elp}; pl={pl}", "correta=round((pc+elp)/(pc+elp+pl)*100,2)", "valores=[VALS]"))


def fam_btree_altura(r):
    f = r.choice([10, 20, 50, 100]); h = r.choice([2, 3, 4]); n = f ** h
    return D(f"Um índice em árvore B+ tem fator de ramificação de {f} filhos por nó e indexa {BR(n, 0)} registros. Quantos níveis (acessos a nós) a busca percorre, no mínimo, da raiz até a folha?", h, N,
             [(h + 1, "somou um nível extra"), (h - 1, "subtraiu um nível"), (n // f, "informou o número de nós do último nível em vez do número de níveis")],
             f"log_{f}({BR(n, 0)}) = {h} níveis.", "medio", cd(f"f={f}; n={n}", "import math", "correta=round(math.log(n,f))", "valores=[VALS]"))


def fam_pilha_fila(r):
    while True:
        ops = []; cont = 0; vals = r.sample(range(1, 10), 5); k = 0; p = 0
        for _ in range(7):
            if k < len(vals) and (cont == 0 or r.random() < 0.55): ops.append(("push", vals[k])); k += 1; cont += 1
            else: ops.append(("pop", None)); cont -= 1; p += 1
        if p >= 3 and cont >= 0: break
    pilha = r.choice([True, False]); est = []; ult = None
    for o, v in ops:
        if o == "push": est.append(v)
        else: ult = est.pop() if pilha else est.pop(0)
    est2 = []; ult2 = None
    for o, v in ops:
        if o == "push": est2.append(v)
        else: ult2 = est2.pop(0) if pilha else est2.pop()
    pushes = [v for o, v in ops if o == "push"]
    if len({ult, ult2, pushes[0], pushes[-1]}) < 4: return fam_pilha_fila(r)
    desc = ", ".join(f"inserir {v}" if o == "push" else "remover" for o, v in ops); nome = "pilha (LIFO)" if pilha else "fila (FIFO)"
    return D(f"Uma {nome} começa vazia e recebe as operações, em ordem: {desc}. Qual valor é retornado pela última operação de remoção?", ult, N,
             [(ult2, "aplicou a regra da outra estrutura (FIFO/LIFO trocada)"), (pushes[0], "informou o primeiro valor inserido"), (pushes[-1], "informou o último valor inserido")],
             f"Simulando as operações em uma {nome}, a última remoção retorna {ult}.", "medio", cd(f"ops={ops}; pilha={pilha}", "est=[]; ult=None", "for o,v in ops:", "    if o=='push': est.append(v)", "    else: ult=est.pop() if pilha else est.pop(0)", "correta=ult", "valores=[VALS]"))


def fam_hhi_mercado(r):
    while True:
        a = r.choice([10, 20, 30, 40, 50]); b = r.choice([10, 20, 25, 30]); c = r.choice([10, 15, 20]); d = 100 - a - b - c
        if d <= 0: continue
        h = a * a + b * b + c * c + d * d; mx = max(a, b, c, d)
        if len({h, 100, mx * mx, round(h / 10000, 4)}) == 4: break
    return D(f"Em um mercado, quatro empresas têm participações de {a}%, {b}%, {c}% e {d}%. Qual é o índice de Herfindahl-Hirschman (soma dos quadrados das participações, em pontos percentuais)?", h, N,
             [(100, "somou as participações em vez de somar os quadrados"), (mx * mx, "considerou apenas a maior empresa"), (round(h / 10000, 4), "expressou o índice como fração (dividiu por 10.000) em vez de usar pontos percentuais")],
             f"HHI = {a}² + {b}² + {c}² + {d}² = {h}.", "facil", cd(f"s=[{a},{b},{c},{d}]", "correta=sum(x*x for x in s)", "valores=[VALS]"))


def fam_custo_medio_marginal(r):
    cf = r.choice([100, 200, 300, 500, 1000]); c = r.choice([2, 4, 5, 8, 10]); q = r.choice([10, 20, 25, 50, 100]); ct = cf + c * q; cme = ct / q
    while abs(round(cme, 2) - cme) > 1e-9 or cme in (c, cf / q): q += 5; ct = cf + c * q; cme = ct / q
    return D(f"Uma firma tem custo fixo de R$ {BR(cf, 0)} e custo variável de R$ {c} por unidade. Qual é o custo médio de produzir {q} unidades?", round(cme, 2), RS,
             [(float(c), "informou o custo marginal (variável unitário)"), (round(cf / q, 2), "informou apenas o custo fixo médio"), (float(ct), "informou o custo total em vez do custo médio")],
             f"CT = {BR(cf, 0)} + {c}·{q} = {BR(ct, 0)}; CMe = {BR(ct, 0)}/{q} = R$ {BR(cme)}.", "facil", cd(f"cf={cf}; c={c}; q={q}", "correta=round((cf+c*q)/q,2)", "valores=[VALS]"))


def fam_poder_compra_inflacao(r):
    while True:
        s = r.choice([2000, 2400, 3000, 3500, 4000, 5000]); p = r.choice([4, 5, 8, 10, 12, 20]); v = s / (1 + p / 100)
        if abs((v * 100) % 1 - 0.5) > 1e-6: break
    return D(f"Um trabalhador recebe R$ {BR(s, 0)} por mês, e os preços subiram {p}% no período sem reajuste do salário. Qual é o valor do salário em reais de poder de compra do período anterior?", round(v, 2), RS,
             [(round(s * (1 - p / 100), 2), "descontou a inflação diretamente do salário em vez de dividir pelo fator de preços"), (round(s - p, 2), "subtraiu o percentual como se fosse valor em reais"), (round(s * (1 + p / 100), 2), "multiplicou pelo fator de inflação em vez de dividir")],
             f"Salário real = {BR(s, 0)}/{BR(1 + p / 100, 2)} = R$ {BR(v)}.", "medio", cd(f"s={s}; p={p}", "correta=round(s/(1+p/100),2)", "valores=[VALS]"))


def fam_sprints_backlog(r):
    b = r.randint(45, 150); v = r.choice([8, 10, 12, 15, 20]); n = math.ceil(b / v)
    while b % v == 0: b += 1; n = math.ceil(b / v)
    return D(f"Um time ágil tem backlog de {b} pontos e velocidade média de {v} pontos por sprint. Quantas sprints são necessárias para concluir o backlog?", n, N,
             [(b // v, "arredondou para baixo, deixando pontos sem entregar"), (n + 1, "somou uma sprint de folga"), (b - v, "subtraiu a velocidade do backlog em vez de dividir")],
             f"⌈{b}/{v}⌉ = {n} sprints.", "facil", cd(f"b={b}; v={v}", "import math", "correta=math.ceil(b/v)", "valores=[VALS]"))


def fam_menor_caminho(r):
    while True:
        w = {k: r.randint(1, 9) for k in ("AB", "AC", "BD", "CD", "DE", "BE")}
        cam = {"ABE": w["AB"] + w["BE"], "ABDE": w["AB"] + w["BD"] + w["DE"], "ACDE": w["AC"] + w["CD"] + w["DE"], "ACDBE": w["AC"] + w["CD"] + w["BD"] + w["BE"], "ABDCA": None}
        cam = {k: v for k, v in cam.items() if v is not None}; menor = min(cam.values()); maior = max(cam.values()); tot = sum(w.values())
        viz = {"A": {"B": w["AB"], "C": w["AC"]}, "B": {"A": w["AB"], "D": w["BD"], "E": w["BE"]}, "C": {"A": w["AC"], "D": w["CD"]}, "D": {"B": w["BD"], "C": w["CD"], "E": w["DE"]}}
        atual = "A"; vis = {"A"}; gul = 0
        while atual != "E":
            op = {k: v for k, v in viz[atual].items() if k not in vis}
            if not op: gul = None; break
            k = min(op, key=op.get); gul += op[k]; vis.add(k); atual = k
        if gul is not None and len({menor, maior, tot, gul}) == 4 and list(cam.values()).count(menor) == 1: break
    ar = ", ".join(f"{k[0]}–{k[1]} ({v})" for k, v in w.items())
    return D(f"Em uma rede, os enlaces e seus custos são: {ar}. Qual é o custo do caminho de menor custo entre A e E?", menor, N,
             [(gul, "escolheu sempre o enlace de menor custo a partir do nó atual (estratégia gulosa), sem comparar o caminho completo"), (maior, "informou o custo do caminho mais caro"), (tot, "somou o custo de todos os enlaces")],
             f"Caminhos A→E: " + "; ".join(f"{'-'.join(k)} = {v}" for k, v in cam.items()) + f". Menor = {menor}.", "medio",
             cd(f"w={w}", "cam=[w['AB']+w['BE'], w['AB']+w['BD']+w['DE'], w['AC']+w['CD']+w['DE'], w['AC']+w['CD']+w['BD']+w['BE']]", "correta=min(cam)", "valores=[VALS]"))


def fam_complemento_dois(r):
    n = r.choice([4, 5, 6, 8, 10, 12, 16])
    if r.choice([0, 1]):
        return D(f"Qual é o maior valor inteiro positivo representável em complemento de dois com {n} bits?", 2 ** (n - 1) - 1, N,
                 [(2 ** n - 1, "usou a faixa sem sinal (todos os bits como magnitude)"), (2 ** (n - 1), "esqueceu de subtrair 1 (o zero ocupa uma combinação)"), (2 ** n, "informou a quantidade de combinações, não o maior valor")],
                 f"Faixa: −2^{n - 1} a 2^{n - 1} − 1; maior positivo = {2 ** (n - 1) - 1}.", "facil", cd(f"n={n}", "correta=2**(n-1)-1", "valores=[VALS]"))
    return D(f"Em complemento de dois com {n} bits, qual é o módulo do menor valor (mais negativo) representável?", 2 ** (n - 1), N,
             [(2 ** (n - 1) - 1, "usou o módulo do maior positivo (a faixa é assimétrica)"), (2 ** n - 1, "usou a faixa sem sinal"), (2 ** n, "informou a quantidade de combinações")],
             f"O menor valor é −2^{n - 1}; módulo = {2 ** (n - 1)}.", "medio", cd(f"n={n}", "correta=2**(n-1)", "valores=[VALS]"))


def fam_tamanho_max_arquivo(r):
    b = r.choice([1, 2, 4, 8]); p = b * 1024 // 4; tot = (10 + p) * b
    return D(f"Um sistema de arquivos usa blocos de {b} KiB e ponteiros de 4 bytes. O i-node tem 10 ponteiros diretos e 1 ponteiro indireto simples. Qual é o tamanho máximo de arquivo, em KiB?", tot, _fm("KiB"),
             [(10 * b, "considerou só os ponteiros diretos"), (p * b, "considerou só o bloco indireto, esquecendo os 10 diretos"), ((10 + b * 1024) * b, "usou ponteiros de 1 byte no bloco indireto")],
             f"Ponteiros por bloco = {b}·1024/4 = {p}; blocos = 10 + {p} = {10 + p}; tamanho = {10 + p}·{b} = {tot} KiB.", "dificil", cd(f"b={b}", "p=b*1024//4", "correta=(10+p)*b", "valores=[VALS]"))


FAMILIAS_V9 = {
    "dilatacao_linear": ("fisica", "fisica.Termologia e Termodinâmica", ["enem", "vestibular"], fam_dilatacao_linear),
    "decaimento_meia_vida": ("fisica", "fisica.Física Moderna", ["enem", "vestibular"], fam_decaimento_meia_vida),
    "atrito_horizontal": ("fisica", "fisica.Dinâmica", ["enem", "vestibular"], fam_atrito_horizontal),
    "indices_endividamento": ("contabilidade_geral", "contabilidade_geral.analise_balancos", ["concurso"], fam_indices_endividamento),
    "btree_altura": ("banco_dados", "banco_dados.indices_desempenho", ["concurso"], fam_btree_altura),
    "pilha_fila": ("logica_programacao", "logica_programacao.estruturas_dados", ["concurso"], fam_pilha_fila),
    "hhi_mercado": ("economia", "economia.estruturas_mercado", ["concurso", "vestibular"], fam_hhi_mercado),
    "custo_medio_marginal": ("economia", "economia.teoria_consumidor_firma", ["concurso", "vestibular"], fam_custo_medio_marginal),
    "poder_compra_inflacao": ("educacao_financeira", "educacao_financeira.inflacao_poder_compra", ["enem", "concurso"], fam_poder_compra_inflacao),
    "sprints_backlog": ("gestao_projetos", "gestao_projetos.metodos_ageis", ["concurso"], fam_sprints_backlog),
    "menor_caminho": ("redes", "redes.roteamento_comutacao", ["concurso"], fam_menor_caminho),
    "complemento_dois": ("arquitetura_computadores", "arquitetura_computadores.representacao_numerica", ["concurso"], fam_complemento_dois),
    "tamanho_max_arquivo": ("sistemas_operacionais", "sistemas_operacionais.sistemas_arquivos", ["concurso"], fam_tamanho_max_arquivo),
}
