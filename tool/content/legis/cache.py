#!/usr/bin/env python3
"""Cache local e versionado de dispositivos legais (zero tokens): consulta o leis-mcp (venv isolado, versão fixa) UMA vez por
(norma, artigo, parágrafo, inciso, alínea) e guarda a evidência em legis/cache/<norma>/<chave>.json com commit do acervo, hash do texto,
link oficial e estado de vigência. Reconsulta só se --forcar.
  python cache.py ler <norma> <artigo> [-p P] [-c INCISO] [-s ALINEA]
  python cache.py verificar <autoria.jsonl> [...]        confere, em código, as `referencias` das questões (existência, revogação, texto literal)
NÍVEL DE EVIDÊNCIA = `espelho_versionado` (acervo ctresb/leis: conversão automática do Planalto/normas.leg.br, sem licença de dados declarada).
Não é a fonte original: vigência `sem_revogacao_registrada` NÃO confirma vigência, e a correspondência com a questão exige leitura (IA/humano).
Revisão humana especializada continua obrigatória nas matérias jurídicas."""
import hashlib, json, os, re, subprocess, sys, time

AQUI = os.path.dirname(os.path.abspath(__file__)); MCP = os.path.join(os.path.dirname(AQUI), "mcp")
EXE = os.path.join(MCP, "venv", "Scripts", "leis-mcp.exe") if os.name == "nt" else os.path.join(MCP, "venv", "bin", "leis-mcp")
CACHE = os.path.join(AQUI, "cache")
NORMAS = {"planalto-cf88": "cf", "planalto-cdc": "cdc", "planalto-lei6938": "lei 6938/1981", "planalto-eca": "eca"}  # onu-oea-tratados (DUDH): sem fonte legível
ROM = r"(?:[IVXL]+)"


def _slug(s): return re.sub(r"[^a-z0-9]+", "_", s.lower()).strip("_")


