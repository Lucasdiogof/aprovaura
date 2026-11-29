"""Famílias v8 (ciclo 29/11): tópicos sem cobertura e abordagens novas. Contrato idêntico às anteriores; nao_certificada até revisão cega.
`codigo` recalcula a resposta por caminho independente."""
import math
from familias_v2 import BR, N, RS
from familias_v3 import _fm
from familias_v5 import D
from familias_v7 import cd, pct

NOBRES = [(2, 1), (10, 2), (18, 3), (36, 4)]


def _per_val(z):
    per = next(p for n, p in NOBRES if z <= n) if z <= 36 else 5
    ant = [n for n, p in NOBRES if p < per][-1] if per > 1 else 0
    val = z - ant - (10 if z >= 31 else 0)
    return per, val


def fam_tabela_periodica_grupo(r):
    z = r.choice(list(range(5, 11)) + list(range(13, 19)) + list(range(31, 37))); per, val = _per_val(z); grupo = val + 10
    if r.choice([0, 1]):
        return D(f"Um átomo neutro de um elemento representativo do bloco p tem {z} elétrons. Em qual grupo (numeração de 1 a 18) da Tabela Periódica ele se encontra?", grupo, N,
                 [(val, "contou só os elétrons de valência, sem somar 10 pela numeração IUPAC"), (per, "informou o período em vez do grupo"), (z - val, "informou o número de elétrons das camadas internas")],
                 f"Valência = {val} (camada {per}); grupo = {val} + 10 = {grupo}.", "medio", cd(f"z={z}", "ant=[0,2,10,18][ (z>2)+(z>10)+(z>18) ] if z<=18 else 18", "val=z-ant-(10 if z>=31 else 0)", "correta=val+10", "valores=[VALS]"))
    return D(f"Um átomo neutro de um elemento representativo do bloco p tem {z} elétrons. Em qual período da Tabela Periódica ele se encontra?", per, N,
             [(val, "informou os elétrons de valência em vez do período"), (grupo, "informou o grupo em vez do período"), (z, "informou o número atômico")],
             f"Última camada ocupada: n = {per}; período {per}.", "facil", cd(f"z={z}", "correta=1 if z<=2 else 2 if z<=10 else 3 if z<=18 else 4", "valores=[VALS]"))


def fam_cadeia_energia(r):
    e = r.randrange(5000, 300001, 5000); n = r.choice([2, 3, 4]); nome = {2: "consumidor primário", 3: "consumidor secundário", 4: "consumidor terciário"}[n]
    chega = e * 0.1 ** (n - 1)
    if r.choice([0, 1]):
        return D(f"Em uma cadeia alimentar, os produtores fixam {BR(e, 0)} kJ de energia. Considerando que apenas 10% da energia passa de um nível trófico ao seguinte, quanta energia chega ao {nome}, em kJ?", round(chega, 2), _fm("kJ"),
                 [(round(e * 0.1, 2), "aplicou a transferência de 10% apenas uma vez"), (round(e * 0.1 ** n, 2), "contou um nível trófico a mais"), (round(e * 0.1 ** (n - 2), 2), "contou um nível trófico a menos")],
                 f"{BR(e, 0)}·0,1^{n - 1} = {N(round(chega, 2))} kJ.", "medio", cd(f"e={e}; n={n}", "correta=round(e*0.1**(n-1),2)", "valores=[VALS]"))
    return D(f"Em uma cadeia alimentar, os produtores fixam {BR(e, 0)} kJ de energia. Se apenas 10% da energia passa de um nível ao seguinte, quanta energia, em kJ, foi perdida até chegar ao {nome}?", round(e - chega, 2), _fm("kJ"),
             [(round(chega, 2), "informou a energia que chega ao nível, não a perdida"), (round(e * 0.9, 2), "considerou a perda de apenas um nível trófico"), (round(e - e * 0.1 ** n, 2), "contou um nível trófico a mais")],
             f"Chega {N(round(chega, 2))} kJ; perdida = {BR(e, 0)} − {N(round(chega, 2))} = {N(round(e - chega, 2))} kJ.", "medio", cd(f"e={e}; n={n}", "correta=round(e-e*0.1**(n-1),2)", "valores=[VALS]"))


