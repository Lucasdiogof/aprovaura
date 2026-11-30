#!/usr/bin/env python3
"""Cache local de fontes oficiais (SQLite, zero tokens). Baixa UMA vez (urllib, User-Agent identificado, sem contornar bloqueios), guarda o bruto em
cache/raw/<id>.<ext> (hash SHA-256, URL de origem, data de coleta, versão), extrai texto local (HTML nativo; PDF via pdftotext/pypdf) e indexa trechos
por artigo/página/bloco em state/fontes.sqlite (FTS5). Agentes recebem só trechos (`trecho`), nunca o documento inteiro.
  python fontes.py coletar [id ...] [--forcar]   baixa/atualiza (padrão: pendentes); 403/404/erro viram status e entram em `manual`
  python fontes.py trecho <id> <termo|art:N|pag:N> [-n 5]   devolve trechos (limite de caracteres)
  python fontes.py preflight [materia ...] [--json]   verifica exigências antes de autorar (código de saída 1 se alguma bloqueada)
  python fontes.py verificar <autoria.jsonl>   confere referencias[] contra o cache (documento e artigo/página existem)
  python fontes.py manual                        lista consolidada de URLs a baixar manualmente
  python fontes.py status                        tabela dos documentos"""
import unicodedata, urllib.parse, hashlib, html, json, os, re, sqlite3, subprocess, sys, time, urllib.error, urllib.request
from html.parser import HTMLParser
D = os.path.dirname(os.path.abspath(__file__)); C = os.path.abspath(os.path.join(D, ".."))
RAW = os.path.join(D, "cache", "raw"); DB = os.path.join(C, "state", "fontes.sqlite"); REG = os.path.join(D, "registro.json"); EXIG = os.path.join(D, "exigencias.json")
UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AuraContentCache/1.0 (estudo; cache local unico)"
MINIMO_CHARS = 2000


def reg():
    return {d["id"]: d for d in json.load(open(REG, encoding="utf-8"))["documentos"]}


def con():
    os.makedirs(os.path.dirname(DB), exist_ok=True); c = sqlite3.connect(DB)
    c.executescript("""create table if not exists docs(id text primary key, url text, status text, http int, bytes int, sha256 text, coletado_em text, versao text, data_ref text, chars int, erro text, tipo text);
    create table if not exists hist(id text, sha256 text, coletado_em text, url text);
    create virtual table if not exists trechos using fts5(doc unindexed, ref unindexed, texto, tokenize='unicode61 remove_diacritics 2');""")
    return c


class T(HTMLParser):
    def __init__(s):
        super().__init__(); s.o = []; s.skip = 0

    def handle_starttag(s, t, a):
        if t in ("script", "style", "noscript"): s.skip += 1
        if t in ("p", "br", "div", "tr", "li", "h1", "h2", "h3", "h4", "table"): s.o.append("\n")

    def handle_endtag(s, t):
        if t in ("script", "style", "noscript"): s.skip = max(0, s.skip - 1)

    def handle_data(s, d):
        if not s.skip: s.o.append(d)


def texto_html(b):
    try: s = b.decode("utf-8")  # utf-8 estrito primeiro (páginas mal rotuladas); senão o charset declarado; senão cp1252
    except UnicodeDecodeError:
        m = re.search(rb"charset=[\"']?([A-Za-z0-9_-]+)", b[:4000]); enc = m.group(1).decode() if m else "cp1252"
        try: s = b.decode(enc.replace("iso-8859-1", "cp1252"))
        except (LookupError, UnicodeDecodeError): s = b.decode("cp1252", "replace")
    t = T(); t.feed(s); x = unicodedata.normalize("NFC", html.unescape("".join(t.o))); x = re.sub(r"[ \t\xa0]+", " ", x); return re.sub(r"\n\s*\n+", "\n", x).strip()


def paginas_pdf(path):
    try:
        out = subprocess.run(["pdftotext", "-layout", path, "-"], capture_output=True, timeout=300).stdout.decode("utf-8", "replace"); pg = out.split("\f")
    except Exception:
        import pypdf; pg = [p.extract_text() or "" for p in pypdf.PdfReader(path).pages]
    return [re.sub(r"[ 	]+", " ", unicodedata.normalize("NFC", p)).strip() for p in pg if p.strip()]


