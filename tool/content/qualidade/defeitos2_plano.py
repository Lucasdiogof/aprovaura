"""Plano da rodada 'defeitos2' (20261201): sobrescritos/subscritos pelo padrao_editorial. Só lê o backup JSONL; grava plano_sobrescritos.jsonl.
  python defeitos2_plano.py sobrescritos <dir_backup>
Formato de saída = editorial_aplicar (tabela/id/locale/antes/depois/regras_campo); aplicar: python defeitos2_aplicar.py <dir> <plano.jsonl> <lote>"""
import collections, json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "pipeline"))
import padrao_editorial as P

NOVAS = {"unidade_expoente", "orbital_expoente", "expoente_circunflexo", "indice_sublinha", "ion_carga", "formula_subscrito", "sobrescrito_pontual"}

def sobrescritos(d):
    plano, viol, cont = [], [], collections.Counter()
    for l in open(os.path.join(d, "questions.jsonl"), encoding="utf-8"):
        q = json.loads(l)
        r = P.normalizar(q["prompt"], q["options"], q["explanation"], "pt-BR", q["id"])
        regs = {x[1] for x in r["regras"]}
        if not regs & NOVAS: continue
        antes = {"prompt": q["prompt"], "options": q["options"], "explanation": q["explanation"]}
        dep = {k: r[k] for k in antes}
        v = P.invariantes(antes, dep, pontual=bool(regs & {"sobrescrito_pontual"}))
        if v: viol.append((q["id"], v)); continue
        for g in regs & NOVAS: cont[g] += 1
        plano.append({"tabela": "questions", "id": q["id"], "locale": "pt-BR", "antes": antes, "depois": dep, "regras": sorted(regs),
                      "regras_campo": {c: sorted({x[1] for x in r["regras"] if x[0] == c}) for c in antes}})
    with open(os.path.join(d, "plano_sobrescritos.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for p in plano: f.write(json.dumps(p, ensure_ascii=False) + "\n")
    print("questões alteradas:", len(plano), "| violações:", viol, "|", dict(cont))

if __name__ == "__main__":
    if sys.argv[1] == "sobrescritos": sobrescritos(sys.argv[2])


# ---------------------------------------------------------------------------------------------------------- 2) citações truncadas na explicação
import re
def carregar(d, nome="questions_cur"):
    return [json.loads(l) for l in open(os.path.join(d, nome + ".jsonl"), encoding="utf-8")]

def item(q, dep, regras):
    antes = {"prompt": q["prompt"], "options": q["options"], "explanation": q["explanation"]}
    return {"tabela": "questions", "id": q["id"], "locale": "pt-BR", "antes": antes, "depois": {**antes, **dep}, "regras": regras,
            "regras_campo": {c: (regras if c in dep else []) for c in antes}}

def citacoes(d):
    """«texto truncado…» na explicação -> «alternativa completa» (a alternativa é achada pelo prefixo, tem de ser única)."""
    plano, falhas = [], []
    for q in carregar(d):
        e = q["explanation"] or ""
        def sub(m):
            c = [o for o in q["options"] if o.startswith(m.group(1).rstrip())]
            if len(c) != 1: falhas.append(q["id"]); return m.group(0)
            return "«" + c[0].rstrip().rstrip(".") + "»"
        n = re.sub(r"«([^»]*?)(?:…|\.\.\.)»", sub, e)
        if n != e: plano.append(item(q, {"explanation": n}, ["citacao_completa"]))
    with open(os.path.join(d, "plano_citacoes.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for p in plano: f.write(json.dumps(p, ensure_ascii=False) + "\n")
    print("explicações com citação truncada:", len(plano), "| falhas:", falhas)

if __name__ == "__main__" and sys.argv[1] == "citacoes": citacoes(sys.argv[2])


# ---------------------------------------------------------------------------------------------------------- 3) explicações/alternativas revisadas à mão (rodada defeitos2)
# id8 -> {"explanation": novo} | {"options": {indice: novo}} | {"prompt": novo}. Nenhuma altera gabarito (correct_index) nem a ordem das alternativas.
EDITS = {
 "faa30945": {"options": {1: "3/4"}},
 "8d2d15ab": {"options": {2: "1/3"}},
 "a989a0fd": {"options": {0: "Tem como único objetivo o lazer e o prazer, sem busca por desempenho ou resultado"}},
 "dce38aa1": {"prompt": "Em 2021, qual organização passou a reconhecer o Oceano Austral como o quinto oceano do mundo?",
              "explanation": "Em 2021 a National Geographic Society passou a reconhecer as águas ao redor da Antártida como um oceano distinto, o Austral, delimitado pela Corrente Circumpolar Antártica. UNESCO, ONU e NASA não adotaram essa mudança."},
 "4a9cf844": {"explanation": "Na República (livro VI), a nau representa a cidade em que os marinheiros disputam o leme sem conhecer a arte de navegar e desprezam o piloto, o único que entende de ventos e rotas. Platão critica, assim, a democracia: o governo entregue a quem conquista apoio popular, e não a quem possui conhecimento do bem da cidade. A monarquia hereditária e a oligarquia dos mercadores não são o alvo da imagem, e a tecnocracia, ao contrário, aproxima-se do ideal do piloto-filósofo."},
 "4d5cc301": {"explanation": "Pela lei de Hess, ΔHf(CH₄) = [ΔH(C + O₂ → CO₂) + 2 × ΔH(H₂ + 1/2 O₂ → H₂O)] − ΔH(comb. CH₄) = (−394 − 572) + 890 = −76 kJ/mol. O valor +76 inverte o sinal. O valor −1856 soma os três dados sem inverter a equação de combustão do metano. O valor +210 resulta de usar só um mol de água (−394 − 286 + 890), esquecendo de multiplicar por 2 a entalpia da água, pois a formação do CH₄ exige 2 mol de H₂."},
 "0bbb6a13": {"explanation": "Guimarães Rosa recria a fala sertaneja: inventa palavras (neologismos), resgata arcaísmos e reinventa a sintaxe, fazendo do sertão um espaço universal. Vocabulário exclusivamente acadêmico e imitação do português de Portugal contrariam esse trabalho com a língua do Brasil rural, e as figuras de linguagem são abundantes em sua prosa, não ausentes."},
 "42607522": {"explanation": "O substantivo \"necessidade\" rege a preposição \"de\": \"necessidade de apoio\". As preposições \"em\", \"para\" e \"com\" não são regidas por esse substantivo e soam inadequadas na norma culta."},
 "5471907a": {"explanation": "Segundo o Censo 2022 do IBGE, 87,4% da população brasileira vivia em áreas urbanas: a grande maioria mora em cidades, resultado de décadas de urbanização. Florestas e alto-mar não abrigam população significativa, e as áreas rurais concentram apenas a minoria."},
 "69d4126d": {"explanation": "A proporção clássica é de 3 Na⁺ para fora e 2 K⁺ para dentro, a cada molécula de ATP consumida, o que mantém o gradiente eletroquímico da membrana. As alternativas que invertem o sentido dos íons ou propõem proporção de 1 para 1 não descrevem a bomba de sódio e potássio."},
 "812cafd6": {"explanation": "O adjetivo \"ansioso\", no sentido de expectativa, rege a preposição \"por\": \"ansioso por algo\". Na norma escolar, \"com\", \"de\" e \"em\" não são a regência esperada com esse sentido."},
 "ceb61090": {"explanation": "O Rio das Almas corta o centro-norte goiano, área ligada à antiga mineração e ao povoamento colonial. Pantanal, sertão nordestino e litoral não têm relação com a origem desse nome."},
}

def edicoes(d):
    plano = []; Qs = {q["id"][:8]: q for q in carregar(d)}
    for i, ed in EDITS.items():
        q = Qs[i]; dep = {}
        if "prompt" in ed: dep["prompt"] = ed["prompt"]
        if "explanation" in ed: dep["explanation"] = ed["explanation"]
        if "options" in ed:
            o = list(q["options"])
            for k, v in ed["options"].items(): o[k] = v
            assert len(set(o)) == len(o)
            dep["options"] = o
        plano.append(item(q, dep, ["revisao_manual_defeitos2"]))
    with open(os.path.join(d, "plano_edicoes.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for p in plano: f.write(json.dumps(p, ensure_ascii=False) + "\n")
    print("edições manuais:", len(plano))

if __name__ == "__main__" and sys.argv[1] == "edicoes": edicoes(sys.argv[2])
