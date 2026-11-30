"""Decide e (opcionalmente) gera o SQL das APOSENTADORIAS CLARAS por duplicidade (reversiveis: question_provenance.review_state='aposentada'; nada e apagado).
Regra de 'duplicata clara' (entre os pares das duas varreduras): mesmos numeros/operadores, mesma alternativa correta, mesmo conjunto de alternativas e
  (a) enunciados com os MESMOS tokens em outra ordem (operandos trocados: 'caminhos de 105 e 72 km' x '72 e 105 km') ou
  (b) enunciado quase identico (jaccard de 3-gramas >= 0.7 e jf >= 0.8), so com glosa/parentese a mais.
Quem sai: a questao SEM historico de usuario (progresso/favorito); se as duas tem, ninguem sai; empate: sai a de menor prioridade (a segunda por source_key/id).
  python aposentar.py            -> lista as aposentadorias propostas
  python aposentar.py sql        -> imprime o SQL (aplicar com qw.py ... write, apos backup)"""
import json, os, re, sys
sys.path[:0] = [os.path.dirname(os.path.abspath(__file__))]
import similaridade as S

NOTA = "conciliacao 01/12/2026: duplicata quase exata de {outra} ({motivo}); reversivel (review_state='vigente')"


def unicos():
    seen, out = set(), []
    for f in ("pares_similares.json", "pares_semanticos.json"):
        for r in json.load(open(os.path.join(S.OUT, f), encoding="utf-8")):
            k = tuple(sorted((r["a"], r["b"])))
            if k not in seen: seen.add(k); out.append(r)
    return out


def clara(r):
    if not (r["mesmos_numeros"] and r["mesma_correta"] and r["opcoes_iguais"] >= 0.99): return None
    ta, tb = sorted(S.toks(r["prompt_a"])), sorted(S.toks(r["prompt_b"]))
    if ta == tb:
        x, y = S.toks(r["prompt_a"]), S.toks(r["prompt_b"])
        if x == y: return "enunciado_identico"
        d = [i for i in range(len(x)) if x[i] != y[i]]  # troca de DOIS operandos com a mesma unidade logo depois (105 km e 72 km -> 72 km e 105 km)
        if len(d) == 2 and x[d[0]] == y[d[1]] and x[d[1]] == y[d[0]] and d[1] + 1 < len(x) and x[d[0] + 1] == x[d[1] + 1]: return "operandos_trocados"
        return None
    if r["jp"] >= 0.7 and r["jf"] >= 0.8: return "enunciado_quase_identico"
    return None


def propostas():
    res, usados = [], set()
    for r in unicos():
        m = clara(r)
        if not m: continue
        ka, kb = (r["sk_a"] or r["a"]), (r["sk_b"] or r["b"])
        ha, hb = r["prog_a"] + r["fav_a"], r["prog_b"] + r["fav_b"]
        if ha and hb: continue
        # sai a questao sem historico; empate: a de chave maior. Na 'quase_identico' (glosa a mais) sai a que tem o parentese (a mais longa).
        if m == "enunciado_quase_identico" and not (ha or hb): sai = r["a"] if len(r["prompt_a"]) > len(r["prompt_b"]) else r["b"]
        else: sai = r["a"] if (hb or (not ha and ka > kb)) else r["b"]
        fica = r["b"] if sai == r["a"] else r["a"]
        if sai in usados or fica in usados: continue
        usados |= {sai, fica}
        res.append({"sai": sai, "fica": fica, "motivo": m, "materia": r["materia"], "topico": r["topico_a"], "prompt_sai": r["prompt_a"] if sai == r["a"] else r["prompt_b"], "prompt_fica": r["prompt_b"] if sai == r["a"] else r["prompt_a"]})
    return res


def sql(ps):
    q = lambda s: "'" + str(s).replace("'", "''") + "'"
    s = ["begin;", "-- questoes sem linha de proveniencia (legado) ganham a linha antes de aposentar",
         "insert into question_provenance (question_id, origin, validation_state) select x.id::uuid, 'legado_nao_registrado', 'publicavel' from (values " + ",".join(f"({q(p['sai'])})" for p in ps) + ") x(id) "
         "where not exists (select 1 from question_provenance p where p.question_id = x.id::uuid);"]
    for p in ps:
        s.append(f"update question_provenance set review_state = 'aposentada', reviewed_at = now(), review_note = {q(NOTA.format(outra=p['fica'], motivo=p['motivo']))} where question_id = {q(p['sai'])}::uuid and review_state = 'vigente';")
    s += ["commit;", "select json_build_object('aposentadas', (select count(*) from question_provenance where review_state = 'aposentada' and review_note like 'conciliacao 01/12/2026%')) j;"]
    return chr(10).join(s)


if __name__ == "__main__":
    ps = propostas()
    if sys.argv[1:] == ["sql"]: print(sql(ps))
    else:
        print(len(ps), "aposentadorias propostas")
        for p in ps: print(p["motivo"], p["materia"], "| sai:", p["sai"][:8], p["prompt_sai"][:110], "| fica:", p["fica"][:8], p["prompt_fica"][:60])
