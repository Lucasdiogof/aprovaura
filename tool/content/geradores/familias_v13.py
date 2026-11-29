"""Famílias v13 (ciclo 29/11; revisadas após rev_fam_v12: pools amplos de erros e sorteio por posto numérico via _sorteia): 8 famílias de CÁLCULO por regra legal (trabalho, tributário, eleitoral, penal, proc. civil, educacional, previdenciário).
Contrato idêntico às anteriores; nao_certificada. Matéria jurídica: exige revisão humana (regra citada em `passos`; texto local conferido via fontes.py).
Pista de ordenação numérica: cada família monta um pool de erros conceituais com valores menores E maiores que a correta e _sorteia escolhe 3 de modo que o posto da correta varia."""
import datetime, math
from fractions import Fraction
from familias_v2 import BR, N, RS
from familias_v3 import _fm
from familias_v5 import D
from familias_v7 import cd

_dias = lambda v: f"{N(v)} " + ("dia" if v == 1 else "dias")
DIAS = ["segunda-feira", "terça-feira", "quarta-feira", "quinta-feira", "sexta-feira"]


def _sorteia(r, c, pool):
    """Sorteia 3 distratores de um pool [(valor, erro)] com o posto da correta (0..3 por valor) uniforme entre os postos viáveis.
    Exige valor > 0, distinto e afastado >=2% da correta; None se não houver 3 válidos."""
    ok = []
    for v, w in pool:
        if v > 0 and abs(v - c) >= 0.02 * max(1, abs(c)) and all(abs(v - o[0]) > 0.005 for o in ok): ok.append((v, w))
    lo = [x for x in ok if x[0] < c]; hi = [x for x in ok if x[0] > c]
    viav = [p for p in range(4) if len(lo) >= p and len(hi) >= 3 - p]
    if not viav: return None
    p = r.choice(viav)
    return r.sample(lo, p) + r.sample(hi, 3 - p)


# 1) CLT art. 59, §1º (hora extra >= 50%) e art. 73, caput e §1º (noturno +20%; hora de 52min30s)
def fam_horas_extras_noturno(r):
    while True:
        vh = r.randint(10, 45); sal = 220 * vh; modo = r.choice(["extra", "noturno"])
        cargo = r.choice(["Um auxiliar administrativo", "Uma operadora de caixa", "Um vigilante", "Uma técnica de enfermagem", "Um motorista", "Uma recepcionista"])
        if modo == "extra":
            n = r.randint(4, 30); c = round(n * vh * 1.5, 2)
            ds = _sorteia(r, c, [(round(n * vh * 1.2, 2), "aplicou 20% (adicional noturno) à hora extra"), (round(n * vh * 1.0, 2), "pagou as horas extras sem adicional"), (round(n * vh * 0.5, 2), "pagou apenas o adicional de 50%, sem a hora normal"),
                                 (round(n * vh * 2.0, 2), "dobrou o valor da hora normal"), (round(n * vh * 1.7, 2), "somou o adicional noturno de 20% ao de 50%, embora as horas sejam diurnas"),
                                 (round(n * sal / 200 * 1.5, 2), "dividiu o salário por 200, e não por 220, para achar a hora normal"), (round(n * vh * 2.25, 2), "aplicou o acréscimo de 50% duas vezes (sobre a hora já acrescida)")])
        else:
            k = r.choice([2, 4, 6, 8]); M = 105 * k // 2; c = round(k * vh * 1.2, 2)
            ds = _sorteia(r, c, [(round(M / 60 * vh * 1.2, 2), "não computou a hora noturna reduzida de 52min30s (usou hora de 60 minutos)"), (round(k * vh, 2), "reduziu a hora noturna, mas não pagou o acréscimo de 20%"), (round(k * vh * 0.2, 2), "pagou apenas o acréscimo de 20% das horas computadas, sem a hora normal"),
                                 (round(k * vh * 1.5, 2), "aplicou 50% (adicional de hora extra) em vez de 20%"), (round(M / 45 * vh * 1.2, 2), "usou hora noturna de 45 minutos em vez de 52min30s"), (round(k * vh * 2.0, 2), "aplicou acréscimo de 100% em vez de 20%")])
        if ds: break
    base = f"{cargo} recebe salário mensal de R$ {BR(sal, 0)}, para jornada contratual de 220 horas por mês."
    if modo == "extra":
        return D(f"{base} Em determinado mês, prestou {n} horas extras diurnas, com o adicional no mínimo legal (a hora normal é o salário dividido por 220). Qual é o valor devido pelas horas extras?", c, RS, ds,
                 f"CLT, art. 59, §1º: hora extra com acréscimo de, no mínimo, 50%. Hora normal = {BR(sal, 0)}/220 = R$ {BR(vh)}; hora extra = {BR(vh)}·1,5 = {BR(vh * 1.5)}; total = {n}·{BR(vh * 1.5)} = R$ {BR(c)}.", "facil",
                 cd(f"sal={sal}; n={n}", "hora=sal/220", "correta=round(n*hora*(1+50/100),2)", "valores=[VALS]"))
    h, m = divmod(M, 60)
    return D(f"{base} Em um mês, trabalhou {h}h{m:02d}min de relógio em horário noturno (entre 22h e 5h), em atividade urbana e sem revezamento. Considerando a hora normal diurna (salário dividido por 220) e o adicional noturno mínimo legal, qual é o valor total devido por esse período noturno?", c, RS, ds,
             f"CLT, art. 73, caput e §1º: adicional noturno de, no mínimo, 20% e hora noturna computada como 52min30s. Horas computadas = {M}/52,5 = {k}; hora noturna = {BR(vh)}·1,2 = {BR(vh * 1.2)}; total = {k}·{BR(vh * 1.2)} = R$ {BR(c)}.", "medio",
             cd(f"sal={sal}; minutos={M}", "hora=sal/220", "computadas=minutos/52.5", "correta=round(computadas*hora*1.2,2)", "valores=[VALS]"))


