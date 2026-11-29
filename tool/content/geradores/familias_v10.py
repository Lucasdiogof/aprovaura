"""Famílias v10 (ciclo 29/11): 14 famílias em exatas/naturezas (matemática, física, química, biologia, estatística, geografia).
Contrato idêntico às anteriores; nao_certificada até revisão cega. `codigo` recalcula por caminho independente."""
import itertools, math
from familias_v2 import BR, N, RS
from familias_v3 import _fm
from familias_v5 import D
from familias_v7 import cd, pct


def _sep(c, ds, tol=0.01):
    """True se correta e distratores são distintos entre si e nenhum fica a menos de tol (relativo) da correta."""
    v = [c] + list(ds)
    return all(x >= 0 for x in v) and all(abs(a - b) > 1e-9 for a, b in itertools.combinations(v, 2)) and all(abs(x - c) >= tol * max(1, abs(c)) for x in ds)


# ---------- matemática ----------
def fam_dist_ponto_reta(r):
    while True:
        a, b = r.choice([(3, 4), (4, 3), (5, 12), (12, 5), (6, 8), (8, 6), (8, 15), (15, 8)]); c = r.randint(-20, 20); x0, y0 = r.randint(-6, 8), r.randint(-6, 8)
        num = abs(a * x0 + b * y0 + c); h = math.hypot(a, b); d = round(num / h, 2)
        if num == 0 or abs((num / h * 100) % 1 - 0.5) < 1e-6: continue
        ds = [num, round(num / (a + b), 2), round(num / h ** 2, 2)]
        if _sep(d, ds): break
    ctx = r.choice([("Em um mapa com escala de 1 unidade = 1 km, uma estrada retilínea tem equação", "uma cidade localizada em", "a menor distância da cidade até a estrada, em km"),
                    ("Em um plano cartesiano (unidades em metros), uma cerca reta tem equação", "um poste fixado em", "a menor distância do poste até a cerca, em metros"),
                    ("Em um plano cartesiano, a reta r tem equação", "o ponto P =", "a distância de P até r, em unidades")])
    un = "km" if "km" in ctx[2] else ("m" if "metros" in ctx[2] else "u.c.")
    eq = f"{a}x {'+' if b > 0 else '−'} {abs(b)}y {'+' if c >= 0 else '−'} {abs(c)} = 0"
    return D(f"{ctx[0]} {eq}; {ctx[1]} ({x0}, {y0}). Qual é {ctx[2]}?", d, _fm(un),
             [(ds[0], "esqueceu de dividir o módulo pela raiz de a² + b²"), (ds[1], "dividiu por a + b em vez de √(a² + b²)"), (ds[2], "dividiu por a² + b², sem extrair a raiz")],
             f"d = |a·x₀ + b·y₀ + c|/√(a² + b²) = |{a}·({x0}) + {b}·({y0}) + ({c})|/√({a * a} + {b * b}) = {num}/{BR(h, 0) if abs(h - round(h)) < 1e-9 else BR(h)} = {BR(d)}.", "medio",
             cd(f"a={a}; b={b}; c={c}; x0={x0}; y0={y0}", "import math", "t=-(a*x0+b*y0+c)/(a*a+b*b)", "px=x0+a*t; py=y0+b*t", "correta=round(math.hypot(px-x0,py-y0),2)", "valores=[VALS]"))


def fam_comissao_restricao(r):
    while True:
        n, m, k = r.randint(3, 8), r.randint(2, 5), r.randint(3, 5)
        tot = math.comb(n + m, k); c = tot - math.comb(n, k)
        ds = [m * math.comb(n + m - 1, k - 1), tot, m * math.comb(n, k - 1)]
        if k <= n and _sep(c, ds): break
    a, b, ctxo = r.choice([("homens", "mulheres", "comissão"), ("engenheiros", "arquitetos", "equipe de projeto"), ("professores de exatas", "professores de humanas", "banca de avaliação")])
    return D(f"Em um grupo há {n} {a} e {m} {b}. De quantas maneiras distintas é possível formar uma {ctxo} de {k} pessoas com pelo menos uma pessoa do segundo tipo ({b})?", c, N,
             [(ds[0], "contou duas vezes os grupos com mais de uma pessoa do tipo exigido (escolheu uma e completou com as demais)"), (ds[1], "ignorou a restrição e contou todos os grupos possíveis"), (ds[2], "contou apenas grupos com exatamente uma pessoa do tipo exigido")],
             f"Total sem restrição: C({n + m},{k}) = {tot}. Grupos sem {b}: C({n},{k}) = {math.comb(n, k)}. Com pelo menos um: {tot} − {math.comb(n, k)} = {c}.", "dificil",
             cd(f"n={n}; m={m}; k={k}", "import itertools", "pes=['H']*n+['M']*m", "correta=sum(1 for g in itertools.combinations(range(n+m),k) if any(i>=n for i in g))", "valores=[VALS]"))


