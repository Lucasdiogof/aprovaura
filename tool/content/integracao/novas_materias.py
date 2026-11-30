"""Nos de catalogo das 39 materias novas + promocao dos lotes n001-n009 (produção = QA; reversivel).
  python novas_materias.py - nos|verificar|promover [n00X]|reverter
- nos: um no RAIZ por topico (como Atualidades/Redacao em fora_promocao.py), traducoes en/es (novas_i18n.txt), vinculos em catalog_node_categories
  pela matriz de curriculum.json. Idempotente (ids md5 deterministicos). Uma transacao.
- promover: content_promote_batch um lote por vez (mapa topic_key -> no) + order_index.
- reverter: content_unpromote_batch dos lotes promovidos + remove nos/traducoes/vinculos criados aqui."""
import hashlib, json, os, sys, uuid
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "..", "lib")]
from backfill_categorias import run, q, arr
from prodread import select
DATA = "20261130"
uuid5 = lambda s: str(uuid.UUID(hashlib.md5(s.encode()).hexdigest()))
nid = lambda key: uuid5("aura-content:no-novas:" + key)
CAT = {"E": "enem", "V": "vestibular", "C": "concurso"}
ICON = {"Gestão": "📊", "Tecnologia e Computação": "💻", "Finanças": "💰", "Direito": "⚖️", "Educação": "🎓", "Matemática e Raciocínio": "🧮", "Humanas": "🧠"}
# materia -> (pt, en, es)  (mesmo mapa em lib/features/subjects/domain/entities/subject_names.dart)
SUBJ = {
    "adm_geral": ("Administração Geral", "General Management", "Administración General"),
    "adm_materiais": ("Administração de Materiais", "Materials Management", "Administración de Materiales"),
    "adm_publica": ("Administração Pública", "Public Administration", "Administración Pública"),
    "arquitetura_computadores": ("Arquitetura de Computadores", "Computer Architecture", "Arquitectura de Computadoras"),
    "arquivologia": ("Arquivologia", "Archival Science", "Archivística"),
    "auditoria": ("Auditoria", "Auditing", "Auditoría"),
    "banco_dados": ("Banco de Dados", "Databases", "Bases de Datos"),
    "ciencia_dados_ia": ("Ciência de Dados e IA", "Data Science and AI", "Ciencia de Datos e IA"),
    "computacao_nuvem": ("Computação em Nuvem", "Cloud Computing", "Computación en la Nube"),
    "conhecimentos_bancarios": ("Conhecimentos Bancários", "Banking Knowledge", "Conocimientos Bancarios"),
    "contabilidade_custos": ("Contabilidade de Custos", "Cost Accounting", "Contabilidad de Costos"),
    "contabilidade_geral": ("Contabilidade Geral", "General Accounting", "Contabilidad General"),
    "criminologia": ("Criminologia", "Criminology", "Criminología"),
    "didatica": ("Didática", "Teaching Methods", "Didáctica"),
    "dir_financeiro": ("Direito Financeiro", "Financial Law", "Derecho Financiero"),
    "dir_militar": ("Direito Militar", "Military Law", "Derecho Militar"),
    "economia": ("Economia", "Economics", "Economía"),
    "educacao_financeira": ("Educação Financeira", "Financial Education", "Educación Financiera"),
    "engenharia_software": ("Engenharia de Software", "Software Engineering", "Ingeniería de Software"),
    "estatistica": ("Estatística", "Statistics", "Estadística"),
    "gestao_pessoas": ("Gestão de Pessoas", "People Management", "Gestión de Personas"),
    "gestao_processos_qualidade": ("Processos e Qualidade", "Processes and Quality", "Procesos y Calidad"),
    "gestao_projetos": ("Gestão de Projetos", "Project Management", "Gestión de Proyectos"),
    "governanca_controle": ("Governança e Controle", "Governance and Control", "Gobernanza y Control"),
    "governanca_ti": ("Governança de TI", "IT Governance", "Gobernanza de TI"),
    "informatica": ("Informática", "Computer Skills", "Informática"),
    "logica_programacao": ("Lógica de Programação", "Programming Logic", "Lógica de Programación"),
    "logistica": ("Logística", "Logistics", "Logística"),
    "marketing": ("Marketing", "Marketing", "Marketing"),
    "matematica_financeira": ("Matemática Financeira", "Financial Mathematics", "Matemática Financiera"),
    "pedagogia": ("Pedagogia", "Pedagogy", "Pedagogía"),
    "politica_comparada": ("Ciência Política", "Political Science", "Ciencia Política"),
    "politicas_publicas": ("Políticas Públicas", "Public Policy", "Políticas Públicas"),
    "psicologia": ("Psicologia", "Psychology", "Psicología"),
    "psicologia_educacao": ("Psicologia da Educação", "Educational Psychology", "Psicología de la Educación"),
    "raciocinio_logico": ("Raciocínio Lógico", "Logical Reasoning", "Razonamiento Lógico"),
    "redes": ("Redes de Computadores", "Computer Networks", "Redes de Computadoras"),
    "seguranca_informacao": ("Segurança da Informação", "Information Security", "Seguridad de la Información"),
    "sistemas_operacionais": ("Sistemas Operacionais", "Operating Systems", "Sistemas Operativos"),
}


