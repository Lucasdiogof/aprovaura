"""Gera docs/learning/TRILHAS_MATRIZ.md a partir de out/*.json (rodar build.py e inventario.py antes)."""
import json, os, collections
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(H, "out")
ROOT = os.path.abspath(os.path.join(H, "..", "..", "..", ".."))
SP = r"C:\Users\lucas\AppData\Local\Temp\claude\s\518213104957\scratchpad"
cov = json.load(open(os.path.join(OUT, "cobertura.json"), encoding="utf-8"))
seed = {t["slug"]: t for t in json.load(open(os.path.join(OUT, "tracks_seed.json"), encoding="utf-8"))["tracks"]}
old = json.load(open(os.path.join(OUT, "inventario_trilhas_antigas.json"), encoding="utf-8"))
inv = {f["id"]: f for f in json.load(open(os.path.join(SP, "learning", "fichas_inventario.json"), encoding="utf-8"))}
RD = {"candidata": "candidata a publicar (após revisão da trilha)", "condicional_revisao_humana": "condicional: teoria depende de revisão humana das fichas",
      "incompleta_sem_teoria": "RASCUNHO: teoria insuficiente (menos de 50% das etapas de tópico com ficha elegível)", "incompleta_poucas_etapas": "RASCUNHO: menos de 6 etapas"}
FALTA = {"candidata": "Revisão (IA e humana) do desenho da trilha; confirmar elegibilidade final das fichas; importar o seed depois da migration.",
 "condicional_revisao_humana": "Revisão humana das fichas marcadas (normativas/ajustar) e depois revisão da trilha; sem isso as etapas de teoria ficariam sem ficha publicada.",
 "incompleta_sem_teoria": "Autoria e revisão de fichas dos tópicos 'só prática' (lista abaixo) até chegar a pelo menos metade das etapas com ficha elegível; depois revisão da trilha.",
 "incompleta_poucas_etapas": "Mais tópicos com questões suficientes (hoje a matéria tem só 3 nós) e revisão humana das fichas do SUS."}
L = ["# Matriz pedagógica das trilhas iniciais", "",
 "Gerada por `tool/content/learning/trails/matriz.py` a partir de `out/tracks_seed.json`, `out/cobertura.json` e do inventário de fichas. Banco consultado só com SELECT. **Nenhuma trilha está publicada**: o seed sai com `status=rascunho`, `published=false`; o campo `readiness` (extra, só para triagem) indica a situação.", "",
 "## Critérios", "",
 "- Todo tópico é um `catalog_nodes.id` real; questões = `servable_questions` do nó e descendentes; piso de **9 questões** servíveis por etapa de tópico (\"~10\"; o 9 mantém Economia/Conceitos básicos e Sociologia).",
 "- Etapa `mixed` (teoria+prática) só existe se há ficha **mapeada** ao nó (inventário); sem ficha a etapa é `practice` com `config.only_practice=true`. Nada de teoria inventada.",
 "- Ordem do básico ao avançado; `review` a cada 4 tópicos (5 na trilha geral; uma só revisão nas trilhas de até 5 tópicos); `assessment` final com `config.positions` de todos os tópicos. `prerequisite_positions` sempre vazio (aluno pode antecipar).",
 "- `practice_target`: 15 (≥40 questões), 10 (≥20) ou 8; revisão 10; avaliação 20 (30 na trilha geral e de ≥12 tópicos). Minutos: 8 de leitura + 1,5/questão (revisão 12, avaliação 30/45).",
 "- Prontidão: `candidata` = ≥50% dos tópicos com ficha mapeada **aprovada pela IA sem exigência de revisão humana**; `condicional` = ≥50% mapeadas mas menos disso elegíveis; `incompleta` = o resto (rascunho). A elegibilidade final de publicação das fichas é decidida por outro processo.", "",
 "## Resumo", "", "| trilha | categoria | etapas | tópicos | com ficha (mapeada / sem revisão humana) | questões (soma) | min. | situação |", "|---|---|---|---|---|---|---|---|"]
for c in cov:
    t = seed[c["slug"]]
    L.append(f"| `{c['slug']}` | {t['category'] or '-'} | {c['steps']} | {c['topics']} | {c['with_sheet']} / {c['with_sheet_ok']} | {c['q_sum']} | {c['est']} | {RD[c['readiness']].split(':')[0]} |")
