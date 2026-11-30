"""Aplica/reverte a reescrita de explicações com letras (compare-and-set em explanation e correct_index; log em editorial_revisao_log; NÃO mexe em flags).
  python letras_aplicar.py aplicar <final.json> <lote> [N=50]   |   python letras_aplicar.py reverter <lote>"""
import json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
from prodwrite import run
def lit(s): return "$exp$" + s + "$exp$"
def aplicar(lote, itens):
    payload = json.dumps([{"id": i["id"], "b": i["antes"], "a": i["depois"], "ci": i["ci"]} for i in itens], ensure_ascii=False); assert "$exp$" not in payload
    return run(f"""with ch as (select * from jsonb_to_recordset({lit(payload)}::jsonb) as x(id uuid, b text, a text, ci int)),
ok as (select ch.* from ch join public.questions t on t.id = ch.id where t.explanation is not distinct from ch.b and t.correct_index = ch.ci),
lg as (insert into public.editorial_revisao_log(lote, tabela, row_id, campo, antes, depois, regras, revisor_tipo)
       select '{lote}', 'questions', ok.id, 'explanation', to_jsonb(ok.b), to_jsonb(ok.a), array['letras_para_conteudo'], 'agente_ia' from ok returning 1),
up as (update public.questions t set explanation = ok.a from ok where t.id = ok.id returning t.id)
select (select count(*) from ch) total, (select count(*) from ok) casou, (select count(*) from lg) logados, (select count(*) from up) atualizados""")[0]
def reverter(lote):
    return run(f"""with g as (select * from public.editorial_revisao_log where lote = '{lote}' and tabela='questions' and campo='explanation' and revertido_em is null),
up as (update public.questions t set explanation = g.antes #>> '{{}}' from g where t.id = g.row_id and to_jsonb(t.explanation) is not distinct from g.depois returning g.id),
mk as (update public.editorial_revisao_log l set revertido_em = now() from up where l.id = up.id returning 1)
select (select count(*) from g) alvo, (select count(*) from up) revertidos""")[0]
if __name__ == "__main__":
    if sys.argv[1] == "aplicar":
        itens = json.load(open(sys.argv[2], encoding="utf-8")); lote = sys.argv[3]; N = int(sys.argv[4]) if len(sys.argv) > 4 else 50; tot = {}
        for i in range(0, len(itens), N):
            r = aplicar(lote, itens[i:i + N]); print(r, flush=True)
            for k, v in r.items(): tot[k] = tot.get(k, 0) + int(v)
        print("TOTAL", tot)
    else: print(reverter(sys.argv[2]))