def trechos(texto, tipo_doc, paginas=None):
    """(ref, texto): artigos de lei ('art 12'), páginas de PDF ('pag 3') ou blocos de ~1500 chars."""
    if paginas: return [(f"pag {i + 1}", p) for i, p in enumerate(paginas)]
    ps = re.split(r"(?m)^\s*(?=Art(?:igo)?\.?\s*\d+)", texto)  # case-sensitive: "art. 25 da Lei..." em início de linha é citação, não novo artigo
    if tipo_doc != "manual" and len(ps) > 5:
        out = []
        for p in ps:
            m = re.match(r"\s*Art(?:igo)?\.?\s*(\d+)[º°o]?(?:\s*-\s*([A-Z])\b)?", p, re.I)
            if m: out.append((f"art {m.group(1)}{(m.group(2) or '').lower()}", p.strip()))
            elif p.strip(): out.append(("preambulo", p.strip()))
        return out
    out, cur, n = [], "", 0
    for par in texto.split("\n"):
        cur += par + "\n"
        if len(cur) > 1500: n += 1; out.append((f"bloco {n}", cur.strip())); cur = ""
    if cur.strip(): out.append((f"bloco {n + 1}", cur.strip()))
    return out


def coletar(ids=None, forcar=False):
    R = reg(); c = con(); os.makedirs(RAW, exist_ok=True)
    for i in (ids or R):
        d = R[i]; row = c.execute("select status from docs where id=?", (i,)).fetchone()
        if row and row[0] == "ok" and not forcar: continue
        st, http, erro, b, pg = "falha", None, "", b"", None
        if d.get("manual_somente"):
            c.execute("insert or replace into docs values(?,?,?,?,?,?,?,?,?,?,?,?)", (i, d["url"], "manual_pendente", None, 0, None, time.strftime("%Y-%m-%d"), d.get("versao", ""), d.get("data_ref", ""), 0, d.get("obs", ""), d.get("tipo", ""))); c.commit(); print(f"manual_pendente    {i}"); continue
        try:
            r = urllib.request.urlopen(urllib.request.Request(d["url"], headers={"User-Agent": UA, "Accept-Language": "pt-BR,pt;q=0.9,en;q=0.5"}), timeout=60)
            b = r.read(); http = r.status; st = "ok"
            m = re.search(rb"<iframe src='(https://[^']+\.pdf)'", b) if b[:5] != b"%PDF-" and len(b) < 2000 else None  # visualizador de PDF do Tesouro: segue o link oficial do próprio documento
            if m: b = urllib.request.urlopen(urllib.request.Request(urllib.parse.quote(m.group(1).decode(), safe=":/%"), headers={"User-Agent": UA}), timeout=90).read()
        except urllib.error.HTTPError as e:
            http = e.code; erro = f"HTTP {e.code}"; st = "bloqueada_403" if e.code in (401, 403) else "nao_encontrada" if e.code == 404 else "falha"
        except Exception as e:
            erro = str(e)[:150]
        chars, sha = 0, None
        if st == "ok":
            pdf = b[:4] == b"%PDF"; path = os.path.join(RAW, f"{i}.{'pdf' if pdf else 'html'}"); open(path, "wb").write(b); sha = hashlib.sha256(b).hexdigest()
            if pdf: pg = paginas_pdf(path); tx = "\n\n".join(pg)
            else: tx = texto_html(b)
            chars = len(tx)
            if chars < MINIMO_CHARS: st, erro = "texto_insuficiente", f"{chars} chars extraídos"
            else:
                c.execute("delete from trechos where doc=?", (i,))
                c.executemany("insert into trechos(doc,ref,texto) values(?,?,?)", [(i, a, t) for a, t in trechos(tx, d.get("tipo_doc", "lei"), pg)])
        c.execute("insert or replace into docs values(?,?,?,?,?,?,?,?,?,?,?,?)", (i, d["url"], st, http, len(b), sha, time.strftime("%Y-%m-%d"), d.get("versao", ""), d.get("data_ref", ""), chars, erro, d.get("tipo", "")))
        if sha: c.execute("insert into hist values(?,?,?,?)", (i, sha, time.strftime("%Y-%m-%d"), d["url"]))
        c.commit(); print(f"{st:18} {i:28} {chars:>8} chars {erro}", flush=True)
    c.commit()


def trecho(i, q, n=5, limite=3500, max_trecho=None):
    c = con(); m = re.fullmatch(r"(art|pag):(\d+(?:-?[A-Za-z])?)", q)
    if m: rows = c.execute("select ref,texto from trechos where doc=? and ref=?", (i, f"{m.group(1)} {m.group(2).lower().replace('-', '')}")).fetchall()
    else:
        termo = " ".join(f'"{w}"' for w in re.findall(r"\w+", q)); rows = c.execute("select ref,texto from trechos where doc=? and trechos match ? order by rank limit ?", (i, termo, n)).fetchall() if termo else []
    out, tot = [], 0
    for a, t in rows:
        t = t[:(max_trecho or (6000 if m else 1200))]; tot += len(t)
        if tot > limite and out: break
        out.append({"doc": i, "ref": a, "texto": t})
    return out


def estado(i):
    r = con().execute("select status,chars from docs where id=?", (i,)).fetchone(); return r or ("nao_coletada", 0)


