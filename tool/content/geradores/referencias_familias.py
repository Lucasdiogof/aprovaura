"""Anexa `referencias` (fonte do cache + citação verificada) às questões das famílias normativas, pela tag `gerador:<familia>`.
Não altera gerador.py/familias_v*.py (hashes de certificação). Uso: python geradores/referencias_familias.py anexar <entrada.jsonl> <saida.jsonl>
Cada item: (fonte, citacao[, regex sobre o enunciado: só entra se casar]). Todas conferidas com `fontes.py trecho` em 2026-11-29.
Bloqueada por fonte (sem entrada): sus_indicadores — o Guia de Vigilância em Saúde (gvs1-3, no cache) NÃO define as fórmulas de incidência/prevalência/letalidade; falta RIPSA/IDB (Indicadores e Dados Básicos) ou portaria equivalente."""
import json, re, sys

REFS = {
    "horas_extras_noturno": [("clt", "art. 59, §1º, CLT", r"extra"), ("clt", "art. 73, caput e §1º, CLT", r"noturn")],
    "ferias_faltas": [("clt", "art. 130, CLT"), ("clt", "art. 131, CLT"), ("clt", "art. 143, CLT", r"converter em abono"), ("cf88", "art. 7º, XVII, CF/88", r"acréscimo constitucional")],
    "ctn_juros_prescricao": [("ctn", "art. 161, §1º, CTN", r"juros"), ("ctn", "art. 174, CTN", r"prescri")],
    "quociente_eleitoral": [("codigo_eleitoral", "art. 106, Código Eleitoral"), ("codigo_eleitoral", "art. 107, Código Eleitoral", r"partidário")],
    "concurso_pena": [("cp", "art. 69, CP", r"art\. 69"), ("cp", "art. 71, caput, CP", r"art\. 71")],
    "prazo_dias_uteis": [("cpc", "art. 219, CPC"), ("cpc", "art. 224, CPC")],
    "ldb_carga_horaria": [("ldb", "art. 24, I, LDB")],
    "carencia_rgps": [("lei8213", "art. 24, Lei 8.213/91"), ("lei8213", "art. 25, II e III, Lei 8.213/91", r"(?s)^(?!.*art\. 142)"), ("lei8213", "art. 142, Lei 8.213/91", r"art\. 142")],
    "excesso_arrecadacao": [("lei4320", "art. 43, §§ 3º e 4º, Lei 4.320/1964")],
    "superavit_financeiro": [("lei4320", "art. 43, §§ 1º, I, e 2º, Lei 4.320/1964")],
}


def refs_de(q):
    for t in q.get("tags", []):
        if t.startswith("gerador:") and t[8:] in REFS:
            return [{"fonte": x[0], "citacao": x[1]} for x in REFS[t[8:]] if len(x) < 3 or re.search(x[2], q.get("enunciado", ""), re.I)]
    return []


def anexar(ent, sai):
    with open(ent, encoding="utf-8") as f, open(sai, "w", encoding="utf-8", newline="\n") as o:
        for l in f:
            if l.strip():
                q = json.loads(l); r = refs_de(q)
                if r: q["referencias"] = r
                l = json.dumps(q, ensure_ascii=False)
            o.write(l.rstrip("\n") + "\n")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "anexar": anexar(sys.argv[2], sys.argv[3])
    else: sys.exit(__doc__)
