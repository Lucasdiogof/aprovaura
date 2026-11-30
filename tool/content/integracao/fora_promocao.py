"""Resolve as 107 questoes que ficaram fora da promocao (Atualidades 41, Redacao 40, topico ambiguo em a001 26).
  python fora_promocao.py <dados.json> nos|staging|ambiguas|promover|verificar
- nos: cria nos de catalogo (atualidades: 5 topicos raiz; redacao: 10 topicos raiz; geografia Mundo > Cidades) com traducoes en/es. Idempotente (ids md5).
- staging: grava lotes f001 (atualidades) e f002 (redacao) em content_question_staging (invisivel ao app).
- ambiguas: reatribui topic_key por QUESTAO no lote a001, pelo conteudo (continente/pais citado). Guarda o topico original em provenance.topic_original.
- promover: content_promote_batch de a001, f001 e f002 + order_index. Reversivel por content_unpromote_batch."""
import hashlib, json, os, sys, uuid
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "..", "lib")]
from backfill_categorias import run, q, arr  # cliente Management API (token do cofre)
from prodread import select
DATA = "20261130"
uuid5 = lambda s: str(uuid.UUID(hashlib.md5(s.encode()).hexdigest()))
LOTES = {"atualidades": f"acervo-{DATA}-f001", "redacao": f"acervo-{DATA}-f002"}
A = f"acervo-{DATA}-a001"
# topico -> (icone, descricao pt, titulo en, descricao en, titulo es, descricao es)
ATU = {
    "Organizações internacionais": ("🌐", "ONU, FMI, OTAN, G20 e outros organismos", "International organizations", "UN, IMF, NATO, G20 and other bodies", "Organizaciones internacionales", "ONU, FMI, OTAN, G20 y otros organismos"),
    "Direitos e tecnologia": ("🔐", "LGPD, proteção de dados e regulação digital", "Rights and technology", "Data protection and digital regulation", "Derechos y tecnología", "Protección de datos y regulación digital"),
    "Integração regional": ("🤝", "Mercosul, União Europeia e blocos econômicos", "Regional integration", "Mercosur, the EU and economic blocs", "Integración regional", "Mercosur, Unión Europea y bloques económicos"),
    "Meio ambiente e clima": ("🌍", "Acordos climáticos, COPs e biodiversidade", "Environment and climate", "Climate agreements, COPs and biodiversity", "Medio ambiente y clima", "Acuerdos climáticos, COP y biodiversidad"),
    "Energia e sustentabilidade": ("⚡", "Matriz energética, renováveis e sustentabilidade", "Energy and sustainability", "Energy mix, renewables and sustainability", "Energía y sostenibilidad", "Matriz energética, renovables y sostenibilidad"),
}
RED = {  # slug -> (pt, en, es)
    "competencias_enem": ("Competências do ENEM", "ENEM competencies", "Competencias del ENEM"),
    "proposta_intervencao": ("Proposta de intervenção", "Intervention proposal", "Propuesta de intervención"),
    "redacao_concursos": ("Redação para concursos", "Writing for civil-service exams", "Redacción para concursos"),
    "coesao_coerencia": ("Coesão e coerência", "Cohesion and coherence", "Cohesión y coherencia"),
    "tipos_generos_textuais": ("Tipos e gêneros textuais", "Text types and genres", "Tipos y géneros textuales"),
    "argumentacao": ("Argumentação", "Argumentation", "Argumentación"),
    "estrutura_dissertativa": ("Estrutura dissertativa", "Essay structure", "Estructura disertativa"),
    "norma_culta_na_redacao": ("Norma culta na redação", "Standard language in writing", "Norma culta en la redacción"),
    "tema_e_fuga": ("Tema e fuga ao tema", "Theme and going off-topic", "Tema y fuga del tema"),
    "repertorio_sociocultural": ("Repertório sociocultural", "Sociocultural repertoire", "Repertorio sociocultural"),
}
nid = lambda sub, t: uuid5(f"aura-content:no-fora:{sub}:{t}")
MUNDO_CIDADES = nid("geografia", "Mundo>Cidades")
G = "geografia"; M = "matematica"
# questao -> (materia, no-pai raiz, titulo da folha). Decidido pelo conteudo (continente/pais citado); sem no do continente -> "Mundo".
AMB = {
    "L1-hum-009": (G, "Brasil", "Clima"),  # Serra do Mar, chuva orografica
    "L20-0020-geografia-prod-005": (G, "América do Sul", "Bandeiras"), "L20-0020-geografia-prod-006": (G, "América do Sul", "Bandeiras"),
    "L20-0020-geografia-prod-007": (G, "América do Sul", "Bandeiras"), "L20-0020-geografia-prod-008": (G, "América do Norte", "Bandeiras"),
    "L20-0020-geografia-prod-021": (G, "América do Sul", "Capitais"), "L20-0020-geografia-prod-022": (G, "Oceania", "Capitais"),
    "L20-0020-geografia-prod-023": (G, "Ásia", "Capitais"), "L20-0020-geografia-prod-024": (G, "África", "Capitais"),
    "L20-0020-geografia-prod-025": (G, "Mundo", "Cidades"),  # NY/Londres/Toquio: no novo Mundo > Cidades
    "L20-0020-geografia-prod-026": (G, "Brasil", "Cidades"), "L20-0020-geografia-prod-028": (G, "Brasil", "Cidades"),
    "L20-0020-geografia-prod-041": (G, "Mundo", "Desertos"),  # Atacama: nao ha America do Sul > Desertos
    "L20-0020-geografia-prod-042": (G, "África", "Desertos"), "L20-0020-geografia-prod-043": (G, "Ásia", "Desertos"), "L20-0020-geografia-prod-044": (G, "Mundo", "Desertos"),
    "L20-0020-geografia-prod-089": (G, "Mundo", "Mares"), "L20-0020-geografia-prod-090": (G, "Mundo", "Mares"),  # Suez, Mar do Norte
    "L20-0020-geografia-prod-091": (G, "Ásia", "Mares"), "L20-0020-geografia-prod-092": (G, "Mundo", "Mares"),  # Mar da China, Baltico
    **{k: (M, "Álgebra", "Fatoração") for k in ("L20-0020-matematica-prod-009", "L20-0020-matematica-prod-010", "L20-0020-matematica-prod-011",
                                                  "L20-0020-matematica-prod-012", "L3-mat50-007", "L3-mat50-022")},  # fatoracao polinomial, nao inteira
}


