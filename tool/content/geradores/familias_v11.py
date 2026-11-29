"""Famílias v11 (ciclo 29/11): 14 famílias de TI, gestão, contabilidade/finanças públicas, economia e raciocínio. Contrato idêntico às anteriores;
nao_certificada até revisão cega. `codigo` recalcula a resposta por caminho independente da função."""
import math
from familias_v2 import BR, N, RS
from familias_v3 import _fm
from familias_v5 import D
from familias_v7 import cd, pct


def _ok(c, ds):
    """Distratores distintos entre si e ao menos 2% afastados da correta (o montar() rejeita menos de 1%)."""
    vs = [round(x, 4) for x in ds]
    return len(set(vs)) == len(vs) and all(abs(x - c) >= 0.02 * max(1, abs(c)) for x in ds)


def _tres(c, pool):
    """Escolhe os 3 primeiros distratores válidos (distintos, afastados da correta) de um pool [(valor, erro)]; None se faltar."""
    out = []
    for v, w in pool:
        if abs(v - c) >= 0.02 * max(1, abs(c)) and all(abs(v - o[0]) > 1e-6 for o in out): out.append((v, w))
    return out[:3] if len(out) >= 3 else None


def fam_depreciacao_soma_digitos(r):
    while True:
        n = r.choice([4, 5, 6]); S = n * (n + 1) // 2; m = r.choice([500, 800, 1000, 1200, 1500, 2000, 2500]); R = r.choice([2000, 3000, 5000, 8000, 10000])
        C = R + S * m; k = r.randint(1, n - 1); q = m * (n - k + 1)
        ds = [((C - R) / n, "aplicou a depreciação linear (cota constante) em vez de cotas decrescentes"), (m * k, "inverteu a ordem dos fatores, usando fator crescente (k) no lugar de decrescente (n − k + 1)"),
              (C * (n - k + 1) / S, "aplicou a fração sobre o custo total sem descontar o valor residual")]
        if _ok(q, [d[0] for d in ds]): break
    ativo = r.choice(["uma máquina industrial", "um caminhão de entregas", "um servidor de dados", "um equipamento de laboratório"])
    return D(f"Uma empresa adquiriu {ativo} por R$ {BR(C, 0)}, com vida útil de {n} anos e valor residual de R$ {BR(R, 0)}. Pelo método da soma dos dígitos dos anos, qual é a quota de depreciação do {k}º ano?", q, RS, ds,
             f"Soma dos dígitos = 1+...+{n} = {S}; base depreciável = {BR(C, 0)} − {BR(R, 0)} = {BR(C - R, 0)}; fator do ano {k} = {n - k + 1}/{S}; quota = {BR(C - R, 0)}·{n - k + 1}/{S} = R$ {BR(q)}.", "medio",
             cd(f"C={C}; R={R}; n={n}; k={k}", "fatores=list(range(n,0,-1))", "correta=round((C-R)*fatores[k-1]/sum(fatores),2)", "valores=[VALS]"))