def preflight(materia):
    """(ok, motivos). Exigências em exigencias.json: {materia: {docs:[ids], cobertura:{topico:[termos]}} | {dispensa: motivo}}.
    Verifica existência no registro, coleta local, texto extraído, tipo/forca/versão/data de referência, evidência de vigência (quando aplicável) e cobertura dos tópicos."""
    E = json.load(open(EXIG, encoding="utf-8")); R = reg(); ex = E.get(materia)
    if ex is None: return False, [f"sem exigência de fontes declarada em exigencias.json para '{materia}'"]
    if ex.get("dispensa"): return True, [f"dispensado: {ex['dispensa']}"]
    mot = []; c = con()
    for i in ex["docs"]:
        if i not in R: mot.append(f"{i}: não está no registro"); continue
        d = R[i]; st, ch = estado(i)
        if st != "ok": mot.append(f"{i}: {st} ({d['url']})"); continue
        for k in ("versao", "data_ref", "tipo", "forca"):
            if not d.get(k): mot.append(f"{i}: campo '{k}' ausente no registro")
        if d.get("forca") in ("tratado_em_vigor", "lei_vigente") and not d.get("evidencia_vigencia"): mot.append(f"{i}: sem evidência de vigência registrada")
    if not mot:
        for top, termos in ex.get("cobertura", {}).items():
            hit = sum(len(c.execute("select 1 from trechos where doc=? and trechos match ? limit 1", (i, f'"{t}"')).fetchall()) for i in ex["docs"] for t in termos)
            if not hit: mot.append(f"tópico sem cobertura nas fontes locais: {top} (termos: {', '.join(termos)})")
    return not mot, mot


ALIAS = {"decreto1171": "etica_d1171", "stn-mcasp": "mcasp_manual_completo", "manual-redacao-presidencia": "redacao_manual_cidades"}


def doc_id(f):
    """id de curriculum/sources.json (ex.: planalto-cpp) -> id do cache (ex.: cpp)."""
    x = (f or "").replace("planalto-", "").replace("-", "_"); return ALIAS.get(x, ALIAS.get(f, x))


def verificar(arquivo):
    """Confere em código as `referencias` ({fonte: <id do registro>, citacao: 'art. 12 ...'}): documento coletado e artigo/página existentes no cache. Não prova que a questão está certa."""
    R = reg(); c = con(); tot = ok = 0; ruins = []
    for l in open(arquivo, encoding="utf-8"):
        if not l.strip(): continue
        q = json.loads(l)
        for r in q.get("referencias") or []:
            tot += 1; f = doc_id(r.get("fonte")); cit = r.get("citacao", ""); m = re.search(r"[Aa]rt(?:igo)?s?\.?\s*(\d+)", cit); p = re.search(r"p[áa]g(?:ina)?\.?\s*(\d+)", cit, re.I)
            if f not in R: ruins.append((q["id"], f, "fonte fora do registro do cache")); continue
            if estado(f)[0] != "ok": ruins.append((q["id"], f, "documento não coletado")); continue
            ref = f"art {m.group(1)}" if m and R[f].get("tipo_doc") != "manual" else f"pag {p.group(1)}" if p else None
            if ref and not c.execute("select 1 from trechos where doc=? and ref=?", (f, ref)).fetchone(): ruins.append((q["id"], f, f"{ref} inexistente no texto local")); continue
            ok += 1
    print(f"referências: {tot}; conferidas no cache: {ok}; problemas: {len(ruins)}")
    for x in ruins[:40]: print("  ", *x)
    return ruins


def main(a):
    if not a: return print(__doc__)
    cmd, r = a[0], a[1:]
    if cmd == "coletar": coletar([x for x in r if not x.startswith("-")] or None, "--forcar" in r)
    elif cmd == "trecho":
        n = int(r[r.index("-n") + 1]) if "-n" in r else 5; print(json.dumps(trecho(r[0], r[1], n), ensure_ascii=False, indent=1))
    elif cmd == "preflight":
        E = json.load(open(EXIG, encoding="utf-8")); ms = [x for x in r if not x.startswith("-")] or sorted(E); res = {}
        for m in ms:
            ok, mot = preflight(m); res[m] = {"ok": ok, "motivos": mot}
        if "--json" in r: print(json.dumps(res, ensure_ascii=False, indent=1))
        else:
            for m, v in res.items(): print(("OK        " if v["ok"] else "BLOQUEADA ") + m + ("" if v["ok"] else " — " + "; ".join(v["motivos"])[:300]))
        sys.exit(0 if all(v["ok"] for v in res.values()) else 1)
    elif cmd == "verificar":
        for f in r: verificar(f)
    elif cmd == "manual":
        for i, d in reg().items():
            st, _ = estado(i)
            if st != "ok": print(f"{i}\t{st}\t{d['url']}\t-> salvar em tool/content/fontes/cache/manual/{i}.<pdf|html>")
    elif cmd == "status":
        for row in con().execute("select id,status,chars,coletado_em,substr(sha256,1,10) from docs order by status,id"): print(*row, sep="\t")
    else: print(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
