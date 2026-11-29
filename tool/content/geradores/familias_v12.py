"""Famílias v12 (ciclo 29/11): 8 famílias de biologia, educação física, saúde pública/SUS, geografia, química e física. Contrato idêntico às anteriores;
nao_certificada até revisão cega. `codigo` recalcula a resposta por caminho independente da função.
Revisão independente aplicada (29/11): parâmetros realistas, distratores com rótulo fiel e posto da correta sorteado (_lim). Capacidade estrutural (300 sementes):
hw_heterozigotos ~49 enunciados distintos (q realista <=0,1 e pop múltiplo de 1/q² para contagem inteira); genetica_dois_pares ~221; escala_cartografica ~191 (só valores exatos em 2 casas)."""
import math
from familias_v2 import BR, N
from familias_v3 import _fm
from familias_v5 import D
from familias_v7 import cd


DOC_POSTO = """Pista de ordenação (posto_numerico.py): cada família monta um pool amplo de erros conceituais que dão valores MENORES e MAIORES que a correta;
_lim sorteia (com r) o posto-alvo da correta entre os postos viáveis e escolhe os 3 distratores de acordo, sem inventar erro (cada `why` descreve a conta feita)."""


def _lim(r, pool, c, teto=None, minimo=0.0):
    """Distratores válidos (distintos, afastados da correta, > minimo, < teto); sorteia o posto da correta entre os viáveis. None se não houver 3."""
    ok = []
    for v, w in pool:
        if v > minimo and (teto is None or v < teto) and abs(v - c) >= 0.02 * max(1, abs(c)) and all(abs(v - o[0]) > 1e-6 for o in ok): ok.append((v, w))
    lo = [x for x in ok if x[0] < c]; hi = [x for x in ok if x[0] > c]
    viav = [k for k in range(4) if len(lo) >= k and len(hi) >= 3 - k]
    if not viav: return None
    k = r.choice(viav); return r.sample(lo, k) + r.sample(hi, 3 - k)


# ---------- Biologia: genética com dois pares independentes ----------
_SERES = [("ervilhas-de-cheiro", "sementes amarelas", "sementes verdes", "sementes lisas", "sementes rugosas"),
          ("cobaias", "pelagem preta", "pelagem marrom", "pelo curto", "pelo longo"),
          ("plantas de tomate", "frutos vermelhos", "frutos amarelos", "caules altos", "caules anões"),
          ("coelhos", "pelagem escura", "pelagem clara", "orelhas eretas", "orelhas caídas"),
          ("plantas de abóbora", "frutos brancos", "frutos amarelos", "frutos em disco", "frutos esféricos")]


def fam_genetica_dois_pares(r):
    while True:
        org, d1, r1, d2, r2 = r.choice(_SERES)
        cr = [r.choice([("Aa", "Aa"), ("Aa", "aa")]), r.choice([("Bb", "Bb"), ("Bb", "bb")])]
        tg = [r.choice(["dom", "rec", "het"]), r.choice(["dom", "rec", "het"])]
        if cr[0] == ("Aa", "aa") and tg[0] == "het": tg[0] = "dom"
        if cr[1] == ("Bb", "bb") and tg[1] == "het": tg[1] = "rec"
        def prob(c, t):
            return ({"dom": .75, "rec": .25, "het": .5} if c[0] == c[1] else {"dom": .5, "rec": .5})[t]
        pa, pb = prob(cr[0], tg[0]), prob(cr[1], tg[1])
        P = pa * pb
        nasc = r.choice([64, 96, 160, 320, 480]); modo = r.choice(["pct", "num"])
        sw = lambda c, t: prob(c, {"dom": "rec", "rec": "dom", "het": "het"}[t])
        trace = {("dom", 0): d1, ("rec", 0): r1, ("dom", 1): d2, ("rec", 1): r2}
        esc = 100 if modo == "pct" else nasc
        pool = [(pa + pb, "somou as probabilidades de cada par em vez de multiplicá-las"), (pa, "considerou apenas o primeiro par de genes" if pa != pb else "considerou apenas um dos pares de genes (os dois têm a mesma probabilidade)"),
                (pb if pb != pa else -1, "considerou apenas o segundo par de genes"), (1 - P, "informou a probabilidade do evento complementar"),
                (sw(cr[0], tg[0]) * sw(cr[1], tg[1]), "trocou os fenótipos dominante e recessivo ao multiplicar"), (1 / 16, "contou uma única casa de um quadrado de Punnett de 16 casas" if cr[0][0] == cr[0][1] and cr[1][0] == cr[1][1] else "usou 1/16 como se todo cruzamento fosse di-híbrido × di-híbrido"), (pa + pb - P, "somou as probabilidades dos dois pares e subtraiu o produto (regra do 'ou' em vez do 'e')"), (P * 2, "contou em dobro as combinações favoráveis"),
                (P / 2, "dividiu o produto das probabilidades por 2 (número de pares de genes)"), (pa * pa, "usou a probabilidade do primeiro par também para o segundo"), (pb * pb, "usou a probabilidade do segundo par também para o primeiro")]
        ds = _lim(r, [(v * esc, w) for v, w in pool], P * esc, teto=esc)
        if ds: break
    def txt(c, t, i):
        g = "Aa" if i == 0 else "Bb"
        return {"dom": trace[("dom", i)], "rec": trace[("rec", i)], "het": f"genótipo heterozigoto {g}"}[t]
    pais = f"{cr[0][0]}{cr[1][0]} × {cr[0][1]}{cr[1][1]}"
    alvo = f"{txt(cr[0], tg[0], 0)} e {txt(cr[1], tg[1], 1)}"
    legenda = f"Em {org}, o alelo A (dominante) determina {d1} e o alelo a, {r1}; o alelo B (dominante) determina {d2} e o alelo b, {r2}; a dominância é completa. Os dois pares de genes têm segregação independente."
    if modo == "pct":
        q = f"{legenda} No cruzamento {pais}, qual é a probabilidade de um descendente apresentar {alvo}?"; c = round(P * 100, 2); f = lambda v: N(v) + "%"
    else:
        q = f"{legenda} Do cruzamento {pais} nasceram {nasc} descendentes. Quantos, em média, são esperados com {alvo}?"; c = round(P * nasc, 2); f = lambda v: N(v) + " descendentes"
    ds = [(round(v, 2), w) for v, w in ds]
    return D(q, c, f, ds, f"Para cada par, monta-se o quadrado de Punnett: P(1º par) = {N(pa)} e P(2º par) = {N(pb)}. Como os pares são independentes, multiplica-se: {N(pa)}·{N(pb)} = {BR(P, 4)}" + (f"; ×{nasc} = {N(P * nasc)}." if modo == "num" else f" = {N(P * 100)}%."),
             "medio", cd("import itertools", f"cr={cr}; tg={tg}; nasc={nasc}; modo='{modo}'",
                         "ok_=lambda g,t: {'dom': any(x.isupper() for x in g), 'rec': g==g.lower(), 'het': g[0]!=g[1]}[t]",
                         "n=k=0", "for a in itertools.product(*cr[0]):", "    for b in itertools.product(*cr[1]):",
                         "        n+=1; k+= ok_(''.join(a),tg[0]) and ok_(''.join(b),tg[1])",
                         "correta=round(k/n*(100 if modo=='pct' else nasc),2)", "valores=[VALS]"))