def fam_restos_a_pagar(r):
    while True:
        E = r.randrange(300, 1500, 50); L = E - 25 * r.randint(2, 8); P = L - 25 * r.randint(2, 8); modo = r.choice(["proc", "nproc", "total"])
        if P <= 0: continue
        if modo == "proc": c = L - P; pool = [(E - L, "trocou os conceitos: usou o valor empenhado e não liquidado"), (E - P, "somou processados e não processados"), (L, "informou o valor liquidado total")]
        elif modo == "nproc": c = E - L; pool = [(L - P, "trocou os conceitos: usou o valor liquidado e não pago"), (E - P, "somou processados e não processados"), (L, "informou o valor liquidado total")]
        else: c = E - P; pool = [(L - P, "considerou apenas os restos a pagar processados"), (E - L, "considerou apenas os não processados"), (L, "informou o valor liquidado total")]
        ds = _tres(c, pool)
        if ds: break
    alvo = {"proc": "restos a pagar processados", "nproc": "restos a pagar não processados", "total": "restos a pagar a inscrever (processados + não processados)"}[modo]
    premissa = " Considere que todo o saldo empenhado e não pago será inscrito em restos a pagar." if modo == "total" else ""
    org = r.choice(["uma autarquia federal", "uma secretaria estadual", "um município", "uma universidade pública"])
    passos = {"proc": f"Processados = despesa liquidada e não paga = {L} − {P} = {c}.", "nproc": f"Não processados = despesa empenhada e não liquidada = {E} − {L} = {c}.", "total": f"Total inscrito = empenhado − pago = {E} − {P} = {c}."}[modo]
    return D(f"Ao encerrar o exercício, {org} registra despesas empenhadas de R$ {BR(E, 0)} mil, liquidadas de R$ {BR(L, 0)} mil e pagas de R$ {BR(P, 0)} mil. Qual é o valor dos {alvo}, em R$ mil?{premissa}", c, lambda v: f"R$ {N(v)} mil", ds,
             passos, "medio", cd(f"emp={E}; liq={L}; pago={P}; modo='{modo}'", "proc=liq-pago; nproc=emp-liq", "correta={'proc':proc,'nproc':nproc,'total':proc+nproc}[modo]", "valores=[VALS]"))


def fam_lrf_limite_prudencial(r):
    while True:
        rcl = r.randrange(100, 2001, 20); esf, lim, nome = r.choice([("município", 0.54, "Poder Executivo municipal"), ("Estado", 0.49, "Poder Executivo estadual")]); c = round(rcl * lim * 0.95, 2)
        ds = [(round(rcl * lim, 2), "informou o limite máximo (não aplicou os 95% do limite prudencial)"), (round(rcl * 0.60 * 0.95, 2), "usou o limite global do ente (60%) em vez do limite do Executivo"), (round(rcl * (lim - 0.05), 2), "subtraiu 5 pontos percentuais do limite em vez de aplicar 95% dele")]
        if _ok(c, [d[0] for d in ds]): break
    return D(f"Em um {esf if esf == 'Estado' else 'município'}, a receita corrente líquida (RCL) é de R$ {BR(rcl, 0)} milhões. Segundo a Lei de Responsabilidade Fiscal, a partir de qual valor de despesa total com pessoal do {nome} é atingido o limite prudencial, em R$ milhões?", c, lambda v: f"R$ {N(v)} milhões", ds,
             f"Limite máximo do {nome} = {int(lim * 100)}% da RCL; o limite prudencial é 95% dele: {BR(rcl, 0)}·{BR(lim, 2)}·0,95 = R$ {BR(c)} milhões.", "medio",
             cd(f"rcl={rcl}; lim={lim}", "prudencial=lim*0.95", "correta=round(rcl*prudencial,2)", "valores=[VALS]"))


def fam_pert_tres_pontos(r):
    while True:
        O = r.randint(2, 20); span = r.choice([6, 12, 18, 24, 30]); P = O + span; M = r.randint(O + 1, P - 1); modo = r.choice(["e", "dp"])
        if modo == "e":
            c = round((O + 4 * M + P) / 6, 2); pool = [(round((O + M + P) / 3, 2), "usou a média simples das três estimativas (distribuição triangular)"), (round((O + P) / 2, 2), "ignorou a estimativa mais provável"), (float(M), "informou apenas a estimativa mais provável")]
        else:
            c = round(span / 6, 2); pool = [(round(span / 2, 2), "dividiu a amplitude por 2 em vez de 6"), (round((span / 6) ** 2, 2), "informou a variância em vez do desvio padrão"), (float(span), "informou a amplitude (P − O) sem dividir")]
        ds = _tres(c, pool)
        if ds: break
    ctx = r.choice(["a instalação de uma rede de dados", "a migração de um banco de dados", "a montagem de um estande de feira", "o desenvolvimento de um módulo de software"])
    if modo == "e":
        return D(f"Para {ctx}, a equipe estimou duração otimista de {O} dias, mais provável de {M} dias e pessimista de {P} dias. Pela técnica PERT (média ponderada beta), qual é a duração esperada, em dias?", c, _fm("dias"), ds,
                 f"E = (O + 4M + P)/6 = ({O} + {4 * M} + {P})/6 = {BR(c)} dias.", "medio", cd(f"O={O}; M={M}; P={P}", "correta=round(O/6+M*4/6+P/6,2)", "valores=[VALS]"))
    return D(f"Para {ctx}, a equipe estimou duração otimista de {O} dias, mais provável de {M} dias e pessimista de {P} dias. Pela técnica PERT, qual é o desvio padrão da duração da atividade, em dias?", c, _fm("dias"), ds,
             f"σ = (P − O)/6 = ({P} − {O})/6 = {BR(c)} dias.", "medio", cd(f"O={O}; M={M}; P={P}", "correta=round(((P-O)**2/36)**0.5,2)", "valores=[VALS]"))