def _tri_lc():
    t = []
    for a in range(1, 25):
        for b in range(a, 40):
            if math.gcd(a, b) != 1: continue
            for ang, s in ((60, -1), (120, 1)):
                c2 = a * a + b * b + s * a * b; c = math.isqrt(c2)
                if c * c == c2: t.append((a, b, c, ang))
    return t


_TRI = _tri_lc()


def fam_lei_cossenos(r):
    while True:
        a, b, c, ang = r.choice(_TRI); k = r.randint(1, 3); a, b, c = a * k, b * k, c * k
        if r.random() < 0.5: a, b = b, a
        s = 1 if ang == 120 else -1; alt = round(math.sqrt(a * a + b * b - s * a * b), 2)
        ds = [alt, round(math.hypot(a, b), 2), a + b]
        if _sep(float(c), ds): break
    un, ctx = r.choice([("km", f"Dois navios partem do mesmo porto em rotas retilíneas que formam {ang}° entre si. Após algumas horas, estão a {a} km e {b} km do porto. Qual é a distância entre eles, em km?"),
                        ("m", f"Dois cabos de aço de {a} m e {b} m partem do topo de um mastro até o solo, formando {ang}° entre si no topo. Qual é a distância, em metros, entre os pontos em que tocam o solo (suponha os três pontos no mesmo plano)?"),
                        ("km", f"Dois trilheiros saem do mesmo acampamento por caminhos retos que formam {ang}°. Um percorre {a} km e o outro {b} km. Qual é a distância entre eles, em km?")])
    return D(ctx, float(c), _fm(un),
             [(ds[0], f"usou o sinal contrário no termo do cosseno (cos {ang}° tem sinal {'positivo' if ang == 60 else 'negativo'})"), (ds[1], "aplicou Pitágoras, como se o ângulo fosse 90°"), (ds[2], "somou os dois lados, ignorando o ângulo")],
             f"c² = {a}² + {b}² − 2·{a}·{b}·cos {ang}° = {a * a} + {b * b} {'−' if ang == 60 else '+'} {a * b} = {c * c}; c = {c}.", "medio",
             cd(f"a={a}; b={b}; ang={ang}", "import math", "t=math.radians(ang)", "ax,ay=a,0; bx,by=b*math.cos(t),b*math.sin(t)", "correta=round(math.hypot(ax-bx,ay-by),2)", "valores=[VALS]"))


# ---------- física ----------
def fam_snell_refracao(r):
    meios = {"ar": 1.0, "água": 1.3, "óleo": 1.4, "vidro": 1.5, "diamante": 2.4}
    while True:
        m1, m2 = r.sample(list(meios), 2); n1, n2 = meios[m1], meios[m2]; s1 = r.choice([0.4, 0.5, 0.6, 0.8, 0.9]); s2 = n1 * s1 / n2
        if abs((s2 * 1000) % 1 - 0.5) < 1e-6: continue
        c = round(s2, 3); ds = [round(n2 * s1 / n1, 3), s1, round(n1 * s1, 3)]
        if all(d < 1 for d in ds) and _sep(c, ds, 0.02): break  # todo distrator tem seno válido (<1), logo não é eliminável
    return D(f"Um raio de luz monocromática passa do meio 1 ({m1}, índice de refração {BR(n1, 1)}) para o meio 2 ({m2}, índice de refração {BR(n2, 1)}), incidindo com sen θ₁ = {BR(s1, 1)}. Qual é o valor de sen θ₂ do raio refratado?", c, lambda v: BR(v, 3),
             [(ds[0], "inverteu os índices de refração na lei de Snell"), (ds[1], "supôs que o raio não muda de direção (sen θ₂ = sen θ₁)"), (ds[2], "multiplicou por n₁ mas esqueceu de dividir por n₂")],
             f"Lei de Snell: n₁·sen θ₁ = n₂·sen θ₂ → sen θ₂ = {BR(n1, 1)}·{BR(s1, 1)}/{BR(n2, 1)} = {BR(c, 3)}.", "medio",
             cd(f"n1={n1}; n2={n2}; s1={s1}", "cv=3e8", "v1=cv/n1; v2=cv/n2", "correta=round(s1*v2/v1,3)", "valores=[VALS]"))