# 2) CLT art. 130 (dias de férias por faltas injustificadas), art. 143 (conversão de 1/3 em abono), CF art. 7º, XVII (terço constitucional)
_FX = [30, 24, 18, 12]


def _dias_ferias(f): return 30 if f <= 5 else 24 if f <= 14 else 18 if f <= 23 else 12


def fam_ferias_faltas(r):
    while True:
        f = r.randint(0, 32); d = _dias_ferias(f); sal = r.randrange(1800, 7201, 300); modo = r.choice(["dias", "gozo", "valor"]); i = _FX.index(d)
        sup = _FX[i - 1] if i > 0 else None; inf = _FX[i + 1] if i < 3 else None
        if modo == "dias":
            c = d
            pool = [(30, "ignorou as faltas e manteve os 30 dias"), (12, "aplicou a faixa mínima de 12 dias"), (d - d // 3, "subtraiu 1/3 de abono pecuniário dos dias de férias, que a pergunta não menciona"),
                    (d * 4 // 3, "somou 1/3 aos dias (confundiu o terço constitucional, que incide sobre a remuneração, com acréscimo de dias)"), (d * 3 // 2, "acrescentou 50% aos dias de férias")]
            if sup: pool.append((sup, "enquadrou na faixa imediatamente superior (menos faltas) do art. 130"))
            if inf: pool.append((inf, "enquadrou na faixa imediatamente inferior (mais faltas) do art. 130"))
            if d - f > 0: pool.append((d - f, "descontou as faltas dos dias de férias (vedado pelo art. 130, §1º)"))
            if f > 0: pool.append((d + f, "somou as faltas aos dias de férias"))
        elif modo == "gozo":
            c = d - d // 3
            pool = [(d // 3, "informou os dias convertidos em abono em vez dos dias a gozar"), (d - d // 2, "converteu metade (e não 1/3) dos dias em abono"), (d, "não descontou do gozo o terço convertido em abono"), (30, "ignorou a redução por faltas e não converteu abono (30 dias)"),
                    (20, "ignorou a redução por faltas (partiu de 30 dias e descontou o abono de 10)"), (d + d // 3, "somou o abono aos dias de férias em vez de descontá-lo")]
            if d - f > 0: pool.append((d - f, "descontou as faltas dos dias de férias (vedado pelo art. 130, §1º), em vez de converter o abono"))
        else:
            c = round(sal / 30 * d * 4 / 3, 2)
            pool = [(round(sal / 30 * d, 2), "esqueceu o acréscimo de 1/3 constitucional"), (round(sal / 30 * d / 3, 2), "pagou somente o terço constitucional"), (round(sal * 4 / 3, 2), "usou 30 dias de férias sem reduzir pelas faltas"),
                    (round(sal / 30 * d * 1.5, 2), "aplicou 50% de acréscimo em vez de 1/3"), (round(sal / 30 * d * 2, 2), "pagou as férias em dobro"), (round(c * 4 / 3, 2), "calculou o terço duas vezes (sobre a remuneração já acrescida)")]
            if inf: pool.append((round(sal / 30 * inf * 4 / 3, 2), "enquadrou na faixa imediatamente inferior de faltas (menos dias)"))
            if sup: pool.append((round(sal / 30 * sup * 4 / 3, 2), "enquadrou na faixa imediatamente superior de faltas (mais dias)"))
            if d - f > 0: pool.append((round(sal / 30 * (d - f) * 4 / 3, 2), "descontou as faltas dos dias de férias (vedado pelo art. 130, §1º)"))
        ds = _sorteia(r, c, pool)
        if ds: break
    ctx = r.choice(["Uma empregada", "Um empregado", "Uma costureira", "Um operador de máquinas"])
    fx = "nenhuma falta injustificada" if f == 0 else "1 falta injustificada" if f == 1 else f"{f} faltas injustificadas"
    base = f"{ctx} completou 12 meses de contrato, com {fx} ao serviço no período aquisitivo (sem ausências justificadas ou abonadas), salário fixo de R$ {BR(sal, 0)} e nenhuma verba variável."
    p130 = f"CLT, art. 130 (computam-se só as faltas injustificadas, art. 131): com {f} falta(s) injustificada(s), {d} dias corridos de férias."
    if modo == "dias": return D(f"{base} Segundo a CLT, a quantos dias corridos de férias tem direito?", c, _dias, ds, p130, "facil", cd(f"faltas={f}", "correta=30 if faltas<=5 else 24 if faltas<=14 else 18 if faltas<=23 else 12", "valores=[VALS]"))
    if modo == "gozo":
        return D(f"{base} Se converter em abono pecuniário o máximo permitido de suas férias, quantos dias de férias deverá efetivamente gozar?", c, _dias, ds, f"{p130} CLT, art. 143: pode converter 1/3 em abono = {d // 3} dias; gozo = {d} − {d // 3} = {c}.", "medio",
                 cd(f"faltas={f}", "dias=30 if faltas<=5 else 24 if faltas<=14 else 18 if faltas<=23 else 12", "correta=dias-dias//3", "valores=[VALS]"))
    return D(f"{base} Qual é o valor da remuneração das férias, incluindo o acréscimo constitucional (sem abono pecuniário)?", c, RS, ds, f"{p130} Remuneração = {BR(sal, 0)}/30·{d} = {BR(sal / 30 * d)}; CF, art. 7º, XVII: acréscimo de 1/3 → ·4/3 = R$ {BR(c)}.", "medio",
             cd(f"sal={sal}; faltas={f}", "dias=30 if faltas<=5 else 24 if faltas<=14 else 18 if faltas<=23 else 12", "correta=round(sal/30*dias*(1+1/3),2)", "valores=[VALS]"))


# 3) CTN art. 161, §1º (juros de mora de 1% ao mês, se a lei não dispuser de modo diverso) e art. 174 (prescrição em 5 anos da constituição definitiva)
# Prescrição: pergunta em MESES restantes (resposta em ano seria colada às demais pelo critério relativo de 1% do montar).
_MES = ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"]


def fam_ctn_juros_prescricao(r):
    while True:
        modo = r.choice(["juros", "prescricao"])
        if modo == "juros":
            P = r.randrange(2000, 30001, 500); m = r.randint(3, 24); c = round(P * 0.01 * m, 2)
            pool = [(round(P * (1.01 ** m - 1), 2), "capitalizou os juros (juros compostos), embora o enunciado peça juros simples"), (round(P * 0.01 * m / 12, 2), "tratou 1% como taxa anual"), (round(P * 0.01, 2), "aplicou 1% uma única vez, sem multiplicar pelos meses"),
                    (round(P + c, 2), "informou o montante em vez dos juros"), (round(P * 0.005 * m, 2), "usou 0,5% ao mês em vez de 1%"), (round(P * 0.02 * m, 2), "usou 2% ao mês em vez de 1%"), (round(c + P * 0.02, 2), "somou ao resultado um acréscimo de 2% sobre o principal, que o enunciado exclui")]
        else:
            Y = r.randint(2018, 2023); m1 = r.randint(1, 12); e = r.randint(6, 30); t = (Y * 12 + m1 - 1) + e; Y2, m2 = t // 12, t % 12 + 1; c = 60 - e
            pool = [(36 - e, "usou prazo de 3 anos"), (24 - e, "usou prazo de 2 anos"), (12 - e, "usou prazo de 1 ano"), (e, "informou os meses já decorridos"), (120 - e, "usou prazo de 10 anos em vez de 5"),
                    (72 - e, "usou prazo de 6 anos em vez de 5"), (240 - e, "usou prazo de 20 anos em vez de 5"), (60, "não descontou o tempo já decorrido"), (60 + e, "somou o tempo decorrido ao prazo")]
        ds = _sorteia(r, c, pool)
        if ds: break
    if modo == "juros":
        ctx = r.choice(["ICMS", "IPTU", "ISS", "IPVA", "IPI"])
        return D(f"Um contribuinte deixou de pagar no vencimento um crédito tributário de {ctx} de R$ {BR(P, 0)}. A lei do ente não dispõe sobre juros de mora de modo diverso. Aplicando-se o CTN, qual é o valor dos juros de mora (simples, sem multa) após {m} meses de atraso?", c, RS, ds,
                 f"CTN, art. 161, §1º: se a lei não dispuser de modo diverso, juros de mora de 1% ao mês. Juros simples = {BR(P, 0)}·0,01·{m} = R$ {BR(c)}.", "facil",
                 cd(f"P={P}; meses={m}", "taxa=0.01", "correta=round(P*taxa*meses,2)", "valores=[VALS]"))
    return D(f"O crédito tributário de um contribuinte foi constituído definitivamente em {_MES[m1 - 1]} de {Y}. Estamos em {_MES[m2 - 1]} de {Y2}. Considerando apenas a regra geral do CTN, sem qualquer causa de interrupção ou suspensão, e contando em meses inteiros, quantos meses ainda faltam para se consumar a prescrição da ação de cobrança desse crédito?", c, _fm("meses"), ds,
             f"CTN, art. 174: a ação de cobrança prescreve em 5 anos (60 meses), contados da constituição definitiva. Decorridos {e} meses; faltam 60 − {e} = {c}.", "medio",
             cd(f"Y={Y}; m1={m1}; Y2={Y2}; m2={m2}", "decorridos=(Y2-Y)*12+(m2-m1)", "correta=60-decorridos", "valores=[VALS]"))


# 4) Código Eleitoral arts. 106 (quociente eleitoral, arredondamento) e 107 (quociente partidário, fração desprezada)
def _q106(V, n): return V // n + (1 if 2 * (V % n) > n else 0)


_ORG = [("uma Câmara Municipal", 9, 46), ("uma Assembleia Legislativa", 24, 94), ("a Câmara dos Deputados (circunscrição estadual)", 8, 70)]  # CF art. 29, IV; art. 27; art. 45


def fam_quociente_eleitoral(r):
    while True:
        modo = r.choice(["qe", "qp"]); orgao, lo, hi = r.choice(_ORG); n = r.randint(lo, hi)
        if modo == "qe":
            f = r.randint(2000, 60000)
            e = r.choice([0, 1, n // 2, n // 2 + 1, n - 1]) if r.random() < 0.6 else r.randint(0, n - 1)
            V = n * f + e; p = r.randint(4, min(12, n - 2)); Z = round(V * r.choice([0.05, 0.08, 0.1, 0.15]))
            c = _q106(V, n)
            ds = _sorteia(r, c, [(_q106(V, n + 1), "dividiu por vagas + 1"), (_q106(V - Z, n), "descontou novamente os votos nulos dos votos válidos"), (_q106(V, n + p), "somou o número de partidos às vagas no divisor"),
                                 (_q106(V, 2 * n), "dividiu pelo dobro das vagas (contou titulares e suplentes)"), (_q106(V, max(1, n // 2)), "dividiu pela metade das vagas"), (_q106(V + Z, n), "incluiu os votos nulos no numerador (a lei usa os votos válidos)"), (_q106(V, p), "dividiu pelo número de partidos em vez do número de vagas"), (_q106(V, n - 1), "dividiu por vagas − 1")])
        else:
            f = r.randint(15000, 60000); frac_alta = r.choice([True, False]); e = r.randint(n // 2 + 1, n - 1) if frac_alta else r.randint(1, n // 2)
            V = n * f + e; qe = _q106(V, n); k = r.randint(3, max(3, n // 2)); Z = round(V * r.choice([0.08, 0.1, 0.15, 0.2]))
            t = r.choice([-1, 0, int(0.3 * qe), int(0.6 * qe), int(0.9 * qe)]); Vp = k * qe + t
            if Vp <= 0 or Vp >= V: continue
            c = Vp // qe
            ds = _sorteia(r, c, [(Vp // _q106(V, n - 1), "usou vagas − 1 no divisor do quociente eleitoral"), (Vp // _q106(V + Z, n), "incluiu os votos nulos no cálculo do quociente eleitoral"), (c - 1, "deixou uma vaga reservada às sobras antes de aplicar o quociente partidário"),
                                 (-(-Vp // qe), "arredondou o quociente partidário sempre para cima"), (_q106(Vp, qe), "arredondou o quociente partidário em vez de desprezar a fração"), (Vp // _q106(V, n + 1), "usou vagas + 1 no divisor do quociente eleitoral"),
                                 (int(Vp / (0.8 * qe)), "usou 80% do quociente eleitoral como divisor (condição de participação nas sobras)")])
        if ds: break
    reg = "desprezando-se a fração igual ou inferior a meio e arredondando-se para um a fração superior a meio"
    if modo == "qe":
        return D(f"Em eleição proporcional para {orgao} com {n} vagas, foram apurados {BR(V, 0)} votos válidos e {BR(Z, 0)} votos nulos, e disputaram {p} partidos. Segundo o Código Eleitoral (art. 106), o quociente eleitoral é o número de votos válidos dividido pelo de lugares a preencher, {reg}. Qual é o quociente eleitoral?", c, N, ds,
                 f"Art. 106: quociente eleitoral = votos válidos / lugares a preencher, desprezada a fração se igual ou inferior a meio e equivalente a um se superior: {BR(V, 0)}/{n} = {BR(V / n, 4)} → {BR(c, 0)}.", "medio",
                 cd(f"V={V}; n={n}", "from fractions import Fraction", "q=Fraction(V,n); base=q.numerator//q.denominator", "correta=base+(1 if q-base>Fraction(1,2) else 0)", "valores=[VALS]"))
    return D(f"Em eleição proporcional para {orgao} com {n} vagas, foram apurados {BR(V, 0)} votos válidos e {BR(Z, 0)} votos nulos. Um partido obteve {BR(Vp, 0)} votos sob a mesma legenda. Aplicando os arts. 106 e 107 do Código Eleitoral (quociente eleitoral calculado {reg}; quociente partidário com a fração desprezada), quantas vagas esse partido obtém pelo quociente partidário?", c, N, ds,
             f"Art. 106: QE = {BR(V, 0)}/{n} = {BR(V / n, 4)} → {BR(qe, 0)} (fração acima de meio vale um; igual ou inferior é desprezada). Art. 107: QP = {BR(Vp, 0)}/{BR(qe, 0)} = {BR(Vp / qe, 4)}, desprezada a fração = {c}.", "dificil",
             cd(f"V={V}; n={n}; Vp={Vp}", "from fractions import Fraction", "q=Fraction(V,n); base=q.numerator//q.denominator", "qe=base+(1 if q-base>Fraction(1,2) else 0)", "correta=Vp//qe", "valores=[VALS]"))


# 5) CP art. 69 (concurso material: somam-se as penas) e art. 71, caput (continuidade: a mais grave, aumentada de 1/6 a 2/3; fração pela jurisprudência do STJ conforme o nº de crimes)
_FRC = {2: (1, 6), 3: (1, 5), 4: (1, 4), 5: (1, 3), 6: (1, 2)}


def _pn(m): return (f"{m // 12} ano" + ("s" if m // 12 > 1 else "")) + (f" e {m % 12} meses" if m % 12 else "")


def fam_concurso_pena(r):
    while True:
        modo = r.choice(["material", "continuado"]); k = r.randint(2, 4) if modo == "material" else r.randint(2, 6); m = r.sample(range(12, 97, 6), k); mx = max(m); mn = min(m); soma = sum(m)
        if modo == "material":
            c = soma
            pool = [(mx, "considerou apenas a pena do crime mais grave, desprezando as demais"), (round(soma / k, 2), "calculou a média das penas"), (round(mx * 7 / 6, 2), "aplicou continuidade delitiva (aumento de 1/6) em vez de somar as penas"), (soma - mn, "desprezou a menor pena"),
                    (k * mx, "multiplicou a pena do crime mais grave pelo número de crimes"), (round(soma * 7 / 6, 2), "somou as penas e ainda aplicou o aumento de 1/6 da continuidade"), (soma + mx, "contou a pena mais grave duas vezes"), (round(soma * 1.5, 2), "somou as penas e aplicou aumento de 1/2")]
        else:
            num, den = _FRC[k]
            if mx % den: continue
            fr = Fraction(num, den); c = mx + mx * num // den
            if c > soma: continue  # continuidade nunca pode superar o concurso material (benefício)
            pool = [(mx, "aplicou só a pena mais grave, sem o aumento"), (round(float(mx * fr), 2), "calculou apenas o acréscimo, sem somar à pena base"), (round(float(mn * (1 + fr)), 2), "aplicou o aumento à menor pena"), (round(float(Fraction(soma, k) * (1 + fr)), 2), "aumentou a média das penas"),
                    (soma, "somou as penas (concurso material)"), (round(float(soma * (1 + fr)), 2), "aumentou a soma das penas, e não a pena mais grave"), (round(float(mx * (1 + fr * (k - 1))), 2), "aplicou a fração a cada crime além do primeiro, cumulando o aumento"), (round(float(mx * (1 + fr)) + mn, 2), "somou a menor pena à pena mais grave já aumentada")]
        ds = _sorteia(r, c, pool)
        if ds: break
    lista = ", ".join(_pn(a) for a in m[:-1]) + f" e {_pn(m[-1])}"
    if modo == "material":
        return D(f"Um agente praticou, mediante mais de uma ação, {k} crimes distintos, e foram aplicadas as penas privativas de liberdade de {lista}, respectivamente. Reconhecido o concurso material (art. 69 do CP), qual é a pena total, em meses?", c, _fm("meses"), ds,
                 f"CP, art. 69: no concurso material aplicam-se cumulativamente as penas. Soma = {' + '.join(map(str, m))} = {soma} meses.", "facil",
                 cd(f"meses={m}", "correta=sum(meses)", "valores=[VALS]"))
    return D(f"Um agente praticou {k} crimes da mesma espécie, em condições de tempo, lugar e maneira de execução semelhantes, com penas de {lista}. Reconhecida a continuidade delitiva (art. 71, caput, do CP), o juiz fixou o aumento de {num}/{den}, compatível com o número de crimes. Qual é a pena final, em meses?", c, _fm("meses"), ds,
             f"CP, art. 71: aplica-se a pena do crime mais grave (diversas as penas), aumentada de 1/6 a 2/3. Pena base = {mx} meses; aumento de {num}/{den} → {mx}·(1 + {num}/{den}) = {c} meses (não excede a soma, {soma}).", "medio",
             cd(f"meses={m}; num={num}; den={den}", "base=max(meses)", "correta=base+base*num//den", "valores=[VALS]"))


# 6) CPC art. 219 (só dias úteis) e art. 224 (exclui o dia do começo, inclui o do vencimento; início no primeiro dia útil após a publicação)
def _venc(w, n, semana=5, inclui_inicio=False):
    i = 0 if inclui_inicio else 1; cont = 0
    while True:
        if (w + i) % 7 < semana: cont += 1
        if cont == n: return i
        i += 1


def fam_prazo_dias_uteis(r):
    while True:
        while True:
            d0 = datetime.date(2025, 1, 6) + datetime.timedelta(days=r.randrange(0, 700))
            if d0.weekday() < 5: break
        w = d0.weekday(); n = r.choice([5, 8, 10, 12, 15, 20, 30]); c = _venc(w, n)
        if any((m, dd) >= (12, 20) or (m, dd) <= (1, 20) for m, dd in ((x.month, x.day) for x in (d0 + datetime.timedelta(days=k) for k in range(c + 1)))): continue  # CPC art. 220: recesso 20/12-20/01 suspende o prazo
        ds = _sorteia(r, c, [(n, "contou os dias úteis como se fossem dias corridos"), (_venc(w, n, 6), "contou o sábado como dia útil"), (_venc(w, n, 5, True), "incluiu o dia da publicação na contagem"), (n + 2 * (n // 5), "somou apenas 2 dias de fim de semana por semana completa, ignorando o dia da semana inicial"),
                             (_venc(w, n + 1), "contou um dia útil a mais (incluiu o dia seguinte ao vencimento)"), (_venc(w, 2 * n), "aplicou prazo em dobro (arts. 180, 183 e 186 do CPC), inaplicável ao caso"),
                             (7 * -(-n // 5), "tratou cada bloco de 5 dias úteis como uma semana de 7 dias corridos, arredondando para cima"), (n + 2 * (n // 5 + 1), "somou 2 dias de fim de semana por semana, inclusive a incompleta")])
        if ds: break
    ato = r.choice(["a decisão foi publicada", "o advogado foi intimado da sentença", "a parte foi intimada do despacho"]); prazo = r.choice(["prazo para manifestação", "prazo para cumprimento", "prazo para apresentar a petição", "prazo para juntar documentos"])
    return D(f"No processo civil, {ato} em {d0.strftime('%d/%m/%Y')}, uma {DIAS[w]} (dia útil, considerado o dia da publicação). O juiz fixou {prazo} de {n} dias. Considere que não há feriados nem suspensão de prazos, que sábados e domingos não são dias úteis e que o prazo vence em dia útil. Quantos dias corridos, contados da data da publicação, decorrem até o último dia do prazo (inclusive)?", c, _dias, ds,
             f"CPC, art. 219: contam-se somente os dias úteis; art. 224: exclui-se o dia do começo (a contagem começa no primeiro dia útil seguinte) e inclui-se o do vencimento. O {n}º dia útil depois de {DIAS[w]} cai {c} dias corridos após a publicação.", "dificil",
             cd(f"w={w}; n={n}", "t=w+n", "correta=(t//5)*7+(t%5)-w", "valores=[VALS]"))


# 7) LDB art. 24, I (redação Lei 14.945/2024): 800h no fundamental, 1.000h no médio, mínimo de 200 dias de efetivo trabalho escolar, excluído o tempo de exames finais
_ESC = ["Uma escola da rede estadual", "Uma escola da rede municipal", "Uma escola privada", "Um colégio da rede federal", "Uma escola comunitária conveniada", "Uma escola do campo"]


def fam_ldb_carga_horaria(r):
    while True:
        modo = r.choice(["dias_faltantes", "horas_faltantes", "dias_minimos"]); etapa, C = r.choice([("ensino fundamental", 800), ("ensino médio", 1000)]); Co = 1800 - C; esc = r.choice(_ESC)
        if modo == "dias_faltantes":
            D_ = r.randint(188, 199); E = r.randint(2, 8); ef = D_ - E; c = 200 - ef
            ds = _sorteia(r, c, [(200 - D_, "não descontou os dias reservados aos exames finais"), (E, "informou apenas os dias de exames finais"), (ef, "informou os dias efetivos, e não os que faltam para 200"), (D_, "informou os dias de calendário, e não os que faltam"),
                                 (c + 20, "usou 220 dias como mínimo"), (c + E, "somou novamente os dias de exames ao que faltava"),
                                 (c // 2, "considerou só metade dos dias que faltam"), (200 - D_ - E, "subtraiu os dias de exames duas vezes ao calcular o que falta"), (c + 3 * E, "somou três vezes os dias de exames ao que faltava")])
        elif modo == "horas_faltantes":
            d = r.randint(150, 199); hx = r.randint(40, 50); h = hx / 10; tot = d * hx / 10
            if tot >= C: continue
            c = round(C - tot, 2)
            pool = [(tot, "informou as horas já cumpridas"), (float(C), "informou a carga mínima, sem descontar as horas cumpridas"), (round(C + tot, 2), "somou as horas cumpridas à carga mínima em vez de subtrair"), (round(C - d * (h + 0.5), 2), "somou 30 minutos de recreio às horas diárias de efetivo trabalho"), (round(C - 200 * h, 2), "tomou 200 dias, e não os dias efetivamente cumpridos, como já realizados"),
                    (round(Co - tot, 2), f"usou a carga mínima da outra etapa da educação básica ({BR(Co, 0)} h)"),
                    (round(c / 2, 2), "considerou só metade das horas que faltam"), (round(C - (d + 1) * h, 2), "contou um dia de efetivo trabalho a mais do que o cumprido")]
            if hx % 10: pool += [(round(C - d * math.ceil(h), 2), "arredondou para cima as horas diárias"), (round(C - d * math.floor(h), 2), "desprezou a fração de hora diária")]
            ds = _sorteia(r, c, pool)
        else:
            etapa, C = "ensino médio", 1000; Co = 800; hx = r.randint(40, 48); h = hx / 10; c = -(-C * 10 // hx)
            ds = _sorteia(r, c, [(200, "considerou apenas o mínimo de 200 dias"), (-(-C * 10 // (hx + 5)), "somou 30 minutos de recreio às horas diárias de efetivo trabalho"), (-(-Co * 10 // hx), f"usou a carga mínima da outra etapa ({BR(Co, 0)} h)"),
                                 (-(-C * 10 // (hx - 5)), "descontou 30 minutos de recreio das horas diárias, que já eram de efetivo trabalho"), (-(-C * 12 // hx), "converteu a carga em horas-aula de 50 minutos (multiplicou por 60/50)"), (c + 200, "somou o mínimo de 200 dias ao total de dias pela carga")])
        if ds: break
    L = f"LDB, art. 24, I (redação da Lei 14.945/2024): carga mínima anual de {BR(C, 0)} horas no {etapa}, distribuída por, no mínimo, 200 dias de efetivo trabalho escolar, excluído o tempo dos exames finais."
    pre = f"Considere o art. 24, I, da LDB (redação da Lei 14.945/2024): carga mínima anual de {BR(C, 0)} horas no {etapa}, em, no mínimo, 200 dias de efetivo trabalho escolar, excluído o tempo reservado a exames finais."
    if modo == "dias_faltantes":
        return D(f"{pre} {esc} de {etapa} teve {D_} dias de calendário com atividades, dos quais {E} foram reservados exclusivamente a exames finais. Quantos dias de efetivo trabalho escolar ainda faltam para atingir o mínimo legal de dias?", c, _dias, ds, f"{L} Dias efetivos = {D_} − {E} = {ef}; faltam 200 − {ef} = {c}.", "medio",
                 cd(f"cal={D_}; exames={E}", "efetivos=cal-exames", "correta=200-efetivos", "valores=[VALS]"))
    if modo == "horas_faltantes":
        return D(f"{pre} {esc} de {etapa} cumpriu {d} dias de efetivo trabalho escolar, com {BR(h, 1)} horas de trabalho escolar por dia. Quantas horas ainda faltam para a carga horária mínima anual?", c, _fm("horas"), ds, f"{L} Cumpridas = {d}·{BR(h, 1)} = {BR(tot)} h; faltam {BR(C, 0)} − {BR(tot)} = {BR(c)} h.", "medio",
                 cd(f"d={d}; h={h}; C={C}", "correta=round(C-d*h,2)", "valores=[VALS]"))
    return D(f"{pre} {esc} de {etapa} programa {BR(h, 1)} horas de efetivo trabalho escolar por dia. Qual é o número mínimo de dias letivos de efetivo trabalho necessário para cumprir, ao mesmo tempo, a carga horária mínima anual e o mínimo de dias?", c, _dias, ds,
             f"{L} Pela carga: {BR(C, 0)}/{BR(h, 1)} = {BR(C / h, 2)} → {c} dias, valor acima do mínimo de 200 dias, que portanto não é o limite que prevalece.", "dificil",
             cd(f"C={C}; h={h}", "import math", "por_carga=math.ceil(C/h-1e-9)", "correta=por_carga", "valores=[VALS]"))


# 8) Lei 8.213/91, art. 24 e 25 (carência: 12 / 180 / 10 / 24 contribuições) e art. 142 (tabela de transição da carência da aposentadoria por idade; ano = ano em que completou a idade)
_BEN = [("Um segurado {p} do RGPS requer o benefício de incapacidade temporária (antigo auxílio-doença), em razão de doença comum (não acidentária e fora do rol do art. 26, II), e comprova {x} contribuições mensais.", 12, "I"),
        ("Um segurado {p} do RGPS requer o benefício de incapacidade permanente (antiga aposentadoria por invalidez), em razão de doença comum (não acidentária e fora do rol do art. 26, II), e comprova {x} contribuições mensais.", 12, "I"),
        ("Um segurado {p} do RGPS requer a aposentadoria por idade e comprova {x} contribuições mensais.", 180, "II"),
        ("Um segurado {p} do RGPS requer a aposentadoria especial e comprova {x} contribuições mensais.", 180, "II"),
        ("Uma segurada contribuinte individual do RGPS requer o salário-maternidade e comprova {x} contribuições mensais.", 10, "III"),
        ("O segurado {p} do RGPS foi recolhido à prisão e seus dependentes requerem o auxílio-reclusão (considere atendidos os demais requisitos); ele comprova {x} contribuições mensais.", 24, "IV")]
_PERF = ["empregado", "contribuinte individual", "trabalhador avulso", "facultativo", "empregado doméstico"]


def _req142(y): return 60 if y <= 1992 else 60 + 6 * (y - 1992) if y <= 1995 else min(180, 90 + 6 * (y - 1996))


def fam_carencia_rgps(r):
    while True:
        modo = r.choice(["geral", "geral", "transicao"]); p = r.choice(_PERF)
        if modo == "geral":
            tpl, req, inc = r.choice(_BEN); x = r.randint(1, req - 1) if req < 30 else r.randint(20, req - 2); c = req - x
            if "especial" in tpl: p = r.choice(["empregado", "trabalhador avulso"])
            pool = [(req, "informou a carência total, sem descontar as contribuições já pagas"), (x, "informou as contribuições já pagas"), (req + x, "somou as contribuições pagas à carência exigida"),
                    (req - 2 * x, "contou as contribuições pagas em dobro"), (c - 12, "descontou 12 contribuições a mais do que o devido"), (c // 2, "considerou só metade da falta"), (req // 2 - x, "usou metade da carência, supondo carência reduzida")]
            for o in (10, 12, 24, 180):
                if o != req: pool.append((o - x, f"usou a carência de {o} contribuições, própria de outro benefício"))
            for o in (120, 240, 300): pool.append((o - x, f"usou {o // 12} anos de contribuição ({o} meses) como carência"))
        else:
            y = r.randint(1991, 2010); req = _req142(y); x = r.randint(24, req - 8); c = req - x
            pool = [(_req142(y - 1) - x, f"usou a carência do ano anterior ({y - 1}) da tabela do art. 142"), (_req142(y - 2) - x, f"usou a carência de {y - 2} da tabela do art. 142"), (60 - x, "usou a menor carência da tabela (60 meses)"), (c - 12, "descontou 12 contribuições a mais do que o devido"), (c // 2, "considerou só metade da falta"), (x, "informou as contribuições já pagas"),
                    (_req142(y + 1) - x, f"usou a carência do ano seguinte ({y + 1}) da tabela do art. 142"), (_req142(y + 2) - x, f"usou a carência de {y + 2} da tabela do art. 142"), (180 - x, "aplicou a carência geral de 180 meses, ignorando a tabela de transição"),
                    (req, "informou a carência total, sem descontar as contribuições já pagas"), (req + x, "somou as contribuições pagas à carência exigida")]
        ds = _sorteia(r, c, pool)
        if ds: break
    if modo == "geral":
        return D(f"{(tpl if x > 1 else tpl.replace('contribuições mensais', 'contribuição mensal')).format(p=p, x=x)} Segundo a Lei 8.213/91, quantas contribuições ainda faltam para cumprir a carência exigida?", c, N, ds,
                 f"Lei 8.213/91, art. 24 (carência = nº mínimo de contribuições mensais) e art. 25, {inc}: o benefício exige {req} contribuições; faltam {req} − {x} = {c}.", "facil",
                 cd(f"req={req}; pagas={x}", "correta=req-pagas", "valores=[VALS]"))
    return D(f"Segurado {p} urbano, inscrito na Previdência Social até 24/07/1991, completou a idade mínima para a aposentadoria por idade em {y} e comprova {x} contribuições mensais. Considerando {y} o ano de implementação das condições, pela tabela de transição do art. 142 da Lei 8.213/91, quantas contribuições ainda faltam para a carência?", c, N, ds,
             f"Lei 8.213/91, art. 142 (tabela pelo ano de implementação das condições): em {y} exige {req} meses; faltam {req} − {x} = {c}.", "medio",
             cd(f"y={y}; pagas={x}", "req=60 if y<=1992 else 60+6*(y-1992) if y<=1995 else 90+6*(y-1996)", "correta=req-pagas", "valores=[VALS]"))


FAMILIAS_V13 = {
    "horas_extras_noturno": ("dir_trabalho", "dir_trabalho.jornada_descansos", ["concurso"], fam_horas_extras_noturno),
    "ferias_faltas": ("dir_trabalho", "dir_trabalho.jornada_descansos", ["concurso"], fam_ferias_faltas),
    "ctn_juros_prescricao": ("dir_tributario", "dir_tributario.credito_tributario", ["concurso"], fam_ctn_juros_prescricao),
    "quociente_eleitoral": ("dir_eleitoral", "dir_eleitoral.partidos_candidaturas", ["concurso"], fam_quociente_eleitoral),
    "concurso_pena": ("dir_penal", "dir_penal.tentativa_concurso", ["concurso"], fam_concurso_pena),
    "prazo_dias_uteis": ("dir_proc_civil", "dir_proc_civil.atos_prazos", ["concurso"], fam_prazo_dias_uteis),
    "ldb_carga_horaria": ("legislacao_educacional", "legislacao_educacional.ldb_estrutura", ["concurso"], fam_ldb_carga_horaria),
    "carencia_rgps": ("dir_previdenciario", "dir_previdenciario.beneficios_rgps", ["concurso"], fam_carencia_rgps),
}