def fam_eac_projecao(r):
    while True:
        bac = r.randrange(500, 3001, 100); ev = bac * r.choice([0.3, 0.4, 0.5, 0.6]); q = r.choice([1.25, 1.5, 1.2, 0.8, 2.0]); ac = ev * q; modo = r.choice(["tip", "atip"])
        if ev != int(ev) or ac != int(ac): continue
        ev = int(ev); ac = int(ac)
        if modo == "tip": c = round(bac * q, 2); pool = [(round(ac + bac - ev, 2), "usou a fórmula de variação atípica (AC + BAC − EV)"), (float(bac), "manteve o orçamento original (BAC)"), (round(bac / q, 2), "inverteu o IDC, multiplicando por ele em vez de dividir")]
        else: c = round(ac + bac - ev, 2); pool = [(round(bac * q, 2), "usou a fórmula de variação típica (BAC/IDC)"), (float(bac), "manteve o orçamento original (BAC)"), (round(ac + bac, 2), "somou o custo real ao BAC sem subtrair o valor agregado")]
        ds = _tres(c, pool)
        if ds: break
    cond = "a eficiência de custos observada até aqui deve se manter até o fim do projeto" if modo == "tip" else "o desvio de custos ocorrido foi um evento isolado, e o trabalho restante será executado conforme o orçamento original"
    passos = (f"IDC = EV/AC = {BR(ev, 0)}/{BR(ac, 0)} = {BR(ev / ac, 4)}; EAC = BAC/IDC = {BR(bac, 0)}/{BR(ev / ac, 4)} = R$ {BR(c)} mil." if modo == "tip"
              else f"EAC = AC + (BAC − EV) = {BR(ac, 0)} + ({BR(bac, 0)} − {BR(ev, 0)}) = R$ {BR(c)} mil.")
    return D(f"Um projeto tem orçamento no término (BAC) de R$ {BR(bac, 0)} mil. Até a data de status, o valor agregado (EV) é R$ {BR(ev, 0)} mil e o custo real (AC) é R$ {BR(ac, 0)} mil. Supondo que {cond}, qual é a estimativa no término (EAC), em R$ mil?", c, lambda v: f"R$ {N(v)} mil", ds,
             passos, "dificil", cd(f"bac={bac}; ev={ev}; ac={ac}; modo='{modo}'", "cpi=ev/ac", "correta=round(bac/cpi,2) if modo=='tip' else round(ac+(bac-ev),2)", "valores=[VALS]"))