def fam_corda_harmonicos(r):
    while True:
        L = r.choice([0.5, 0.6, 0.8, 1.0, 1.2, 1.5]); v = r.choice([120, 150, 200, 240, 300, 400]); n = r.randint(2, 5); f = n * v / (2 * L)
        ds = [n * v / L, v / (2 * L), v * 2 * L / n]
        if _sep(f, [round(x, 2) for x in ds]): break
    ctx, nela = r.choice([(f"Uma corda de violão, presa nas duas extremidades, tem comprimento de {BR(L, 1)} m", "nela"), (f"Um fio de aço esticado entre dois suportes fixos mede {BR(L, 1)} m", "nele"), (f"Uma corda de harpa, fixa nas duas pontas, tem {BR(L, 1)} m de comprimento", "nela")])
    return D(f"{ctx}. As ondas se propagam {nela} com velocidade de {v} m/s. Qual é a frequência, em Hz, do {n}º harmônico (onda estacionária com {n} ventres)?", round(f, 2), _fm("Hz"),
             [(round(ds[0], 2), "usou λ = L/n em vez de λ = 2L/n"), (round(ds[1], 2), "informou a frequência fundamental (1º harmônico)"), (round(ds[2], 2), "multiplicou a velocidade pelo comprimento de onda em vez de dividir")],
             f"λ = 2L/n = {BR(2 * L / n, 3)} m; f = v/λ = {v}/{BR(2 * L / n, 3)} = {BR(f)} Hz.", "medio",
             cd(f"L={L}; v={v}; n={n}", "lam=2*L/n", "correta=round(v/lam,2)", "valores=[VALS]"))


def fam_lancamento_horizontal(r):
    while True:
        h = r.choice([5, 20, 45, 80, 125]); v0 = r.choice([4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20, 25]); g = 10; t = math.sqrt(2 * h / g); vy = g * t; alc = v0 * t; tipo = r.choice(["alc", "vy"])
        if tipo == "alc": c = round(alc, 2); ds = [round(v0 * math.sqrt(h / g), 2), float(h), round(v0 * 2 * h / g, 2)]
        else: c = round(vy, 2); ds = [float(v0), round(math.sqrt(g * h), 2), float(h)]
        if _sep(c, ds): break
    obj, alt = r.choice([("Uma bolinha rola e deixa a borda de uma plataforma", "plataforma"), ("Um pacote é solto de um helicóptero em voo horizontal", "helicóptero"), ("Uma pedra é lançada horizontalmente do alto de uma ponte", "ponte")])
    base = f"{obj} com velocidade horizontal de {v0} m/s, a uma altura de {h} m acima do solo. Despreze a resistência do ar e use g = 10 m/s². "
    if tipo == "alc":
        return D(base + "Qual é a distância horizontal percorrida até atingir o solo, em metros?", c, _fm("m"),
                 [(ds[0], "esqueceu o fator 2 no tempo de queda (t = √(h/g))"), (ds[1], "informou a altura da queda como se fosse o alcance"), (ds[2], "usou t = 2h/g, sem a raiz quadrada")],
                 f"Queda: h = g·t²/2 → t = √(2·{h}/10) = {BR(t, 2)} s; alcance = v₀·t = {v0}·{BR(t, 2)} = {BR(c)} m.", "medio",
                 cd(f"h={h}; v0={v0}; g=10", "import math", "vy=math.sqrt(2*g*h)", "correta=round(v0*(vy/g),2)", "valores=[VALS]"))
    return D(base + "Qual é a componente vertical da velocidade ao atingir o solo, em m/s?", c, _fm("m/s"),
             [(ds[0], "informou apenas a componente horizontal, que não muda"), (ds[1], "esqueceu o fator 2 em v² = 2gh"), (ds[2], "informou a altura da queda em vez da velocidade")],
             f"v_y² = 2gh = 2·10·{h} = {2 * 10 * h}; v_y = {BR(c)} m/s.", "medio",
             cd(f"h={h}; v0={v0}; g=10", "t=0", "while 0.5*g*t*t < h-1e-12: t+=1e-6", "correta=round(g*t,2)", "valores=[VALS]"))


