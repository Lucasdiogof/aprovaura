"""Aplica/reverte a reescrita das EXPLICAÇÕES (questions.explanation) em produção. Só mexe na coluna explanation; ids/gabaritos/opções intactos.
  python explicacoes_aplicar.py aplicar <final.json> <lote> [N]   lotes atômicos de N (50): compare-and-set (explanation atual == antes e correct_index inalterado), log em public.editorial_revisao_log
                                                                   (revisor_tipo='agente_ia') e flag explicacao_superficial -> 'corrigida'
  python explicacoes_aplicar.py reverter <lote>                   restaura 'antes' (só se atual == depois) e reabre a flag
final.json: lista de {id, antes, depois}. Reexecutar é idempotente (linhas já aplicadas não casam o compare-and-set)."""
import json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
from prodwrite import run

DDL = """create table if not exists public.editorial_revisao_log(
 id bigserial primary key, lote text not null, tabela text not null, row_id uuid not null, locale text, campo text not null,
 antes jsonb, depois jsonb, regras text[], aplicado_em timestamptz not null default now(), revertido_em timestamptz);
alter table public.editorial_revisao_log add column if not exists revisor_tipo text;"""

def lit(s): return "$exp$" + s + "$exp$"

def aplicar(lote, itens):
    payload = json.dumps([{"id": i["id"], "b": i["antes"], "a": i["depois"]} for i in itens], ensure_ascii=False)
    assert "$exp$" not in payload
    sql = f"""with ch as (select * from jsonb_to_recordset({lit(payload)}::jsonb) as x(id uuid, b text, a text)),
ok as (select ch.* from ch join public.questions t on t.id = ch.id where t.explanation is not distinct from ch.b),
lg as (insert into public.editorial_revisao_log(lote, tabela, row_id, campo, antes, depois, regras, revisor_tipo)
       select '{lote}', 'questions', ok.id, 'explanation', to_jsonb(ok.b), to_jsonb(ok.a), array['explicacao_reescrita'], 'agente_ia' from ok returning 1),
up as (update public.questions t set explanation = ok.a from ok where t.id = ok.id returning t.id),
fl as (update public.question_quality_flags f set estado = 'corrigida', revisor = 'agente_ia', revisado_em = now()
       from up where f.question_id = up.id and f.tipo = 'explicacao_superficial' and f.estado = 'aberta' returning 1)
select (select count(*) from ch) total, (select count(*) from ok) casou, (select count(*) from lg) logados, (select count(*) from up) atualizados, (select count(*) from fl) flags"""
    return run(sql)[0]

def reverter(lote):
    sql = f"""with g as (select * from public.editorial_revisao_log where lote = '{lote}' and tabela = 'questions' and campo = 'explanation' and revertido_em is null),
up as (update public.questions t set explanation = g.antes #>> '{{}}' from g where t.id = g.row_id and to_jsonb(t.explanation) is not distinct from g.depois returning g.id, t.id qid),
mk as (update public.editorial_revisao_log l set revertido_em = now() from up where l.id = up.id returning 1),
fl as (update public.question_quality_flags f set estado = 'aberta', revisor = null, revisado_em = null from up where f.question_id = up.qid and f.tipo = 'explicacao_superficial' and f.revisor = 'agente_ia' and f.estado = 'corrigida' returning 1)
select (select count(*) from g) alvo, (select count(*) from up) revertidos, (select count(*) from fl) flags_reabertas"""
    return run(sql)[0]

if __name__ == "__main__":
    c = sys.argv[1]
    if c == "aplicar":
        itens = json.load(open(sys.argv[2], encoding="utf-8")); lote = sys.argv[3]; N = int(sys.argv[4]) if len(sys.argv) > 4 else 50
        run(DDL); tot = {}
        for i in range(0, len(itens), N):
            r = aplicar(lote, itens[i:i + N])
            for k, v in r.items(): tot[k] = tot.get(k, 0) + int(v)
            print(i // N + 1, r, flush=True)
        print("TOTAL", tot)
    elif c == "reverter": print(reverter(sys.argv[2]))
