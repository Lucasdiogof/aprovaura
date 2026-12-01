"""Homologação pela UI real, parte 1: acesso, convite e ativação de professores. Rerodável (limpa as contas @ui.test)."""
from ui_portais_lib import *

psql("delete from auth.users where email like '%@ui.test' and email <> 'admin@ui.test'")
admin = psql("select id from auth.users where email='admin@ui.test'")
if not admin:
    admin = mk_user("admin@ui.test", "Admin UI", "adminui")
psql(f"insert into app_admins (user_id) values ('{admin}') on conflict do nothing; insert into profiles (id,name) values ('{admin}','Admin UI') on conflict do nothing")

# F1: portais exigem login; /admin leva ao portal
s = Session(width=1280)
s.open("/partners", 7000)
ok1 = "login" in s.page.url and "next=" in s.page.url
s.open("/admin", 7000)
ok2 = "login" in s.page.url
rec("F1 /partners e /admin sem sessão exigem login (next preservado)", "PASSOU" if ok1 and ok2 else "FALHOU", s.page.url)
s.close()

# F2: login errado, aluno comum sem acesso ao portal, admin entra
s = Session(width=1280)
url = login_ui(s, "admin@ui.test", "SenhaErrada#1")
rec("F2a senha errada não entra", "PASSOU" if "login" in url and has(s, "incorret") or "login" in url else "FALHOU", url)
shot(s, "F2a_senha_errada")
s.close()
mk_user("aluno-comum@ui.test", "Aluno Comum", "alunocomum")
s = Session(width=1280)
url = login_ui(s, "aluno-comum@ui.test", wait=11000)
shot(s, "F2b_aluno_no_portal")
rec("F2b aluno comum não acessa o portal (/partners)", "PASSOU" if not has(s, "Professores", "Financeiro") else "FALHOU", url + " | " + str([l for l in labels(s) if len(l) < 60][:12]))
s.close()
s = Session(width=1280)
url = login_ui(s, "admin@ui.test")
rec("F2c admin entra em /partners e vê o menu de administração", "PASSOU" if has(s, "Administração", "Professores", "Financeiro", "Auditoria") else "FALHOU", url)
adm = s

# F3: admin cadastra dois professores pela tela
def cadastra(s, nome, user, email):
    s.click_text("Professores")
    s.page.wait_for_timeout(2000)
    s.click_text("Novo professor")
    s.page.wait_for_timeout(1500)
    fill(s, "Nome exibido", nome)
    fill(s, "Nome de usuário", user)
    fill(s, "E-mail", email)
    s.click_text("Cadastrar")
    s.page.wait_for_timeout(1500)
    s.click_text("Cadastrar")
    s.page.wait_for_timeout(8000)


cadastra(adm, "Prof Alfa UI", "profalfa", "profalfa@ui.test")
cadastra(adm, "Prof Beta UI", "profbeta", "profbeta@ui.test")
shot(adm, "F3_lista_professores")
n = psql("select count(*) from partners where display_name in ('Prof Alfa UI','Prof Beta UI') and status='active'")
rec("F3 admin cadastra 2 professores pela UI (Edge admin-provision-partner)", "PASSOU" if n == "2" else "FALHOU", f"{n} parcerias ativas")
inv = {}
for em in ("profalfa", "profbeta"):
    m = mails(em + "@ui.test")
    L = re.findall(r"https?://[^\s\"<>)]+/convite[^\s\"<>)]+", m[0]["text"]) if m else []
    inv[em] = L[0] if L else None
rec("F3b e-mail de convite chega com botão de criar senha (Mailpit)", "PASSOU" if all(inv.values()) else "FALHOU", str({k: bool(v) for k, v in inv.items()}))

# F4: professor ativa pelo convite (cria senha) e entra no portal
def ativa(link, email):
    t = Session(width=1280)
    t.page.goto(link)
    t.page.wait_for_timeout(9000)
    t.enable_semantics()
    fill(t, "Digite sua senha", PASSWORD)
    fill(t, "Confirmar senha", PASSWORD)
    t.click_text("Salvar e entrar")
    t.page.wait_for_timeout(9000)
    t.enable_semantics()
    return t


alfa = ativa(inv["profalfa"], "profalfa@ui.test")
shot(alfa, "F4_alfa_pos_convite")
rec("F4 professor cria a senha pelo convite e cai no portal", "PASSOU" if "/partners" in alfa.page.url else "FALHOU", alfa.page.url + " | " + str([l for l in labels(alfa) if len(l) < 40][:14]))
print("MENU PROF:", [l for l in labels(alfa) if len(l) < 40])
alfa.close()

# F4b: mesmo link reaproveitado não funciona
t = Session(width=1280)
t.page.goto(inv["profalfa"])
t.page.wait_for_timeout(9000)
t.enable_semantics()
rec("F4b link de convite já usado não abre nova sessão", "PASSOU" if not has(t, "Salvar e entrar") or has(t, "expir", "inválid") else "FALHOU", str([l for l in labels(t) if len(l) < 80][:10]))
t.close()

# F4c: login normal do professor (e do professor B depois do convite)
betas = ativa(inv["profbeta"], "profbeta@ui.test")
betas.close()
t = Session(width=1280)
url = login_ui(t, "profalfa@ui.test")
rec("F4c login do professor com e-mail/senha", "PASSOU" if "/partners" in url else "FALHOU", url)
t.close()
adm.close()
print("RESULTADOS", len(RESULTS))
