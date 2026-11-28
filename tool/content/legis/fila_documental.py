#!/usr/bin/env python3
"""Fila de auditoria documental (zero tokens): cada dispositivo legal citado em itens da fila humana (631) e em fichas (`verificar_fonte`)
vira uma linha {norma, artigo, itens, evidencia_local, estado}. Estados: espelho_local_disponivel (cache de leis; conferência ainda humana),
sem_evidencia_local (precisa leitura de fonte oficial), pendente_decisao_fonte (norma sem fonte legível). IA NÃO marca fonte como verificada.
  python fila_documental.py  -> tool/content/revisao_humana/fila_documental.jsonl + FILA_DOCUMENTAL.md"""
import collections, glob, json, os, re
AQUI = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(AQUI, ".."))
CACHE = os.path.join(AQUI, "cache")
NORMAS = [("cf", r"\bCF\b|Constitui[çc][ãa]o|CRFB"), ("cdc", r"\bCDC\b|8\.078"), ("eca", r"\bECA\b|8\.069"), ("lei_6938_1981", r"6\.938"), ("onu_dudh", r"DUDH|Declara[çc][ãa]o Universal"),
          ("clt", r"\bCLT\b"), ("cpc", r"\bCPC\b|13\.105"), ("cpp", r"\bCPP\b"), ("cp", r"\bCP\b|C[óo]digo Penal"), ("ctn", r"\bCTN\b"), ("cc", r"\bCC\b|C[óo]digo Civil|10\.406"),
          ("lei_4320", r"4\.320"), ("lei_14133", r"14\.133"), ("lei_8112", r"8\.112"), ("lei_8666", r"8\.666"), ("lei_9784", r"9\.784"), ("lrf_lc101", r"\bLRF\b|101/2000|LC 101"), ("lgpd", r"13\.709|LGPD")]
ART = re.compile(r"arts?\.?\s*(\d+)(?:[ºo°]|-[A-Z])?", re.I)


def norma(txt):
    for k, rx in NORMAS:
        if re.search(rx, txt, re.I): return k
    m = re.search(r"(?:Lei|Decreto|LC|Lei Complementar)[^\d]{0,12}([\d\.]+)", txt, re.I)
    return ("outra_" + m.group(1).replace(".", "")) if m else "indeterminada"


def evidencia(n, art):
    p = os.path.join(CACHE, n)
    if os.path.isdir(p) and any(f.split("_")[0] == str(art) or f == f"art_{art}.json" for f in os.listdir(p)): return "espelho_local_disponivel"
    return "sem_evidencia_local" if n != "onu_dudh" else "pendente_decisao_fonte"


linhas = collections.OrderedDict()
def add(n, art, item, origem, citacao):
    k = (n, art); r = linhas.setdefault(k, {"norma": n, "artigo": art, "evidencia_local": evidencia(n, art) if art else "sem_evidencia_local", "estado": "pendente_auditoria", "itens": [], "exemplos": []})
    if item not in r["itens"]: r["itens"].append(item)
    if len(r["exemplos"]) < 2 and citacao[:110] not in r["exemplos"]: r["exemplos"].append(citacao[:110])
    r.setdefault("origens", set()).add(origem)

for ln in open(os.path.join(C, "revisao_humana", "fila.jsonl"), encoding="utf-8"):
    q = json.loads(ln)
    for d in q.get("dispositivos") or []:
        c = d.get("citacao", "") if isinstance(d, dict) else str(d)
        for a in ART.findall(c) or [None]: add(norma(c), a, q["id"], "questao", c)
for f in glob.glob(os.path.join(C, "batches", "lote-000*", "autoria", "*teoria*.jsonl")):
    for ln in open(f, encoding="utf-8"):
        if not ln.strip(): continue
        q = json.loads(ln)
        for v in q.get("verificar_fonte") or []:
            c = f"{v.get('afirmacao','')} {v.get('fonte_citada','')}"
            for a in ART.findall(c) or [None]: add(norma(c), a, q["id"], "ficha", c)
for ar in glob.glob(os.path.join(C, "revisao_teoria", "revisao*.jsonl")) + glob.glob(os.path.join(C, "revisao_teoria", "rerevisao*.jsonl")):
    for ln in open(ar, encoding="utf-8"):
        if not ln.strip(): continue
        q = json.loads(ln)
        for v in q.get("verificar") or []:
            for a in ART.findall(str(v)) or [None]: add(norma(str(v)), a, q["id"], "ficha_revisao", str(v))
out = os.path.join(C, "revisao_humana", "fila_documental.jsonl"); n_ev = collections.Counter(); por_norma = collections.Counter()
with open(out, "w", encoding="utf-8", newline="\n") as o:
    for r in sorted(linhas.values(), key=lambda r: (-len(r["itens"]), r["norma"], str(r["artigo"]))):
        r["origens"] = sorted(r["origens"]); o.write(json.dumps(r, ensure_ascii=False) + "\n"); n_ev[r["evidencia_local"]] += 1; por_norma[r["norma"]] += len(r["itens"])
md = ["# Fila de auditoria documental (gerada por `legis/fila_documental.py`)", "", f"Dispositivos distintos (norma, artigo): **{len(linhas)}** · por evidência local: {dict(n_ev)}", "",
      "Nada aqui está verificado: `espelho_local_disponivel` = há texto em cache para conferência (ainda exige leitura humana/IA da correspondência); `sem_evidencia_local` = buscar fonte oficial; IA não marca fonte como verificada.", "",
      "| norma | itens afetados |", "|---|---|"] + [f"| {k} | {v} |" for k, v in por_norma.most_common()]
open(os.path.join(C, "..", "..", "docs", "content", "FILA_DOCUMENTAL.md"), "w", encoding="utf-8", newline="\n").write("\n".join(md) + "\n")
print(len(linhas), dict(n_ev), por_norma.most_common(6))
