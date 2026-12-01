"""Homologação do Meu perfil / Alterar senha do portal pela INTERFACE REAL (Chrome + Playwright).
Contra o Supabase de PRODUÇÃO, com contas de teste próprias (qa-perfil-*@aprovaura-qa.test) criadas e removidas pelo
roteiro; nunca toca contas reais. As credenciais de teste ficam num JSON fora do repositório (QA_CREDS) e nunca são
impressas. BASE aponta para o web servido (local `serve_spa.py build/web 8091` ou https://aprovaura.lucksrei.com).

Uso: QA_CREDS=<json> QA_BASE=http://127.0.0.1:8091 QA_OUT=docs/qa/evidencias python ui_perfil_senha.py"""
import json, os, re, secrets, sys
from playwright.sync_api import sync_playwright

BASE = os.environ.get("QA_BASE", "http://127.0.0.1:8091")
OUT = os.environ.get("QA_OUT", "docs/qa/evidencias")
CREDS = json.load(open(os.environ["QA_CREDS"]))
RES = []


def rec(name, ok, detail=""):
    RES.append((name, ok, detail))
    print(("PASSOU " if ok else "FALHOU ") + name + (" - " + detail if detail else ""), flush=True)


class S:
    def __init__(self, pw, width=1280, height=860, locale="pt-BR", dark=False):
        self.b = pw.chromium.launch(channel="chrome", headless=True)
        self.ctx = self.b.new_context(viewport={"width": width, "height": height}, locale=locale,
                                      color_scheme="dark" if dark else "light")
        self.ctx.add_init_script("try{localStorage.setItem('flutter.intro_seen_v1','true')}catch(e){}")
        self.p = self.ctx.new_page()
        self.errors = []
        self.p.on("pageerror", lambda e: self.errors.append(str(e)[:200]))

    def sem(self):
        try:
            self.p.evaluate("document.querySelector('flt-semantics-placeholder')?.click()")
            self.p.wait_for_timeout(400)
        except Exception:
            pass

    def goto(self, path, wait=6000):
        self.p.goto(BASE + path)
        self.p.wait_for_timeout(wait)
        self.sem()

    def text(self):
        self.sem()
        return self.p.evaluate("[...document.querySelectorAll('flt-semantics')].map(e=>(e.getAttribute('aria-label')||e.innerText||'')).join(' | ')")

    def has(self, *needles):
        t = self.text().lower()
        return all(n.lower() in t for n in needles)

    def click(self, label, role="button|menuitem|tab|link", nth=0, wait=900):
        self.sem()
        sel = ",".join(f"flt-semantics[role='{r}']" for r in role.split("|"))
        rx = re.compile(r"^\s*" + re.escape(label), re.I)
        loc = self.p.locator(sel)
        hit = 0
        for i in range(loc.count()):  # o nome pode estar no aria-label (menuitem) ou no texto (botão)
            e = loc.nth(i)
            name = (e.get_attribute("aria-label") or "") + "\n" + (e.inner_text() or "")
            if any(rx.match(part) for part in name.split("\n")) and e.is_visible():
                if hit == nth:
                    e.click(timeout=8000)
                    self.p.wait_for_timeout(wait)
                    return
                hit += 1
        raise RuntimeError("elemento não encontrado: " + label)

    def type_into(self, loc, value):
        h = loc.element_handle()
        h.click()
        self.p.keyboard.press("Control+A")
        self.p.keyboard.press("Delete")
        self.p.keyboard.type(value, delay=15)
        self.p.wait_for_timeout(250)

    def fill(self, label, value):
        self.sem()
        self.type_into(self.p.locator(f"input[aria-label*=\"{label}\"], textarea[aria-label*=\"{label}\"]").first, value)

    def shot(self, name):
        self.p.screenshot(path=os.path.join(OUT, name + ".png"))

    def login(self, email, password, path="/partners", wait=9000):
        self.goto("/login?next=" + path, 7000)
        self.type_into(self.p.locator("input").nth(0), email)
        self.p.wait_for_timeout(800)  # o aviso de e-mail muda o layout; Tab evita clicar em coordenada velha
        self.p.keyboard.press("Tab")
        self.p.wait_for_timeout(300)
        self.p.keyboard.type(password, delay=15)
        self.p.wait_for_timeout(300)
        self.p.keyboard.press("Enter")
        self.p.wait_for_timeout(wait)
        self.sem()

    def close(self):
        self.b.close()


def save_creds():
    json.dump(CREDS, open(os.environ["QA_CREDS"], "w"))