def ler(norma, art, par=None, inc=None, ali=None, forcar=False):
    chave = _slug(f"{art}_{par or ''}_{inc or ''}_{ali or ''}"); pasta = os.path.join(CACHE, _slug(norma)); arq = os.path.join(pasta, chave + ".json")
    if os.path.exists(arq) and not forcar: return json.load(open(arq, encoding="utf-8"))
    cmd = [EXE, "read", norma, str(art)] + (["-p", str(par)] if par else []) + (["-c", inc] if inc else []) + (["-s", ali] if ali else [])
    env = {**os.environ, "LEIS_MCP_HOME": os.path.join(MCP, "leis_home"), "LEIS_MCP_OFFLINE": "1", "PYTHONIOENCODING": "utf-8"}
    r = subprocess.run(cmd, capture_output=True, env=env, timeout=120)
    out = r.stdout.decode("utf-8", "replace")
    try: j = json.loads(out)
    except ValueError: j = None
    if not j:  # não cacheia falha de rede; cacheia "não encontrado" (resposta determinística do acervo)
        ev = {"encontrado": False, "consulta": cmd[2:], "erro": (r.stderr.decode("utf-8", "replace").strip().splitlines() or ["?"])[-1][:200], "consultado_em": time.strftime("%Y-%m-%d")}
        if "não encontrado" in ev["erro"] or "nao encontrado" in ev["erro"]: os.makedirs(pasta, exist_ok=True); json.dump(ev, open(arq, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        return ev
    d, n, v = j.get("dispositivo", {}), j.get("norma", {}), j.get("vigencia", {})
    ev = {"encontrado": True, "nivel": "espelho_versionado", "consulta": cmd[2:], "norma": n.get("titulo"), "citacao": d.get("citacao"), "texto": d.get("texto"), "caput": d.get("caput"),
          "texto_sha256": hashlib.sha256((d.get("texto") or "").encode("utf-8")).hexdigest(), "vigencia_estado": v.get("estado"), "vigencia_resumo": v.get("resumo"),
          "fonte_oficial": n.get("fonte"), "espelho": n.get("github"), "commit_acervo": (re.search(r"/blob/([0-9a-f]{7,40})/", n.get("github") or "") or [None, None])[1],
          "consultado_em": time.strftime("%Y-%m-%d")}
    os.makedirs(pasta, exist_ok=True); json.dump(ev, open(arq, "w", encoding="utf-8"), ensure_ascii=False, indent=1); return ev


def dudh(citacao):
    """DUDH (art. 1-30) do cache local `cache/onu_dudh` (tradução institucional UNICEF Brasil; não é o texto original da ONU)."""
    m = re.search(r"DUDH|Declara[çc][ãa]o Universal", citacao, re.I) and re.search(r"art(?:igo)?s?\.?\s*(\d+)", citacao, re.I)
    p = os.path.join(CACHE, "onu_dudh", f"art_{m.group(1)}.json") if m else None
    return json.load(open(p, encoding="utf-8")) if p and os.path.exists(p) else None


def consultas(citacao):
    """Extrai (artigo, parágrafo, inciso) da citação livre; devolve só o 1º artigo e o 1º inciso isolado (faixas 'I a V' ficam só com o artigo)."""
    m = re.search(r"art(?:igo)?s?\.?\s*(\d+)", citacao, re.I)
    if not m: return None
    art = m.group(1); resto = citacao[m.end():]
    p = re.search(r"§\s*(\d+)|par[áa]grafo [úu]nico", resto, re.I); par = (p.group(1) or "unico") if p else None
    i = re.search(rf",\s*({ROM})(?![A-Za-z])(?!\s*a\s*{ROM})", resto) if not p else None
    return art, ("1" if par == "unico" else par), (i.group(1) if i else None)


def verificar(paths):
    res = []
    for p in paths:
        for l in open(p, encoding="utf-8"):
            if not l.strip(): continue
            q = json.loads(l)
            for rf in q.get("referencias") or []:
                norma = NORMAS.get(rf.get("fonte")); cit = rf.get("citacao", "")
                d = dudh(cit) if rf.get("fonte") == "onu-oea-tratados" else None
                if d: res.append({"id": q["id"], "fonte": rf["fonte"], "citacao": cit[:80], "status": "ok_traducao_institucional", "sha256": d["texto_sha256"], "texto_curto": d["texto"][:160]}); continue
                if not norma: res.append({"id": q["id"], "fonte": rf.get("fonte"), "citacao": cit[:80], "status": "sem_leitor_local"}); continue
                c = consultas(cit)
                if not c: res.append({"id": q["id"], "fonte": rf["fonte"], "citacao": cit[:80], "status": "citacao_nao_interpretada"}); continue
                ev = ler(norma, *c)
                st = "ok_espelho" if ev.get("encontrado") and ev.get("vigencia_estado") == "sem_revogacao_registrada" else ("encontrado_vigencia_a_conferir" if ev.get("encontrado") else "dispositivo_nao_encontrado")
                if ev.get("encontrado") and re.search(r"revogad", ev.get("texto") or "", re.I): st = "dispositivo_revogado_no_texto"
                res.append({"id": q["id"], "fonte": rf["fonte"], "citacao": cit[:80], "consulta": list(c), "status": st, "sha256": ev.get("texto_sha256"), "texto_curto": (ev.get("texto") or "")[:160]})
    return res


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["ler"]:
        import argparse; ap = argparse.ArgumentParser(); ap.add_argument("norma"); ap.add_argument("artigo"); ap.add_argument("-p"); ap.add_argument("-c"); ap.add_argument("-s"); ap.add_argument("--forcar", action="store_true")
        x = ap.parse_args(a[1:]); print(json.dumps(ler(x.norma, x.artigo, x.p, x.c, x.s, x.forcar), ensure_ascii=False, indent=1))
    elif a[:1] == ["verificar"]:
        r = verificar(a[1:]); import collections
        for x in r:
            if x["status"] != "ok_espelho": print(json.dumps(x, ensure_ascii=False))
        print(dict(collections.Counter(x["status"] for x in r)))
    else: print(__doc__)
