"""Gera docs/roadmap/index.html a partir de docs/ROADMAP.md e serve em http://127.0.0.1:8090 (só local).

Uso: python tool/qa/roadmap_html.py          (gera e serve; Ctrl+C para parar)
     python tool/qa/roadmap_html.py --build  (só gera o HTML)
A página é regerada a cada acesso: editar o Markdown e atualizar o navegador basta.
"""
import http.server, os, re, sys
import markdown

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "docs", "ROADMAP.md")
OUT_DIR = os.path.join(ROOT, "docs", "roadmap")
BADGE = {"Concluído": "done", "Em andamento": "doing", "Pendente": "todo", "Pausado": "paused", "Bloqueado": "blocked"}

CSS = """
:root{--bg:#0b1020;--card:#141b30;--fg:#e8ecf7;--mut:#9aa6c4;--line:#243052;--done:#2ecc8f;--doing:#f5b942;--todo:#7aa2ff;--blocked:#ff6b7a;--paused:#a78bfa}
@media (prefers-color-scheme: light){:root{--bg:#f6f7fb;--card:#fff;--fg:#141b30;--mut:#5b6785;--line:#dde2f0}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.55 system-ui,Segoe UI,Roboto,sans-serif}
main{max-width:980px;margin:0 auto;padding:24px 16px 64px}
h1{font-size:1.8rem;margin:.2em 0}h2{margin:2em 0 .6em;padding:.45em .8em;border-radius:10px;font-size:1.25rem;background:var(--card);border-left:6px solid var(--line)}
h2.done{border-color:var(--done)}h2.doing{border-color:var(--doing)}h2.todo{border-color:var(--todo)}h2.blocked{border-color:var(--blocked)}h2.paused{border-color:var(--paused)}
h3{margin:1.4em 0 .4em;font-size:1.05rem}
.card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:4px 18px}
ul{padding-left:1.2em}li{margin:.35em 0}table{width:100%;border-collapse:collapse;margin:.6em 0;font-size:.93rem;display:block;overflow-x:auto}
th,td{border:1px solid var(--line);padding:8px 10px;text-align:left;vertical-align:top}th{background:rgba(127,127,127,.12)}
code{background:rgba(127,127,127,.18);padding:1px 6px;border-radius:5px;font-size:.88em}a{color:var(--todo)}
.sum{display:flex;gap:10px;flex-wrap:wrap;margin:12px 0}.sum span{padding:6px 12px;border-radius:999px;font-weight:600;font-size:.9rem;background:var(--card);border:1px solid var(--line)}
.sum .done{color:var(--done)}.sum .doing{color:var(--doing)}.sum .todo{color:var(--todo)}.sum .blocked{color:var(--blocked)}.sum .paused{color:var(--paused)}
"""


def build():
    md = open(SRC, encoding="utf-8").read()
    painel = os.path.join(ROOT, "docs", "content", "PAINEL_ACERVO.md")
    if os.path.exists(painel):  # gerado por tool/content/pipeline/painel.py; entra antes de "Concluído"
        pm = open(painel, encoding="utf-8").read().replace("## Acervo educacional", "### Acervo educacional", 1).replace("\n## ", "\n#### ")
        md = md.replace("## Concluído", pm + "\n\n## Concluído", 1)
    html = markdown.markdown(md, extensions=["tables"])
    counts = {k: 0 for k in BADGE.values()}
    # Cada seção "## Estado" ganha cor e vira um cartão; conta os itens de lista de primeiro nível.
    parts = re.split(r"(?=<h2>)", html)
    out = [parts[0]]
    for p in parts[1:]:
        m = re.match(r"<h2>(.*?)</h2>", p)
        key = next((v for k, v in BADGE.items() if m and m.group(1).startswith(k)), None)
        if key:
            counts[key] = len(re.findall(r"<li>", p.split("<h3>Acervo")[0]))
            p = p.replace(m.group(0), f'<h2 class="{key}">{m.group(1)}</h2>', 1)
        out.append(p)
    summary = "".join(f'<span class="{v}">{k}: {counts[v]}</span>' for k, v in BADGE.items())
    body = "".join(out)
    body = body.replace("</h1>", f'</h1><div class="sum">{summary}</div>', 1)
    os.makedirs(OUT_DIR, exist_ok=True)
    page = (f'<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f"<title>Roadmap AprovaAura</title><style>{CSS}</style></head><body><main><div class=\"card\">{body}</div></main></body></html>")
    open(os.path.join(OUT_DIR, "index.html"), "w", encoding="utf-8").write(page)
    return page.encode("utf-8")


class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        data = build()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *a):
        pass


if __name__ == "__main__":
    build()
    if "--build" in sys.argv:
        sys.exit(0)
    print("Roadmap em http://127.0.0.1:8090")
    http.server.ThreadingHTTPServer(("127.0.0.1", 8090), H).serve_forever()