def fam_rendimento_reacao(r):
    while True:
        m = r.choice([100, 200, 300, 500, 1000]); p = r.choice([50, 60, 75, 80, 90]); rd = r.choice([50, 60, 75, 80, 90]); x = m * p * rd * 56 / 1e6
        if abs(round(x, 2) - x) < 1e-9: break
    return D(f"O calcário contém {p}% de CaCO₃ (massa molar 100 g/mol). Aquecendo {BR(m, 0)} g desse calcário, ocorre CaCO₃ → CaO + CO₂ com rendimento de {rd}%. Qual é a massa de CaO obtida, em gramas? (massa molar do CaO = 56 g/mol)", round(x, 2), _fm("g"),
             [(round(m * 0.56 * rd / 100, 2), "ignorou a pureza do calcário"), (round(m * p / 100 * 0.56, 2), "ignorou o rendimento da reação"), (round(m * p / 100 * rd / 100, 2), "não converteu a massa de CaCO₃ em massa de CaO")],
             f"CaCO₃ puro = {BR(m * p / 100)} g; teórico de CaO = {BR(m * p / 100 * 0.56)} g; real = {BR(x)} g.", "dificil", cd(f"m={m}; p={p}; rd={rd}", "correta=round(m*(p/100)*(56/100)*(rd/100),2)", "valores=[VALS]"))


def fam_cache_amat(r):
    while True:
        h = r.choice([1, 1.5, 2, 3]); mr = r.choice([1, 2, 3, 4, 5, 8, 10]); pen = r.choice([40, 50, 60, 80, 100, 120]); x = h + mr / 100 * pen
        if abs(round((h + pen) * mr / 100, 2) - x) > 1e-9: break
    return D(f"Uma cache tem tempo de acerto de {BR(h)} ns, taxa de falhas de {mr}% e penalidade de falha de {pen} ns. Qual é o tempo médio de acesso à memória, em ns?", round(x, 2), _fm("ns"),
             [(round(mr / 100 * pen, 2), "omitiu o tempo de acerto"), (float(h + pen), "ignorou a taxa de falhas"), (round((h + pen) * mr / 100, 2), "aplicou a taxa de falhas também ao tempo de acerto")],
             f"TMA = {BR(h)} + {BR(mr / 100)}·{pen} = {BR(x)} ns.", "medio", cd(f"h={h}; mr={mr}; pen={pen}", "correta=round(h+mr/100*pen,2)", "valores=[VALS]"))


def fam_enderecamento_memoria(r):
    if r.choice([0, 1]):
        n = r.randint(12, 20)
        return D(f"Um processador usa barramento de endereços de {n} bits e cada endereço referencia 1 byte. Qual é a capacidade máxima de memória endereçável, em KiB? (1 KiB = 1.024 bytes)", 2 ** (n - 10), N,
                 [(2 ** (n - 9), "contou um bit a mais (dobro)"), (2 ** (n - 11), "contou um bit a menos (metade)"), (round(2 ** n / 1000, 3), "converteu bytes em KiB dividindo por 1.000")],
                 f"2^{n} bytes = 2^{n - 10} KiB = {2 ** (n - 10)} KiB.", "medio", cd(f"n={n}", "correta=2**n//1024", "valores=[VALS]"))
    k = r.choice([4, 8, 16, 32, 64, 128, 256]); n = int(math.log2(k * 1024))
    return D(f"Quantos bits de endereço são necessários para endereçar uma memória de {k} KiB, com 1 byte por endereço? (1 KiB = 1.024 bytes)", n, N,
             [(k, "informou a capacidade em KiB como se fosse o número de bits"), (int(math.log2(k)), "esqueceu os 10 bits do fator 1.024"), (k * 1024, "informou o número de endereços, não de bits")],
             f"{k}·1.024 = 2^{n} endereços; {n} bits.", "medio", cd(f"k={k}", "import math", "correta=int(math.log2(k*1024))", "valores=[VALS]"))