def fam_fecho_atributos(r):
    letras = "ABCDEF"
    while True:
        fds = []
        for _ in range(r.randint(4, 5)):
            esq = "".join(sorted(r.sample(letras, r.choice([1, 1, 2])))); dire = r.choice([x for x in letras if x not in esq])
            if (esq, dire) not in fds: fds.append((esq, dire))
        S = "".join(sorted(r.sample(letras, r.choice([1, 2]))))
        f = set(S); mud = True
        while mud:
            mud = False
            for e, d in fds:
                if set(e) <= f and d not in f: f.add(d); mud = True
        um = set(S)
        for e, d in fds:
            if set(e) <= um: um.add(d)
        c = len(f); ds = _tres(c, [(len(S), "considerou apenas os atributos iniciais, sem aplicar as dependências"), (len(um), "percorreu a lista de dependências uma única vez, sem repetir até estabilizar (ignorou a transitividade)"), (6, "assumiu que o fecho contém todos os atributos da relação")])
        if ds and c < 6: break
    lista = "; ".join(f"{e} → {d}" for e, d in fds)
    return D(f"Seja a relação R(A, B, C, D, E, F) com o conjunto de dependências funcionais F = {{{lista}}}. Quantos atributos pertencem ao fecho {S}⁺ (conjunto de todos os atributos determinados por {S})?", c, N, ds,
             f"Parte-se de {{{', '.join(S)}}} e aplicam-se as dependências repetidamente até nada mais ser acrescentado: fecho = {{{', '.join(sorted(f))}}}, com {c} atributos.", "dificil",
             cd(f"fds={fds}; S='{S}'", "fecho=set(S)", "for _ in range(len(fds)):", "    for esq,dir_ in fds:", "        if set(esq)<=fecho: fecho.add(dir_)", "correta=len(fecho)", "valores=[VALS]"))


def fam_atraso_store_forward(r):
    while True:
        L = r.choice([500, 1000, 1500, 2000, 2500]); R = r.choice([10, 20, 50, 100]); n = r.randint(2, 5); d = r.choice([0.5, 1, 2, 5])
        tx = L * 8 / (R * 1000); c = round(n * (tx + d), 2)
        ds = [(round(tx + d, 2), "considerou apenas um enlace, ignorando o armazenamento e reenvio em cada salto"), (round(n * tx + d, 2), "contou a propagação uma única vez, mas a transmissão em cada enlace"), (round(n * (tx / 8 + d), 2), "usou o tamanho em bytes como se fosse em bits (esqueceu o fator 8)")]
        if _ok(c, [x[0] for x in ds]): break
    return D(f"Um pacote de {BR(L, 0)} bytes é enviado da origem ao destino por {n} enlaces idênticos em série, com roteadores store-and-forward entre eles. Cada enlace tem taxa de {R} Mb/s e atraso de propagação de {BR(d, 1)} ms. Desprezando filas e processamento, qual é o atraso total até o pacote chegar inteiro ao destino?", c, _fm("ms"), ds,
             f"Transmissão por enlace = {BR(L * 8, 0)} bits / {R} Mb/s = {BR(tx)} ms; cada enlace gasta {BR(tx)} + {BR(d, 1)} ms; total = {n}·{BR(tx + d)} = {BR(c)} ms.", "medio",
             cd(f"L={L}; R={R}; n={n}; d={d}", "tx_ms=(L*8)/(R*1e6)*1000", "correta=round(sum(tx_ms+d for _ in range(n)),2)", "valores=[VALS]"))