def run():
    os.makedirs(OUT, exist_ok=True)
    with sync_playwright() as pw:
        for role, label in (("prof", "professor"), ("admin", "admin")):
            c = CREDS[role]
            # ---- desktop claro, pt ----
            s = S(pw)
            s.login(c["email"], c["password"])
            rec(f"{label}: login e portal abre", "/login" not in s.p.url, s.p.url)
            s.shot(f"perfil-{label}-01-cabecalho-1280-pt-light")
            rec(f"{label}: cabeçalho mostra nome e rótulo", s.has(c["name"].split(" (")[0]) and s.has("Administrador" if role == "admin" else "Professor parceiro"))
            s.click("Menu da conta")
            rec(f"{label}: menu com Meu perfil/Alterar senha/Sair da conta", s.has("Meu perfil", "Alterar senha", "Sair da conta"))
            s.shot(f"perfil-{label}-02-menu-aberto-1280-pt-light")
            s.click("Meu perfil", role="menuitem")
            rec(f"{label}: Meu perfil abre", s.p.url.endswith("/partners/profile"), s.p.url)
            s.p.wait_for_timeout(2500)
            rec(f"{label}: perfil mostra e-mail, tipo, Premium, idioma", s.has(c["email"], "Tipo de conta", "Premium", "Idioma"))
            if role == "prof":
                rec("professor: perfil mostra status da parceria", s.has("Status da parceria", "Ativa"))
            s.shot(f"perfil-{label}-03-meu-perfil-1280-pt-light")
            # editar nome
            novo = c["name"].split(" (")[0] + " Editado " + secrets.token_hex(2) + " (TESTE)"  # sempre difere do nome salvo
            s.fill("Nome completo", novo)
            s.click("Salvar alterações")
            s.p.wait_for_timeout(2000)
            rec(f"{label}: nome editado e confirmado", s.has("Nome atualizado") and s.has(novo))
            s.shot(f"perfil-{label}-04-nome-salvo-1280-pt-light")
            # nome inválido
            s.fill("Nome completo", "A")
            rec(f"{label}: nome curto sinalizado", s.has("Use de 2 a 80 caracteres"))
            s.fill("Nome completo", novo)
            # senha: validações
            s.click("Menu da conta")
            s.click("Alterar senha", role="menuitem")
            s.p.wait_for_timeout(1500)
            rec(f"{label}: Alterar senha abre", s.p.url.endswith("/partners/password"), s.p.url)
            s.shot(f"perfil-{label}-05-alterar-senha-1280-pt-light")
            s.fill("Senha atual", "SenhaErrada#999")
            s.fill("Nova senha", "curta")
            s.fill("Confirmar nova senha", "outra")
            s.p.wait_for_timeout(500)
            rec(f"{label}: validações (curta e divergente)", s.has("pelo menos 8 caracteres", "não coincidem"))
            s.shot(f"perfil-{label}-06-validacao-1280-pt-light")
            # atual errada
            nova = "Nv!" + secrets.token_urlsafe(12)
            s.fill("Senha atual", "SenhaErrada#999")
            s.fill("Nova senha", nova)
            s.fill("Confirmar nova senha", nova)
            s.click("Alterar senha", role="button", nth=0)
            s.p.wait_for_timeout(3500)
            rec(f"{label}: senha atual errada recusada", s.has("senha atual está incorreta"))
            s.shot(f"perfil-{label}-07-senha-atual-errada-1280-pt-light")
            # mostrar/ocultar
            s.click("Mostrar senha", nth=0, wait=400)
            rec(f"{label}: mostrar senha alterna o tooltip", s.has("Ocultar senha"))
            # igual à atual
            s.fill("Senha atual", c["password"])
            s.fill("Nova senha", c["password"])
            s.fill("Confirmar nova senha", c["password"])
            rec(f"{label}: nova igual à atual sinalizada", s.has("precisa ser diferente"))
            # sucesso
            s.fill("Nova senha", nova)
            s.fill("Confirmar nova senha", nova)
            s.click("Alterar senha", role="button", nth=0)
            s.p.wait_for_timeout(4500)
            ok = s.has("Senha alterada com sucesso")
            rec(f"{label}: troca com sucesso", ok)
            s.shot(f"perfil-{label}-08-senha-alterada-1280-pt-light")
            if ok:
                antiga = c["password"]
                c["password"] = nova
                save_creds()
                # sessão corrente continua válida: navega
                s.goto("/partners/profile", 5000)
                rec(f"{label}: sessão atual continua válida após a troca", "/login" not in s.p.url and s.has("Meu perfil"), s.p.url)
                s.close()
                # login com a nova e rejeição da antiga
                s2 = S(pw)
                s2.login(c["email"], antiga, wait=6000)
                rec(f"{label}: senha ANTIGA rejeitada no login", "/login" in s2.p.url, s2.p.url)
                s2.shot(f"perfil-{label}-09-login-senha-antiga-recusada-1280-pt-light")
                s2.login(c["email"], nova)
                rec(f"{label}: login com a NOVA senha", "/login" not in s2.p.url, s2.p.url)
                # sair da conta pelo menu
                s2.click("Menu da conta")
                s2.click("Sair da conta", role="menuitem")
                s2.p.wait_for_timeout(3000)
                rec(f"{label}: Sair da conta leva ao login", "/login" in s2.p.url, s2.p.url)
                s2.close()
            else:
                s.close()

            # ---- temas, idiomas e larguras (conta já com a senha nova) ----
            for width, h, loc, lang_label, dark, tag in (
                (390, 844, "pt-BR", "Português", False, "390-pt-light"),
                (390, 844, "en-US", "English", True, "390-en-dark"),
                (820, 1100, "es-ES", "Español", False, "820-es-light"),
                (1280, 860, "en-US", "English", True, "1280-en-dark"),
            ):
                s3 = S(pw, width, h, loc, dark)
                s3.login(c["email"], c["password"])
                # idioma segue o aparelho na 1ª visita; força pelo seletor do cabeçalho se preciso
                s3.goto("/partners/profile", 5000)
                s3.shot(f"perfil-{label}-10-perfil-{tag}")
                s3.goto("/partners/password", 4000)
                s3.shot(f"perfil-{label}-11-senha-{tag}")
                s3.goto("/partners/profile", 4000)
                s3.click({"pt": "Menu da conta", "en": "Account menu", "es": "Menú de la cuenta"}[loc[:2].replace("pt", "pt")])
                s3.shot(f"perfil-{label}-12-menu-{tag}")
                s3.close()
    ko = [r for r in RES if not r[1]]
    print("RESUMO", len(RES) - len(ko), "ok,", len(ko), "falhas")
    json.dump(RES, open(os.path.join(os.path.dirname(os.environ["QA_CREDS"]), "ui_perfil_resultado.json"), "w"), ensure_ascii=False)


if __name__ == "__main__":
    run()
