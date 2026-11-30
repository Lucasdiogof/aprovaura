"""Aplica/reverte o plano editorial em produção (UPDATE em lugar, ids intactos), com log reversível (public.editorial_revisao_log).
  python editorial_aplicar.py snapshot <saida.json>            invariantes (md5 de gabaritos/ids/ordem/dificuldade + contagens de progresso/favoritos/simulados)
  python editorial_aplicar.py aplicar <dir_backup> <lote> [N]  aplica <dir>/plano.jsonl em lotes atômicos de N (padrão 50); compare-and-set: só altera se o texto atual == 'antes'
  python editorial_aplicar.py reverter <lote>                  restaura 'antes' (compare-and-set: só se o valor atual == 'depois')
Cada lote é UMA instrução SQL (CTE com insert no log + update): atômica. Reexecutar é seguro (idempotente)."""
import json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
from prodwrite import run

DDL = """create table if not exists public.editorial_revisao_log(
 id bigserial primary key, lote text not null, tabela text not null, row_id uuid not null, locale text, campo text not null,
 antes jsonb, depois jsonb, regras text[], aplicado_em timestamptz not null default now(), revertido_em timestamptz);
alter table public.editorial_revisao_log enable row level security;
revoke all on public.editorial_revisao_log from anon, authenticated;
create index if not exists editorial_revisao_log_lote on public.editorial_revisao_log(lote, tabela, row_id);"""

SNAP = """select
 (select md5(string_agg(id::text||correct_index::text||coalesce(order_index::text,'')||coalesce(difficulty,'')||catalog_node_id::text,',' order by id)) from questions) q_key,
 (select count(*) from questions) q_n,
 (select md5(string_agg(question_id::text||locale,',' order by question_id,locale)) from question_translations) t_key,
 (select count(*) from question_translations) t_n,
 (select md5(string_agg(id::text,',' order by id)) from content_question_staging) s_key,
 (select count(*) from content_question_staging) s_n,
 (select md5(string_agg(id::text||question_id::text||is_correct::text||answered_at::text,',' order by id)) from user_question_progress) prog_key,
 (select count(*) from user_question_progress) prog_n,
 (select md5(string_agg(user_id::text||question_id::text,',' order by user_id,question_id)) from user_question_favorites) fav_key,
 (select count(*) from user_question_favorites) fav_n,
 (select count(*) from mock_exam_items) mock_n,
 (select md5(string_agg(question_id::text||category,',' order by question_id,category)) from question_categories) cat_key,
 (select md5(string_agg(id::text||correct_index::text,',' order by id)) from questions) gabarito_key"""

def tabela_sql(t):
    if t == "questions": return "public.questions", "t.id = ok.id"
    if t == "question_translations": return "public.question_translations", "t.question_id = ok.id and t.locale = ok.locale"
    return "public.content_question_staging", "t.id = ok.id"

def lit(s): return "$edt$" + s + "$edt$"

def aplicar_lote(tabela, lote, itens, revisor=None):
    rv = f"'{revisor}'" if revisor else "null"
    tb, join = tabela_sql(tabela)
    payload = json.dumps([{"id": i["id"], "locale": i["locale"], "b": i["antes"], "a": i["depois"], "rc": i["regras_campo"]} for i in itens], ensure_ascii=False)
    assert "$edt$" not in payload
    sql = f"""with ch as (select * from jsonb_to_recordset({lit(payload)}::jsonb) as x(id uuid, locale text, b jsonb, a jsonb, rc jsonb)),
ok as (select ch.* from ch join {tb} t on {join.replace('ok.', 'ch.')}
       where t.prompt is not distinct from ch.b->>'prompt' and to_jsonb(t.options) = ch.b->'options' and t.explanation is not distinct from ch.b->>'explanation'),
lg as (insert into public.editorial_revisao_log(lote, tabela, row_id, locale, campo, antes, depois, regras, revisor_tipo)
       select '{lote}', '{tabela}', ok.id, ok.locale, f.campo, ok.b->f.campo, ok.a->f.campo, array(select jsonb_array_elements_text(ok.rc->f.campo)), {rv}
       from ok cross join (values ('prompt'),('options'),('explanation')) f(campo) where ok.b->f.campo is distinct from ok.a->f.campo returning 1),
up as (update {tb} t set prompt = ok.a->>'prompt', options = array(select e from jsonb_array_elements_text(ok.a->'options') with ordinality z(e, n) order by n), explanation = ok.a->>'explanation'
       from ok where {join} returning 1)
select (select count(*) from ch) total, (select count(*) from ok) casou, (select count(*) from lg) logados, (select count(*) from up) atualizados"""
    return run(sql)[0]

def reverter(lote):
    out = {}
    for tabela in ("questions", "question_translations", "content_question_staging"):
        tb, join = tabela_sql(tabela); join = join.replace("ok.id", "g.row_id").replace("ok.locale", "g.locale")
        for campo in ("prompt", "options", "explanation"):
            cur = "to_jsonb(t.options)" if campo == "options" else f"to_jsonb(t.{campo})"
            val = "array(select e from jsonb_array_elements_text(g.antes) with ordinality z(e, n) order by n)" if campo == "options" else "g.antes #>> '{}'"
            sql = f"""with g as (select * from public.editorial_revisao_log where lote = '{lote}' and tabela = '{tabela}' and campo = '{campo}' and revertido_em is null),
up as (update {tb} t set {campo} = {val} from g where {join} and {cur} is not distinct from g.depois returning g.id),
mk as (update public.editorial_revisao_log l set revertido_em = now() from up where l.id = up.id returning 1)
select (select count(*) from g) alvo, (select count(*) from up) revertidos"""
            out[(tabela, campo)] = run(sql)[0]
    return out

if __name__ == "__main__":
    c = sys.argv[1]
    if c == "snapshot":
        s = run(SNAP)[0]; json.dump(s, open(sys.argv[2], "w"), indent=1); print(json.dumps(s, indent=1))
    elif c == "aplicar":
        d, lote = sys.argv[2], sys.argv[3]; N = int(sys.argv[4]) if len(sys.argv) > 4 else 50
        run(DDL)
        plano = [json.loads(l) for l in open(os.path.join(d, "plano.jsonl"), encoding="utf-8")]
        tot = {}
        for tabela in ("questions", "question_translations", "content_question_staging"):
            itens = [p for p in plano if p["tabela"] == tabela]
            for i in range(0, len(itens), N):
                r = aplicar_lote(tabela, lote, itens[i:i + N])
                for k, v in r.items(): tot[(tabela, k)] = tot.get((tabela, k), 0) + v
                if r["casou"] != r["total"] or r["atualizados"] != r["casou"]: print("ATENÇÃO", tabela, i, r)
            print(tabela, {k[1]: v for k, v in tot.items() if k[0] == tabela})
    elif c == "reverter":
        for k, v in reverter(sys.argv[2]).items(): print(k, v)
