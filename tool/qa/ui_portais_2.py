"""Homologação pela UI real, parte 2: portal do professor, cadastro de aluno pelo link, OTP, autorização (adulto e menor com
responsável), acompanhamento, isolamento. Pré-requisito: ui_portais_1.py (professores Alfa e Beta ativos)."""
from ui_portais_lib import *

psql("delete from auth.users where email like 'aluno%@ui.test' and email <> 'aluno-comum@ui.test'")
purge_mail()
alfa_code = psql("select referral_code from partners where display_name='Prof Alfa UI'")
beta_code = psql("select referral_code from partners where display_name='Prof Beta UI'")


def clean_labels(s, n=70):
    return [l for l in labels(s) if len(l) < n]


# F5: navegação do portal do professor
t = Session(width=1280)
login_ui(t, "profalfa@ui.test")
pages = {}
for item in ("Meus alunos", "Estatísticas", "Financeiro", "Minhas indicações", "Minha parceria"):
    try:
        t.click_text(item)
        t.page.wait_for_timeout(2500)
        pages[item] = (t.page.url, clean_labels(t, 60))
        shot(t, "F5_" + item.replace(" ", "_"))
    except Exception as e:
        pages[item] = ("ERRO", str(e)[:100])
for k, v in pages.items():
    print("PAGINA", k, v[0], v[1][:25])
rec("F5 professor navega Meus alunos / Estatísticas / Financeiro / Indicações / Minha parceria", "PASSOU" if all(v[0] != "ERRO" for v in pages.values()) else "FALHOU", str({k: v[0] for k, v in pages.items()}))
has_link = has(t, alfa_code) or any(alfa_code in x for x in labels(t))
t.close()

# F6: cadastro do aluno pelo link do professor (UI) + OTP real
def cadastra_aluno(nome, user, email, code):
    a = Session(width=1280)
    a.open("/cadastro?ref=" + code, 7000)
    fill(a, "Seu nome", nome)
    fill(a, "Nome de usuário", user)
    fill(a, "seuemail", email)
    fill(a, "Digite sua senha", PASSWORD)
    fill(a, "Confirmar senha", PASSWORD)
    a.page.locator("flt-semantics[role='checkbox']").first.click()
    a.page.wait_for_timeout(500)
    shot(a, "F6a_form_preenchido")
    a.click_text("Criar conta")
    a.page.wait_for_timeout(7000)
    a.enable_semantics()
    return a


def confirma_otp(a, email):
    """Digita o código de 6 dígitos que o GoTrue real mandou (Mailpit)."""
    m = mails(email)
    code = re.search(r"(\d{6})", m[0]["text"]).group(1)
    fill(a, "000000", code)
    a.page.keyboard.press("Enter")
    a.page.wait_for_timeout(10000)
    a.enable_semantics()
    return m[0]["subject"]


a1 = cadastra_aluno("Aluno Adulto UI", "aluno_adulto", "aluno-adulto@ui.test", alfa_code)
ok_otp_page = "confirmar-email" in a1.page.url and has(a1, "Código de 6 dígitos")
subj = confirma_otp(a1, "aluno-adulto@ui.test")
rec("F6 cadastro de aluno pelo link do professor e confirmação por OTP real", "PASSOU" if ok_otp_page and "confirmar-email" not in a1.page.url else "FALHOU", a1.page.url + " | e-mail: " + subj)
shot(a1, "F6c_pos_otp")
link = psql("select p.display_name from partner_links l join partners p on p.id=l.partner_id join auth.users u on u.id=l.student_id where u.email='aluno-adulto@ui.test'")
proof = psql("select method from email_verifications v join auth.users u on u.id=v.user_id where u.email='aluno-adulto@ui.test'")
rec("F6b vínculo com o professor indicado e prova de e-mail gravados", "PASSOU" if link == "Prof Alfa UI" and proof == "otp" else "FALHOU", f"vinculo={link!r} prova={proof!r}")
a1.close()


def abre_conta(a):
    a.click_text("Perfil")
    a.page.wait_for_timeout(2500)
    a.click_text("Minha conta")
    a.page.wait_for_timeout(3000)


def prof_ve(email, senha=PASSWORD, nome=None, path="Meus alunos"):
    """Abre o portal do professor e devolve (texto da lista de alunos, sessão)."""
    t = Session(width=1280)
    login_ui(t, email, senha)
    t.click_text(path)
    t.page.wait_for_timeout(3500)
    return t


# F7: aluno ADULTO autoriza pela UI; antes só rótulo pseudônimo, depois o professor vê o nome
t = prof_ve("profalfa@ui.test")
antes = t.text()
t.close()
rec("F7a antes da autorização o professor NÃO vê o nome do aluno", "PASSOU" if "Aluno Adulto UI" not in antes else "FALHOU")
a = Session(width=1280)
login_ui(a, "aluno-adulto@ui.test", "%s" % PASSWORD, path="/login", wait=10000)
abre_conta(a)
a.click_text("Autorizar")
a.page.wait_for_timeout(1500)
shot(a, "F7b_dialogo_autorizar")
a.click_text("Autorizar")  # botão do diálogo (adulto é a faixa padrão)
a.page.wait_for_timeout(4000)
a.enable_semantics()
ativo = has(a, "Ativo", "seu professor vê")
rec("F7b aluno adulto autoriza o acompanhamento pelo cartão em Minha conta", "PASSOU" if ativo else "FALHOU", str([l for l in labels(a) if "professor" in l.lower() or "Desativar" in l]))
shot(a, "F7c_cartao_ativo")
t = prof_ve("profalfa@ui.test")
depois = t.text()
shot(t, "F7d_prof_ve_aluno")
rec("F7c depois da autorização o professor vê o aluno (nome) na lista", "PASSOU" if "Aluno Adulto UI" in depois else "FALHOU", str([l for l in labels(t) if "Aluno" in l][:4]))
t.close()
# revogar pela UI e conferir que some
a.click_text("Desativar")
a.page.wait_for_timeout(3500)
t = prof_ve("profalfa@ui.test")
rec("F7d aluno desativa e o professor deixa de ver o nome", "PASSOU" if "Aluno Adulto UI" not in t.text() else "FALHOU")
t.close()
a.click_text("Ativar")
a.page.wait_for_timeout(3500)
a.close()
print("HOME")