def fam_paginacao(r):
    t = r.choice([4, 8, 16]); pg = r.randint(3, 12); p = pg * t - r.randint(1, t - 1)
    n = math.ceil(p / t); frag = n * t - p
    if r.choice([0, 1]):
        return D(f"Um processo ocupa {p} KiB e o sistema usa páginas de {t} KiB. Quantas páginas são necessárias?", n, N,
                 [(p // t, "arredondou para baixo, esquecendo a última página parcial"), (n + 1, "somou uma página extra"), (frag, "informou a fragmentação interna em vez do número de páginas")],
                 f"⌈{p}/{t}⌉ = {n} páginas.", "facil", cd(f"p={p}; t={t}", "import math", "correta=math.ceil(p/t)", "valores=[VALS]"))
    return D(f"Um processo ocupa {p} KiB e o sistema usa páginas de {t} KiB. Qual é a fragmentação interna, em KiB?", frag, _fm("KiB"),
             [(p % t, "informou a parte usada da última página, não o espaço desperdiçado"), (n, "informou o número de páginas"), (t, "informou o tamanho da página")],
             f"{n} páginas · {t} = {n * t} KiB alocados; desperdício = {n * t} − {p} = {frag} KiB.", "medio", cd(f"p={p}; t={t}", "import math", "correta=math.ceil(p/t)*t-p", "valores=[VALS]"))


def _rr(bursts, q):
    rest = list(bursts); t = 0; fim = [0] * len(bursts); fila = list(range(len(bursts)))
    while fila:
        i = fila.pop(0); x = min(q, rest[i]); t += x; rest[i] -= x
        if rest[i]: fila.append(i)
        else: fim[i] = t
    return fim


def fam_round_robin(r):
    while True:
        b = [r.choice([3, 4, 5, 6, 7, 8, 9]) for _ in range(3)]; q = r.choice([2, 3, 4]); fim = _rr(b, q)
        if len({fim[0], sum(b), b[0], fim[0] - b[0]}) == 4 and fim[0] != b[0]: break
    return D(f"Três processos chegam juntos ao tempo 0, na ordem P1, P2, P3, com tempos de CPU de {b[0]}, {b[1]} e {b[2]} ms. O escalonador Round Robin usa quantum de {q} ms. Em que instante, em ms, o processo P1 termina?", fim[0], N,
             [(b[0], "informou apenas o tempo de CPU de P1, ignorando a espera pelos outros"), (sum(b), "informou o tempo total de todos os processos"), (fim[0] - b[0], "informou o tempo de espera, não o instante de término")],
             f"Simulando o rodízio com quantum {q}: P1 termina em {fim[0]} ms.", "dificil", cd(f"b={b}; q={q}", "rest=list(b); t=0; fim=[0]*3; fila=[0,1,2]", "while fila:", "    i=fila.pop(0); x=min(q,rest[i]); t+=x; rest[i]-=x", "    if rest[i]: fila.append(i)", "    else: fim[i]=t", "correta=fim[0]", "valores=[VALS]"))


def fam_sub_redes_cidr(r):
    n = r.choice([8, 12, 16, 18, 20, 22, 24]); b = r.randint(2, 6)
    if r.choice([0, 1]):
        h = 2 ** (32 - n - b) - 2
        return D(f"Uma rede /{n} é dividida em sub-redes emprestando {b} bits da parte de hosts. Quantos hosts utilizáveis cada sub-rede comporta?", h, N,
                 [(h + 2, "não descontou os endereços de rede e de broadcast"), (2 ** (32 - n) - 2, "usou os hosts da rede original, sem considerar os bits emprestados"), (2 ** b, "informou o número de sub-redes")],
                 f"Bits de host = 32 − {n} − {b} = {32 - n - b}; 2^{32 - n - b} − 2 = {h}.", "medio", cd(f"n={n}; b={b}", "correta=2**(32-n-b)-2", "valores=[VALS]"))
    return D(f"Uma rede /{n} é dividida em sub-redes emprestando {b} bits da parte de hosts. Quantas sub-redes são criadas?", 2 ** b, N,
             [(b, "informou o número de bits emprestados"), (2 ** b - 2, "descontou 2 sub-redes pela regra antiga (CIDR as admite)"), (2 ** (b + 1), "contou um bit emprestado a mais")],
             f"2^{b} = {2 ** b} sub-redes.", "facil", cd(f"b={b}", "correta=2**b", "valores=[VALS]"))


def fam_amortizacao_price(r):
    while True:
        pv = r.choice([5000, 8000, 10000, 12000, 20000]); i = r.choice([2, 3, 4, 5, 6, 8, 10]); n = r.choice([2, 3, 4]); k = i / 100
        pmt = pv * k / (1 - (1 + k) ** -n)
        if abs((pmt * 100) % 1 - 0.5) > 1e-4 and abs(pmt * 100 - round(pmt * 100)) > 1e-4: break
    return D(f"Um financiamento de R$ {BR(pv, 0)} será pago em {n} prestações mensais iguais e postecipadas (Tabela Price), com juros de {i}% ao mês. Qual é o valor de cada prestação?", round(pmt, 2), RS,
             [(round(pv / n, 2), "dividiu o principal em partes iguais, sem juros"), (round(pv * (1 + k) ** n / n, 2), "dividiu o montante composto igualmente pelo número de prestações"), (round(pv * k, 2), "informou apenas os juros do primeiro período")],
             f"PMT = PV·i/(1 − (1+i)^−n) = {BR(pv, 0)}·{BR(k, 2)}/(1 − {BR((1 + k) ** -n, 6)}) = R$ {BR(pmt)}.", "dificil", cd(f"pv={pv}; k={i}/100; n={n}", "correta=round(pv*k/(1-(1+k)**-n),2)", "valores=[VALS]"))


def fam_multiplicador_monetario(r):
    b = r.choice([50, 100, 150, 200, 250, 400, 500, 800, 1000, 2000]); rr = r.choice([4, 5, 8, 10, 20, 25]); m = b / (rr / 100)
    return D(f"Em uma economia, a base monetária é de R$ {BR(b, 0)} bilhões e os bancos mantêm reserva de {rr}% dos depósitos, sem retenção de moeda pelo público. Qual é o total de meios de pagamento criado pelo multiplicador bancário, em R$ bilhões?", round(m, 2), _fm("bilhões"),
             [(round(b * rr / 100, 2), "multiplicou a base pela taxa de reserva em vez de dividir"), (round(b / (1 - rr / 100), 2), "usou 1/(1 − reserva) como multiplicador"), (round(1 / (rr / 100), 2), "informou só o multiplicador, sem aplicá-lo à base")],
             f"Multiplicador = 1/{BR(rr / 100)} = {BR(1 / (rr / 100))}; meios de pagamento = {BR(b, 0)}·{BR(1 / (rr / 100))} = {BR(m)}.", "medio", cd(f"b={b}; rr={rr}", "correta=round(b/(rr/100),2)", "valores=[VALS]"))


def fam_emv_risco(r):
    while True:
        rs = [(r.choice([10, 20, 30, 40, 50]), r.choice([10000, 20000, 30000, 50000, 80000])) for _ in range(3)]
        emv = [p * i / 100 for p, i in rs]; tot = sum(emv)
        if len({tot, sum(i for _, i in rs), max(emv)}) == 3: break
    desc = "; ".join(f"risco {chr(65 + k)}: probabilidade {p}% e impacto de R$ {BR(i, 0)}" for k, (p, i) in enumerate(rs))
    return D(f"Um projeto tem três riscos negativos independentes — {desc}. Qual é o valor monetário esperado (EMV) total das ameaças?", round(tot, 2), RS,
             [(float(sum(i for _, i in rs)), "somou os impactos sem ponderar pelas probabilidades"), (round(max(emv), 2), "considerou apenas o risco de maior exposição"), (round(sum(p for p, _ in rs) / 100 * sum(i for _, i in rs) / 3, 2), "multiplicou a soma das probabilidades pela média dos impactos")],
             "EMV = Σ (probabilidade × impacto) = " + " + ".join(BR(e) for e in emv) + f" = R$ {BR(tot)}.", "medio", cd(f"rs={rs}", "correta=round(sum(p*i/100 for p,i in rs),2)", "valores=[VALS]"))


def fam_orcamento_poupanca(r):
    renda = r.choice([2500, 3000, 4000, 5000, 6000]); f = int(renda * r.choice([0.4, 0.5])); v = int(renda * r.choice([0.15, 0.2, 0.25]))
    if r.choice([0, 1]):
        sobra = renda - f - v
        return D(f"Uma família tem renda líquida mensal de R$ {BR(renda, 0)}, despesas fixas de R$ {BR(f, 0)} e despesas variáveis de R$ {BR(v, 0)}. Qual é a sobra mensal do orçamento?", sobra, RS,
                 [(renda - f, "não descontou as despesas variáveis"), (renda - v, "não descontou as despesas fixas"), (f + v, "informou o total de despesas, não a sobra")],
                 f"Sobra = {BR(renda, 0)} − {BR(f, 0)} − {BR(v, 0)} = R$ {BR(sobra, 0)}.", "facil", cd(f"renda={renda}; f={f}; v={v}", "correta=renda-f-v", "valores=[VALS]"))
    p = r.choice([10, 15, 20]); n = r.choice([6, 12, 18])
    return D(f"Uma pessoa com renda mensal de R$ {BR(renda, 0)} decide poupar {p}% da renda todo mês, sem rendimentos. Quanto terá poupado em {n} meses?", renda * p / 100 * n, RS,
             [(renda * p / 100, "considerou apenas um mês de poupança"), (renda * (1 - p / 100) * n, "somou o que sobra após a poupança em vez do valor poupado"), (renda * p * n / 1000, "errou a casa decimal ao converter o percentual")],
             f"{BR(renda, 0)}·{BR(p / 100, 2)} = {BR(renda * p / 100)} por mês; × {n} = R$ {BR(renda * p / 100 * n)}.", "facil", cd(f"renda={renda}; p={p}; n={n}", "correta=renda*p/100*n", "valores=[VALS]"))


FAMILIAS_V8 = {
    "tabela_periodica_grupo": ("quimica", "quimica.Tabela periódica", ["enem", "vestibular"], fam_tabela_periodica_grupo),
    "cadeia_energia": ("biologia", "biologia.Cadeias e teias alimentares", ["enem", "vestibular"], fam_cadeia_energia),
    "rendimento_reacao": ("quimica", "quimica.Estequiometria", ["enem", "vestibular"], fam_rendimento_reacao),
    "cache_amat": ("arquitetura_computadores", "arquitetura_computadores.cpu_memoria", ["concurso"], fam_cache_amat),
    "enderecamento_memoria": ("arquitetura_computadores", "arquitetura_computadores.cpu_memoria", ["concurso"], fam_enderecamento_memoria),
    "paginacao": ("sistemas_operacionais", "sistemas_operacionais.escalonamento_memoria", ["concurso"], fam_paginacao),
    "round_robin": ("sistemas_operacionais", "sistemas_operacionais.escalonamento_memoria", ["concurso"], fam_round_robin),
    "sub_redes_cidr": ("redes", "redes.enderecamento_ip", ["concurso"], fam_sub_redes_cidr),
    "amortizacao_price": ("matematica_financeira", "matematica_financeira.sistemas_amortizacao", ["concurso"], fam_amortizacao_price),
    "multiplicador_monetario": ("economia", "economia.politica_monetaria_fiscal", ["concurso", "vestibular"], fam_multiplicador_monetario),
    "emv_risco": ("gestao_projetos", "gestao_projetos.riscos_qualidade", ["concurso"], fam_emv_risco),
    "orcamento_poupanca": ("educacao_financeira", "educacao_financeira.orcamento", ["enem", "concurso"], fam_orcamento_poupanca),
}
