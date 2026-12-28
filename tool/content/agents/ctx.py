"""Contexto vivo de uma matéria para os agentes: `python tool/content/agents/ctx.py <slug> [--categoria enem|vestibular|concurso|enade]` (somente leitura, sem rede).
Imprime matriz, metas, cobertura atual (acervo legado + lotes), pendências e fontes. Os agentes chamam isto em vez de
carregar dados mutáveis dentro das próprias instruções."""
import os, collections, glob, json, os, sys
C = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
ld = lambda p: json.load(open(os.path.join(C, p), encoding="utf-8"))

CATS = ("enem", "vestibular", "concurso", "enade")

def disciplina(slug):
    """Entrada do catálogo de 120 disciplinas (disciplinas.json); None se não existir."""
    try: return ld("curriculum/disciplinas.json")["disciplinas"].get(slug)
    except OSError: return None

def main(slug, categoria=None):
    cur = ld("curriculum/curriculum.json"); src = {s["id"]: s for s in ld("curriculum/sources.json")["sources"]}
    inv = ld("state/inventory.json"); l1 = ld("state/inventory_topics_l1.json")
    ex = cur["existentes"].get(slug); nv = next((m for m in cur["novas"] if m["slug"] == slug), None)
    dc = disciplina(slug)
    if categoria and categoria not in CATS: sys.exit(f"categoria desconhecida: {categoria}. Use: {', '.join(CATS)}")
    if categoria and dc and categoria not in dc["categorias"]: sys.exit(f"{slug} não tem questões na categoria {categoria}; categorias: {', '.join(dc['categorias'])}")
    if not (ex or nv or dc): sys.exit(f"matéria desconhecida: {slug}. Matérias: " + ", ".join(sorted(list(cur['existentes']) + [m['slug'] for m in cur['novas'] if not m['decisao'].startswith('agrupar')])))
    print(f"# {slug}\n")
    if dc:
        print(f"Catálogo · {dc['nome']} · área {dc['area']} · categorias {dc['categorias']} · validação `{dc['modulo_validacao']}`\nCuidados: {dc['cuidados']}")
        try: sn = ld("curriculum/categorias_snapshot.json"); print(f"Vínculos questão-categoria no servidor (foto de {sn['fonte'].split(', ')[-1]}): {sn['porDisciplina'].get(slug, {})}")
        except OSError: pass
        try:
            ts = ld("curriculum/topicos_servidor.json")["disciplinas"].get(slug)
            if ts: print("Tópicos (matriz completa do servidor; use `<disciplina>.<tópico>` exatamente assim, sem criar outros): " + "; ".join(ts["topicos"]))
        except OSError: pass
        if categoria:
            rf = os.path.join(C, "..", "..", "docs", "content", "categorias", categoria + ".md")
            print(f"Categoria pedida: {categoria}" + (f" · regras em docs/content/categorias/{categoria}.md" if os.path.exists(rf) else ""))
        print()
    if ex:
        print(f"Existente · {ex['nome']} · área {ex['area']} · categorias {ex['categorias']} · meta {ex['meta']}")
        r = inv["por_materia"].get(slug)
        if r: print(f"Acervo legado (produção {inv['data_consulta']}): {r['questions']} questões (fácil {r['facil']}, médio {r['medio']}, difícil {r['dificil']}); folhas sem questão: {r['leaves_sem_questao']}")
        print("Temas de 1º nível (id de tópico = `<slug>.<tema>`):")
        for t in l1.get(slug, {}).get("tops", []): print(f"  - {t[0]} ({t[1]} questões)")
    elif nv:
        print(f"Nova · {nv['nome']} · área {nv['area']} · categorias {nv['categorias']} · decisão {nv['decisao']} · fase {nv['fase']} · meta {nv['meta']}")
        print(f"Descrição: {nv['descricao']}\nCompetências: {nv['competencias']}\nTópicos:")
        for t in nv["topicos"]: print(f"  - {t['id']} [{t['nivel']}] {t['nome']}" + (f" (pré: {', '.join(t['prerequisitos'])})" if t["prerequisitos"] else ""))
        print("Fontes:")
        for f in nv["fontes"]: s = src.get(f, {}); print(f"  - {f}: {s.get('nome')} · {s.get('url')} · uso={s.get('uso')} · licença={s.get('licenca')}")
    est = collections.Counter(); mot = collections.Counter(); por_t = collections.Counter(); dif = collections.Counter()
    for f in glob.glob(os.path.join(C, "batches", "*", "estado", "questoes.jsonl")):
        for l in open(f, encoding="utf-8"):
            q = json.loads(l)
            if q.get("materia") != slug: continue
            est[q["estado"]] += 1; por_t[(q.get("topico"), q["estado"])] += 1
            if q["estado"] in ("publicavel", "revisao_especializada_pendente"): dif[q.get("dificuldade")] += 1
            if q["estado"] == "rejeitada": mot.update(m[:80] for m in q.get("motivos", [])[:1])
    print(f"\nLotes (estado atual): {dict(est) or 'nenhuma questão nova ainda'}")
    if dif: print(f"Dificuldade (publicável + espec. pendente): {dict(dif)}")
    for k, n in mot.most_common(8): print(f"  rejeição: {n}× {k}")
    try:
        sys.path.insert(0, os.path.join(C, "fontes")); import fontes as F
        ex = json.load(open(F.EXIG, encoding="utf-8")).get(slug)
        if ex and ex.get("docs"):
            ok, mot = F.preflight(slug); print(f"\nFONTES LOCAIS (cache; NÃO use WebFetch): preflight {'OK' if ok else 'BLOQUEADO: ' + '; '.join(mot)[:300]}")
            R = F.reg()
            for i in ex["docs"]: print(f"  - {i}: {R[i]['titulo']} · {R[i]['forca']} · {F.estado(i)[0]}" + (f" · {R[i]['obs']}" if R[i].get("obs") else ""))
            print("  Trechos: `python tool/content/fontes/fontes.py trecho <id> <termo|art:N|pag:N>` (só o necessário; cite o id do documento e o `ref` em referencias[]).")
    except Exception as e: print("\n(fontes locais indisponíveis:", e, ")")
    print("\nRegras: ler docs/content/agentes/PROTOCOLO_ESPECIALISTA.md; formato em tool/content/pipeline/SCHEMA.md; nada vai a produção.")

if __name__ == "__main__":
    a = sys.argv[1:]; cat = None
    if "--categoria" in a:
        i = a.index("--categoria")
        if i + 1 >= len(a): sys.exit(__doc__)
        cat = a[i + 1]; del a[i:i + 2]
    if len(a) != 1: sys.exit(__doc__)
    main(a[0], cat)
