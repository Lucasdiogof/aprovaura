"""Famílias v6 (lote D, 28/11). Contrato idêntico às anteriores; nao_certificada até revisão independente.
`codigo` recalcula a resposta por caminho independente (conferido em certificar.aplicar)."""
import math
from familias_v2 import BR, N, RS
from familias_v3 import _fm
from familias_v5 import D


def fam_ponto_equilibrio(r):
    p = r.choice([40, 50, 60, 80, 100]); cv = r.choice([15, 20, 25, 30]); cf = r.choice([6000, 9000, 12000, 15000, 20000]); mc = p - cv
    while cf % mc or cf % p or cf % cv or cf % (p + cv): cf += 500
    q = cf // mc; t = r.choice(["q", "r"])
    if t == "q":
        return D(f"Uma empresa vende cada unidade por R$ {BR(p, 0)}, com custo variável unitário de R$ {BR(cv, 0)} e custos fixos mensais de R$ {BR(cf, 0)}. Qual é o ponto de equilíbrio contábil, em unidades por mês?", q, _fm("unidades"),
                 [(cf // p, "dividiu os custos fixos pelo preço, ignorando o custo variável"), (cf // cv, "dividiu os custos fixos pelo custo variável unitário"), (q + 100, "somou uma quantidade arbitrária ao ponto de equilíbrio") if False else (cf // (p + cv), "dividiu os custos fixos pela soma de preço e custo variável")], f"MC = {p} − {cv} = {mc}; PE = {BR(cf, 0)}/{mc} = {q} unidades.", "medio", f"p={p}; cv={cv}; cf={cf}\ncorreta=cf/(p-cv)\nvalores=[VALS]")
    return D(f"Uma empresa vende cada unidade por R$ {BR(p, 0)}, com custo variável unitário de R$ {BR(cv, 0)} e custos fixos mensais de R$ {BR(cf, 0)}. Qual é a receita total no ponto de equilíbrio contábil?", q * p, RS,
             [(cf, "informou os custos fixos como se fossem a receita de equilíbrio"), (q * mc, "informou a margem de contribuição total, em vez da receita"), (q * cv, "informou o custo variável total, em vez da receita")], f"PE = {BR(cf, 0)}/{mc} = {q} un.; receita = {q}·{p} = {BR(q * p, 0)}.", "dificil", f"p={p}; cv={cv}; cf={cf}\ncorreta=cf/(p-cv)*p\nvalores=[VALS]")


def fam_custeio_absorcao(r):
    q = r.choice([1000, 2000, 4000]); mp = r.choice([8, 10, 12]); mod = r.choice([4, 5, 6]); cif_v = r.choice([2, 3]); cf = r.choice([8000, 12000, 20000])
    var = q * (mp + mod + cif_v); absor = var + cf; unit_abs = absor / q; unit_var = var / q
    if r.choice([0, 1]):
        return D(f"Em um mês, uma indústria produziu {BR(q, 0)} unidades. Custos: matéria-prima R$ {mp} por unidade, mão de obra direta R$ {mod} por unidade, custos indiretos variáveis R$ {cif_v} por unidade e custos indiretos fixos de produção R$ {BR(cf, 0)} no mês. Pelo custeio por absorção, qual é o custo unitário do produto?", unit_abs, RS,
                 [(unit_var, "não incluiu os custos indiretos fixos (custeio variável)"), (cf / q, "informou apenas o custo fixo por unidade"), (mp + mod + cif_v + cf, "somou o custo fixo total ao custo variável unitário")], f"Custo total = {BR(var, 0)} + {BR(cf, 0)} = {BR(absor, 0)}; por unidade = {BR(absor, 0)}/{BR(q, 0)} = {BR(unit_abs)}.", "medio", f"q={q}; mp={mp}; mod={mod}; civ={cif_v}; cf={cf}\ncorreta=((mp+mod+civ)*q+cf)/q\nvalores=[VALS]")
    return D(f"Em um mês, uma indústria produziu {BR(q, 0)} unidades. Custos: matéria-prima R$ {mp} por unidade, mão de obra direta R$ {mod} por unidade, custos indiretos variáveis R$ {cif_v} por unidade e custos indiretos fixos de produção R$ {BR(cf, 0)} no mês. Pelo custeio variável, qual é o custo unitário do produto?", unit_var, RS,
             [(unit_abs, "incluiu os custos indiretos fixos (custeio por absorção)"), (mp + mod, "não incluiu os custos indiretos variáveis"), (cf / q, "informou apenas o custo fixo por unidade")], f"Custo variável unitário = {mp} + {mod} + {cif_v} = {BR(unit_var)}.", "medio", f"mp={mp}; mod={mod}; civ={cif_v}\ncorreta=mp+mod+civ\nvalores=[VALS]")


def fam_afo_resultado(r):
    rec = r.choice([800, 1000, 1200, 1500]); dc = r.choice([500, 600, 700, 900]); do = r.choice([100, 150, 200, 300]); t = r.choice(["primario", "nominal"]); jur = r.choice([40, 60, 80])
    if t == "primario":
        v = rec - dc - do
        if v <= 0: rec += 1000; v = rec - dc - do
        return D(f"Em um exercício, um ente público (valores em R$ milhões): receitas não financeiras {rec}, despesas correntes não financeiras {dc} e despesas de capital não financeiras {do}. Qual foi o resultado primário?", v, N,
                 [(rec - dc, "desconsiderou as despesas de capital"), (rec + dc + do, "somou as despesas às receitas"), (v - jur if False else rec - do, "desconsiderou as despesas correntes")], f"Resultado primário = receitas não financeiras − despesas não financeiras = {rec} − ({dc} + {do}) = {v}.", "medio", f"rec={rec}; dc={dc}; do={do}\ncorreta=rec-(dc+do)\nvalores=[VALS]")
    prim = rec - dc - do
    if prim <= 0: rec += 1000; prim = rec - dc - do
    nom = prim - jur
    return D(f"Em um exercício, um ente público (valores em R$ milhões): receitas não financeiras {rec}, despesas não financeiras {dc + do} e juros nominais da dívida de {jur}. Qual foi o resultado nominal (superávit positivo, déficit negativo)?", nom, N,
             [(prim, "informou o resultado primário, sem descontar os juros"), (prim + jur, "somou os juros em vez de subtraí-los"), (jur, "informou apenas os juros")], f"Primário = {rec} − {dc + do} = {prim}; nominal = {prim} − {jur} = {nom}.", "dificil", f"rec={rec}; desp={dc + do}; jur={jur}\ncorreta=(rec-desp)-jur\nvalores=[VALS]")


def fam_credito_rotativo(r):
    S = r.choice([1000, 2000, 3000, 5000]); i = r.choice([5, 8, 10, 12]); n = r.choice([2, 3]); t = r.choice(["comp", "dif"])
    mc = S * (1 + i / 100) ** n; ms = S * (1 + i / 100 * n)
    if t == "comp":
        return D(f"Uma dívida de R$ {BR(S, 0)} no cartão de crédito rotativo é paga só após {n} meses, com juros compostos de {i}% ao mês. Qual é o valor a pagar?", round(mc, 2), RS,
                 [(round(ms, 2), "aplicou juros simples em vez de compostos"), (round(S * (1 + i / 100), 2), "considerou apenas um mês de juros"), (round(S * i / 100 * n, 2), "informou apenas os juros simples, sem o principal")], f"M = {BR(S, 0)}·(1 + {BR(i / 100, 2)})^{n} = {BR(mc)}.", "medio", f"S={S}; i={i}; n={n}\ncorreta=round(S*(1+i/100)**n,2)\nvalores=[VALS]")
    return D(f"Uma dívida de R$ {BR(S, 0)} no cartão de crédito rotativo é paga só após {n} meses, com juros compostos de {i}% ao mês. Quanto o consumidor pagou de juros?", round(mc - S, 2), RS,
             [(round(ms - S, 2), "calculou os juros pelo regime simples"), (round(mc, 2), "informou o montante, sem descontar o principal"), (round(S * i / 100, 2), "considerou apenas um mês de juros")], f"Juros = {BR(S, 0)}·(1 + {BR(i / 100, 2)})^{n} − {BR(S, 0)} = {BR(mc - S)}.", "medio", f"S={S}; i={i}; n={n}\ncorreta=round(S*(1+i/100)**n-S,2)\nvalores=[VALS]")


def fam_poupanca_meta(r):
    PMT = r.choice([200, 300, 500, 800]); m = r.choice([6, 10, 12, 18, 24]); V = PMT * m
    t = r.choice(["total", "tempo"])
    if t == "total":
        return D(f"Uma pessoa guarda R$ {BR(PMT, 0)} por mês, sem rendimento, durante {m} meses. Quanto terá ao final?", V, RS,
                 [(PMT + m, "somou o valor mensal ao número de meses"), (PMT * (m - 1), "contou um depósito a menos"), (PMT * (m + 1), "contou um depósito a mais")], f"{BR(PMT, 0)}·{m} = {BR(V, 0)}.", "facil", f"PMT={PMT}; m={m}\ncorreta=PMT*m\nvalores=[VALS]")
    return D(f"Para juntar R$ {BR(V, 0)}, sem rendimento, guardando R$ {BR(PMT, 0)} por mês, quantos meses são necessários?", m, _fm("meses"),
             [(V // PMT + 1, "contou um mês a mais"), (V // PMT - 1, "contou um mês a menos"), (V // (PMT * 2), "dividiu pelo dobro do valor mensal")], f"{BR(V, 0)}/{BR(PMT, 0)} = {m} meses.", "facil", f"PMT={PMT}; V={V}\ncorreta=V//PMT\nvalores=[VALS]")


def fam_sql_join(r):
    A = r.randint(3, 8); B = r.randint(2, 6); k = r.randint(1, min(A, B)); t = r.choice(["inner", "left", "cross"])
    pre = f"A tabela CLIENTE tem {A} linhas e a tabela PEDIDO tem {B} linhas; exatamente {k} clientes têm um único pedido cada (cada pedido pertence a um cliente) e os demais clientes não têm pedido. "
    if t == "inner":
        return D(pre + "Quantas linhas retorna CLIENTE INNER JOIN PEDIDO?" if False else pre + f"Os outros {B - k} pedidos pertencem a clientes que também estão na tabela. Quantas linhas retorna CLIENTE INNER JOIN PEDIDO (pela chave do cliente)?" if False else
                 f"A tabela CLIENTE tem {A} linhas e a tabela PEDIDO tem {B} linhas. Cada pedido pertence a exatamente um cliente, e cada cliente tem no máximo um pedido. Quantas linhas retorna CLIENTE INNER JOIN PEDIDO pela chave do cliente?", B, N,
                 [(A, "contou todas as linhas de CLIENTE"), (A * B, "supôs produto cartesiano"), (A + B, "somou as linhas das duas tabelas")], f"O INNER JOIN retorna uma linha por pedido (cada um casa com um cliente): {B}.", "medio", f"B={B}\ncorreta=B\nvalores=[VALS]") if A >= B else D(
                 f"A tabela CLIENTE tem {B} linhas e a tabela PEDIDO tem {A} linhas. Cada pedido pertence a exatamente um cliente, e cada cliente tem no máximo um pedido. Quantas linhas retorna CLIENTE INNER JOIN PEDIDO pela chave do cliente?", A, N,
                 [(B, "contou todas as linhas de CLIENTE"), (A * B, "supôs produto cartesiano"), (A + B, "somou as linhas das duas tabelas")], f"O INNER JOIN retorna uma linha por pedido (cada um casa com um cliente): {A}.", "medio", f"A={A}\ncorreta=A\nvalores=[VALS]")
    if t == "left":
        n, p = B + 2, B  # n clientes, p pedidos
        return D(f"A tabela CLIENTE tem {n} linhas e a tabela PEDIDO tem {p} linhas. Cada pedido pertence a exatamente um cliente, e cada cliente tem no máximo um pedido. Quantas linhas retorna CLIENTE LEFT JOIN PEDIDO pela chave do cliente?", n, N,
                 [(p, "contou só as linhas que casam (INNER JOIN)"), (n * p, "supôs produto cartesiano"), (n + p, "somou as linhas das duas tabelas")], f"LEFT JOIN mantém todas as linhas de CLIENTE: {n}.", "medio", f"n={n}\ncorreta=n\nvalores=[VALS]")
    return D(f"A tabela CLIENTE tem {A} linhas e a tabela PEDIDO tem {B} linhas. Quantas linhas retorna o produto cartesiano CLIENTE CROSS JOIN PEDIDO?", A * B, N,
             [(A + B, "somou as linhas das duas tabelas"), (max(A, B), "informou o número de linhas da maior tabela"), (min(A, B), "informou o número de linhas da menor tabela")], f"{A}·{B} = {A * B}.", "facil", f"A={A}; B={B}\ncorreta=A*B\nvalores=[VALS]")


def fam_escalonamento(r):
    t = r.choice([[(4, 0), (3, 1), (2, 2)], [(5, 0), (2, 1), (3, 2)], [(3, 0), (4, 1), (2, 2)], [(6, 0), (2, 1), (4, 2)]]); b = r.choice(["espera", "retorno"])
    # FCFS com chegada 0..2; processos P1..P3 com burst e chegada
    cur = 0; esp = []; ret = []
    for (bst, ch) in t:
        ini = max(cur, ch); esp.append(ini - ch); cur = ini + bst; ret.append(cur - ch)
    tabela = "; ".join(f"P{i + 1} (chegada {ch}, duração {bst})" for i, (bst, ch) in enumerate(t))
    if b == "espera":
        v = sum(esp) / 3
        return D(f"Três processos chegam a uma CPU com escalonamento FCFS (primeiro a chegar, primeiro a ser atendido): {tabela}. Qual é o tempo médio de espera?", round(v, 2), lambda x: BR(x, 2),
                 [(round(sum(ret) / 3, 2), "calculou o tempo médio de retorno em vez do de espera"), (round(sum(bst for bst, _ in t) / 3, 2), "calculou a duração média dos processos"), (round(sum(esp) / 2, 2), "dividiu a soma das esperas por 2 em vez de 3")], f"Esperas: {esp}; média = {sum(esp)}/3 = {BR(v, 2)}.", "dificil", f"t={t}\ncur=0; e=[]\nfor b,c in t:\n    i=max(cur,c); e.append(i-c); cur=i+b\ncorreta=round(sum(e)/3,2)\nvalores=[VALS]")
    v = sum(ret) / 3
    return D(f"Três processos chegam a uma CPU com escalonamento FCFS (primeiro a chegar, primeiro a ser atendido): {tabela}. Qual é o tempo médio de retorno (turnaround)?", round(v, 2), lambda x: BR(x, 2),
             [(round(sum(esp) / 3, 2), "calculou o tempo médio de espera em vez do de retorno"), (round(sum(bst for bst, _ in t) / 3, 2), "calculou a duração média dos processos"), (round(sum(ret) / 2, 2), "dividiu a soma dos retornos por 2 em vez de 3")], f"Retornos: {ret}; média = {sum(ret)}/3 = {BR(v, 2)}.", "dificil", f"t={t}\ncur=0; e=[]\nfor b,c in t:\n    i=max(cur,c); cur=i+b; e.append(cur-c)\ncorreta=round(sum(e)/3,2)\nvalores=[VALS]")


def fam_cronograma_cpm(r):
    a, b, c, d = r.randint(2, 6), r.randint(3, 8), r.randint(2, 7), r.randint(3, 9)
    if b + 0 == c + d: d += 1
    c1 = a + b; c2 = a + c + d; v = max(c1, c2)
    return D(f"Um projeto tem as atividades A ({a} dias), B ({b} dias), C ({c} dias) e D ({d} dias). B depende de A; C depende de A; D depende de C. Qual é a duração mínima do projeto, em dias?", v, _fm("dias"),
             [(a + b + c + d, "somou todas as durações, ignorando o paralelismo entre B e C"), (min(c1, c2), "considerou o caminho mais curto em vez do mais longo"), (a + max(b, c) + d, "somou D ao caminho de B ou C independentemente das dependências")], f"Caminho A→B = {c1}; A→C→D = {c2}; duração = {v} dias (caminho crítico).", "medio", f"a={a}; b={b}; c={c}; d={d}\ncorreta=max(a+b,a+c+d)\nvalores=[VALS]")


def fam_valor_agregado(r):
    BAC = r.choice([100, 200, 400, 500]) * 1000; pl = r.choice([40, 50, 60]); real = r.choice([30, 40, 50, 60]); ac = int(BAC * r.choice([0.3, 0.4, 0.5, 0.6]))
    PV = BAC * pl // 100; EV = BAC * real // 100; t = r.choice(["IDP", "IDC"])
    if t == "IDP":
        return D(f"Um projeto com orçamento total (BAC) de R$ {BR(BAC, 0)} deveria estar {pl}% concluído, mas está {real}% concluído. Qual é o índice de desempenho de prazo (IDP = EV/PV)?", round(EV / PV, 2), lambda x: BR(x, 2),
                 [(round(PV / EV, 2), "inverteu a razão (PV/EV)"), (round(real / 100, 2), "informou apenas o percentual concluído"), (round(EV - PV, 2) if False else round(real - pl, 2), "subtraiu os percentuais em vez de dividir")], f"EV = {real}%·BAC = {BR(EV, 0)}; PV = {BR(PV, 0)}; IDP = {BR(EV / PV, 2)}.", "medio", f"BAC={BAC}; pl={pl}; real={real}\ncorreta=round((BAC*real/100)/(BAC*pl/100),2)\nvalores=[VALS]")
    return D(f"Um projeto com orçamento total (BAC) de R$ {BR(BAC, 0)} está {real}% concluído, e o custo real incorrido (AC) até agora é de R$ {BR(ac, 0)}. Qual é o índice de desempenho de custo (IDC = EV/AC)?", round(EV / ac, 2), lambda x: BR(x, 2),
             [(round(ac / EV, 2), "inverteu a razão (AC/EV)"), (round(real / 100, 2), "informou apenas o percentual concluído"), (round((EV - ac) / 1000, 2), "informou a variação de custo em milhares, em vez da razão")], f"EV = {real}%·{BR(BAC, 0)} = {BR(EV, 0)}; IDC = {BR(EV, 0)}/{BR(ac, 0)} = {BR(EV / ac, 2)}.", "medio", f"BAC={BAC}; real={real}; ac={ac}\ncorreta=round((BAC*real/100)/ac,2)\nvalores=[VALS]")


def fam_mitose_meiose(r):
    n = r.choice([1, 2, 3, 4, 5]); t = r.choice(["mitose", "meiose", "cromossomos"])
    if t == "mitose":
        return D(f"Uma célula sofre {n} divisões mitóticas sucessivas. Quantas células-filhas existem ao final?", 2 ** n, N,
                 [(2 * n, "multiplicou o número de divisões por 2 em vez de elevar 2 à potência"), (n ** 2, "elevou o número de divisões ao quadrado"), (2 ** (n - 1), "contou uma divisão a menos")], f"2^{n} = {2 ** n}.", "facil", f"n={n}\ncorreta=2**n\nvalores=[VALS]")
    if t == "meiose":
        c = r.choice([2, 3, 5, 8, 10])
        return D(f"Quantos gametas são produzidos, ao todo, por {c} células germinativas masculinas que completam a meiose (espermatogênese)?", 4 * c, N,
                 [(2 * c, "considerou 2 gametas por célula (apenas a meiose I)"), (c, "considerou 1 gameta por célula"), (c * c, "elevou o número de células ao quadrado")], f"Cada célula produz 4 espermatozoides: 4·{c} = {4 * c}.", "facil", f"c={c}\ncorreta=4*c\nvalores=[VALS]")
    k = r.choice([8, 12, 16, 20, 23, 46])
    return D(f"Uma célula somática tem {2 * k} cromossomos. Quantos cromossomos tem cada gameta formado por meiose?", k, N,
             [(2 * k, "manteve o número da célula somática"), (k // 2 if k % 2 == 0 else k + 1, "dividiu o número haploide por 2 novamente"), (4 * k, "dobrou o número da célula somática")], f"Meiose reduz à metade: {2 * k}/2 = {k}.", "facil", f"k={k}\ncorreta=(2*k)//2\nvalores=[VALS]")


def fam_gravitacao(r):
    g0 = 10; t = r.choice(["peso", "dist"]); k = r.choice([2, 4, 5]) if t == "peso" else r.choice([2, 3, 4]); m = r.choice([50, 60, 70, 80])
    if t == "peso":
        return D(f"Um astronauta de {m} kg está em um planeta onde a aceleração da gravidade é {BR(g0 / k, 2)} m/s² (na Terra, g = 10 m/s²). Qual é o seu peso nesse planeta, em newtons?", round(m * g0 / k, 2), _fm("N"),
                 [(m, "informou a massa em vez do peso"), (m * g0, "usou a gravidade da Terra (10 m/s²)"), (round(m / (g0 / k), 2), "dividiu a massa pela gravidade em vez de multiplicar")], f"P = m·g = {m}·{BR(g0 / k, 2)} = {BR(m * g0 / k, 2)} N.", "facil", f"m={m}; g={g0}/{k}\ncorreta=round(m*g,2)\nvalores=[VALS]")
    return D(f"A força gravitacional entre dois corpos vale F quando a distância entre seus centros é d. Se a distância passa a ser {k}d, a força passa a ser F dividida por quanto?", k * k, N,
             [(k, "supôs que a força varia inversamente com a distância (não com o quadrado)"), (k ** 3, "usou o cubo da distância"), (2 * k, "multiplicou o fator por 2")], f"F ∝ 1/d²: ({k}d)² = {k * k}d² → F/{k * k}.", "medio", f"k={k}\ncorreta=k**2\nvalores=[VALS]")


def fam_magnetismo(r):
    t = r.choice(["forca", "campo"]); B = r.choice([0.1, 0.2, 0.5, 2.0]); q = r.choice([2, 4, 5]); v = r.choice([10, 20, 100]); i = r.choice([2, 5, 10]); L = r.choice([0.2, 0.5, 2.0])
    if t == "forca":
        F = B * i * L
        return D(f"Um fio retilíneo de {BR(L, 1)} m, percorrido por corrente de {i} A, está perpendicular a um campo magnético uniforme de {BR(B, 1)} T. Qual é a intensidade da força magnética sobre o fio, em newtons?", round(F, 3), lambda x: BR(x, 2) + " N",
                 [(round(B * i, 3), "esqueceu de multiplicar pelo comprimento do fio"), (round(i * L, 3), "esqueceu de multiplicar pelo campo magnético"), (round(B * L, 3), "esqueceu de multiplicar pela corrente")], f"F = B·i·L = {BR(B, 1)}·{i}·{BR(L, 1)} = {BR(F, 2)} N.", "medio", f"B={B}; i={i}; L={L}\ncorreta=round(B*i*L,3)\nvalores=[VALS]")
    F = q * 1e-6 * v * B
    return D(f"Uma carga de {q} μC move-se a {v} m/s perpendicularmente a um campo magnético de {BR(B, 1)} T. Qual é a intensidade da força magnética, em micronewtons (μN)?", round(q * v * B, 2), lambda x: BR(x, 2) + " μN",
             [(round(q * B, 2), "esqueceu de multiplicar pela velocidade"), (round(q * v, 2), "esqueceu de multiplicar pelo campo"), (round(v * B, 2), "esqueceu de multiplicar pela carga")], f"F = q·v·B = {q}·{v}·{BR(B, 1)} = {BR(q * v * B, 2)} μN.", "medio", f"q={q}; v={v}; B={B}\ncorreta=round(q*v*B,2)\nvalores=[VALS]")


def fam_carga_ligacoes(r):
    # nome, fórmula, ligações simples, átomos, elétrons de valência totais, elétrons de valência do átomo central, descrição
    el = r.choice([("água", "H₂O", 2, 3, 8, 6, "duas ligações simples O–H"), ("amônia", "NH₃", 3, 4, 8, 5, "três ligações simples N–H"), ("propano", "C₃H₈", 10, 11, 20, 4, "oito ligações C–H e duas C–C"),
                   ("etano", "C₂H₆", 7, 8, 14, 4, "seis ligações C–H e uma C–C"), ("cloreto de hidrogênio", "HCl", 1, 2, 8, 7, "uma ligação simples H–Cl")])
    nome, f, k, at, vt, vc, desc = el; nh = {"H₂O": 2, "NH₃": 3, "C₃H₈": 8, "C₂H₆": 6, "HCl": 1}[f]
    cand = [(at, "contou os átomos da molécula em vez das ligações"), (2 * k, "contou os elétrons compartilhados (2 por ligação) em vez das ligações"), (vt, "informou o total de elétrons de valência da molécula"), (vt // 2, "contou os pares de elétrons da molécula, incluindo os não ligantes"), (nh, "contou apenas as ligações com hidrogênio")]
    dis = []; usados = {k}
    for v, e in cand:
        if v not in usados: dis.append((v, e)); usados.add(v)
    dis = dis[:3]
    return D(f"Quantas ligações covalentes simples existem em uma molécula de {nome} ({f})?", k, N, dis, f"{f} tem {desc}: {k} {'ligação' if k == 1 else 'ligações'}.", "facil", f"k={k}\ncorreta=k\nvalores=[VALS]")


def fam_matematica_fracoes(r):
    a, b = r.choice([(1, 2), (1, 3), (2, 3), (3, 4), (1, 4), (2, 5), (3, 5)]); c, d = r.choice([(1, 3), (1, 4), (2, 7), (1, 6), (3, 8), (1, 5)])
    while a / b == c / d: c, d = r.choice([(1, 3), (1, 4), (2, 7), (1, 6), (3, 8), (1, 5)])
    if r.choice([0, 1]):
        num = a * d + c * b; den = b * d; g = math.gcd(num, den); num //= g; den //= g
        return D(f"Qual é o resultado de {a}/{b} + {c}/{d}? (Dê o resultado em formato decimal, com 3 casas.)", round(num / den, 3), lambda x: BR(x, 3),
                 [(round((a + c) / (b + d), 3), "somou numeradores e denominadores separadamente"), (round(a / b * c / d, 3), "multiplicou as frações em vez de somar"), (round(a / b - c / d, 3) if a / b != c / d else 0.5, "subtraiu as frações em vez de somar")], f"{a}/{b} + {c}/{d} = {a * d + c * b}/{b * d}" + (f" = {num}/{den}" if den != b * d else "") + f" ≈ {BR(num / den, 3)}.", "medio", f"from fractions import Fraction as F\ncorreta=round(float(F({a},{b})+F({c},{d})),3)\nvalores=[VALS]")
    v = r.choice([60, 80, 120, 240]); f1 = a / b
    return D(f"Uma pessoa gastou {a}/{b} de R$ {BR(v, 0)}. Quanto sobrou?", round(v * (1 - f1), 2), RS,
             [(round(v * f1, 2), "informou o valor gasto, não o que sobrou"), (round(v - a, 2), "subtraiu o numerador do valor total"), (round(v / b, 2), "dividiu o valor total pelo denominador")], f"Gastou {BR(v * f1, 2)}; sobrou {BR(v, 0)} − {BR(v * f1, 2)} = {BR(v * (1 - f1), 2)}.", "medio", f"v={v}; a={a}; b={b}\ncorreta=round(v*(1-a/b),2)\nvalores=[VALS]")


def fam_potenciacao(r):
    a = r.choice([2, 3, 5]); m, n = r.choice([(2, 3), (3, 2), (4, 2), (3, 3), (5, 1), (6, 2)]); t = r.choice(["prod", "pot", "quo"])
    if t == "prod":
        return D(f"Qual é o valor de {a}^{m} · {a}^{n}?", a ** (m + n), N, [(a ** (m * n), "multiplicou os expoentes em vez de somá-los"), ((a * a) ** (m + n), "multiplicou as bases e somou os expoentes"), (a ** m + a ** n, "somou as potências em vez de multiplicá-las")], f"{a}^{m} · {a}^{n} = {a}^{m + n} = {a ** (m + n)}.", "facil", f"a={a}; m={m}; n={n}\ncorreta=a**m*a**n\nvalores=[VALS]")
    if t == "pot":
        return D(f"Qual é o valor de ({a}^{m})^{n}?", a ** (m * n), N, [(a ** (m + n), "somou os expoentes em vez de multiplicá-los"), (a ** (m ** n), "elevou o expoente m a n"), (a * m * n, "multiplicou a base pelos expoentes")], f"({a}^{m})^{n} = {a}^{m * n} = {a ** (m * n)}.", "medio", f"a={a}; m={m}; n={n}\ncorreta=(a**m)**n\nvalores=[VALS]")
    M = m + n
    return D(f"Qual é o valor de {a}^{M} ÷ {a}^{n}?", a ** m, N, [(a ** (m + 1), "errou por uma unidade a mais ao subtrair os expoentes"), (a ** (m - 1), "errou por uma unidade a menos ao subtrair os expoentes"), (a ** M - a ** n, "subtraiu as potências em vez de dividi-las")], f"{a}^{M} ÷ {a}^{n} = {a}^{m} = {a ** m}.", "medio", f"a={a}; M={M}; n={n}\ncorreta=a**M//a**n\nvalores=[VALS]")


FAMILIAS_V6 = {
    "ponto_equilibrio": ("contabilidade_custos", "contabilidade_custos.ponto_equilibrio", ["concurso"], fam_ponto_equilibrio),
    "custeio_absorcao": ("contabilidade_custos", "contabilidade_custos.custeio_absorcao_variavel", ["concurso"], fam_custeio_absorcao),
    "afo_resultado": ("afo", "afo.lrf", ["concurso"], fam_afo_resultado),
    "credito_rotativo": ("educacao_financeira", "educacao_financeira.credito_juros", ["concurso", "enem"], fam_credito_rotativo),
    "poupanca_meta": ("educacao_financeira", "educacao_financeira.poupanca_investimentos", ["concurso", "enem"], fam_poupanca_meta),
    "sql_join": ("banco_dados", "banco_dados.sql_basico", ["concurso"], fam_sql_join),
    "escalonamento_fcfs": ("sistemas_operacionais", "sistemas_operacionais.escalonamento_memoria", ["concurso"], fam_escalonamento),
    "cronograma_cpm": ("gestao_projetos", "gestao_projetos.escopo_prazo_custo", ["concurso"], fam_cronograma_cpm),
    "valor_agregado": ("gestao_projetos", "gestao_projetos.escopo_prazo_custo", ["concurso"], fam_valor_agregado),
    "mitose_meiose": ("biologia", "biologia.Ciclo celular, mitose e meiose", ["enem", "vestibular"], fam_mitose_meiose),
    "gravitacao": ("fisica", "fisica.Gravitação", ["enem", "vestibular"], fam_gravitacao),
    "magnetismo": ("fisica", "fisica.Magnetismo e Eletromagnetismo", ["vestibular"], fam_magnetismo),
    "ligacoes_covalentes": ("quimica", "quimica.Ligações e Estrutura", ["enem", "vestibular"], fam_carga_ligacoes),
    "fracoes": ("matematica", "matematica.Frações", ["enem", "concurso"], fam_matematica_fracoes),
    "potenciacao": ("matematica", "matematica.Potenciação e radiciação", ["enem", "vestibular", "concurso"], fam_potenciacao),
}
