#!/usr/bin/env python3
"""Cache de fontes WEB oficiais (rodada 2, 01/12/2026). Guarda texto + índice (url, data de acesso, sha256, via) em legis/cache/web/.
  python webcache.py buscar <url> [--rotulo R]          baixa (urllib, UA de navegador), extrai texto (HTML/PDF) e registra; imprime caminho do .txt
  python webcache.py registrar <url> <arquivo.txt> [--via webfetch] [--rotulo R]   registra texto lido por outra via (ex.: WebFetch), com sha256 do texto
  python webcache.py ler <sha12> [termo]                imprime o texto (ou trechos com o termo)
  python webcache.py indice
O hash de 'buscar' é dos bytes brutos baixados; o de 'registrar' é do texto salvo (texto vindo de WebFetch é resumo/trecho, não bytes originais)."""
import datetime, hashlib, html.parser, io, json, os, re, sys, urllib.request
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cache", "web"); IDX = os.path.join(D, "indice.jsonl")


class _T(html.parser.HTMLParser):
    def __init__(s): super().__init__(); s.o = []; s.skip = 0
    def handle_starttag(s, t, a):
        if t in ("script", "style"): s.skip += 1
        if t in ("p", "br", "div", "tr", "li", "h1", "h2", "h3", "h4"): s.o.append("\n")
    def handle_endtag(s, t):
        if t in ("script", "style"): s.skip = max(0, s.skip - 1)
    def handle_data(s, d):
        if not s.skip: s.o.append(d)


def _txt(b, url):
    if b[:4] == b"%PDF":
        import fitz
        return "\n".join(p.get_text() for p in fitz.open(stream=b, filetype="pdf"))
    for enc in ("utf-8", "cp1252"):
        try: h = b.decode(enc); break
        except UnicodeDecodeError: pass
    t = _T(); t.feed(h); return re.sub(r"\n\s*\n+", "\n", re.sub(r"[ \t\xa0]+", " ", "".join(t.o))).strip()


def _reg(url, txt, sha, via, rot):
    os.makedirs(D, exist_ok=True); h = sha[:12]; p = os.path.join(D, h + ".txt")
    open(p, "w", encoding="utf-8", newline="\n").write(txt)
    with open(IDX, "a", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps({"url": url, "acesso": datetime.date.today().isoformat(), "sha256": sha, "arquivo": h + ".txt", "via": via, "rotulo": rot, "chars": len(txt)}, ensure_ascii=False) + "\n")
    print(p)


if __name__ == "__main__":
    a = sys.argv[1:]; cmd = a[0]; rot = a[a.index("--rotulo") + 1] if "--rotulo" in a else ""
    if cmd == "buscar":
        b = urllib.request.urlopen(urllib.request.Request(a[1], headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120 Safari/537.36"}), timeout=60).read()
        _reg(a[1], _txt(b, a[1]), hashlib.sha256(b).hexdigest(), "urllib", rot)
    elif cmd == "registrar":
        t = open(a[2], encoding="utf-8").read(); _reg(a[1], t, hashlib.sha256(t.encode("utf-8")).hexdigest(), a[a.index("--via") + 1] if "--via" in a else "webfetch", rot)
    elif cmd == "ler":
        t = open(os.path.join(D, a[1] + ".txt"), encoding="utf-8").read()
        if len(a) > 2:
            for m in re.finditer(re.escape(a[2]), t, re.I): print("...", t[max(0, m.start() - 300):m.end() + 600].replace("\n", " "), "...\n")
        else: print(t)
    else:
        print(open(IDX, encoding="utf-8").read() if os.path.exists(IDX) else "(vazio)")