L += ["", "Totais: " + f"{len(cov)} trilhas, {sum(c['steps'] for c in cov)} etapas, {sum(1 for c in cov if c['readiness']=='candidata')} candidatas, {sum(1 for c in cov if c['readiness']=='condicional_revisao_humana')} condicionais, {sum(1 for c in cov if c['readiness'].startswith('incompleta'))} rascunhos incompletos.", ""]
for c in cov:
    t = seed[c["slug"]]
    L += [f"## {t['title']} (`{c['slug']}`)", "", f"- **Público:** {c['publico']}", f"- **Situação:** {RD[c['readiness']]}", f"- **Matérias:** {', '.join(t['subjects'])}",
          "- **Objetivos:** " + "; ".join(t["objectives"]), f"- **Cobertura:** {c['topics']} tópicos / {c['steps']} etapas; {c['q_sum']} questões servíveis (mínimo por tópico {c['q_min']}); teoria mapeada em {c['with_sheet']} de {c['topics']} tópicos, sem exigência de revisão humana em {c['with_sheet_ok']}.", "",
          "| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |", "|---|---|---|---|---|---|"]
    d = {m["position"]: m for m in c["topics_detail"]}
    for s in t["steps"]:
        m = d.get(s["position"])
        if m: L.append(f"| {s['position']} | {s['kind']} | {m['title']} | {m['q']} | {len(m['sheets'])} | {len(m['sheets_ok'])} |")
        else: L.append(f"| {s['position']} | {s['kind']} | {s['title']} | - | - | - |")
    nofic = [m["title"] for m in c["topics_detail"] if not m["sheets"]]
    hum = [m["title"] for m in c["topics_detail"] if m["sheets"] and not m["sheets_ok"]]
    parc = [m["title"] for m in c["topics_detail"] if m["sheets"] and 0 < len(m["sheets_ok"]) < len(m["sheets"])]
    L += ["", "**Lacunas**", ""]
    L.append("- Tópicos só prática (sem ficha mapeada): " + ("; ".join(nofic) if nofic else "nenhum") + ".")
    L.append("- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: " + ("; ".join(hum) if hum else "nenhum") + ".")
    if parc: L.append("- Tópicos com parte das fichas ainda não elegível: " + "; ".join(parc) + ".")
    L += [f"- **Para publicar:** {FALTA[c['readiness']]}", ""]
L += ["## Inventário das 15 trilhas antigas (`curriculum/trilhas/*.json`)", "",
 "Formato próprio, status `revisada_ia_pendente_humana`. Todas as etapas foram resolvidas para um `catalog_nodes.id` real (zero tópicos inexistentes): por título/slug, por vínculo da ficha no inventário (`topico`→nó) ou por aproximação (nenhuma precisou). Humanas (artes, educação física, filosofia, literatura, sociologia) usam o título do nó como tópico.", "",
 "| matéria | etapas | resolvidas | questões (soma dos nós) | menor nº de questões | etapas com ficha mapeada | com ficha elegível | usada em trilha nova |", "|---|---|---|---|---|---|---|---|"]
used = collections.defaultdict(list)
for c in cov:
    for m in c["topics_detail"]: used[m["node"]].append(c["slug"])
g = collections.OrderedDict()
for r in old: g.setdefault(r["materia"], []).append(r)
for m, rs in g.items():
    qs = [r["questoes"] for r in rs]
    ficha = sum(1 for r in rs if r["fichas"]); okf = sum(1 for r in rs if any(f["parecer"] == "aprovado" and not f["humana"] for f in r["fichas"]))
    u = sum(1 for r in rs if r["node_id"] in used)
    L.append(f"| {m} | {len(rs)} | {sum(1 for r in rs if r['node_id'])} | {sum(qs)} | {min(qs)} | {ficha} | {okf} | {u} de {len(rs)} |")
L += ["", "Observações:", "",
 "- Nós das humanas pais/filhos: a contagem de questões inclui descendentes; vários nós de Filosofia/Sociologia/Literatura/Artes/Educação Física têm 9–14 questões.",
 "- Não viraram trilha nova nesta rodada: Direito Ambiental e Direitos Humanos (nenhuma ficha elegível sem revisão humana; `teoria_geral_dh` tem só 4 questões); Direito do Consumidor (4 de 4 tópicos com ficha elegível: pronta para virar trilha curta, mas só 4 tópicos, abaixo do mínimo de 6 etapas sem ampliar); Artes, Educação Física e Literatura (20 etapas cada, apenas 35–45% com ficha mapeada e vários tópicos com 9–10 questões: viram trilhas depois de ampliar fichas); Didática foi incorporada à trilha de Educação.",
 "- Tópicos de matérias usadas que ficaram de fora por ter menos de 9 questões: Direito Constitucional (Princípios fundamentais 2, Direitos sociais 8, Poder Executivo 7, Judiciário 6, Ordem econômica 4, Sistema tributário 2); Direito Administrativo (Princípios 4, Poderes 5, Responsabilidade civil 6); Economia brasileira (8); Matemática Financeira (VPL/TIR 8); Raciocínio Lógico (proposições 5, negação 5, argumentos 4, diagramas 4).", ""]
open(os.path.join(ROOT, "docs", "learning", "TRILHAS_MATRIZ.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
print("ok", len(L))
