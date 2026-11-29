#!/usr/bin/env python3
"""Gerador determinístico de questões por FAMÍLIAS parametrizadas (zero tokens por questão, zero API).
A IA desenha a família (contexto pedagógico, erros típicos de aluno); o código sorteia parâmetros, CALCULA a resposta,
monta distratores a partir dos erros típicos, impede ambiguidade/duplicata e grava `verificacao` (re-cálculo independente).
  python gerador.py --lote L7 --area gerador_a --familias todas --por-familia 4 --seed 1 --saida <arquivo.jsonl>
Regras anti-"quase idênticas": máx. `--por-familia` por família (padrão 4), contextos e faixas de parâmetro sem repetição,
distratores sempre distintos da correta e entre si no valor formatado. A família é revisada UMA vez (pedagogia); cada questão
passa pelo qc/verificação em código. Resolução cega por IA é dispensável para estas questões (a resposta é calculada);
revisão pedagógica e dedupe continuam valendo (a revisão incide sobre a família + amostra)."""
import argparse, json, math, random, sys, os
from fractions import Fraction

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
BR = lambda v, d=2: f"{v:,.{d}f}".replace(",", "X").replace(".", ",").replace("X", ".")
MAX_TENT = 200
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pipeline"))
from qc import MUTAVEIS  # noqa: E402  (matérias que exigem data_referencia)


def fam_juros_compostos(r):
    C = r.choice([2000, 2500, 3000, 4000, 5000, 6000, 8000]); i = r.choice([2, 3, 4, 5]); n = r.choice([3, 4, 5, 6])
    ctx = r.choice([("deixa", "em uma aplicação"), ("toma emprestado", "em um empréstimo")]); M = C * (1 + i / 100) ** n
    ctxt = ("Uma pessoa aplica R$ {C} a juros compostos de {i}% ao mês, sem novos depósitos. Qual será o montante ao final de {n} meses?" if ctx[0] == "deixa" else
            "Uma empresa toma R$ {C} emprestados a juros compostos de {i}% ao mês e quita tudo de uma só vez. Qual será o valor a pagar após {n} meses?").format(C=BR(C, 0), i=i, n=n)
    return dict(enunciado=ctxt, correta=round(M, 2), fmt=lambda v: "R$ " + BR(v),
        distratores=[(round(C * (1 + i / 100 * n), 2), "aplicou juros simples (C·(1 + i·n)), ignorando que os juros de cada mês também rendem"),
                     (round(C * ((1 + i / 100) ** n - 1), 2), "calculou só os juros acumulados e esqueceu de somar o capital inicial"),
                     (round(C * (1 + i / 100) ** (n + 1), 2), "capitalizou um período a mais (expoente n + 1 em vez de n)")],
        passos=f"Montante = C·(1 + i)^n = {BR(C, 0)}·(1,{i:02d})^{n} = R$ {BR(M)}.", dificuldade="medio",
        codigo=f"C={C}; i={i}/100; n={n}\ncorreta=round(C*(1+i)**n,2)\nvalores=[VALS]")


def fam_desconto_comercial(r):
    N = r.choice([1200, 1800, 2400, 3000, 4500, 6000]); d = r.choice([2, 3, 4, 5]); t = r.choice([2, 3, 4, 6])
    V = N * (1 - d / 100 * t); D = N * d / 100 * t
    return dict(enunciado=f"Uma duplicata de R$ {BR(N, 0)} é descontada {t} meses antes do vencimento em uma operação de desconto comercial simples, com taxa de {d}% ao mês. Qual é o valor líquido recebido na operação?",
        correta=round(V, 2), fmt=lambda v: "R$ " + BR(v),
        distratores=[(round(D, 2), "informou apenas o valor do desconto, não o valor líquido que sobra para quem desconta"),
                     (round(N / (1 + d / 100 * t), 2), "aplicou o desconto racional (por dentro), não o comercial (por fora) pedido no enunciado"),
                     (round(N * (1 + d / 100 * t), 2), "somou o desconto ao valor nominal em vez de subtraí-lo")],
        passos=f"Desconto comercial D = N·d·t = {BR(N, 0)}·0,{d:02d}·{t} = R$ {BR(D)}; valor líquido = N − D = R$ {BR(V)}.", dificuldade="medio",
        codigo=f"N={N}; d={d}/100; t={t}\ncorreta=round(N*(1-d*t),2)\nvalores=[VALS]")


