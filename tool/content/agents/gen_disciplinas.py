"""Gera tool/content/curriculum/disciplinas.json (120 disciplinas do catálogo F14): área, nome, categorias (inclui enade),
módulo de validação e cuidados. Idempotente. Entradas: migration do catálogo, especializacoes.py (82 já escritas) e
categorias_snapshot.json (leitura da produção em 28/12/2026). Uso: python tool/content/agents/gen_disciplinas.py"""
import json, os, re, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
from especializacoes import ESPEC
ROOT = os.path.abspath(os.path.join(D, "..", "..", ".."))
CUR = os.path.join(ROOT, "tool", "content", "curriculum")
mig = open(os.path.join(ROOT, "supabase", "migrations", "20270120000200_f14_catalog_subjects.sql"), encoding="utf-8").read()
area = {c: a for c, a, _ in re.findall(r"\('([a-z0-9_]+)', '([a-z0-9_]+)', '[^']*', '#[0-9A-Fa-f]{6}', (\d+)\)", mig)}
nome = {c: n for c, n in re.findall(r"\('([a-z0-9_]+)', 'pt-BR', '([^']+)'", mig)}
snap = json.load(open(os.path.join(CUR, "categorias_snapshot.json"), encoding="utf-8"))["porDisciplina"]
ORD = ["enem", "vestibular", "concurso", "enade"]
# perfil das áreas para disciplinas sem texto próprio (as 38 novas); ajuste pontual em EXC
PERFIL = {
 "direito": ("normativo", "Cada afirmação normativa exige texto oficial compilado, artigo/inciso exatos e data_referencia; nada de lei, súmula ou tema inventado; aprovação final humana."),
 "saude": ("factual", "Conceitos e protocolos de fonte oficial (ministérios, conselhos, Anvisa) com data_referencia; sem conduta clínica individual; doses e valores só com fonte; revisão humana por conselho profissional."),
 "engenharias": ("calculo", "Toda conta com verificacao (python/sympy), unidades explícitas e hipóteses declaradas; normas ABNT/NR citadas com número e ano; evitar valores de projeto sem fonte."),
 "sociais_aplicadas": ("factual", "Conceitos e atribuição de teorias conferidos; dados com fonte e data; legislação citada com artigo exato."),
 "agrarias_ambientais": ("factual", "Conceitos técnicos de fonte oficial (Embrapa, MAPA, órgãos ambientais); legislação ambiental com data_referencia; cálculos com verificacao."),
 "contabilidade_financas": ("calculo", "Cálculos atuariais/financeiros com verificacao; premissas e taxas hipotéticas declaradas; normas SUSEP citadas com número e data."),
}
EXC = {"comercio_exterior": "normativo", "zootecnia": "calculo", "legislacao_transito": "normativo"}
out = {}
for c in area:
    cats = [x for x in ORD if x in snap.get(c, {})]
    if c in ESPEC: cuid, mod = ESPEC[c]; origem = "especializacoes"
    else: mod, cuid = PERFIL[area[c]]; mod = EXC.get(c, mod); origem = "perfil_da_area"
    out[c] = {"nome": nome[c], "area": area[c], "categorias": cats, "modulo_validacao": mod, "cuidados": cuid, "origem_cuidados": origem}
json.dump({"gerado_de": "supabase/migrations/20270120000200_f14_catalog_subjects.sql + especializacoes.py + categorias_snapshot.json", "disciplinas": out},
          open(os.path.join(CUR, "disciplinas.json"), "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
print(len(out), "disciplinas;", sum("enade" in v["categorias"] for v in out.values()), "com ENADE")