def carregar():
    cur = {x["slug"]: x for x in json.load(open(os.path.join(AQUI, "..", "curriculum", "curriculum.json"), encoding="utf-8"))["novas"]}
    tr = {}
    for l in open(os.path.join(AQUI, "novas_i18n.txt"), encoding="utf-8"):
        if l.strip(): k, en, es = l.rstrip("\n").split("|"); tr[k] = (en, es)
    keys = select("select s.subject, s.topic_key, array_agg(distinct c) cats from content_question_staging s join content_batches b on b.id=s.batch_id, unnest(s.categories) c "
                  "where b.code ~ '-n00' group by 1,2 order by 1,2")
    nos = []
    for r in keys:
        s = cur[r["subject"]]; ordem = [t["id"] for t in s["topicos"]]; nome = {t["id"]: t["nome"] for t in s["topicos"]}
        mat = {CAT[c] for c in s["categorias"]}
        cats = sorted(mat | set(r["cats"]))  # materia (matriz) + o que as questoes do topico exigem
        nos.append({"id": nid(r["topic_key"]), "key": r["topic_key"], "subject": r["subject"], "pt": nome[r["topic_key"]], "area": s["area"],
                    "en": tr[r["topic_key"]][0], "es": tr[r["topic_key"]][1], "ord": ordem.index(r["topic_key"]), "cats": cats})
    return nos


def sql_nos(nos):
    s = ["begin;"]
    for n in nos:
        sp = SUBJ[n["subject"]]
        s.append(f"insert into catalog_nodes (id, subject, parent_id, title, description, icon, order_index) values ({q(n['id'])}, {q(n['subject'])}, null, {q(n['pt'])}, {q(sp[0])}, {q(ICON[n['area']])}, {n['ord']}) on conflict (id) do nothing;")
        for loc, t, d in (("en", n["en"], sp[1]), ("es", n["es"], sp[2])):
            s.append(f"insert into catalog_node_translations (catalog_node_id, locale, title, description) values ({q(n['id'])}, '{loc}', {q(t)}, {q(d)}) on conflict do nothing;")
        for c in n["cats"]:
            s.append(f"insert into catalog_node_categories (catalog_node_id, category) values ({q(n['id'])}, {q(c)}) on conflict do nothing;")
    s += ["commit;", "select json_build_object('nos',(select count(*) from catalog_nodes),'trad',(select count(*) from catalog_node_translations),'cat',(select count(*) from catalog_node_categories)) j;"]
    return "\n".join(s)


def sql_promover(code, mapa):
    ordem = ("update questions q set order_index = o.base + o.rn from (select s.promoted_question_id id, row_number() over (partition by q2.catalog_node_id order by md5(s.source_key)) rn, "
             "(select coalesce(max(l.order_index),0) from questions l where l.catalog_node_id=q2.catalog_node_id and l.order_index>0) base "
             f"from content_question_staging s join questions q2 on q2.id=s.promoted_question_id where s.batch_id=(select id from content_batches where code={q(code)})) o where q.id=o.id and q.order_index=0;")
    return (f"begin;\nselect content_promote_batch({q(code)}, {q(json.dumps(mapa))}::jsonb);\n{ordem}\ncommit;\n"
            f"select json_build_object('lote', {q(code)}, 'promovidas', (select count(*) from content_question_staging s join content_batches b on b.id=s.batch_id where b.code={q(code)} and s.promoted_question_id is not null)) j;")


STAT = ("select json_build_object('questions',(select count(*) from questions),'antigas_md5',(select md5(string_agg(q.id::text||q.catalog_node_id::text||q.prompt||array_to_string(q.options,'|')||q.correct_index||coalesce(q.explanation,'')||q.difficulty, ',' order by q.id)) "
        "from questions q where q.id not in (select question_id from question_provenance)), 'antigas',(select count(*) from questions q where q.id not in (select question_id from question_provenance)),"
        "'prov',(select count(*) from question_provenance),'nos',(select count(*) from catalog_nodes),'trad',(select count(*) from catalog_node_translations),'ncat',(select count(*) from catalog_node_categories),"
        "'qcat',(select count(*) from question_categories),'dup',(select count(*)-count(distinct prompt) from questions)) j;")


def main():
    fase = sys.argv[2]; nos = carregar() if fase != "verificar" else None
    if fase == "nos":
        print(run(sql_nos(nos)))
    elif fase == "verificar":
        print(select(STAT))
        print(select("select code, status, (select count(*) from content_question_staging s where s.batch_id=b.id) n, (select count(promoted_question_id) from content_question_staging s where s.batch_id=b.id) prom from content_batches b where code ~ '-n00' order by 1"))
        print(select("select category, count(*) from content_coverage group by 1") if False else select("select * from content_coverage"))
    elif fase == "promover":
        mapa = {n["key"]: n["id"] for n in nos}
        for code in [f"acervo-{DATA}-n{i:03d}" for i in range(1, 10)]:
            if len(sys.argv) > 3 and not code.endswith(sys.argv[3]): continue
            print(run(sql_promover(code, mapa)), flush=True)
    elif fase == "reverter":
        s = ["begin;"] + [f"select content_unpromote_batch('acervo-{DATA}-n{i:03d}') from content_batches where code='acervo-{DATA}-n{i:03d}' and status='promovido';" for i in range(1, 10)]
        ids = ",".join(q(n["id"]) for n in nos)
        s += [f"delete from catalog_nodes where id in ({ids});", "commit;", "select json_build_object('ok', true) j;"]  # traducoes/vinculos saem por ON DELETE CASCADE
        print(run("\n".join(s)))


main()