# ---------- Biologia: Hardy-Weinberg a partir do fenótipo recessivo ----------
_DOENCAS = [("albinismo", [0.01]), ("fenilcetonúria", [0.01]), ("fibrose cística", [0.02, 0.025]), ("surdez hereditária recessiva", [0.01, 0.02]),
            ("hemocromatose hereditária", [0.04, 0.05]), ("uma doença genética recessiva hipotética", [0.04, 0.05, 0.1])]


def fam_hw_heterozigotos(r):
    while True:
        dn, qs = r.choice(_DOENCAS); q = r.choice(qs); inv = round(1 / q ** 2); q2 = 1 / inv; modo = r.choice(["pct", "num"]); pop = inv * r.choice([1, 2, 5, 10])
        if pop > 100000: continue
        het = 2 * (1 - q) * q; esc = 100 if modo == "pct" else pop
        pool = [(q * esc, "tomou a frequência do alelo recessivo (q) como a dos heterozigotos"), (q2 * esc, "informou a frequência dos homozigotos recessivos (q²)"), (2 * q * q * esc, "calculou 2q² em vez de 2pq"),
                ((1 - q) ** 2 * esc, "calculou a frequência dos homozigotos dominantes (p²)"), (2 * q * esc, "esqueceu de multiplicar por p (usou 2q)"), ((1 - q) * esc, "informou a frequência do alelo dominante (p)"),
                ((1 - q2) * esc, "informou o complemento dos afetados (1 − q²)"), ((1 - q) * q * esc, "esqueceu o fator 2 (usou pq)")]
        ds = _lim(r, pool, het * esc, teto=esc)
        if ds: break
    freq = f"1 em cada {N(inv)}"
    base = f"Em uma população em equilíbrio de Hardy-Weinberg, {freq} dos indivíduos manifesta {dn}, característica determinada por um alelo recessivo."
    if modo == "pct":
        enun = f"{base} Qual é, aproximadamente, a porcentagem de indivíduos portadores heterozigotos (assintomáticos) dessa população?"; c = round(het * 100, 2); f = lambda v: N(v) + "%"
    else:
        enun = f"{base} Em uma cidade isolada com {N(pop)} habitantes dessa população, quantos portadores heterozigotos (assintomáticos) são esperados?"; c = round(het * pop, 2); f = lambda v: N(v) + " indivíduo(s)"
    ds = [(round(v, 2), w) for v, w in ds]
    return D(enun, c, f, ds, f"q² = {BR(q2, 6)} → q = {BR(q, 3)}; p = 1 − q = {BR(1 - q, 3)}; heterozigotos = 2pq = 2·{BR(1 - q, 3)}·{BR(q, 3)} = {BR(het, 5)}" + (f" = {N(het * 100)}%." if modo == "pct" else f"; ×{N(pop)} = {N(het * pop)}."),
             "medio", cd(f"import math", f"q2={q2}; pop={pop}; modo='{modo}'", "q=math.sqrt(q2); p=1-q", "het=1-p**2-q**2", "correta=round(het*(100 if modo=='pct' else pop),2)", "valores=[VALS]"))


# ---------- Educação Física: Karvonen ----------
_ATLETAS = [("uma corredora amadora", 20, 55, [60, 65, 70, 75, 80]), ("um ciclista recreativo", 20, 62, [60, 65, 70, 75]), ("um aluno do ensino médio em aula de Educação Física", 15, 18, [50, 60, 65, 70]),
            ("uma pessoa iniciando um programa de caminhada", 30, 70, [50, 60, 65]), ("um nadador de equipe escolar", 12, 17, [60, 65, 70, 75, 80]), ("uma professora que treina para uma meia maratona", 28, 55, [65, 70, 75, 80, 85]),
            ("um praticante de hidroginástica", 40, 75, [50, 60, 65]), ("um jogador de futsal em período de condicionamento", 16, 35, [65, 70, 75, 80, 85])]


