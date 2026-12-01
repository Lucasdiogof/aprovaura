"""Gera o corpo das páginas legais do site (privacy e terms, pt-BR/en/es) a partir das minutas versionadas em docs/legal.
Mantém o cabeçalho/rodapé/estilos das páginas existentes em docs/site-lucksrei/projects/aura/{privacy,terms}/index.html.
Uso: python tool/legal/build_site_pages.py            -> regrava os rascunhos (placeholders ficam destacados)
     python tool/legal/build_site_pages.py --check    -> falha se restar [PENDENTE-...] (bloqueia publicação)"""
import os, re, sys
import markdown

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LEGAL = os.path.join(ROOT, "docs", "legal")
SITE = os.path.join(ROOT, "docs", "site-lucksrei", "projects", "aura")
DOCS = {"privacy": "POLITICA_DE_PRIVACIDADE", "terms": "TERMOS_DE_USO"}
LANGS = {"pt-BR": "pt-BR", "en": "en", "es": "es"}
PEND = re.compile(r"\[(PENDENTE[^\]]*|CONDICIONAL[^\]]*|DECISÃO DO DONO[^\]]*|ENDEREÇO DO CONTROLADOR[^\]]*)\]")

ADDRESS = None  # --address "..." substitui o marcador de endereço (único dado cadastral que só o dono fornece)
ADDR = re.compile(r"\*\*\[(?:PENDENTE-DONO: (?:endereço|address|dirección)|ENDEREÇO DO CONTROLADOR — PENDENTE)\]\*\*")

def render(md_text):
    body = md_text.split("\n", 1)[1]                       # tira o H1 (a página tem o próprio)
    html = markdown.markdown(body, extensions=["tables"])
    html = re.sub(r"(?<![\"'>=])(https://lucksrei\.com[^\s<)\"]*[^\s<)\".,;])", r'<a href="\1">\1</a>', html)
    html = PEND.sub(lambda m: '<span class="pend">[' + m.group(1) + "]</span>", html)
    return html

def build(page, check):
    path = os.path.join(SITE, page, "index.html")
    s = open(path, encoding="utf-8").read()
    pend = 0
    for lang in LANGS:
        md = open(os.path.join(LEGAL, f"{DOCS[page]}.{lang}.md"), encoding="utf-8").read()
        if ADDRESS: md = ADDR.sub(ADDRESS, md)
        pend += len(PEND.findall(md))
        html = render(md)
        # bloco do idioma: do <p class="legal-draft"> até o fecho da seção
        pat = re.compile(r'(<div data-legal="%s" lang="%s">.*?<p class="legal-draft">.*?</p>\n).*?(\n    </div>\n  </section>\n</div>)' % (re.escape(lang), re.escape(lang)), re.S)
        assert pat.search(s), (page, lang)
        s = pat.sub(lambda m: m.group(1) + html + m.group(2), s, count=1)
    if not check:
        open(path, "w", encoding="utf-8", newline="\n").write(s)
    return pend

if __name__ == "__main__":
    check = "--check" in sys.argv
    if "--address" in sys.argv: ADDRESS = sys.argv[sys.argv.index("--address") + 1]
    total = 0
    for p in DOCS:
        n = build(p, check); total += n
        print(f"{p}: {n} marcadores pendentes (soma dos 3 idiomas)")
    if check and total:
        sys.exit("BLOQUEADO: há marcadores [PENDENTE-...] — não publicar")
    import glob
    left = [f for f in glob.glob(os.path.join(SITE, "**", "index.html"), recursive=True) if "PENDENTE" in open(f, encoding="utf-8").read()]
    if check and left: sys.exit("BLOQUEADO: PENDENTE em " + ", ".join(left))