def fam_potencia_tensao(r):
    while True:
        v1, v2 = r.choice([(110, 220), (220, 110), (120, 240), (240, 120), (100, 150), (200, 100), (60, 120), (127, 220), (220, 127)]); p = r.choice([800, 1000, 1200, 1500, 2000, 2200, 3000, 4400]); p2 = p * (v2 / v1) ** 2
        ds = [p * v2 / v1, float(p), p * (v1 / v2) ** 2]
        if _sep(round(p2, 2), [round(x, 2) for x in ds]): break
    ap = r.choice(["Um chuveiro elétrico", "Um aquecedor elétrico", "Um ferro de passar roupa"])
    return D(f"{ap} é fabricado para operar com potência de {BR(p, 0)} W sob tensão de {v1} V. Se for ligado a uma tomada de {v2} V, qual será, aproximadamente, a potência dissipada, em W? (Considere a resistência constante.)", round(p2, 2), _fm("W"),
             [(round(ds[0], 2), "supôs que a potência varia linearmente com a tensão"), (round(ds[1], 2), "supôs que a potência nominal se mantém inalterada"), (round(ds[2], 2), "inverteu a razão entre as tensões ao quadrado")],
             f"R = V²/P = {v1}²/{p} = {BR(v1 ** 2 / p)} Ω; P' = V'²/R = {v2}²/{BR(v1 ** 2 / p)} = {BR(p2)} W.", "medio",
             cd(f"v1={v1}; v2={v2}; p={p}", "R=v1**2/p", "correta=round(v2**2/R,2)", "valores=[VALS]"))


# ---------- química ----------
def fam_ph_diluicao_decimal(r):
    sp = lambda x: str(x).translate(str.maketrans('0123456789', '⁰¹²³⁴⁵⁶⁷⁸⁹'))
    while True:
        a, d = r.randint(1, 4), r.randint(1, 4); v0 = r.choice([10, 20, 25, 50]); sub, tipo = r.choice([("HCl", "a"), ("HNO₃", "a"), ("NaOH", "b"), ("KOH", "b")])
        if a + d > 5: continue  # limite: pH final <= 5 (ácido) / >= 9 (base), longe da autoionização da água
        if tipo == "a": c = a + d; ds = [a, 14 - (a + d), a * d]
        else: c = 14 - (a + d); ds = [a + d, 14 - a, 14 - a - 1]
        if _sep(float(c), [float(x) for x in ds], 0.001): break
    vf = v0 * 10 ** d; kind = "ácido forte, totalmente ionizado" if tipo == "a" else "base forte, totalmente dissociada"
    ex = (f"pH inicial = {a}; a diluição de {10 ** d}× leva a [H⁺] = 10⁻{sp(a + d)} mol/L; pH = {c}." if tipo == "a" else f"pOH inicial = {a}; a diluição de {10 ** d}× leva a [OH⁻] = 10⁻{sp(a + d)} mol/L; pOH = {a + d}; pH = 14 − {a + d} = {c}.")
    return D(f"Uma solução aquosa de {sub} ({kind}) de concentração 10⁻{sp(a)} mol/L tem {v0} mL diluídos com água até o volume final de {BR(vf, 0)} mL, a 25 °C. Despreze a autoionização da água. Qual é o pH final da solução?", c, N,
             [(ds[0], "tomou o valor do expoente inicial, sem considerar o efeito da diluição" if tipo == "a" else "informou o pOH em vez do pH"), (ds[1], "trocou ácido por base no cálculo (usou 14 − pH)" if tipo == "a" else "calculou o pH inicial, ignorando a diluição"), (ds[2], "multiplicou o expoente pelo expoente do fator de diluição" if tipo == "a" else "tratou a diluição como subtração de uma única unidade de pH, qualquer que seja o fator de diluição")],
             ex, "medio", cd(f"a={a}; d={d}; v0={v0}; vf={vf}; tipo='{tipo}'", "import math", "conc=10**-a*v0/vf", "correta=round(-math.log10(conc)) if tipo=='a' else round(14+math.log10(conc))", "valores=[VALS]"))