def fam_rsa_pequeno(r):
    while True:
        p, q = r.choice([(3, 11), (5, 11), (7, 11), (5, 13), (3, 13), (7, 13), (5, 7), (11, 13), (3, 17)]); n = p * q; phi = (p - 1) * (q - 1); e = r.choice([3, 5, 7, 11, 13, 17]); modo = r.choice(["cifrar", "d"])
        if math.gcd(e, phi) != 1 or e in (p, q) or e >= phi: continue
        if modo == "cifrar":
            m = r.randint(2, 15); c = pow(m, e, n)
            if c == m: continue
            pool = [(m * e % n, "multiplicou m por e em vez de elevar"), (pow(m, e, p), "reduziu o resultado módulo apenas um dos primos"), (pow(m, e, phi), "usou φ(n) no lugar de n como módulo")]
        else:
            d = pow(e, -1, phi); c = d
            pool = [(pow(e, -1, n), "calculou o inverso de e módulo n em vez de módulo φ(n)"), (e, "assumiu que d = e"), (phi // e, "dividiu φ(n) por e em vez de buscar o inverso modular")]
        ds = _tres(c, pool)
        if ds and all(isinstance(x[0], int) for x in ds): break
    if modo == "cifrar":
        return D(f"Em um RSA didático, n = {p}·{q} = {n} e o expoente público é e = {e}. Qual é o texto cifrado c = m^e mod n da mensagem m = {m}?", c, N, ds,
                 f"c = {m}^{e} mod {n} = {c} (calculando por quadrados sucessivos ou multiplicações com redução módulo {n}).", "dificil",
                 cd(f"n={n}; e={e}; m={m}", "c=1", "for _ in range(e): c=(c*m)%n", "correta=c", "valores=[VALS]"))
    return D(f"Em um RSA didático, os primos são p = {p} e q = {q}, e o expoente público é e = {e}. Qual é o menor expoente privado d positivo, tal que e·d ≡ 1 (mod φ(n))?", c, N, ds,
             f"φ(n) = ({p} − 1)·({q} − 1) = {phi}; procura-se d com {e}·d ≡ 1 (mod {phi}): d = {c}, pois {e}·{c} = {e * c} = {e * c // phi}·{phi} + 1.", "dificil",
             cd(f"p={p}; q={q}; e={e}", "phi=(p-1)*(q-1)", "d=next(x for x in range(1,phi) if (e*x)%phi==1)", "correta=d", "valores=[VALS]"))


def _sjf(proc, preemptivo=False):
    t = 0; feitos = {}; rest = list(range(len(proc)))
    while rest:
        prontos = [i for i in rest if proc[i][0] <= t]
        if not prontos: t = min(proc[i][0] for i in rest); continue
        i = min(prontos, key=lambda j: (proc[j][1], proc[j][0], j)); feitos[i] = t; t += proc[i][1]; rest.remove(i)
    return feitos


def fam_sjf_espera_media(r):
    while True:
        proc = [(0, r.randint(2, 9))] + [(r.randint(0, 4), r.randint(1, 9)) for _ in range(3)]; n = len(proc)
        ini = _sjf(proc); c = round(sum(ini[i] - proc[i][0] for i in range(n)) / n, 2)
        fc = sorted(range(n), key=lambda j: (proc[j][0], j)); t = 0; w = 0
        for i in fc: t = max(t, proc[i][0]); w += t - proc[i][0]; t += proc[i][1]
        zero = [(0, b) for _, b in proc]; z = _sjf(zero); wz = sum(z.values()) / n
        ret = sum(ini[i] - proc[i][0] + proc[i][1] for i in range(n)) / n
        ds = _tres(c, [(round(w / n, 2), "aplicou FCFS (ordem de chegada) em vez de SJF"), (round(ret, 2), "calculou o tempo médio de retorno (espera + execução)"), (round(wz, 2), "ignorou os instantes de chegada, ordenando todos pelo menor burst")])
        if ds and c > 0: break
    tab = "; ".join(f"P{i + 1} (chegada {a}, burst {b})" for i, (a, b) in enumerate(proc))
    seq = " → ".join(f"P{i + 1}" for i in sorted(ini, key=ini.get))
    return D(f"Quatro processos chegam a uma CPU única: {tab}. Tempos em ms. Usando SJF não preemptivo (a cada liberação da CPU executa-se, entre os já chegados, o de menor burst; empate pela chegada e depois pelo número), qual é o tempo médio de espera?", c, _fm("ms"), ds,
             f"Ordem de execução: {seq}. Espera = início − chegada; média = {BR(c)} ms.", "dificil",
             cd(f"proc={proc}", "t=0; fila=list(range(len(proc))); esp=[0]*len(proc)", "while fila:", "    pr=[i for i in fila if proc[i][0]<=t]", "    if not pr:", "        t+=1; continue", "    i=sorted(pr,key=lambda j:(proc[j][1],proc[j][0],j))[0]", "    esp[i]=t-proc[i][0]; t+=proc[i][1]; fila.remove(i)", "correta=round(sum(esp)/len(proc),2)", "valores=[VALS]"))


def fam_chamadas_recursivas(r):
    while True:
        k = r.choice([2, 3]); b = r.choice([1, 2]); n = r.randint(b + 3, b + 9 if k == 2 else b + 6); nome = r.choice(["F", "G", "H", "S", "T", "P", "Q", "R", "U", "V"]); modo = r.choice(["total", "rec"])
        T = {}; Lf = {}
        for x in range(-k, n + 1):
            T[x] = 1 if x <= b else 1 + sum(T[x - i] for i in range(1, k + 1)); Lf[x] = 1 if x <= b else sum(Lf[x - i] for i in range(1, k + 1))
        c = T[n] if modo == "total" else T[n] - 1
        pool = ([(T[n] - 1, "não contou a chamada inicial"), (Lf[n], "contou apenas as chamadas que atingem o caso base"), (n, "supôs crescimento linear (n chamadas)")] if modo == "total"
                else [(T[n], "contou também a chamada inicial"), (Lf[n], "contou apenas as chamadas que atingem o caso base"), (n, "supôs crescimento linear (n chamadas)")])
        ds = _tres(c, pool)
        if ds: break
    soma = " + ".join(f"{nome}(n − {i})" for i in range(1, k + 1))
    alvo = f"Quantas chamadas à função {nome} são executadas ao todo, incluindo a chamada inicial {nome}({n})?" if modo == "total" else f"Quantas chamadas recursivas (sem contar a chamada inicial) são feitas ao executar {nome}({n})?"
    return D(f"Considere a função {nome}(n): se n ≤ {b}, retorna 1; caso contrário, retorna {soma}. {alvo}", c, N, ds,
             f"T(n) = 1 se n ≤ {b}; senão T(n) = 1 + " + " + ".join(f"T(n − {i})" for i in range(1, k + 1)) + f". Calculando de baixo para cima, T({n}) = {T[n]}" + (f"; sem a chamada inicial, {T[n] - 1}." if modo == "rec" else "."), "dificil",
             cd(f"k={k}; b={b}; n={n}; modo='{modo}'", "cont=[0]", "def f(x):", "    cont[0]+=1", "    if x<=b: return 1", "    return sum(f(x-i) for i in range(1,k+1))", "f(n)", "correta=cont[0] if modo=='total' else cont[0]-1", "valores=[VALS]"))


def fam_culpado_verdades(r):
    nomes = ["Ana", "Bruno", "Carla", "Diego"]; art = ["a", "o", "a", "o"]
    while True:
        acus = [r.randint(1, 4) for _ in range(4)]; k = r.choice([1, 1, 2]); cont = {x: acus.count(x) for x in range(1, 5)}; cands = [x for x in range(1, 5) if cont[x] == k]
        if len(cands) == 1: break
    c = cands[0]
    def erro(x):
        n = cont[x]; nm = nomes[x - 1]; pr = "dela" if art[x - 1] == "a" else "dele"; ac = "a" if art[x - 1] == "a" else "o"
        if n == 0: return f"concluiu que nenhuma fala acusa {nm}, nem a {pr} própria, e mesmo assim {ac} escolheu"
        if n < k: return f"contou como verdadeira uma fala que não aponta {nm}, mas só {n} declaração {ac} acusa"
        if acus[x - 1] == x: return f"contou só a própria fala (\"Fui eu\") e esqueceu as falas \"Foi {nm}\" dos outros, que também seriam verdadeiras ({n} no total)"
        return f"parou na primeira fala que acusa {nm} e esqueceu de contar as demais, que também seriam verdadeiras ({n} no total)"
    ds = [(x, erro(x)) for x in range(1, 5) if x != c]
    falas = "; ".join(f"{nomes[i]} diz: \"{'Fui eu' if a == i + 1 else 'Foi ' + nomes[a - 1]}\"" for i, a in enumerate(acus))
    ctx = r.choice(["Um arquivo sigiloso foi apagado do servidor da empresa", "Um bolo desapareceu da copa do escritório", "Uma janela do laboratório foi quebrada"])
    qtd = "exatamente uma das quatro declarações é verdadeira" if k == 1 else "exatamente duas das quatro declarações são verdadeiras"
    vd = lambda n: "nenhuma declaração seria verdadeira" if n == 0 else ("seria verdadeira 1 declaração" if n == 1 else f"seriam verdadeiras {n} declarações")
    au = lambda x: "a autora" if art[x - 1] == "a" else "o autor"
    por = "; ".join(f"se {nomes[x - 1]} fosse {au(x)}, {vd(cont[x])}" for x in range(1, 5))
    exig = "1 declaração verdadeira" if k == 1 else "2 declarações verdadeiras"
    return D(f"{ctx}, e o autor é um dos quatro funcionários: Ana, Bruno, Carla ou Diego. Cada um faz uma declaração sobre o autor: {falas}. Sabe-se que {qtd}. Quem é o autor?", c, lambda v: nomes[int(v) - 1], ds,
             f"Para cada suspeito, conta-se quantas declarações seriam verdadeiras se ele fosse o autor: {por}. O enunciado exige {exig}; só {nomes[c - 1]} satisfaz essa condição, logo {nomes[c - 1]} é {au(c)}.", "medio",
             cd(f"acus={acus}; k={k}", "cands=[s for s in range(1,5) if sum(1 for a in acus if a==s)==k]", "assert len(cands)==1", "correta=cands[0]", "valores=[VALS]"))


def fam_payback_descontado(r):
    while True:
        i = r.choice([5, 8, 10, 12, 15]); I = r.randrange(200, 1001, 50); F = r.choice([40, 50, 60, 80, 100, 120, 150, 200]); ac = 0.0; n = 0
        while ac < I and n < 12: n += 1; ac += F / (1 + i / 100) ** n
        if ac < I or n > 8 or n < 3 or ac - I < 0.01 * I or I - (ac - F / (1 + i / 100) ** n) < 0.01 * I: continue
        simples = math.ceil(I / F)
        if simples in (n - 1, n, n + 1, n + 2): continue
        ds = _tres(n, [(simples, "calculou o payback simples, sem descontar os fluxos"), (n + 1, "contou um ano a mais, arredondando incorretamente"), (math.ceil(I * (1 + i / 100) / F), "descontou todos os fluxos por um único período"), (n + 2, "acumulou fluxos descontados duas vezes"), (n - 1, "indicou o último ano em que o acumulado descontado ainda era menor que o investimento")])
        if ds and simples >= 1: break
    return D(f"Um projeto exige investimento inicial de R$ {BR(I, 0)} mil e gera fluxo de caixa líquido de R$ {BR(F, 0)} mil ao final de cada ano. A taxa de desconto é de {i}% ao ano. Contando os anos a partir do investimento inicial (ano 0), em qual ano o acumulado dos fluxos descontados cobre o investimento pela primeira vez (payback descontado)?", n, lambda v: f"ano {int(v)}", ds,
             f"Acumulando F/(1+{BR(i / 100, 2)})^t até cobrir R$ {BR(I, 0)} mil, o acumulado descontado só ultrapassa o investimento no ano {n} (acumulado {BR(ac)} mil).", "dificil",
             cd(f"I={I}; F={F}; i={i}", "n=1", "while F*(1-(1+i/100)**-n)/(i/100) < I: n+=1", "correta=n", "valores=[VALS]"))


def fam_amplitude_interquartil(r):
    while True:
        n = r.choice([8, 9, 10, 11, 12]); xs = r.sample(range(1, 100), n); s = sorted(xs)
        med = lambda a: (a[len(a) // 2] if len(a) % 2 else (a[len(a) // 2 - 1] + a[len(a) // 2]) / 2)
        q1 = med(s[:n // 2]); q3 = med(s[(n + 1) // 2:]); m = med(s); c = round(q3 - q1, 2)
        ds = _tres(c, [(float(s[-1] - s[0]), "calculou a amplitude total (máximo − mínimo)"), (round(q3 - m, 2), "subtraiu a mediana de Q3 em vez de Q1"), (round(q3, 2), "informou apenas Q3")])
        if ds: break
    regra = "Calcule Q1 e Q3 como as medianas das metades inferior e superior dos dados ordenados (se n for ímpar, exclua a mediana de ambas as metades)."
    return D(f"Os valores observados de uma variável são: {', '.join(map(str, xs))}. {regra} Qual é a amplitude interquartil (Q3 − Q1)?", c, N, ds,
             f"Dados ordenados: {', '.join(map(str, s))}; Q1 = {BR(q1)}, Q3 = {BR(q3)}; Q3 − Q1 = {BR(c)}.", "medio",
             cd(f"xs={xs}", "import statistics as st", "s=sorted(xs); n=len(s)", "q1=st.median(s[:n//2]); q3=st.median(s[n-n//2:])", "correta=round(q3-q1,2)", "valores=[VALS]"))


def fam_barramento_taxa(r):
    while True:
        w = r.choice([8, 16, 32, 64, 128]); f = r.choice([66, 100, 133, 166, 200, 266, 333, 400, 533, 800]); t = r.choice([2, 4]); c = w / 8 * f * t
        ds = [(float(w * f * t), "esqueceu de converter bits em bytes (dividir por 8)"), (w / 8 * f, "ignorou as várias transferências por ciclo"), (float(f * t), "ignorou a largura do barramento")]
        if _ok(c, [x[0] for x in ds]): break
    ctx = r.choice(["O barramento de memória de um servidor", "Um barramento de dados entre a CPU e a placa gráfica", "O canal de memória de uma estação de trabalho"])
    return D(f"{ctx} tem largura de {w} bits, clock de {f} MHz e realiza {t} transferências por ciclo de clock. Qual é a taxa de transferência máxima teórica, em MB/s (1 MB = 10⁶ bytes)?", c, _fm("MB/s"), ds,
             f"Taxa = (largura/8)·clock·transferências por ciclo = ({w}/8)·{f}·{t} = {BR(c)} MB/s.", "medio",
             cd(f"w={w}; f={f}; t={t}", "bytes_por_ciclo=w/8", "correta=round(bytes_por_ciclo*(f*1e6)*t/1e6,2)", "valores=[VALS]"))


FAMILIAS_V11 = {
    "depreciacao_soma_digitos": ("contabilidade_geral", "contabilidade_geral.depreciacao_ativos", ["concurso"], fam_depreciacao_soma_digitos),
    "restos_a_pagar": ("contabilidade_publica", "contabilidade_publica.receita_despesa_orcamentaria", ["concurso"], fam_restos_a_pagar),
    "lrf_limite_prudencial": ("afo", "afo.lrf", ["concurso"], fam_lrf_limite_prudencial),
    "pert_tres_pontos": ("gestao_projetos", "gestao_projetos.escopo_prazo_custo", ["concurso"], fam_pert_tres_pontos),
    "eac_projecao": ("gestao_projetos", "gestao_projetos.escopo_prazo_custo", ["concurso"], fam_eac_projecao),
    "fecho_atributos": ("banco_dados", "banco_dados.normalizacao", ["concurso"], fam_fecho_atributos),
    "atraso_store_forward": ("redes", "redes.roteamento_comutacao", ["concurso"], fam_atraso_store_forward),
    "rsa_pequeno": ("seguranca_informacao", "seguranca_informacao.criptografia", ["concurso"], fam_rsa_pequeno),
    "sjf_espera_media": ("sistemas_operacionais", "sistemas_operacionais.escalonamento_memoria", ["concurso"], fam_sjf_espera_media),
    "chamadas_recursivas": ("logica_programacao", "logica_programacao.funcoes_recursao", ["concurso"], fam_chamadas_recursivas),
    "culpado_verdades": ("raciocinio_logico", "raciocinio_logico.problemas_verdade_mentira", ["concurso"], fam_culpado_verdades),
    "payback_descontado": ("matematica_financeira", "matematica_financeira.vpl_tir", ["concurso"], fam_payback_descontado),
    "amplitude_interquartil": ("estatistica", "estatistica.dispersao", ["concurso"], fam_amplitude_interquartil),
    "barramento_taxa": ("arquitetura_computadores", "arquitetura_computadores.entrada_saida_barramentos", ["concurso"], fam_barramento_taxa),
}
