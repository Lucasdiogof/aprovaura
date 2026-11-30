#!/usr/bin/env python3
"""Valida (e com --sim aplica) fichas corrigidas por agente: JSON válido, mesmos ids/campos, sem meta-texto de processo, tamanho mínimo.
Aplicação: substitui a ficha em batches/lote-0006/autoria/<matéria>_teoria_compl.jsonl; original preservado em batches/lote-0006/versoes/fichas_pre_correcao/.
  python fichas_corrigidas.py <corrigidas.jsonl> <a_corrigir.jsonl> [--sim]"""
import glob, json, os, re, shutil, sys
D = os.path.dirname(os.path.abspath(__file__)); L6 = os.path.join(D, "..", "batches", "lote-0006")
BAN = re.compile(r"webfetch|dossi[eê]|rascunho (de|por) ia|n[ãa]o cadastrada|a conferir|segundo a p[áa]gina|n[ãa]o abri|n[ãa]o aberta|confira no dou|\bIA\b autor", re.I)
SRC = {x["id"] for x in json.load(open(os.path.join(D, "..", "curriculum", "sources.json"), encoding="utf-8"))["sources"]}
rd = lambda p: [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()]
cor = rd(sys.argv[1]); orig = {r["ficha"]["id"]: r["ficha"] for r in rd(sys.argv[2])}; sim = "--sim" in sys.argv; erros = []; novos = {}
if {c["id"] for c in cor} != set(orig): erros.append(f"ids: faltam {sorted(set(orig) - {c['id'] for c in cor})} sobram {sorted({c['id'] for c in cor} - set(orig))}")
for c in cor:
    o = orig.get(c["id"])
    if not o: continue
    for k in o:
        if k not in c: erros.append(f"{c['id']}: campo ausente {k}")
    t = c.get("conteudo") or c.get("conteudo_md") or ""
    if BAN.search(t) or BAN.search(c.get("titulo", "")): erros.append(f"{c['id']}: meta-texto de processo")
    if len(t) < 0.5 * len(o.get("conteudo") or o.get("conteudo_md") or ""): erros.append(f"{c['id']}: conteúdo encolheu >50%")
    if "correcoes" not in c: erros.append(f"{c['id']}: sem campo correcoes")
    novos[c["id"]] = {**o, **{k: v for k, v in c.items() if k in o}, "revisao_status": "corrigida_ia_pendente_nova_revisao", "requer_revisao_humana": c.get("requer_revisao_humana", True)}
    vf = list(c.get("verificar_fonte") or [])
    if isinstance(c.get("referencias"), list):  # id de fonte inexistente em sources.json não entra: vai para a fila documental
        ok = [r for r in c["referencias"] if not isinstance(r, str) or r in SRC]; fora = [r for r in c["referencias"] if isinstance(r, str) and r not in SRC]
        novos[c["id"]]["referencias"] = ok; vf += [{"afirmacao": "referência sem id em sources.json", "fonte_citada": r} for r in fora]
    if vf: novos[c["id"]]["verificar_fonte"] = vf
print("ERROS:" if erros else "ok", erros if erros else f"{len(cor)} fichas válidas")
if sim and not erros:
    n = 0
    for f in glob.glob(os.path.join(D, "..", "batches", "lote-*", "autoria", "*teoria*.jsonl")):
        rows = rd(f)
        if not any(r["id"] in novos for r in rows): continue
        bk = os.path.join(os.path.dirname(os.path.dirname(f)), "versoes", "fichas_pre_correcao"); os.makedirs(bk, exist_ok=True)
        if not os.path.exists(os.path.join(bk, os.path.basename(f))): shutil.copy(f, os.path.join(bk, os.path.basename(f)))  # preserva a versão original (1ª correção)
        with open(f, "w", encoding="utf-8", newline="\n") as o:
            for r in rows:
                if r["id"] in novos: r = novos[r["id"]]; n += 1
                o.write(json.dumps(r, ensure_ascii=False) + "\n")
    print("aplicadas", n)