def fam_cinetica_ordem(r):
    while True:
        m, n = r.choice([(0, 1), (1, 0), (1, 2), (2, 1), (0, 2), (2, 0)]); v0 = r.choice([1.0, 2.0, 3.0, 4.0, 5.0]); a0 = r.choice([0.10, 0.20, 0.50]); b0 = r.choice([0.10, 0.20, 0.50]); fa = r.choice([3, 4]); fb = r.choice([2, 3])
        c = v0 * fa ** m * fb ** n; ds = [v0 * fa ** n * fb ** m, v0 * fa * fb, v0 * fa ** m]
        if _sep(c, ds): break
    return D(f"Na reação A + B → produtos, medidas iniciais deram: Exp. 1: [A] = {BR(a0)} mol/L e [B] = {BR(b0)} mol/L, v = {BR(v0, 1)} mol/(L·s); Exp. 2: [A] = {BR(2 * a0)} e [B] = {BR(b0)}, v = {BR(v0 * 2 ** m, 1)}; Exp. 3: [A] = {BR(a0)} e [B] = {BR(3 * b0)}, v = {BR(v0 * 3 ** n, 1)}. Qual será a velocidade, em mol/(L·s), quando [A] = {BR(fa * a0)} mol/L e [B] = {BR(fb * b0)} mol/L?", c, _fm("mol/(L·s)"),
             [(ds[0], "trocou as ordens de reação de A e B"), (ds[1], "supôs ordem 1 para ambos os reagentes (velocidade proporcional a cada concentração)"), (ds[2], "ignorou a influência de [B] na velocidade")],
             f"Exp. 1→2 ([A]×2): v ×{2 ** m} → ordem {m} em A. Exp. 1→3 ([B]×3): v ×{3 ** n} → ordem {n} em B. Então v = {BR(v0, 1)}·{fa}^{m}·{fb}^{n} = {BR(c, 1)} mol/(L·s).", "dificil",
             cd(f"v0={v0}; r2={v0 * 2 ** m}; r3={v0 * 3 ** n}; fa={fa}; fb={fb}", "import math", "m=round(math.log(r2/v0,2)); n=round(math.log(r3/v0,3))", "correta=round(v0*fa**m*fb**n,2)", "valores=[VALS]"))


def fam_titulacao_neutralizacao(r):
    conc = {"NaOH": [0.1, 0.2, 0.25, 0.4, 0.5], "KOH": [0.1, 0.2, 0.25, 0.4, 0.5], "Ca(OH)₂": [0.01, 0.02], "Ba(OH)₂": [0.05, 0.1]}  # limites de solubilidade
    while True:
        na, nb = r.choice([(1, 2), (2, 1)]); va = r.choice([10, 20, 25, 50]); ma = r.choice([0.1, 0.2, 0.5])
        ac = r.choice(["HCl", "HNO₃"] if na == 1 else ["H₂SO₄"]); ba = r.choice(["NaOH", "KOH"] if nb == 1 else ["Ca(OH)₂", "Ba(OH)₂"]); mb = r.choice(conc[ba]); vb = na * ma * va / (nb * mb)
        if abs(vb * 10 - round(vb * 10)) > 1e-9 or vb > 1000: continue
        c = round(vb, 2); ds = [round(ma * va / mb, 2), round(mb * va / ma, 2), round(nb * ma * va / (na * mb), 2)]
        if _sep(c, ds): break
    nota = " Considere que o H₂SO₄ libera seus 2 H⁺ totalmente." if ac == "H₂SO₄" else ""
    return D(f"Para neutralizar totalmente {va} mL de solução de {ac} {BR(ma)} mol/L ({'1 H⁺' if na == 1 else '2 H⁺'} por fórmula) usa-se solução de {ba} {BR(mb)} mol/L ({'1 OH⁻' if nb == 1 else '2 OH⁻'} por fórmula, dissociação total).{nota} Qual é o volume de base necessário, em mL?", c, _fm("mL"),
             [(ds[0], "ignorou a estequiometria de H⁺ e OH⁻ (supôs proporção 1:1)"), (ds[1], "inverteu as concentrações do ácido e da base"), (ds[2], "trocou os números de H⁺ e OH⁻ por fórmula")],
             f"n(H⁺) = {na}·{BR(ma)}·{va} mL = {BR(na * ma * va)} mmol; n(OH⁻) igual; V = {BR(na * ma * va)}/({nb}·{BR(mb)}) = {BR(vb)} mL.", "medio",
             cd(f"na={na}; nb={nb}; va={va}; ma={ma}; mb={mb}", "mol_H=na*ma*va/1000", "mol_base=mol_H/nb", "correta=round(mol_base/mb*1000,2)", "valores=[VALS]"))