def fam_karvonen_fc_treino(r):
    while True:
        ctx, a0, a1, ps = r.choice(_ATLETAS); idade = r.randint(a0, a1); rep = r.randint(52, 82); p = r.choice(ps); modo = r.choice(["alvo", "reserva"])
        fmax = 220 - idade; res = fmax - rep; alvo = rep + res * p / 100
        if alvo != int(alvo): continue
        if modo == "alvo":
            c = alvo; pool = [(fmax * p / 100, "aplicou o percentual à FC máxima, sem considerar a FC de repouso"), (res * p / 100, "esqueceu de somar a FC de repouso ao percentual da reserva"), (fmax * p / 100 + rep, "somou a FC de repouso ao percentual da FC máxima"),
                              (float(fmax), "informou a FC máxima estimada"), (rep * p / 100 + res, "aplicou o percentual à FC de repouso em vez de à reserva"), (float(rep + res * p / 100 + rep), "somou a FC de repouso duas vezes"),
                              (float(res), "informou a FC de reserva inteira, sem aplicar o percentual"), (fmax * (p / 100) ** 2, "aplicou o percentual duas vezes à FC máxima")]
        else:
            c = res; pool = [(float(fmax), "informou a FC máxima, sem descontar a de repouso"), (float(fmax + rep), "somou a FC de repouso em vez de subtraí-la"), (float(fmax - 2 * rep), "descontou a FC de repouso duas vezes"),
                             (float(rep), "informou a própria FC de repouso"), (float(fmax - idade), "subtraiu a idade, e não a FC de repouso, da FC máxima"), (float(220 - rep), "subtraiu a FC de repouso de 220, sem descontar a idade")]
        ds = _lim(r, [(float(round(v)), w) for v, w in pool], c)
        if ds: break
    if modo == "alvo":
        enun = f"Para prescrever o treino de {ctx}, de {idade} anos e FC de repouso de {rep} bpm, usa-se o método de Karvonen com FC máxima estimada por 220 − idade. Qual é a frequência cardíaca de treino para uma intensidade de {p}% da FC de reserva?"
        f = _fm("bpm"); passos = f"FCmáx = 220 − {idade} = {fmax} bpm; FC de reserva = {fmax} − {rep} = {res} bpm; FC de treino = {rep} + {p}%·{res} = {N(alvo)} bpm."
        cod = cd(f"idade={idade}; rep={rep}; p={p}", "fmax=220-idade", "correta=round((1-p/100)*rep+(p/100)*fmax,2)", "valores=[VALS]")
    else:
        enun = f"Em uma avaliação, {ctx}, de {idade} anos, registrou FC de repouso de {rep} bpm. Estimando a FC máxima por 220 − idade, qual é a sua frequência cardíaca de reserva?"
        f = _fm("bpm"); passos = f"FCmáx = 220 − {idade} = {fmax} bpm; FC de reserva = FCmáx − FCrepouso = {fmax} − {rep} = {res} bpm."
        cod = cd(f"idade={idade}; rep={rep}", "correta=float((220-idade)-rep)", "valores=[VALS]")
    return D(enun, c, f, ds, passos, "medio", cod)


# ---------- Saúde pública / SUS: indicadores epidemiológicos ----------
# agravo: (incidência máx. por 100 mil/ano, letalidade mín. %, letalidade máx. %) — letalidade None = não usado no modo letal
_AGRAVOS = {"dengue": (1000, 0.03, 0.3), "tuberculose": (100, 3, 8), "hanseníase": (40, None, None), "sarampo": (50, None, None), "hepatite A": (60, None, None),
            "leptospirose": (20, 5, 15), "meningite": (40, 5, 15), "sífilis adquirida": (150, None, None)}
# crônico: (prevalência mín., máx. por 100 mil)
_CRONICOS = {"hipertensão arterial em acompanhamento": (4000, 15000), "diabetes mellitus em acompanhamento": (1500, 6000), "tuberculose em tratamento": (15, 60), "hanseníase em tratamento": (5, 40)}
_LUG = ["um município", "uma região de saúde", "um distrito sanitário", "uma cidade do interior"]