def fam_media_ponderada(r):
    nomes = r.choice([("prova", "trabalho", "participação"), ("prova escrita", "prova prática", "projeto")]); p = r.choice([(5, 3, 2), (4, 4, 2), (6, 3, 1), (3, 5, 2)])
    nt = [r.randrange(40, 100) // 5 * 5 for _ in range(3)]
    while len(set(nt)) < 3: nt = [r.randrange(40, 100) // 5 * 5 for _ in range(3)]
    mp = sum(a * b for a, b in zip(nt, p)) / sum(p); ms = sum(nt) / 3
    return dict(enunciado=f"Em um curso, a nota final é a média ponderada de {nomes[0]} (peso {p[0]}), {nomes[1]} (peso {p[1]}) e {nomes[2]} (peso {p[2]}). Um aluno obteve {nt[0]}, {nt[1]} e {nt[2]}, respectivamente. Qual é a nota final dele?",
        correta=round(mp, 2), fmt=lambda v: BR(v),
        distratores=[(round(ms, 2), "calculou a média aritmética simples, ignorando que as notas têm pesos diferentes"),
                     (round(sum(a * b for a, b in zip(nt, p)), 2), "somou os produtos nota·peso e esqueceu de dividir pela soma dos pesos"),
                     (round(sum(a * b for a, b in zip(nt, p)) / 3, 2), "dividiu a soma ponderada pelo número de notas (3) em vez de pela soma dos pesos")],
        passos=f"Média ponderada = Σ(nota·peso)/Σpesos = {sum(a * b for a, b in zip(nt, p))}/{sum(p)} = {BR(mp)}.", dificuldade="facil",
        codigo=f"n={nt}; p={list(p)}\ncorreta=round(sum(a*b for a,b in zip(n,p))/sum(p),2)\nvalores=[VALS]")


def fam_desvio_padrao(r):
    base = r.randrange(3, 9); xs = sorted(r.sample(range(base, base + 12), 5)); n = len(xs); m = sum(xs) / n; ss = sum((x - m) ** 2 for x in xs)
    pop = math.sqrt(ss / n); amo = math.sqrt(ss / (n - 1))
    return dict(enunciado=f"Os tempos, em minutos, que cinco atendimentos consecutivos levaram foram {', '.join(map(str, xs))}. Considerando esses cinco valores como o conjunto completo (população), qual é o desvio padrão?",
        correta=round(pop, 2), fmt=lambda v: BR(v),
        distratores=[(round(amo, 2), "dividiu a soma dos quadrados dos desvios por n − 1 (desvio amostral), mas o enunciado trata os dados como população"),
                     (round(ss / n, 2), "parou na variância e não extraiu a raiz quadrada"),
                     (float(max(xs) - min(xs)), "informou a amplitude (maior − menor), que mede dispersão, mas não é o desvio padrão")],
        passos=f"Média = {BR(m)}; Σ(x − média)² = {BR(ss)}; variância populacional = {BR(ss / n)}; desvio padrão = √{BR(ss / n)} = {BR(pop)}.", dificuldade="medio",
        codigo=f"import math\nx={xs}\nm=sum(x)/len(x)\ncorreta=round(math.sqrt(sum((a-m)**2 for a in x)/len(x)),2)\nvalores=[VALS]")


def fam_velocidade_media(r):
    v1, v2 = r.choice([(60, 90), (40, 60), (30, 60), (80, 120), (50, 75)]); dist = r.choice([120, 180, 240, 300]) if v1 not in (80, 50) else r.choice([240, 300, 360])
    vm = 2 * dist / (dist / v1 + dist / v2)
    return dict(enunciado=f"Um carro percorre um primeiro trecho de {dist} km a {v1} km/h e, em seguida, um segundo trecho também de {dist} km a {v2} km/h, em linha reta e sem paradas. Qual é a velocidade média no percurso total?",
        correta=round(vm, 2), fmt=lambda v: BR(v) + " km/h",
        distratores=[(round((v1 + v2) / 2, 2), "fez a média aritmética das velocidades, que só vale se os tempos nos dois trechos fossem iguais"),
                     (round(math.sqrt(v1 * v2), 2), "usou a média geométrica das velocidades, que não corresponde à razão distância total / tempo total"),
                     (round(vm / 2, 2), "usou só a distância de um trecho no numerador, esquecendo que a distância total é a soma dos dois trechos")],
        passos=f"Tempo total = {dist}/{v1} + {dist}/{v2} h; distância total = {2 * dist} km; velocidade média = distância/tempo = {BR(vm)} km/h.", dificuldade="medio",
        codigo=f"d={dist}; v1={v1}; v2={v2}\ncorreta=round(2*d/(d/v1+d/v2),2)\nvalores=[VALS]")


def fam_molaridade(r):
    SUBS = [("cloreto de sódio", 58.5), ("glicose", 180.0), ("hidróxido de sódio", 40.0), ("sacarose", 342.0)]; nome, MM = r.choice(SUBS)
    while True:  # massa exata, com no máx. 2 casas
        V = r.choice([0.25, 0.5, 1.0, 2.0]); M = r.choice([0.1, 0.2, 0.25, 0.4, 0.5, 1.0]); m = MM * M * V
        if all(abs(x * 100 - round(x * 100)) < 1e-9 for x in (m, MM * M, MM * V, m * V)) and m >= 1: break
    m = round(m, 2)
    return dict(enunciado=f"Deseja-se preparar {BR(V * 1000, 0)} mL de uma solução de {nome} com concentração de {BR(M, 2)} mol/L (massa molar: {BR(MM, 1)} g/mol). Que massa de {nome}, em gramas, deve ser dissolvida?",
        correta=m, fmt=lambda v: BR(v, 2) + " g",
        distratores=[(round(MM * M, 2), "calculou a massa de 1 L de solução, sem considerar o volume a preparar"), (round(m * V, 2), "multiplicou a massa correta pelo volume mais uma vez"), (round(MM * V, 2), "multiplicou a massa molar pelo volume, esquecendo a concentração")],
        passos=f"n = M·V = {BR(M, 2)}·{BR(V, 2)} = {BR(M * V, 3)} mol; m = n·MM = {BR(M * V, 3)}·{BR(MM, 1)} = {BR(m, 2)} g.", dificuldade="facil",
        codigo=f"MM={MM}; M={M}; V={V}\ncorreta=round(M*V*MM,2)\nvalores=[VALS]")


def _trace(a, b, step, k):
    s = 0
    for i in range(a, b, step): s += i * k
    return s


def fam_laco(r):
    a = r.choice([1, 2, 3]); step = r.choice([1, 2]); n = r.choice([4, 5, 6]); L = a + step * (n - 1); k = r.choice([2, 3]); s = _trace(a, L + 1, step, k)  # L é percorrido (limite inclusivo)
    cod = f"soma = 0\npara i de {a} até {L} com passo {step}:\n    soma = soma + i * {k}\nescreva(soma)"
    return dict(enunciado=f"Considere o pseudocódigo abaixo; o laço percorre i de {a} até {L}, inclusive, com passo {step}.\n\n{cod}\n\nQual valor é escrito ao final da execução?",
        correta=s, fmt=lambda v: str(v),
        distratores=[(_trace(a, L, step, k), "tratou o limite como exclusivo e deixou de somar o último valor de i"),
                     (_trace(a, L + 1, step, 1), "ignorou o multiplicador do corpo do laço (somou apenas os valores de i)"),
                     (_trace(a + step, L + 1, step, k), "começou o laço uma iteração depois do valor inicial")],
        passos=f"O laço executa i = {', '.join(str(i) for i in range(a, L + 1, step))}; a soma de i·{k} resulta em {s}.", dificuldade="facil",
        codigo=f"s=0\nfor i in range({a},{L + 1},{step}):\n    s+=i*{k}\ncorreta=s\nvalores=[VALS]")


# slug, tópico, categorias, função
FAMILIAS = {
    "juros_compostos": ("matematica_financeira", "matematica_financeira.juros_compostos", ["concurso", "enem"], fam_juros_compostos),
    "desconto_comercial": ("matematica_financeira", "matematica_financeira.descontos", ["concurso"], fam_desconto_comercial),
    "media_ponderada": ("estatistica", "estatistica.media_mediana_moda", ["enem", "vestibular", "concurso"], fam_media_ponderada),
    "desvio_padrao": ("estatistica", "estatistica.dispersao", ["enem", "vestibular", "concurso"], fam_desvio_padrao),
    "velocidade_media": ("fisica", "fisica.Cinemática", ["enem", "vestibular"], fam_velocidade_media),
    "molaridade": ("quimica", "quimica.Soluções", ["enem", "vestibular"], fam_molaridade),
    "laco_repeticao": ("logica_programacao", "logica_programacao.estruturas_controle", ["concurso"], fam_laco),
}

from familias_v2 import FAMILIAS_V2  # noqa: E402
FAMILIAS.update(FAMILIAS_V2)
from familias_v3 import FAMILIAS_V3  # noqa: E402
FAMILIAS.update(FAMILIAS_V3)
from familias_v4 import FAMILIAS_V4  # noqa: E402
FAMILIAS.update(FAMILIAS_V4)
from familias_v5 import FAMILIAS_V5  # noqa: E402
FAMILIAS.update(FAMILIAS_V5)
from familias_v6 import FAMILIAS_V6  # noqa: E402
FAMILIAS.update(FAMILIAS_V6)
from familias_v7 import FAMILIAS_V7  # noqa: E402
assert not (set(FAMILIAS) & set(FAMILIAS_V7)), 'nome de familia duplicado: ' + str(set(FAMILIAS) & set(FAMILIAS_V7))
FAMILIAS.update(FAMILIAS_V7)
from familias_v8 import FAMILIAS_V8  # noqa: E402
assert not (set(FAMILIAS) & set(FAMILIAS_V8)), 'nome de familia duplicado v8'
FAMILIAS.update(FAMILIAS_V8)
from familias_v9 import FAMILIAS_V9  # noqa: E402
assert not (set(FAMILIAS) & set(FAMILIAS_V9)), 'nome de familia duplicado v9'
FAMILIAS.update(FAMILIAS_V9)
from familias_v11 import FAMILIAS_V11  # noqa: E402
assert not (set(FAMILIAS) & set(FAMILIAS_V11)), 'nome de familia duplicado v11'
FAMILIAS.update(FAMILIAS_V11)
from familias_v10 import FAMILIAS_V10  # noqa: E402
assert not (set(FAMILIAS) & set(FAMILIAS_V10)), 'nome de familia duplicado v10'
FAMILIAS.update(FAMILIAS_V10)
for _n in (12, 13, 14, 15, 16):  # módulos opcionais de famílias novas (um por frente de produção); ausência é normal
    try: _mod = __import__(f"familias_v{_n}")
    except ModuleNotFoundError as _e:
        if _e.name != f"familias_v{_n}": raise
        continue
    _novas = getattr(_mod, f"FAMILIAS_V{_n}"); assert not (set(FAMILIAS) & set(_novas)), f"nome de familia duplicado v{_n}"
    FAMILIAS.update(_novas)


def montar(nome, rng, pos=None):
    mat, top, cats, fn = FAMILIAS[nome]
    for _ in range(MAX_TENT):
        s = fn(rng); ds = s["distratores"]; vals = [s["correta"]] + [d[0] for d in ds]; txt = [s["fmt"](v) for v in vals]
        if len(set(txt)) != 4 or any(not isinstance(v, (int, float)) or v < 0 for v in vals): continue
        if any(abs(v - s["correta"]) < 0.01 * max(1, abs(s["correta"])) for v in vals[1:]): continue  # distrator colado na correta = ambiguidade
        ordem = [1, 2, 3]; rng.shuffle(ordem); ordem.insert(rng.randrange(4) if pos is None else pos, 0); alt = [txt[j] for j in ordem]; g = ordem.index(0); lista = [vals[j] for j in ordem]
        erros = "; ".join(f"{s['fmt'](v)} resulta de quem {why}" for (v, why) in [ds[j - 1] for j in range(1, 4)])
        expl = (f"Resolução: {s['passos']} O valor correto é {txt[0]}. Os demais valores vêm de erros comuns de raciocínio: {erros}. "
                f"Conferir qual conceito se aplica ao enunciado antes de operar evita esses desvios.")
        cod = s["codigo"].replace("VALS", ", ".join(repr(x) for x in lista)) + "\n"
        return dict(materia=mat, topico=top, categorias=cats, dificuldade=s["dificuldade"], enunciado=s["enunciado"], alternativas=alt, gabarito=g,
                    explicacao=expl, origem="autoral", **({"data_referencia": __import__("time").strftime("%Y-%m-%d")} if mat in MUTAVEIS else {}), verificacao={"tipo": "python", "codigo": cod}, tags=["gerador:" + nome, "familia_status:nao_certificada"])
    raise RuntimeError("sem parametros validos para " + nome)


def gerar(lote, area, familias, por_familia, seed):
    rng = random.Random(seed); out = []; n = 0; alvo = [0, 1, 2, 3]; rng.shuffle(alvo)  # gabarito rotativo: equilíbrio A-D sem padrão fixo
    for nome in familias:
        vistos = set()
        for _ in range(por_familia * 50):
            if sum(1 for q in out if q["tags"][0] == "gerador:" + nome) >= por_familia: break
            q = montar(nome, rng, alvo[n % 4]); chave = q["enunciado"]
            if chave in vistos: continue  # nunca o mesmo enunciado
            vistos.add(chave); n += 1; q["id"] = f"{lote}-{area}-{n:03d}"; out.append(q)
    return out


if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("--lote", required=True); ap.add_argument("--area", required=True); ap.add_argument("--familias", default="todas")
    ap.add_argument("--por-familia", type=int, default=4); ap.add_argument("--seed", type=int, default=1); ap.add_argument("--saida", required=True); a = ap.parse_args()
    fs = list(FAMILIAS) if a.familias == "todas" else a.familias.split(",")
    qs = gerar(a.lote, a.area, fs, a.por_familia, a.seed)
    with open(a.saida, "w", encoding="utf-8") as f:
        for q in qs: f.write(json.dumps(q, ensure_ascii=False) + "\n")
    print(f"{len(qs)} questões geradas em {a.saida} (0 tokens, 0 API)")