# ---------- biologia ----------
def fam_crescimento_populacional(r):
    while True:
        n0 = r.randrange(300, 5001, 50); b = n0 * r.randint(8, 25) // 100; d = n0 * r.randint(3, 12) // 100; i = n0 * r.randint(1, 10) // 100; e = n0 * r.randint(1, 10) // 100; tipo = r.choice(["taxa", "final"])
        liq = b - d + i - e; nf = n0 + liq
        if liq <= 0: continue
        if tipo == "taxa": c = round(liq / n0 * 100, 2); ds = [round((b - d) / n0 * 100, 2), round((b - d + i + e) / n0 * 100, 2), round(liq / nf * 100, 2)]
        else: c = float(nf); ds = [float(n0 + b - d), float(n0 + b - d + i + e), float(n0 + b - d - i + e)]
        if _sep(c, ds): break
    esp, lc = r.choice([("tartarugas", "uma ilha"), ("veados", "uma reserva"), ("peixes", "um lago"), ("capivaras", "um parque"), ("aves", "um manguezal"), ("macacos", "um fragmento de mata")])
    base = f"Em {lc} vivem {BR(n0, 0)} {esp}. Em um ano, houve {b} nascimentos, {d} mortes, {i} indivíduos que chegaram de fora (imigração) e {e} que saíram (emigração). "
    if tipo == "taxa":
        return D(base + "Qual foi a taxa de crescimento anual da população, em relação ao tamanho inicial, em %?", c, pct,
                 [(ds[0], "desconsiderou imigração e emigração"), (ds[1], "somou os emigrantes em vez de subtraí-los"), (ds[2], "usou a população final como base da porcentagem")],
                 f"Variação = {b} − {d} + {i} − {e} = {liq}; taxa = {liq}/{BR(n0, 0)} = {BR(c)}%.", "medio",
                 cd(f"n0={n0}; b={b}; d={d}; i={i}; e={e}", "n=n0", "n+=b; n-=d; n+=i; n-=e", "correta=round((n-n0)/n0*100,2)", "valores=[VALS]"))
    return D(base + "Qual é o tamanho da população ao final do ano?", c, N,
             [(ds[0], "desconsiderou imigração e emigração"), (ds[1], "somou os emigrantes em vez de subtraí-los"), (ds[2], "inverteu o sentido do saldo migratório")],
             f"N = {BR(n0, 0)} + {b} − {d} + {i} − {e} = {nf}.", "facil",
             cd(f"n0={n0}; b={b}; d={d}; i={i}; e={e}", "n=n0", "n+=b; n-=d; n+=i; n-=e", "correta=float(n)", "valores=[VALS]"))