def fam_sus_indicadores(r):
    modo = r.choice(["incid", "prev", "letal", "infantil"]); lug = r.choice(_LUG)
    while True:
        P = r.choice([40000, 60000, 80000, 120000, 150000, 200000, 350000, 500000, 800000])
        if lug == "uma região de saúde" and P < 120000: continue
        if modo == "incid":
            ag = r.choice(["tuberculose", "hanseníase", "sífilis adquirida"]); bmax = int(P * _AGRAVOS[ag][0] / 1e5)
            if bmax < 20: continue
            B = r.randint(max(5, bmax // 8), bmax); A = r.randint(5, max(6, B)); c = round(B / P * 1e5, 2); u = "por 100 mil habitantes"
            pool = [((A + B) / P * 1e5, "somou os casos já existentes aos novos (calculou a prevalência)"), (B / P * 1e3, "usou a base de 1.000 habitantes em vez de 100 mil"), (B / (A + B) * 100, "calculou a proporção de casos novos entre todos os casos"),
                    (B / P * 1e4, "usou a base de 10 mil habitantes em vez de 100 mil"), (B / P * 1e6, "usou a base de 1 milhão de habitantes em vez de 100 mil"), ((B - A) / P * 1e5, "subtraiu os casos prévios dos casos novos"), (B / 12 / P * 1e5, "dividiu os casos novos por 12 meses")]
            enun = f"Em {lug} com {N(P)} habitantes (população em risco no período), havia {A} casos de {ag} em acompanhamento no início do ano e foram notificados {B} casos novos ao longo do ano. Qual foi a taxa de incidência anual, por 100 mil habitantes?"
            passos = f"Incidência = casos novos/população em risco × 100.000 = {B}/{N(P)}·100.000 = {BR(c)} por 100 mil habitantes. Os {A} casos prévios não entram no numerador."
            cod = cd(f"P={P}; antigos={A}; novos={B}", "correta=round(novos*100000/P,2)", "valores=[VALS]")
        elif modo == "prev":
            ag = r.choice(list(_CRONICOS)); lo, hi = _CRONICOS[ag]; tlo, thi = math.ceil(P * lo / 1e5), int(P * hi / 1e5)
            if thi < max(tlo, 6): continue
            T = r.randint(max(tlo, 6), thi); Nw = r.randint(1, max(1, min(T // 6, P // 4000))); c = round(T / P * 1e5, 2); u = "por 100 mil habitantes"
            pool = [(Nw / P * 1e5, "usou apenas os casos novos (calculou a incidência)"), (T / P * 1e3, "usou a base de 1.000 habitantes em vez de 100 mil"), ((T - Nw) / P * 1e5, "descontou os casos novos do total de casos existentes"),
                    (T / P * 1e4, "usou a base de 10 mil habitantes em vez de 100 mil"), (T / P * 1e6, "usou a base de 1 milhão de habitantes em vez de 100 mil"), ((T + Nw) / P * 1e5, "somou os casos novos aos casos existentes, contando-os duas vezes")]
            enun = f"Em {lug} com {N(P)} habitantes, em uma data de referência havia {N(T)} pessoas com {ag}, das quais {Nw} {'foi diagnosticada' if Nw == 1 else 'foram diagnosticadas'} no último mês. Qual é a prevalência nessa data, por 100 mil habitantes?"
            passos = f"Prevalência = casos existentes (novos e antigos)/população × 100.000 = {N(T)}/{N(P)}·100.000 = {BR(c)} por 100 mil habitantes."
            cod = cd(f"P={P}; total={T}; novos_mes={Nw}", "correta=round(total/P*100000,2)", "valores=[VALS]")
        elif modo == "letal":
            ag = r.choice([k for k, v in _AGRAVOS.items() if v[1] is not None]); imax, lo, hi = _AGRAVOS[ag]; cmax = int(P * imax / 1e5)
            if cmax < 80: continue
            C = r.randint(max(80, cmax // 5), cmax); olo, ohi = math.ceil(C * lo / 100), int(C * hi / 100)
            if ohi < max(olo, 1): continue
            O = r.randint(max(olo, 1), ohi); c = round(O / C * 100, 2); u = "%"
            pool = [(O / P * 100, "dividiu os óbitos pela população total (mortalidade geral) em vez dos casos"), (O / (C - O) * 100, "dividiu os óbitos apenas pelos casos que sobreviveram"), ((C - O) / C * 100, "informou a proporção de sobreviventes"),
                    (O / (C + O) * 100, "dividiu os óbitos pela soma de casos e óbitos"), (O / C * 1000, "usou a base de 1.000 em vez de 100"), (O / C, "informou a fração, sem multiplicar por 100")]
            enun = f"Em {lug} com {N(P)} habitantes, foram confirmados {N(C)} casos de {ag} em um ano, com {O} óbitos pela doença. Qual é a letalidade, em porcentagem?"
            passos = f"Letalidade = óbitos pela doença/casos confirmados × 100 = {O}/{N(C)}·100 = {BR(c)}%."
            cod = cd(f"pop={P}; casos={C}; obitos={O}", "correta=round(obitos/casos*100,2)", "valores=[VALS]")
        else:
            NV = int(P * r.randint(10, 18) / 1000); On = r.randint(max(2, int(NV * .004)), max(3, int(NV * .009))); Op = r.randint(max(2, int(NV * .002)), max(3, int(NV * .005))); O = On + Op; c = round(O / NV * 1000, 2); u = "por mil nascidos vivos"
            pool = [(On / NV * 1000, "contou apenas os óbitos neonatais (menores de 28 dias)"), (O / NV * 100, "usou a base de 100 em vez de 1.000 nascidos vivos"), (O / P * 1000, "dividiu pelos habitantes totais em vez dos nascidos vivos"),
                    (Op / NV * 1000, "contou apenas os óbitos pós-neonatais (28 dias a 11 meses)"), (O / NV * 1e5, "usou a base de 100 mil em vez de 1.000 nascidos vivos"), ((On + O) / NV * 1000, "contou os óbitos neonatais duas vezes")]
            enun = f"Em {lug} com {N(P)} habitantes, nasceram {N(NV)} crianças vivas em um ano. No mesmo ano, ocorreram {On} óbitos de crianças com até 27 dias de vida e {Op} óbitos entre 28 dias e 11 meses. Qual é a taxa de mortalidade infantil, por mil nascidos vivos?"
            passos = f"Óbitos em menores de 1 ano = {On} + {Op} = {O}; TMI = {O}/{N(NV)}·1.000 = {BR(c)} por mil nascidos vivos."
            cod = cd(f"nv={NV}; neonatais={On}; pos_neonatais={Op}", "correta=round((neonatais+pos_neonatais)*1000/nv,2)", "valores=[VALS]")
        ds = _lim(r, [(round(v, 2), w) for v, w in pool], c, minimo=0.005, teto=100 if modo == "letal" else None)
        if ds: break
    return D(enun, c, _fm(u) if u != "%" else (lambda v: N(v) + "%"), ds, passos, "medio", cod)


# ---------- Geografia: densidade demográfica e crescimento vegetativo ----------
# lugar: (descrição, áreas possíveis em km², densidade mín., máx.)
_LUGARES = [("Uma ilha turística", [120, 250, 400, 800], 60, 900), ("Um município litorâneo", [120, 250, 400, 800, 1500], 60, 900), ("Uma região metropolitana", [1500, 2400, 5000, 12000], 150, 900),
            ("Um estado do interior", [5000, 12000], 8, 120), ("Um país insular", [250, 400, 800, 1500, 2400, 5000, 12000], 100, 900), ("Uma cidade do agreste", [120, 250, 400, 800, 1500], 8, 120),
            ("Um distrito industrial", [120, 250, 400], 8, 300)]


def fam_densidade_crescimento_vegetativo(r):
    modo = r.choice(["dens_km", "cresc"])  # dens_ha removido na revisao 3: distratores so de virgula deslocada
    while True:
        if modo == "dens_km":
            a1, a2 = r.sample([80, 120, 200, 300, 450, 600, 900, 1500, 2400], 2); d1, d2 = r.sample(range(10, 800, 10), 2); p1, p2 = d1 * a1, d2 * a2
            if (p1 + p2) % (a1 + a2): continue  # correta inteira: sem pista de formato
            c = (p1 + p2) // (a1 + a2)
            pool = [((d1 + d2) / 2, "calculou a média simples das duas densidades"), ((p1 + p2) / max(a1, a2), "dividiu a população total apenas pela maior área"), (float(d1), "usou a densidade da primeira área, ignorando a segunda"),
                    ((p1 + p2) / abs(a1 - a2), "dividiu a população total pela diferença entre as áreas"), (float(d1 + d2), "somou as densidades dos dois municípios"), (c / 2, "dividiu a densidade por 2 (número de municípios)"), (float(d2), "usou a densidade da segunda área, ignorando a primeira")]
            enun = f"Dois municípios vizinhos formam uma microrregião: o primeiro tem {N(p1)} habitantes em {N(a1)} km² e o segundo, {N(p2)} habitantes em {N(a2)} km². Qual é a densidade demográfica da microrregião, em hab/km²?"
            passos = f"População total = {N(p1)} + {N(p2)} = {N(p1 + p2)}; área total = {N(a1)} + {N(a2)} = {N(a1 + a2)} km²; densidade = {N(p1 + p2)}/{N(a1 + a2)} = {BR(c)} hab/km²."
            cod = cd(f"pops=[{p1},{p2}]; areas_km2=[{a1},{a2}]", "correta=round(sum(pops)/sum(areas_km2),2)", "valores=[VALS]")
        elif modo == "dens_ha":
            lug, As, dlo, dhi = r.choice(_LUGARES); A = r.choice(As); d = r.randint(dlo, dhi); pop = d * A; c = float(d); ha = A * 100
            pool = [(pop / ha, "não converteu hectares em km² (usou a área em ha direto)"), (pop / (ha / 10), "converteu hectares em km² dividindo por 10"), (pop / (ha * 100), "multiplicou a área por 100 em vez de dividir"),
                    (pop / (ha / 1000), "converteu hectares em km² dividindo por 1.000"), (pop / (ha / 10000), "converteu hectares em km² dividindo por 10.000 (1 ha = 10.000 m²)"),
                    (pop / (ha / 100000), "converteu hectares em km² dividindo por 100.000")]
            enun = f"{lug} tem {N(pop)} habitantes e área de {N(ha)} hectares (1 km² = 100 ha). Qual é a densidade demográfica, em hab/km²?"
            passos = f"Área = {N(ha)}/100 = {N(A)} km²; densidade = {N(pop)}/{N(A)} = {N(d)} hab/km²."
            cod = cd(f"pop={pop}; area_ha={ha}", "area_km2=area_ha/100", "correta=round(pop/area_km2,2)", "valores=[VALS]")
        else:
            pop = r.choice([200000, 500000, 800000, 1200000, 2500000, 4000000]); nas = round(pop * r.choice([0.011, 0.013, 0.015, 0.018, 0.02, 0.022])); obi = round(pop * r.choice([0.004, 0.005, 0.006, 0.007, 0.008, 0.009]))
            emi = round(pop * r.choice([0.001, 0.002, 0.003, 0.004])); imi = round(pop * r.choice([0.001, 0.002, 0.003, 0.005])); c = round((nas - obi) * 100 / pop, 3)
            if nas <= obi: continue
            pool = [((nas - obi + imi - emi) / pop * 100, "incluiu o saldo migratório (calculou o crescimento total)"), (nas / pop * 100, "usou apenas os nascimentos (taxa de natalidade)"), ((nas - obi) / pop * 1000, "usou a base de 1.000 (‰) mas apresentou como porcentagem"),
                    (obi / pop * 100, "usou apenas os óbitos (taxa de mortalidade)"), ((nas + obi) / pop * 100, "somou nascimentos e óbitos em vez de subtraí-los"), ((nas - obi) / pop, "informou a fração, sem multiplicar por 100"),
                    ((nas - obi + imi) / pop * 100, "somou os imigrantes ao saldo de nascimentos e óbitos"), ((nas - obi) / pop * 1e4, "usou a base de 10 mil em vez de 100"), ((nas - obi - emi) / pop * 100, "descontou os emigrantes do saldo vegetativo"),
                    ((nas + imi) / pop * 100, "somou nascimentos e imigrantes, sem descontar os óbitos")]
            enun = f"Em um ano, uma cidade de {N(pop)} habitantes registrou {N(nas)} nascimentos e {N(obi)} óbitos, além de {N(imi)} imigrantes e {N(emi)} emigrantes. Qual foi a taxa de crescimento vegetativo, em porcentagem da população?"
            passos = f"Crescimento vegetativo = nascimentos − óbitos (a migração não entra) = {N(nas)} − {N(obi)} = {N(nas - obi)}; taxa = {N(nas - obi)}/{N(pop)} = {BR(c, 3)}%."
            cod = cd(f"pop={pop}; nasc={nas}; obitos={obi}; imigrantes={imi}; emigrantes={emi}", "saldo_vegetativo=nasc-obitos", "correta=round(saldo_vegetativo*100/pop,3)", "valores=[VALS]")
        ds = _lim(r, [(round(v) if modo == "dens_km" else round(v, 3), w) for v, w in pool], c, minimo=10 if modo == "dens_km" else 0.0005)
        if ds: break
    if modo == "cresc": return D(enun, c, lambda v: BR(v, 3) + "%", ds, passos, "medio", cod)
    return D(enun, c, _fm("hab/km²"), ds, passos, "medio", cod)


# ---------- Geografia: escala cartográfica ----------
def fam_escala_cartografica(r):
    modo = r.choice(["real", "mapa", "area", "denom"])
    while True:
        E = r.choice([25000, 50000, 100000, 250000, 500000, 1000000, 2000000])
        m = r.choice([2, 3, 4, 5, 6, 8, 10, 12.5, 15] + ([2.5, 3.5, 4.5, 6.5, 7.5, 9.5, 11.5] if modo == "mapa" else []) if modo != "area" else [2, 3, 4, 5, 6, 8, 10, 12, 15, 20, 25, 30, 40, 50, 80])
        if abs(round(m * E / 1e5, 2) - m * E / 1e5) > 1e-9: continue  # distância real exata em 2 casas
        if modo == "area" and (abs(round(m * E * E / 1e10, 2) - m * E * E / 1e10) > 1e-9 or m * E * E / 1e10 < 1): continue  # área exata em 2 casas e >= 1 km²
        if modo == "real":
            c = round(m * E / 1e5, 2)
            pool = [(m * E / 1e3, "dividiu por 1.000, tratando 1 km como 1.000 cm"), (m * E / 100, "dividiu por 100 (converteu cm em m, e não em km)"), (m / E * 1e5, "dividiu pela escala em vez de multiplicar"), (m * E / 1e4, "dividiu por 10.000, tratando 1 km como 10.000 cm"),
                    (m * E / 1e6, "dividiu por 1.000.000, tratando 1 km como 1.000.000 cm"), (m * E / 1e7, "dividiu por 10.000.000, tratando 1 km como 10^7 cm"),
                    (float(m), "informou a medida do mapa sem aplicar a escala"), (E / 1e5, "converteu apenas a escala em km, sem multiplicar pela medida"), (c * 1.609, "converteu km em milhas multiplicando por 1,609 em vez de dividir"), (c / 1.609, "converteu o resultado de km para milhas (÷ 1,609)")]
            enun = f"Em um mapa na escala 1:{N(E)}, duas cidades distam {N(m)} cm. Qual é a distância real entre elas, em km?"
            passos = f"Distância real = {N(m)} cm × {N(E)} = {N(m * E)} cm = {N(c)} km (1 km = 100.000 cm)."; f = _fm("km")
            cod = cd(f"E={E}; cm_mapa={m}", "cm_real=cm_mapa*E", "correta=round(cm_real/100000,2)", "valores=[VALS]")
        elif modo == "mapa":
            D_ = round(m * E / 1e5, 2); c = round(D_ * 1e5 / E, 2)
            pool = [(D_ * 1e3 / E, "converteu km em cm multiplicando por 1.000"), (D_ * 100 / E, "converteu km em cm multiplicando por 100"), (D_ * 1e6 / E, "converteu km em cm multiplicando por 1.000.000"), (D_ * 1e7 / E, "converteu km em cm multiplicando por 10.000.000"),
                    (D_ * 1e4 / E, "converteu km em cm multiplicando por 10.000"), (D_ * E / 1e5, "multiplicou os km pela escala e dividiu por 100.000"),
                    (D_, "manteve o valor em km, sem aplicar a escala"), (1 / c, "inverteu a razão (dividiu 1 pelo resultado)"), (D_ * 1.609 * 1e5 / E, "converteu km em milhas (× 1,609) antes de aplicar a escala"), (D_ / 1.609 * 1e5 / E, "tratou os km como milhas (÷ 1,609) antes de aplicar a escala"), (c * 2.54, "expressou o resultado como se estivesse em polegadas (× 2,54)"), (c / 2.54, "converteu o resultado de cm para polegadas (÷ 2,54)")]
            enun = f"Dois portos distam {N(D_)} km em linha reta. Em um mapa na escala 1:{N(E)}, qual será a distância entre eles, em cm?"
            passos = f"{N(D_)} km = {N(D_ * 1e5)} cm; distância no mapa = {N(D_ * 1e5)}/{N(E)} = {N(c)} cm."; f = _fm("cm")
            cod = cd(f"E={E}; km_real={D_}", "correta=round(km_real*100000/E,2)", "valores=[VALS]")
        elif modo == "area":
            c = round(m * E * E / 1e10, 2)
            pool = [(m * E / 1e5, "multiplicou a área pela escala (sem elevar ao quadrado) e converteu cm em km (÷ 100.000)"), (m * E * E / 1e5, "elevou a escala ao quadrado mas dividiu por 100.000 (converteu como distância)"), (m * E * E / 1e8, "usou 1 km² = 100.000.000 cm² por engano"),
                    (m * E * E / 1e12, "usou 1 km² = 10^12 cm² por engano"), (m * E * E / 1e11, "usou 1 km² = 10^11 cm² por engano"), (m * E * E / 1e9, "usou 1 km² = 10^9 cm² por engano")]
            enun = f"Em um mapa na escala 1:{N(E)}, uma reserva ambiental ocupa {N(m)} cm². Qual é a área real da reserva, em km²? (1 km² = 10¹⁰ cm²)"
            passos = f"Escalas de área variam com o quadrado: {N(m)}·{N(E)}² cm² = {N(m * E * E)} cm² = {N(c)} km²."; f = _fm("km²")
            cod = cd(f"E={E}; cm2_mapa={m}", "cm2_real=cm2_mapa*E**2", "correta=round(cm2_real/1e10,2)", "valores=[VALS]")
        else:
            Dk = round(m * E / 1e5, 2); c = float(E)
            pool = [(Dk * 1e3 / m, "converteu km em cm multiplicando por 1.000"), (Dk * 1e2 / m, "converteu km em cm multiplicando por 100"), (Dk * 1e6 / m, "converteu km em cm multiplicando por 1.000.000"), (Dk * 1e7 / m, "converteu km em cm multiplicando por 10.000.000"),
                    (Dk * 1e4 / m, "converteu km em cm multiplicando por 10.000"),
                    (Dk * 1e5, "usou a distância real em cm sem dividir pelos cm do mapa"), (Dk * 1e5 * m, "multiplicou a distância real em cm pelos cm do mapa"), (Dk / m, "dividiu os km pelos cm do mapa, sem converter unidades")]
            enun = f"Uma distância real de {N(Dk)} km está representada por {N(m)} cm em um mapa. Qual é o denominador N da escala 1:N desse mapa?"
            passos = f"{N(Dk)} km = {N(Dk * 1e5)} cm; escala = {N(m)} : {N(Dk * 1e5)} = 1 : {N(Dk * 1e5 / m)}."; f = N
            cod = cd(f"km_real={Dk}; cm_mapa={m}", "correta=round(km_real*100000/cm_mapa,2)", "valores=[VALS]")
        pl = [(round(v, 2), w) for v, w in pool]
        for _ in range(30):  # evita a correta sempre ser a alternativa de texto mais curto (pista de formato)
            ds = _lim(r, pl, c, minimo=0.01)
            if not ds: break
            if len(f(c)) >= min(len(f(v)) for v, _w in ds) or r.random() < .1: break
        if ds: break
    return D(enun, c, f, ds, passos, "medio", cod)


# ---------- Química: reagente limitante ----------
_REACOES = [("2 H₂ + O₂ → 2 H₂O", "H₂", 2, 2.0, "O₂", 1, 32.0, "H₂O", 2, 18.0), ("N₂ + 3 H₂ → 2 NH₃", "N₂", 1, 28.0, "H₂", 3, 2.0, "NH₃", 2, 17.0), ("CH₄ + 2 O₂ → CO₂ + 2 H₂O", "CH₄", 1, 16.0, "O₂", 2, 32.0, "CO₂", 1, 44.0),
            ("2 Mg + O₂ → 2 MgO", "Mg", 2, 24.0, "O₂", 1, 32.0, "MgO", 2, 40.0), ("4 Al + 3 O₂ → 2 Al₂O₃", "Al", 4, 27.0, "O₂", 3, 32.0, "Al₂O₃", 2, 102.0), ("C₃H₈ + 5 O₂ → 3 CO₂ + 4 H₂O", "C₃H₈", 1, 44.0, "O₂", 5, 32.0, "CO₂", 3, 44.0),
            ("2 Na + Cl₂ → 2 NaCl", "Na", 2, 23.0, "Cl₂", 1, 71.0, "NaCl", 2, 58.5), ("S + O₂ → SO₂", "S", 1, 32.0, "O₂", 1, 32.0, "SO₂", 1, 64.0)]
_CTX_Q = ["Em um sistema reacional fechado", "Em um experimento controlado", "Em um reator de bancada", "Em uma reação conduzida em laboratório", "Em um ensaio com reagentes puros"]


def fam_reagente_limitante_massa(r):
    modo = r.choice(["prod", "exc"])
    while True:
        eq, A, a, MA, B, b, MB, P, p, MP = r.choice(_REACOES)
        if r.random() < .5: A, a, MA, B, b, MB = B, b, MB, A, a, MA  # alterna qual reagente limita
        xi = r.choice([0.5, 1, 1.5, 2, 2.5, 3, 4, 5]); f = r.choice([1.25, 1.5, 2, 3])
        mA = a * xi * MA; mB = b * xi * f * MB  # A limita; B em excesso
        prod = p * xi * MP; sobra = mB - b * xi * MB
        if r.random() < .5: A, a, MA, B, b, MB, mA, mB = B, b, MB, A, a, MA, mB, mA
        if any(abs(round(x, 2) - x) > 1e-9 or x > 500 for x in (mA, mB)): continue  # massa exibida = massa usada; porte de bancada
        nA, nB = mA / MA, mB / MB; lim_A = nA / a <= nB / b
        if modo == "prod":
            c = round(prod, 2); outro = max(nA / a, nB / b)
            pool = [(outro * p * MP, "calculou a massa de produto a partir do reagente em excesso"), (min(nA, nB) * MP, "ignorou os coeficientes estequiométricos da equação"), (mA + mB, "somou as massas dos dois reagentes, supondo que todo o reagente foi consumido"),
                    (min(nA / a, nB / b) * MP, "esqueceu o coeficiente do produto (usou 1 mol de produto por mol de reação)"), (min(nA / a, nB / b) * p * MP * 2, "dobrou a quantidade de produto formada"), (min(nA / a, nB / b) * p * MP / 2, "tomou metade da quantidade de produto formada"),
                    (min(nA / a, nB / b) * MP / p, "dividiu pelo coeficiente do produto em vez de multiplicar"), (min(nA, nB) * MP / p, "ignorou os coeficientes dos reagentes e dividiu pelo do produto"), (min(mA, mB) * MP / max(MA, MB), "relacionou as massas diretamente pela razão de massas molares, sem mols")]
        else:
            ex = B if lim_A else A; mex = mB if lim_A else mA; Mex = MB if lim_A else MA; cex = b if lim_A else a; mlim = mA if lim_A else mB; xl = min(nA / a, nB / b)
            c = round(sobra, 2); pool = [(mex, "informou a massa inicial do reagente em excesso"), (mex - xl * Mex, "ignorou o coeficiente do reagente em excesso ao calcular o consumo (consumiu apenas 1 mol dele por mol de reação)"), (prod, "informou a massa de produto formada"),
                                         (c / cex, "dividiu a massa que sobra pelo coeficiente do reagente em excesso"), (c / Mex, "informou a quantidade de mols que sobra, em vez da massa"), (mex - mlim, "descontou a massa do reagente limitante da massa do excesso"), (mlim, "informou a massa do reagente limitante"), (c * 2, "dobrou a massa que sobra")]
        ds = _lim(r, [(round(v, 2), w) for v, w in pool], c)
        if ds and c > 0: break
    ctx = r.choice(_CTX_Q)
    nome_ex = (B if lim_A else A)
    if modo == "prod":
        enun = f"{ctx}, {N(mA)} g de {A} reagem com {N(mB)} g de {B}, conforme a equação balanceada {eq} (massas molares em g/mol: {A} = {N(MA)}; {B} = {N(MB)}; {P} = {N(MP)}). Considerando rendimento de 100%, qual é a massa de {P} formada?"
        passos = f"n({A}) = {N(mA)}/{N(MA)} = {BR(nA, 3)} mol; n({B}) = {N(mB)}/{N(MB)} = {BR(nB, 3)} mol. Divididos pelos coeficientes: {BR(nA / a, 3)} e {BR(nB / b, 3)}; limita o menor ({A if lim_A else B}). m({P}) = {p}·{BR(min(nA / a, nB / b), 3)}·{N(MP)} = {N(c)} g."
        cod = cd(f"eq=({a},{MA},{mA}),({b},{MB},{mB}),({p},{MP})", "(a,MA,mA),(b,MB,mB),(p,MP)=eq", "xi=min((mA/MA)/a,(mB/MB)/b)", "correta=round(xi*p*MP,2)", "valores=[VALS]")
    else:
        enun = f"{ctx}, {N(mA)} g de {A} reagem com {N(mB)} g de {B}, conforme a equação balanceada {eq} (massas molares em g/mol: {A} = {N(MA)}; {B} = {N(MB)}). Considerando rendimento de 100%, qual é a massa do reagente em excesso que sobra ao final da reação?"
        passos = f"n({A}) = {BR(nA, 3)} mol; n({B}) = {BR(nB, 3)} mol. Divididos pelos coeficientes: {BR(nA / a, 3)} e {BR(nB / b, 3)}; limita {A if lim_A else B}. Consumo do excesso ({nome_ex}) = {cex}·{BR(min(nA / a, nB / b), 3)}·{N(Mex)} = {N(mex - c)} g; sobra = {N(mex)} − {N(mex - c)} = {N(c)} g."
        cod = cd(f"(a,MA,mA)=({a},{MA},{mA}); (b,MB,mB)=({b},{MB},{mB})", "xi=min((mA/MA)/a,(mB/MB)/b)", "sobraA=mA-a*xi*MA; sobraB=mB-b*xi*MB", "correta=round(max(sobraA,sobraB),2)", "valores=[VALS]")
    return D(enun, c, _fm("g"), ds, passos, "dificil", cod)


# ---------- Física: colisão perfeitamente inelástica ----------
# cena, unidade, massas plausíveis, velocidade máx. do 1º corpo, nomes
_COLIS = [("Dois vagões de trem se acoplam após a colisão", "t", [20, 30, 40, 50, 60, 80], 6, ["o vagão A", "o vagão B"]), ("Dois carrinhos de laboratório ficam unidos após o choque", "kg", [1, 2, 3, 4, 5, 6, 8], 4, ["o carrinho 1", "o carrinho 2"]),
          ("Dois patinadores se agarram no gelo", "kg", [50, 60, 70, 80, 90], 5, ["o primeiro patinador", "o segundo patinador"]), ("Dois blocos de massa de modelar colidem e permanecem colados", "kg", [1, 2, 3, 4, 5, 8, 10], 5, ["o bloco X", "o bloco Y"])]


def fam_colisao_inelastica_momento(r):
    while True:
        cena, un, ms, vmax, nm = r.choice(_COLIS); tipo = r.choice(["parado", "mesmo", "oposto"])
        m1 = r.choice(ms); m2 = r.choice(ms); V = r.randint(1, vmax); v2 = 0 if tipo == "parado" else r.randint(1, min(10, vmax))
        sinal = -1 if tipo == "oposto" else 1
        num = V * (m1 + m2) - sinal * m2 * v2
        if num <= 0 or num % m1: continue
        v1 = num // m1
        if v1 > vmax or (tipo == "mesmo" and v1 <= v2): continue
        c = float(V)
        pool = [((v1 + v2) / 2, "calculou a média aritmética das velocidades (desconsiderou as massas)"), (float(v1 if tipo == "parado" else v1 + sinal * v2), "usou a soma/diferença das velocidades sem dividir pela massa total"),
                ((m1 * v1 + sinal * m2 * v2) / m2, "dividiu a quantidade de movimento pela massa do corpo que estava parado" if tipo == "parado" else "dividiu a quantidade de movimento total só pela massa do segundo corpo"), ((m1 * v1 + m2 * v2) / (m1 + m2), "somou as quantidades de movimento ignorando o sentido oposto"),
                (v1 / 2, "supôs massas iguais e dividiu a velocidade por 2"), (float(v1), "manteve a velocidade inicial do primeiro corpo"), ((m2 * v1 + sinal * m1 * v2) / (m1 + m2), "trocou as massas dos dois corpos na conservação da quantidade de movimento"),
                (v1 * math.sqrt(m1 / (m1 + m2)) if tipo == "parado" else -1, "conservou a energia cinética em vez da quantidade de movimento"), (float(m1 * v1 + sinal * m2 * v2), "não dividiu a quantidade de movimento total pela massa do conjunto"), (m1 * v1 / (m1 + m2), "desconsiderou a quantidade de movimento do segundo corpo"),
                ((m1 * v1 + sinal * m2 * v2) / (m1 * m2), "dividiu a quantidade de movimento total pelo produto das massas"), ((m1 * v1 + sinal * m2 * v2) / (2 * (m1 + m2)), "dividiu a quantidade de movimento pelo dobro da massa total (confundiu com a energia cinética, que tem o fator 1/2)"),
                (v1 / (m1 + m2), "dividiu a velocidade (e não a quantidade de movimento) pela massa total")]
        ds = _lim(r, [(round(v, 2), w) for v, w in pool], c)
        if ds: break
    if tipo == "parado": desc = f"{nm[0]}, de {m1} {un}, move-se a {v1} m/s e atinge {nm[1]}, de {m2} {un}, inicialmente parado"
    elif tipo == "mesmo": desc = f"{nm[0]}, de {m1} {un}, move-se a {v1} m/s e alcança {nm[1]}, de {m2} {un}, que se move no mesmo sentido a {v2} m/s"
    else: desc = f"{nm[0]}, de {m1} {un}, move-se a {v1} m/s e colide frontalmente com {nm[1]}, de {m2} {un}, que se move em sentido oposto a {v2} m/s"
    enun = f"{cena}: {desc}. Desprezando forças externas, qual é a velocidade do conjunto logo após a colisão, em m/s, no sentido do movimento do primeiro corpo?"
    ptxt = {"parado": f"{m1}·{v1} + 0", "mesmo": f"{m1}·{v1} + {m2}·{v2}", "oposto": f"{m1}·{v1} − {m2}·{v2}"}[tipo]
    return D(enun, c, _fm("m/s"), ds, f"Conservação da quantidade de movimento: {ptxt} = ({m1} + {m2})·V → {N(num)} = {m1 + m2}·V → V = {N(V)} m/s.", "medio",
             cd(f"m1={m1}; v1={v1}; m2={m2}; v2={v2}; sentido2={sinal}", "p=m1*v1+sentido2*m2*v2", "correta=round(p/(m1+m2),2)", "valores=[VALS]"))


FAMILIAS_V12 = {
    "genetica_dois_pares": ("biologia", "biologia.Leis de Mendel e padrões de herança", ["enem", "vestibular"], fam_genetica_dois_pares),
    "hw_heterozigotos": ("biologia", "biologia.Evolução", ["enem", "vestibular"], fam_hw_heterozigotos),
    "karvonen_fc_treino": ("educacao_fisica", "educacao_fisica.Sistema cardiorrespiratório e exercício", ["enem", "vestibular"], fam_karvonen_fc_treino),
    "sus_indicadores": ("saude_publica_sus", "saude_publica_sus.atencao_vigilancia", ["concurso"], fam_sus_indicadores),
    "densidade_crescimento_vegetativo": ("geografia", "geografia.Geografia humana", ["enem", "vestibular"], fam_densidade_crescimento_vegetativo),
    "escala_cartografica": ("geografia", "geografia.Território", ["enem", "vestibular"], fam_escala_cartografica),
    "reagente_limitante_massa": ("quimica", "quimica.Estequiometria", ["enem", "vestibular"], fam_reagente_limitante_massa),
    "colisao_inelastica_momento": ("fisica", "fisica.Dinâmica", ["enem", "vestibular"], fam_colisao_inelastica_momento),
}
