"""Resolve pendencias das traducoes ChatGPT. Uso: aplica_pendencias_chatgpt.py [--apply]
1) correcoes editoriais pt (UPDATE por id com compare-and-set, em um unico DO/transacao);
2) EN/ES (ChatGPT + fragmentos corrigidos) em question_translations (INSERT ON CONFLICT DO NOTHING; UPDATE so de linha existente invalida).
Backup em C:/dev/aura-backups/<data>_pendencias_chatgpt/ ; registro em chatgpt_import/editorial_log.json."""
import sys, os, json, re, datetime
sys.path.insert(0, os.path.dirname(__file__))
from _db import run
from _norm import norm
from pendencias_editorial_patches import familias, U

D = "tool/content/translations/chatgpt_import/"
APPLY = "--apply" in sys.argv
pend = json.load(open(D + "pendencias_chatgpt.json", encoding="utf-8"))
ids = sorted(set(i for v in pend.values() for i in v))
A = {x["id"]: x for x in json.load(open(D + "aprovadas.json", encoding="utf-8")) + json.load(open(D + "rejeitadas.json", encoding="utf-8"))}
il = ",".join("'%s'" % i for i in ids)
cur = {r["id"]: r for r in run(f"select id,prompt,options,correct_index,explanation from questions where id in ({il})")}
ex = {(r["question_id"], r["locale"]): r for r in run(f"select * from question_translations where question_id in ({il})")}
assert len(cur) == len(ids)

NAO_EDITADOS = {  # id-prefixo -> motivo (avaliado, sem defeito real)
 "a0e6e4d8": "Classificacao como cordado por notocorda/fendas em alguma fase e padrao de livro-texto; sem erro.",
 "4048fab7": "Analogia x homologia correta; sem erro.",
 "7d10f1da": "Explicacao de selecao de resistentes correta e adequada ao nivel; generalizacao aceitavel.",
 "54c8968d": "Afirmacoes corretas (antibiotico nao age em virus; uso inadequado seleciona resistencia).",
 "ef158658": "Arts. 92 e 98 da Lei 4.320/1964 corretamente descritos; apontamento sobre lei complementar fora do escopo da questao.",
 "6e005a9a": "Art. 19 (b) CVDT e arts. 20.5/23.2 corretos; teste de compatibilidade subsidiario esta explicito.",
 "7410368e": "Reproduz o texto do Decreto 1.171/94 (item VIII); ressalvas de sigilo sao tema distinto.",
 "f4ebbe23": "Idem 7410368e.",
 "a4768dae": "Art. 35 Lei 4.320 (arrecadada/empenhada) correto; 'regime misto' e a denominacao usual.",
 "bd3c0704": "Questao e conceitual (cláusula de nao aliciamento); correta.",
 "c2438415": "Art. 1.208 CC aplicado corretamente ao enunciado.",
 "f3717b81": "Art. 29 p.u., 33 e 36 corretos; explicacao ja hedgeia o criterio preferencial.",
 "682115d1": "Questao ancorada no Manual de Redacao (item 6.4); fonte preservada conforme pedido.",
 "4a307aad": "Erro padrao sigma/raiz(n) correto para AAS; correcao de populacao finita fora do escopo.",
 "bc700289": "Enunciado ja diz 'em principio'; sorteio de enderecos e a melhor opcao.",
 "36948a1e": "r2 = 0,64 correto; enunciado ja restringe a 'variacao explicada linearmente'.",
 "0f8e2272": "8,8% = P(3 acertos) correto; 26,4% = 26,367% arredondado corretamente.",
 "88ceb89f": "Distratores calculados com valores nao arredondados; diferenca de 0,01 p.p. so por arredondamento intermediario.",
 "91d1687e": "Idem 88ceb89f.", "56fe070b": "Idem 88ceb89f.", "e94003e1": "Idem 88ceb89f.", "b26ad00f": "Idem 88ceb89f.",
 "ca502d16": "Idem 88ceb89f.", "2a55069a": "Idem 88ceb89f.", "7d8de9a5": "Idem 88ceb89f.", "c1d27e54": "Idem 88ceb89f.",
}
NUM_REVISADOS = set(pend["numeros_ainda"]) | set(pend["numeros_liberadas"])   # divergencias numericas revisadas a mao: 6h->6:00, 1a->first, 2's complement, 1960->sixties, 31/12, 200 mil
RESID_REVISADOS = set(pend["pt_residual"])                                   # termos juridicos BR mantidos de proposito (pregao, leilao, concorrencia, usucapiao, Manual de Redacao...)

Q = {i: {"prompt": cur[i]["prompt"], "options": cur[i]["options"], "explanation": cur[i]["explanation"]} for i in ids}
edits = familias(Q)
for p, e in U.items():
    k = [i for i in ids if i.startswith(p)]
    assert len(k) == 1, p
    edits[k[0]] = e
for p in NAO_EDITADOS:
    assert any(i.startswith(p) for i in ids), p


def rep(s, old, new):
    assert s.count(old) == 1, (old[:60], s.count(old))
    return s.replace(old, new)


def apply_edit(obj, ed, li):  # li: 0 pt,1 en,2 es
    f, idx, *rest = ed[0], ed[1], ed[2], ed[3], ed[4]
    old, new = rest[li]
    if f == "options":
        obj["options"] = list(obj["options"]); obj["options"][idx] = rep(obj["options"][idx], old, new)
    else:
        obj[f] = rep(obj[f], old, new)