def no_folha(sub, raiz, titulo):
    r = select(f"select c.id from catalog_nodes c join catalog_nodes p on p.id=c.parent_id where c.subject={q(sub)} and c.title={q(titulo)} and p.title={q(raiz)} and p.parent_id is null")
    if len(r) == 1: return r[0]["id"]
    if (sub, raiz, titulo) == (G, "Mundo", "Cidades"): return MUNDO_CIDADES
    raise SystemExit(f"no ambiguo/inexistente: {sub}/{raiz}/{titulo}: {len(r)}")


def sql_no(sid, sub, parent, pt, des, ic, en, es):
    par = q(parent) + "::uuid" if parent else "null::uuid"
    s = [f"insert into catalog_nodes (id, subject, parent_id, title, description, icon, order_index) select {q(sid)}, {q(sub)}, {par}, {q(pt)}, {q(des)}, {q(ic)}, "
         f"coalesce((select max(order_index)+1 from catalog_nodes where subject={q(sub)} and parent_id is not distinct from {par}),0) on conflict (id) do nothing;"]
    for loc, (t, de) in (("en", en), ("es", es)):
        s.append(f"insert into catalog_node_translations (catalog_node_id, locale, title, description) values ({q(sid)}, '{loc}', {q(t)}, {q(de)}) on conflict do nothing;")
    return s


def sql_staging(code, itens):
    s = ["begin;", f"insert into content_batches (code, version, description, status) values ({q(code)}, 1, 'acervo novo - questoes antes fora da promocao (atualidades/redacao)', 'em_staging') on conflict (code) do nothing;"]
    for d in itens:
        prov = {"origin": d["origem"], "refs": d["referencias"], "embaralhada": d["embaralhada"], "id_pipeline": d["id"]}
        dr = q(d["data_referencia"]) + "::date" if d["data_referencia"] else "null"
        ex = q(d["expira_em"]) + "::date" if d["expira_em"] else "null"
        s.append("insert into content_question_staging (batch_id, source_key, subject, topic_key, categories, locale, prompt, options, correct_index, explanation, difficulty, provenance, validation_state, reference_date, expires_at) "
                 f"select b.id, {q(d['id'])}, {q(d['materia'])}, {q(d['topico'])}, {arr(d['categorias'])}, {q(d['idioma'])}, {q(d['enunciado'])}, {arr(d['alternativas'])}, {d['gabarito']}, {q(d['explicacao'])}, {q(d['dificuldade'])}, "
                 f"{q(json.dumps(prov, ensure_ascii=False))}::jsonb, 'publicavel', {dr}, {ex} from content_batches b where b.code = {q(code)} on conflict (batch_id, source_key) do nothing;")
    s += ["commit;", f"select json_build_object('lote', {q(code)}, 'staging', (select count(*) from content_question_staging s join content_batches b on b.id=s.batch_id where b.code={q(code)})) j;"]
    return "\n".join(s)