def fam_atp_respiracao(r):
    while True:
        n = r.randrange(100, 2001, 50); f = r.choice([0.25, 0.5, 0.6, 0.75, 0.8]); na = round(n * f)
        if abs(n * f - na) > 1e-9: continue
        nf = n - na; c = na * 32 + nf * 2; ds = [n * 32, na * 32, na * 34 + nf * 2]
        if _sep(float(c), [float(x) for x in ds]): break
    ctx = r.choice(["Um tecido muscular", "Uma colônia de bactérias facultativas", "Uma cultura de células com mitocôndrias funcionais"])
    return D(f"{ctx} consome {BR(n, 0)} moléculas de glicose; {int(f * 100)}% delas passam por respiração aeróbia completa (saldo de 32 ATP por glicose, já incluindo a glicólise) e as demais por fermentação (saldo de 2 ATP por glicose). Quantas moléculas de ATP são produzidas no total?", c, N,
             [(ds[0], "supôs que toda a glicose foi oxidada aerobiamente"), (ds[1], "desconsiderou o ATP da fermentação"), (ds[2], "contou a glicólise duas vezes na parte aeróbia (32 + 2 por glicose)")],
             f"Aeróbias: {na}·32 = {na * 32} ATP; fermentação: {nf}·2 = {nf * 2} ATP; total = {c} ATP.", "medio",
             cd(f"n={n}; f={f}", "aer=int(n*f+0.5)", "fer=n-aer", "correta=aer*32+fer*2", "valores=[VALS]"))


# ---------- estatística ----------
def fam_normal_regra_empirica(r):
    ins = {1: 68, 2: 95, 3: 99.7}
    while True:
        k = r.randint(1, 3); tipo = r.choice(["dentro", "acima"]); n = r.randrange(2000, 20001, 2000); p = ins[k]; dentro = n * p / 100
        if tipo == "dentro": c = dentro; ds = [n - dentro, dentro / 2, n * ins[k % 3 + 1] / 100]
        else: c = (n - dentro) / 2; ds = [n - dentro, dentro / 2, n - c]
        if _sep(c, ds): break
    amostra, grand, mu, sg, un, quantos = r.choice([("adultos", "as alturas", 170, 10, "cm", "quantos adultos"), ("baterias", "as durações", 20, 2, "h", "quantas baterias"), ("pacotes", "as massas", 500, 5, "g", "quantos pacotes")])
    alvo = (f"entre {mu - k * sg} {un} e {mu + k * sg} {un}" if tipo == "dentro" else f"acima de {mu + k * sg} {un}")
    pt = BR(p, 1) if k == 3 else str(p)
    return D(f"Em uma amostra de {BR(n, 0)} {amostra}, {grand} seguem aproximadamente uma distribuição normal de média {mu} {un} e desvio padrão {sg} {un}. Usando a regra empírica (68% a 1 desvio, 95% a 2 desvios e 99,7% a 3 desvios), {quantos} têm valores {alvo}?", c, N,
             [(ds[0], "informou os elementos fora do intervalo central (complementar)" if tipo == "dentro" else "informou os elementos fora do intervalo central, sem dividir entre as duas caudas"), (ds[1], "considerou apenas metade do intervalo central" if tipo == "dentro" else "considerou apenas metade do intervalo central (de μ até μ + kσ)"), (ds[2], "usou a porcentagem de outro número de desvios padrão" if tipo == "dentro" else "informou os elementos abaixo do limite superior (incluindo toda a cauda esquerda)")],
             (f"O intervalo vai de μ − {k}σ a μ + {k}σ: {pt}% de {BR(n, 0)} = {N(c)}." if tipo == "dentro" else f"Fora de μ ± {k}σ ficam {BR(100 - p, 1)}%, divididos entre duas caudas simétricas: ({BR(100 - p, 1)}%/2) de {BR(n, 0)} = {N(c)}."), "medio",
             cd(f"n={n}; k={k}; tipo='{tipo}'", "tab={1:68,2:95,3:99.7}", "dentro=n*tab[k]/100", "correta=dentro if tipo=='dentro' else (n-dentro)/2", "valores=[VALS]"))