newpt, trans, log = {}, {}, []
for i in ids:
    q = {"prompt": cur[i]["prompt"], "options": list(cur[i]["options"]), "explanation": cur[i]["explanation"]}
    t = {x["locale"]: {k: (list(x[k]) if k == "options" else x[k]) for k in ("prompt", "options", "explanation")} for x in A[i]["translations"]}
    for ed in edits.get(i, []):
        apply_edit(q, ed, 0); apply_edit(t["en"], ed, 1); apply_edit(t["es"], ed, 2)
    trans[i] = t
    if edits.get(i):
        newpt[i] = q
        log.append({"id": i, "acao": "corrigido", "justificativa": sorted(set(e[5] for e in edits[i])),
                    "antes": {k: cur[i][k] for k in ("prompt", "options", "explanation")}, "depois": q})
    else:
        mot = next((v for p, v in NAO_EDITADOS.items() if i.startswith(p)), None)
        if mot is None:
            mot = "Sem apontamento de conteudo no original; pendencia era so de validacao automatica da traducao (numeros/ordinais/hora/termos juridicos BR mantidos)."
        log.append({"id": i, "acao": "sem_defeito", "justificativa": mot})

# validacao das traducoes
bad = {}
for i in ids:
    q = newpt.get(i) or cur[i]
    for loc, t in trans[i].items():
        w = []
        if len(t["options"]) != len(q["options"]): w.append("n_opcoes")
        if not t["prompt"].strip() or not (t["explanation"] or "").strip() or any(not o.strip() for o in t["options"]): w.append("vazio")
        if i not in NUM_REVISADOS and norm(q["prompt"] + " ".join(q["options"])) != norm(t["prompt"] + " ".join(t["options"])): w.append("numeros")
        if i not in RESID_REVISADOS and re.search(r"[ãõ]|ç[ãa]", " ".join([t["prompt"], *t["options"], t["explanation"]])): w.append("residuo_pt")
        if w: bad[(i, loc)] = w
print("editados", len(newpt), "sem_defeito", len(ids) - len(newpt), "invalidos", bad)
ok_ids = [i for i in ids if not any(k[0] == i for k in bad)]

if not APPLY:
    print("dry-run"); sys.exit()

bk = "C:/dev/aura-backups/%s_pendencias_chatgpt/" % datetime.date.today().isoformat()
os.makedirs(bk, exist_ok=True)
json.dump({"questions": list(cur.values()), "question_translations": list(ex.values())}, open(bk + "estado_antes.json", "w", encoding="utf-8"), ensure_ascii=False)
json.dump({"log": log, "invalidos": [list(k) + [v] for k, v in bad.items()]}, open(D + "editorial_log.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# 1) UPDATE pt com CAS (um DO = uma transacao; aborta tudo se alguma linha nao casar)
ups = [{"id": i, "o": {"prompt": cur[i]["prompt"], "options": cur[i]["options"], "explanation": cur[i]["explanation"]}, "n": newpt[i]} for i in newpt]
sql = """do $do$ declare r jsonb; c int; begin
for r in select * from jsonb_array_elements($j$%s$j$::jsonb) loop
  update questions set prompt=r->'n'->>'prompt', options=array(select jsonb_array_elements_text(r->'n'->'options')), explanation=r->'n'->>'explanation'
  where id=(r->>'id')::uuid and prompt=r->'o'->>'prompt' and explanation=r->'o'->>'explanation' and options=array(select jsonb_array_elements_text(r->'o'->'options'));
  get diagnostics c = row_count; if c<>1 then raise exception 'CAS falhou %%', r->>'id'; end if;
end loop; end $do$""" % json.dumps(ups, ensure_ascii=False)
run(sql, write=True); print("pt atualizadas", len(ups))

# 2) traducoes
rows = [{"question_id": i, "locale": l, **trans[i][l]} for i in ok_ids for l in ("en", "es")]
ins = run("insert into question_translations(question_id,locale,prompt,options,explanation) "
    "select (x->>'question_id')::uuid, x->>'locale', x->>'prompt', array(select jsonb_array_elements_text(x->'options')), x->>'explanation' "
    "from jsonb_array_elements($j$%s$j$::jsonb) x join servable_questions s on s.id=(x->>'question_id')::uuid "
    "where jsonb_array_length(x->'options')=array_length(s.options,1) on conflict do nothing returning question_id,locale" % json.dumps(rows, ensure_ascii=False), write=True)
print("inseridas", len(ins))
upd = [r for r in rows if (r["question_id"], r["locale"]) in ex]
for r in upd:
    o = ex[(r["question_id"], r["locale"])]
    run("update question_translations set prompt=$p$%s$p$, options=array(select jsonb_array_elements_text($o$%s$o$::jsonb)), explanation=$e$%s$e$ "
        "where question_id='%s' and locale='%s' and explanation=$x$%s$x$" % (r["prompt"], json.dumps(r["options"], ensure_ascii=False), r["explanation"], r["question_id"], r["locale"], o["explanation"]), write=True)
print("traducoes existentes atualizadas", len(upd))
json.dump({"inseridas": ins, "atualizadas": [[r["question_id"], r["locale"]] for r in upd]}, open(D + "pendencias_importadas.log.json", "w"))