def ordem(code):
    return ("update questions q set order_index = o.base + o.rn from (select s.promoted_question_id id, row_number() over (partition by q2.catalog_node_id order by md5(s.source_key)) rn, "
            "(select coalesce(max(l.order_index),0) from questions l where l.catalog_node_id=q2.catalog_node_id and l.order_index>0) base "
            f"from content_question_staging s join questions q2 on q2.id=s.promoted_question_id where s.batch_id=(select id from content_batches where code={q(code)})) o where q.id=o.id and q.order_index=0;")


def main(dados, fase):
    D = json.load(open(dados, encoding="utf-8"))
    if fase == "nos":
        s = ["begin;"]
        for t, (ic, des, ten, dn, tes, ds) in ATU.items():
            s += sql_no(nid("atualidades", t), "atualidades", None, t, des, ic, (ten, dn), (tes, ds))
        for slug, (pt, en, es) in RED.items():
            s += sql_no(nid("redacao", slug), "redacao", None, pt, "Questões sobre " + pt.lower(), "✍️", (en, "Questions about " + en.lower()), (es, "Preguntas sobre " + es.lower()))
        mundo = select("select id from catalog_nodes where subject='geografia' and title='Mundo' and parent_id is null")[0]["id"]
        s += sql_no(MUNDO_CIDADES, "geografia", mundo, "Cidades", "Cidades globais e metrópoles do mundo", "🏙️", ("Cities", "Global cities and world metropolises"), ("Ciudades", "Ciudades globales y metrópolis del mundo"))
        s += ["commit;", "select json_build_object('nos',(select count(*) from catalog_nodes)) j;"]
        print(run("\n".join(s)))
    elif fase == "staging":
        for sub, code in LOTES.items():
            print(run(sql_staging(code, sorted([d for d in D if d["materia"] == sub and d["destino"].startswith("fora_")], key=lambda d: d["id"]))))
    elif fase == "ambiguas":
        s = ["begin;"]
        for k, (sub, raiz, t) in AMB.items():
            s.append(f"update content_question_staging set provenance = provenance || jsonb_build_object('topic_original', topic_key), topic_key = {q(f'{sub}.{raiz}>{t}')} "
                     f"where source_key={q(k)} and batch_id=(select id from content_batches where code={q(A)}) and promoted_question_id is null and topic_key not like '%>%';")
        s += ["commit;", f"select json_build_object('reatribuidas',(select count(*) from content_question_staging where topic_key like '%>%' and batch_id=(select id from content_batches where code={q(A)}))) j;"]
        print(run("\n".join(s)))
    elif fase == "promover":
        mapa = {f"{sub}.{raiz}>{t}": no_folha(sub, raiz, t) for sub, raiz, t in set(AMB.values())}
        for d in D:
            if d["materia"] in LOTES: mapa[d["topico"]] = nid(d["materia"], d["topico"].split(".", 1)[1] if d["materia"] == "atualidades" else d["topico"].split(".", 1)[1])
        for code in (A, *LOTES.values()):
            print(run(f"begin;\nselect content_promote_batch({q(code)}, {q(json.dumps(mapa))}::jsonb);\n{ordem(code)}\ncommit;\n"
                      f"select json_build_object('lote', {q(code)}, 'promovidas', (select count(*) from content_question_staging s join content_batches b on b.id=s.batch_id where b.code={q(code)} and s.promoted_question_id is not null)) j;"))
    elif fase == "verificar":
        print(select("select b.code,b.status,count(*) n,count(s.promoted_question_id) prom from content_batches b join content_question_staging s on s.batch_id=b.id where b.code ~ '-(a001|f00)' group by 1,2 order by 1"))
        print(select("select cn.subject,count(*) from questions q join catalog_nodes cn on cn.id=q.catalog_node_id where cn.subject in ('atualidades','redacao') group by 1"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
