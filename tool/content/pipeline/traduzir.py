#!/usr/bin/env python3
"""Tradução de TEMPLATES de famílias geradoras, com 4 ou 5 alternativas (zero tokens para o que já está na memória). Cada texto é reduzido a um esqueleto com os números mascarados (⟦0⟧…);
o esqueleto é traduzido UMA vez (agente) e a memória (traducao/memoria.jsonl) renderiza EN/ES para qualquer semente com os mesmos valores.
  coletar <fam1,fam2> <n>   -> traducao/pendentes.jsonl (esqueletos sem tradução)
  ingest <saida.jsonl>      -> valida (marcadores/ordem/letras) e grava na memória; linhas {"k","skel","en","es"}
  renderizar <familia> <seed> [tipo_idx]  -> PT/EN/ES do mesmo item
  validar <fam1,fam2> <n>   -> equivalência determinística: números e gabarito idênticos nas 3 línguas; cobertura da memória
Números: pt/es usam 1.234,56; en usa 1,234.56."""
import hashlib, json, os, random, re, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D); sys.path.insert(0, os.path.join(D, "..", "geradores"))
TR = os.path.join(D, "..", "traducao"); MEM = os.path.join(TR, "memoria.jsonl"); PEND = os.path.join(TR, "pendentes.jsonl")
NUM = re.compile(r"\d{1,3}(?:\.\d{3})+(?:,\d+)?|\d+(?:,\d+)?")
MARC = re.compile(r"⟦(\d+)⟧")


def esqueleto(txt):
    nums = []
    def f(m): nums.append(m.group(0)); return f"⟦{len(nums) - 1}⟧"
    return NUM.sub(f, txt), nums


def fmt(num, loc):
    if loc != "en": return num
    return num.replace(".", "\0").replace(",", ".").replace("\0", ",")


def carregar_mem():
    m = {}
    if os.path.exists(MEM):
        for l in open(MEM, encoding="utf-8"):
            if l.strip(): r = json.loads(l); m[r["skel"]] = r
    return m


def render(skel, nums, loc, mem):
    if loc == "pt": return skel_para_txt(skel, nums, "pt")
    r = mem.get(skel)
    if not r: raise KeyError(skel)
    return skel_para_txt(r[loc], nums, loc)


def skel_para_txt(s, nums, loc): return MARC.sub(lambda m: fmt(nums[int(m.group(1))], loc), s)


def textos(q):
    yield "enunciado", q["enunciado"]
    for i, a in enumerate(q["alternativas"]): yield f"alt{i}", a
    yield "explicacao", q["explicacao"]


def amostras(fams, n):
    import gerador as G
    for f in fams:
        for s in range(n):
            try: q = G.montar(f, random.Random(s * 7 + 1), s % 4)
            except Exception: continue
            yield f, s, q


def cmd_coletar(fams, n):
    mem = carregar_mem(); vistos = {}
    for f, s, q in amostras(fams.split(","), int(n)):
        for campo, t in textos(q):
            sk, _ = esqueleto(t)
            if sk not in mem and sk not in vistos and re.search(r"[A-Za-zÀ-ú]{3,}", MARC.sub("", sk)): vistos[sk] = f
    os.makedirs(TR, exist_ok=True)
    with open(PEND, "w", encoding="utf-8", newline="\n") as o:
        for i, (sk, f) in enumerate(sorted(vistos.items(), key=lambda x: x[1])): o.write(json.dumps({"k": i, "familia": f, "skel": sk}, ensure_ascii=False) + "\n")
    print(len(vistos), "esqueletos pendentes ->", PEND)


def valido(skel, tr):
    a = sorted(MARC.findall(skel)); b = sorted(MARC.findall(tr))
    return a == b and bool(tr.strip())


def cmd_ingest(path):
    mem = carregar_mem(); ok = bad = 0
    with open(MEM, "a", encoding="utf-8", newline="\n") as o:
        for l in open(path, encoding="utf-8"):
            if not l.strip(): continue
            r = json.loads(l)
            if not (valido(r["skel"], r["en"]) and valido(r["skel"], r["es"])): bad += 1; print("INVALIDO", r.get("k"), r["skel"][:60]); continue
            if r["skel"] in mem: continue
            o.write(json.dumps({"skel": r["skel"], "en": r["en"], "es": r["es"], "hash": hashlib.sha1(r["skel"].encode()).hexdigest()[:10], "estado": "traduzido_ia_pendente_revisao"}, ensure_ascii=False) + "\n"); ok += 1
    print({"gravados": ok, "invalidos": bad})


def trio(f, seed, tipo=0):
    import gerador as G
    mem = carregar_mem(); q = G.montar(f, random.Random(seed), tipo); out = {}
    for loc in ("pt", "en", "es"):
        d = {}
        for campo, t in textos(q):
            sk, nums = esqueleto(t)
            d[campo] = t if loc == "pt" else (render(sk, nums, loc, mem) if re.search(r"[A-Za-zÀ-ú]{3,}", MARC.sub("", sk)) else skel_para_txt(sk, nums, loc))
        out[loc] = {"enunciado": d["enunciado"], "alternativas": [d[f"alt{i}"] for i in range(len(q["alternativas"]))], "gabarito": q["gabarito"], "explicacao": d["explicacao"]}
        if q.get("preserve_option_order"): out[loc]["preserve_option_order"] = True  # a tradução nunca reordena: só troca o texto de cada posição
    return out


def cmd_renderizar(f, seed, tipo=0):
    print(json.dumps(trio(f, int(seed), int(tipo)), ensure_ascii=False, indent=1))


NUM_EN = re.compile(r"\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+(?:\.\d+)?")


def valores(t, loc):
    if loc == "en": return sorted(float(x.replace(",", "")) for x in NUM_EN.findall(t))
    return sorted(float(x.replace(".", "").replace(",", ".")) for x in NUM.findall(t))


def cmd_validar(fams, n):
    """Equivalência determinística: mesmos números (valor) em enunciado, alternativas e explicação; mesmo gabarito; cobertura da memória."""
    falta = tot = erro = 0; ex = []
    for f, s, q in amostras(fams.split(","), int(n)):
        tot += 1
        try: t = trio(f, s * 7 + 1, s % 4)
        except KeyError: falta += 1; continue
        pt = t["pt"]
        for loc in ("en", "es"):
            x = t[loc]; ruim = x["gabarito"] != pt["gabarito"] or len(x["alternativas"]) != len(pt["alternativas"]) or x.get("preserve_option_order") != pt.get("preserve_option_order")
            for campo in ("enunciado", "explicacao"): ruim |= valores(x[campo], loc) != valores(pt[campo], "pt")
            for a, b in zip(pt["alternativas"], x["alternativas"]): ruim |= valores(b, loc) != valores(a, "pt")
            if ruim: erro += 1; ex.append((f, s, loc))
    print({"itens": tot, "sem_traducao_na_memoria": falta, "divergencias": erro, "exemplos": ex[:3]})


CMDS = {"coletar": cmd_coletar, "ingest": cmd_ingest, "renderizar": cmd_renderizar, "validar": cmd_validar}
if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in CMDS: sys.exit(__doc__)
    CMDS[sys.argv[1]](*sys.argv[2:])
