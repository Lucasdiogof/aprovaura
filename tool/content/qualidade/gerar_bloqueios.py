"""Gera state/qualidade_bloqueios.json (rodar de novo após novas revisões). Bloqueia, sem apagar, questões hoje 'publicavel' com:
 1) fonte_verificada == False na revisão independente (referência obrigatória não verificada);
 2) resolução cega comprometida por justificativa preenchida automaticamente ('(alternativa N: ...)' no texto) — validação a reabrir;
 3) classe erro/ridicula/artificial na auditoria pedagógica amostral (state/auditoria_pedagogica_amostra.jsonl).
Só leitura nos lotes; a contagem canônica (pipeline/canonica.py) lê o resultado. Sai da lista quando a questão é corrigida (nova versão) e revalidada."""
import collections, glob, json, os, re
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
jl = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
pub = {}
for p in glob.glob(os.path.join(C, "batches", "lote-*", "estado", "questoes.jsonl")):
    for q in jl(p):
        if q.get("estado") == "publicavel": pub[q["id"]] = q
RISCO = re.compile(r"atribui|autor|obra|eua|norma|dispositivo|lei|art\.|resolu|nbr|iso|decreto|portaria|data|ano|hist[oó]ric|fato|cita|controv", re.I)
# Refinamento (aprovado pelo dono em 30/11): dispensam fonte externa só itens objetivamente verificáveis (cálculo, gramática, idiomas, conceito consolidado),
# sem referência normativa, sem fato/atribuição/norma na nota do revisor, com parecer aprovado, bons distratores e explicação >=4.
VERIF = {"espanhol", "ingles", "portugues", "ciencia_dados_ia", "engenharia_software", "sistemas_operacionais", "contabilidade_custos", "quimica", "fisica", "matematica", "estatistica", "banco_dados", "redes", "programacao", "algoritmos", "matematica_financeira", "raciocinio_logico"}
def dispensa(r):
    q = pub[r["id"]]
    return (not q.get("referencias") and q.get("materia") in VERIF and r.get("parecer") == "aprovado" and r.get("distratores") == "bons"
            and (r.get("qualidade_explicacao") or 0) >= 4 and not RISCO.search(r.get("fonte_nota") or ""))
r1 = sorted({r["id"] for f in glob.glob(os.path.join(C, "batches", "lote-*", "revisao", "*.jsonl")) for r in jl(f) if r.get("fonte_verificada") is False and r["id"] in pub and not dispensa(r)})
pad = re.compile(r"\(alternativa \d+:")
r2 = sorted({r["id"] for f in glob.glob(os.path.join(C, "batches", "lote-*", "resolucao", "*respostas*.jsonl")) for r in jl(f)
             if any(isinstance(t, str) and pad.search(t) for t in r.get("analise") or []) and r["id"] in pub})
val = os.path.join(C, "state", "recega", "validados.json")
r2 = sorted(set(r2) - (set(json.load(open(val, encoding="utf-8"))["validados"]) if os.path.exists(val) else set()))
aud = os.path.join(C, "state", "auditoria_pedagogica_amostra.jsonl")
r3 = sorted({r["id"] for r in jl(aud) if r.get("classe") in ("erro", "ridicula", "artificial") and r["id"] in pub}) if os.path.exists(aud) else []
ag = [r for f in glob.glob(os.path.join(C, "state", "auditoria_geral", "resultado_*.jsonl")) for r in jl(f)]
r3 = sorted(set(r3) | {r["id"] for r in ag if (r.get("recomendacao") == "descartar" or r.get("classe") in ("erro", "ridicula", "artificial")) and r["id"] in pub})
B = [dict(motivo="referencia_obrigatoria_nao_verificada (fonte_verificada=false na revisao independente)", ids=r1),
     dict(motivo="resolucao_cega_invalida (justificativa preenchida automaticamente); reabrir validacao", ids=r2),
     dict(motivo="auditoria_pedagogica: item com erro/artificial/ridiculo ou recomendacao de descarte (amostras 30/11)", ids=r3)]
json.dump({"gerado_por": "qualidade/gerar_bloqueios.py", "bloqueios": B}, open(os.path.join(C, "state", "qualidade_bloqueios.json"), "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
print({b["motivo"][:30]: len(b["ids"]) for b in B}, "total unico", len({i for b in B for i in b["ids"]}))
