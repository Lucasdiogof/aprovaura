"""Compara re-resoluções cegas (state/recega/*_respostas.jsonl) com o gabarito do estado. Validado = resposta igual, não ambígua, sem problema sinalizado,
análise por alternativa sem texto anexado automaticamente. Grava state/recega/validados.json; gerar_bloqueios.py tira esses ids do bloqueio de cega inválida."""
import glob, json, os, re
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
jl = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
gab = {q["id"]: q["gabarito"] for p in glob.glob(os.path.join(C, "batches", "lote-*", "estado", "questoes.jsonl")) for q in jl(p) if q.get("enunciado")}
pad = re.compile(r"\(alternativa \d+:"); ok = []; nok = []
for f in glob.glob(os.path.join(C, "state", "recega", "*_respostas.jsonl")):
    for r in jl(f):
        limpo = len(r.get("analise") or []) == 4 and not any(pad.search(t) for t in r["analise"]) and not r.get("ambigua") and not (r.get("problemas") or "").strip()
        (ok if limpo and r["resposta"] == gab.get(r["id"]) else nok).append(r["id"])
json.dump({"validados": sorted(ok), "nao_validados": sorted(nok)}, open(os.path.join(C, "state", "recega", "validados.json"), "w", encoding="utf-8"), indent=1)
print("validados", len(ok), "nao", len(nok), nok)
