"""Publica as páginas AprovaAura no repositório do site (lucksrei) com UM comando, depois que o dono informar o endereço.
Uso: python tool/legal/publish_site.py --address "Rua X, 123, Bairro, Cidade-UF, CEP" [--push]
Passos: gera PT/EN/ES com o endereço, falha se restar PENDENTE, copia as 7 páginas, atualiza sitemap, commit local (e push se --push).
Depois do push: conferir Cloudflare > lucksrei-site > Implantações (≥12 min); se não subir, commit vazio 'Trigger Workers build'."""
import os, re, shutil, subprocess, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "docs", "site-lucksrei", "projects", "aura")
SITE = os.path.abspath(os.path.join(ROOT, "..", "lucksrei"))
PAGES = ["", "privacy", "terms", "support", "data-deletion", "subscriptions", "partners"]
a = sys.argv[sys.argv.index("--address") + 1] if "--address" in sys.argv else sys.exit("informe --address")
subprocess.run([sys.executable, os.path.join(ROOT, "tool", "legal", "build_site_pages.py"), "--address", a], check=True)
subprocess.run([sys.executable, os.path.join(ROOT, "tool", "legal", "build_site_pages.py"), "--address", a, "--check"], check=True)
rel = []
for p in PAGES:
    dst = os.path.join(SITE, "projects", "aura", p, "index.html"); os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(os.path.join(SRC, p, "index.html"), dst); rel.append(os.path.relpath(dst, SITE))
sm = os.path.join(SITE, "sitemap.xml"); s = open(sm, encoding="utf-8").read()
for p in PAGES[1:]:
    u = f"https://lucksrei.com/projects/aura/{p}/"
    if u not in s: s = s.replace("</urlset>", f"  <url><loc>{u}</loc></url>\n</urlset>")
open(sm, "w", encoding="utf-8", newline="\n").write(s); rel.append("sitemap.xml")
g = lambda *c: subprocess.run(["git", "-C", SITE, *c], check=True)
g("add", *rel); g("commit", "-m", "AprovaAura: paginas legais completas (privacidade, termos, inicio) em PT/EN/ES")
if "--push" in sys.argv: g("push")
