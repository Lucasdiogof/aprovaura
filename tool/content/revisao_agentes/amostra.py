"""Gera docs/content/AMOSTRA_REVISAO_AGENTES.md: 5 questões promovidas por matéria (seleção determinística por md5) com texto final, gabarito, explicação e pareceres.
  python amostra.py [N]"""
import collections, hashlib, json, os, sys
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
jl = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
N = int(sys.argv[1]) if len(sys.argv) > 1 else 5
promo = json.load(open(os.path.join(C, "state", "revisao_agentes", "promocao.json"), encoding="utf-8"))["itens"]
reg = {r["id"]: r for r in jl(os.path.join(C, "registro", "revisao_agentes.jsonl"))}
mapa = {m["id"]: m for m in jl(os.path.join(C, "state", "revisao_agentes", "mapa_alternativas.jsonl"))}  # gerado por mapa_alternativas.py
por = collections.defaultdict(list)
for q in promo: por[q["materia"]].append(q)
out = ["# Amostra da revisão por agentes (para conferência do dono)", "",
       f"{N} questões promovidas por matéria (seleção determinística), com o texto FINAL publicado (alternativas já embaralhadas), gabarito, explicação e pareceres dos agentes. "
       "Revisão por **agentes de IA** (`revisor_tipo = agente_ia`), nunca humana. Protocolo: `docs/content/agentes/PROTOCOLO_REVISAO_AGENTES.md`.", ""]
for mat in sorted(por):
    qs = sorted(por[mat], key=lambda q: hashlib.md5(q["id"].encode()).hexdigest())[:N]
    out += [f"## {mat} ({len(por[mat])} promovidas)", ""]
    for q in qs:
        r = reg[q["id"]]; rv = {x["papel"]: x for x in r["revisores"]}
        out += [f"### {q['id']} — {q['topico']} — {q['dificuldade']} — {r['classificacao']}", "", f"**Enunciado:** {q['enunciado']}", ""]
        out += [f"- {'ABCDE'[i]}) {a}{'  **(gabarito)**' if i == q['gabarito'] else ''}" for i, a in enumerate(q["alternativas"])]
        out += ["", f"**Explicação:** {q['explicacao']}", "", f"**Parecer R1 (especialista):** {rv['r1_especialista']['parecer']}"]
        if "r2_independente_cego" in rv: out += [f"**Parecer R2 (cego; respondeu {'ABCDE'[rv['r2_independente_cego']['resposta']] if rv['r2_independente_cego']['resposta'] is not None else '?'} antes do gabarito, letra na ordem do parecer):** {rv['r2_independente_cego']['parecer']}"]
        if "r3_desempate" in rv: out += [f"**Parecer R3 (desempate):** {rv['r3_desempate']['parecer']}"]
        mp = mapa[q["id"]]
        out += ["", "**Correspondência de alternativas** (os pareceres acima são os ORIGINAIS e citam letras da ordem revisada, anterior ao embaralhamento; as letras do texto publicado são as finais):", "",
                "| Letra no parecer | " + " | ".join("ABCDE"[k] for k in range(len(mp["parecer_para_final"]))) + " |", "|---|" + "---|" * len(mp["parecer_para_final"]),
                "| Letra final | " + " | ".join(mp["parecer_para_final"]) + " |", "",
                f"Gabarito no parecer: **{mp['gabarito_parecer']}** -> gabarito final: **{mp['gabarito_final']}**."]
        if "original_r1" in mp:
            o = mp["original_r1"]; out += ["", f"O R1 alterou as alternativas; ordem ORIGINAL vista pelo R1 (gabarito original {o['gabarito']}): " + " ; ".join(f"{'ABCDE'[k]}) {t}" for k, t in enumerate(o["alternativas"]))]
        out += [""]
        out += [f"**Fontes lidas localmente:** {'; '.join(f['fonte'] + ' ' + f['dispositivo'] for f in r['fontes_verificadas']) or 'nenhuma (conteúdo conceitual, sem fonte local disponível)'}", ""]
open(os.path.join(C, "..", "..", "docs", "content", "AMOSTRA_REVISAO_AGENTES.md"), "w", encoding="utf-8", newline="\n").write("\n".join(out))
print(len(por), "matérias")
