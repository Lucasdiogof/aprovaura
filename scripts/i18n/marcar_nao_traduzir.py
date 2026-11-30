"""Marca como nao_traduzir (CSV) as questoes sem traducao cujo objeto e a lingua portuguesa/redacao ou uma lingua estrangeira.
Regras (documentadas em GLOSSARIO_TRADUCAO.md):
 A) raizes de lingua portuguesa/redacao -> sempre nao_traduzir.
 B) raizes mistas (leitura/gramatica/vocabulario) -> nao_traduzir se o enunciado/alternativas contem texto em en/es (aula de idioma estrangeiro); senao traduz.
"""
import sys, os, re, csv
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
A = r"^(Concord.ncia e reg|Gram.tica$|Ortografia|Sintaxe|Norma culta|Pronomes de tratamento|Reda..o|Proposta de interven|Estrutura dissertativa|Tema e fuga|Repert.rio sociocultural|Compet.ncias do ENEM|Correspond.ncia eletr|Tipos e g.neros textuais|Teoria liter.ria)"
B = r"^(Sem.ntica|Coes.o e coer|Interpreta..o de texto|Vocabul.rio em contexto|Estrat.gias de leitura|Cultura e linguagem|G.neros textuais|Gram.tica e estrutura|Express.es idiom)"
EN = set("the of and to is are was were you she he it that this with for not be have do does what which choose best option sentence complete".split())
ES = set("el la los las de del que en un una es son por para con como se su sus lo al más pero porque cuando qué cuál significa".split())
PT = set("o a os as de do da que em um uma é são por para com como se seu sua não mais mas porque quando qual".split())
def estrangeiro(s):
    w = re.findall(r"[a-záéíóúñüçãõâêô]+", s.lower())
    e, sp, p = (sum(x in S for x in w) for S in (EN, ES, PT))
    return max(e, sp) > p
rows = run(f"""with recursive t as (select id,title root from catalog_nodes where parent_id is null union all select c.id,t.root from catalog_nodes c join t on c.parent_id=t.id)
select q.id,t.root,q.prompt,q.options from questions q join t on t.id=q.catalog_node_id
where (t.root ~ '{A}' or t.root ~ '{B}') and not exists(select 1 from question_translations x where x.question_id=q.id)""")
path = "docs/content/i18n_lotes/nao_traduzir.csv"
ja = set()
if os.path.exists(path):
    ja = {r["id"] for r in csv.DictReader(open(path,encoding="utf-8"))}
novos = []
import re as _re
for r in rows:
    if r["id"] in ja: continue
    if _re.search(A, r["root"]): motivo = "objeto = lingua portuguesa/redacao (forma do texto pt)"
    elif estrangeiro(r["prompt"] + " " + " ".join(r["options"])): motivo = "aula de idioma estrangeiro (en/es): texto-base nao se traduz"
    else: continue
    novos.append((r["id"], "en|es", r["root"], motivo))
with open(path,"a",encoding="utf-8",newline="") as f:
    w = csv.writer(f)
    for n in novos: w.writerow(n)
print("novos nao_traduzir:", len(novos), "de", len(rows), "candidatos")
