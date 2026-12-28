"""Prepara um lote AUTORAL (especialistas) priorizando matérias/tópicos menos cobertos. Idempotente; sem API. Uso: python preparar_autoral.py <lote-NNNN> <qtd_por_materia> <mat1,mat2,...> [--gravar]
Autoria: 1 tarefa por matéria (tópicos menos cobertos primeiro). Normativas só entram se o preflight de fontes passar (senão ficam de fora, sem gastar tokens).
Validação: resolução cega e revisão independente AGRUPADAS (<=150 itens por tarefa) para reduzir custo fixo; agentes ≠ autor."""
import sys, os, json, glob, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import orquestrador as O
sys.path.insert(0, os.path.join(O.CONTENT, "pipeline")); sys.path.insert(0, os.path.join(O.CONTENT, "fontes")); import qc, fontes as F

lote, qtd, mats = sys.argv[1], int(sys.argv[2]), sys.argv[3].split(","); GRAVAR = "--gravar" in sys.argv; L = lote[-4:]
cur = qc.carregar_curriculo(); cont = collections.Counter()
for f in glob.glob(os.path.join(O.CONTENT, "batches", "*", "estado", "questoes.jsonl")):
    for l in open(f, encoding="utf-8"):
        q = json.loads(l)
        if q.get("enunciado") and q["estado"] in ("publicavel", "revisao_especializada_pendente", "aguardando_revisao", "em_revisao"): cont[q.get("topico")] += 1
ts = O.fila(); ex = {t["id"] for t in ts}; novas = []; areas = {}; pulou = {}
for m in mats:
    if m in qc.NORMATIVAS:
        ok, mot = F.preflight(m)
        if not ok: pulou[m] = mot[0][:120]; continue
    if m not in cur: pulou[m] = "fora do currículo"; continue
    tops = sorted(cur[m]["topicos"], key=lambda t: (cont[t], t))[:max(8, qtd // 4)]
    if not tops: pulou[m] = "sem tópicos"; continue
    if not O.agente_existe(O.AGENTE_CONTEUDO): pulou[m] = "sem aura-conteudo"; continue
    if not O.cat_legado(m): pulou[m] = "disciplina sem categoria concurso: informe a categoria"; continue
    tid = f"{L}-{m}-prod"
    if tid in ex: continue
    novas.append(O.nova_tarefa(tid, "producao", lote, materia=m, area=m, qtd=qtd, prioridade=5, agente=O.AGENTE_CONTEUDO, categoria=O.cat_legado(m), saidas=[f"tool/content/batches/{lote}/autoria/{m}.jsonl"],
        objetivo=f"{qtd} questões inéditas de {m}. Tópicos MENOS cobertos primeiro (ids exatos): {', '.join(tops)}. Distribua pelos tópicos (>=2 questões cada, sem passar de {max(3, qtd // 8)}), estruturas variadas (caso/contexto, afirmação a julgar, interpretação, cálculo, lacuna), 4 alternativas, explicação por conteúdo; dificuldade honesta sem cota; ids novos prefixo {L}-{m}-."))
    areas[m] = qtd
if areas:
    ing = O.nova_tarefa(f"{L}-ingest", "ingest", lote, depende_de=[f"{L}-{m}-prod" for m in areas], prioridade=5); dd = O.nova_tarefa(f"{L}-dedupe", "dedupe", lote, depende_de=[ing["id"]], prioridade=5)
    cad = O.cadeia_validacao(lote, areas, 5, [dd["id"]]); novas += [ing, dd] + [t for t in cad if t["id"] not in ex]
print(f"{len(novas)} tarefas novas; matérias: {list(areas)}; puladas: {pulou}")
if GRAVAR: O.salvar_fila(ts + novas); print("fila gravada")