# ---------- geografia ----------
def fam_fuso_horario(r):
    while True:
        la, lb = r.choice([x for x in range(-120, 151, 15) if x]), r.choice([x for x in range(-120, 151, 15) if x]); t = r.randint(0, 23); tipo = r.choice(["dif", "hora"])
        if la == lb or abs(lb - la) > 180: continue  # sentido inequívoco: |Δλ| <= 180°
        d = abs(lb - la) // 15; er = (abs(la) + abs(lb)) // 15 if la * lb > 0 else abs(abs(la) - abs(lb)) // 15
        if tipo == "dif": c = float(d); ds = [float(er), d / 2, float(abs(lb - la))]
        else: c = float((t + (lb - la) // 15) % 24); ds = [float((t - (lb - la) // 15) % 24), float((t + (er if lb > la else -er)) % 24), float((t + (lb - la)) % 24)]
        if _sep(c, ds, 0.0) and len({c, *ds}) == 4: break
    def mer(x): return f"{abs(x)}° {'L' if x > 0 else 'O'}"
    ctx = r.choice(["uma videoconferência", "a transmissão ao vivo de um jogo", "um voo com conexão"])
    base = f"Considere fusos horários de 15° de longitude por hora. Para {ctx}, a cidade A está sobre o meridiano {mer(la)} e a cidade B sobre o meridiano {mer(lb)} (L = leste, O = oeste). "
    erro_h = "somou os módulos das longitudes, embora as duas cidades estejam no mesmo hemisfério (o correto é subtrair)" if la * lb > 0 else "subtraiu os módulos das longitudes, embora as cidades estejam em hemisférios opostos (o correto é somar)"
    f24 = lambda v: f"{int(v):02d}h"
    if tipo == "dif":
        return D(base + "Qual é a diferença de horário entre as duas cidades, em horas?", c, _fm("h"),
                 [(ds[0], erro_h), (ds[1], "usou 30° por hora em vez de 15°"), (ds[2], "informou a diferença em graus, sem converter para horas")],
                 f"Δλ = {abs(lb - la)}° ({'hemisférios opostos: soma' if la * lb < 0 else 'mesmo hemisfério: diferença'}); {abs(lb - la)}/15 = {d} h.", "medio",
                 cd(f"la={la}; lb={lb}", "ha=la/15; hb=lb/15", "correta=float(abs(round(hb-ha)))", "valores=[VALS]"))
    return D(base + f"Quando são {t:02d}h em A, que horas são em B (formato de 24 horas, sem considerar a data)?", c, f24,
             [(ds[0], "aplicou o sentido contrário (somou onde deveria subtrair, leste/oeste trocados)"), (ds[1], erro_h), (ds[2], "tratou a diferença de longitude em graus como se fosse em horas (somou Δλ direto, módulo 24)")],
             f"Δλ = {lb - la}° → {(lb - la) // 15:+d} h (a leste adianta, a oeste atrasa). {t:02d}h {(lb - la) // 15:+d} h = {int(c):02d}h.", "medio",
             cd(f"la={la}; lb={lb}; t={t}", "utc=t-la/15", "correta=float(round((utc+lb/15)%24))", "valores=[VALS]"))


FAMILIAS_V10 = {
    "dist_ponto_reta": ("matematica", "matematica.Geometria analítica", ["enem", "vestibular"], fam_dist_ponto_reta),
    "comissao_restricao": ("matematica", "matematica.Análise combinatória", ["enem", "vestibular", "concurso"], fam_comissao_restricao),
    "lei_cossenos": ("matematica", "matematica.Trigonometria", ["enem", "vestibular"], fam_lei_cossenos),
    "snell_refracao": ("fisica", "fisica.Ondulatória", ["enem", "vestibular"], fam_snell_refracao),
    "corda_harmonicos": ("fisica", "fisica.Ondulatória", ["vestibular"], fam_corda_harmonicos),
    "lancamento_horizontal": ("fisica", "fisica.Cinemática", ["enem", "vestibular"], fam_lancamento_horizontal),
    "potencia_tensao": ("fisica", "fisica.Eletricidade", ["enem", "vestibular"], fam_potencia_tensao),
    "ph_diluicao_decimal": ("quimica", "quimica.Físico-Química", ["enem", "vestibular"], fam_ph_diluicao_decimal),
    "cinetica_ordem": ("quimica", "quimica.Físico-Química", ["vestibular"], fam_cinetica_ordem),
    "titulacao_neutralizacao": ("quimica", "quimica.Soluções", ["enem", "vestibular"], fam_titulacao_neutralizacao),
    "crescimento_populacional": ("biologia", "biologia.Relações ecológicas", ["enem", "vestibular"], fam_crescimento_populacional),
    "atp_respiracao": ("biologia", "biologia.Organelas", ["enem", "vestibular"], fam_atp_respiracao),
    "normal_regra_empirica": ("estatistica", "estatistica.distribuicoes", ["enem", "concurso"], fam_normal_regra_empirica),
    "fuso_horario": ("geografia", "geografia.Território", ["enem", "vestibular"], fam_fuso_horario),
}
