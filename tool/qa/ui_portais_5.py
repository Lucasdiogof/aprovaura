"""Homologação pela UI real, parte 5: recuperação de senha, e-mail não confirmado, exclusão de conta, login social."""
from ui_portais_lib import *

NEW = PASSWORD + "x9"
psql("delete from auth.users where email in ('aluno-rec@ui.test','aluno-nc@ui.test','aluno-del@ui.test')")
mk_user("aluno-rec@ui.test", "Aluno Rec", "alunorec")
purge_mail()

# F12: recuperação de senha
a = Session(width=1280)
a.open("/login", 7000)
a.click_text("Esqueci"); a.page.wait_for_timeout(2500); a.enable_semantics()
print("F12 inputs", inputs(a), [l for l in labels(a) if len(l) < 70][:12])
type_into(a, a.page.locator("input").first, "aluno-rec@ui.test")
a.page.keyboard.press("Enter"); a.page.wait_for_timeout(5000); a.enable_semantics()
m = mails("aluno-rec@ui.test")
code = re.search(r"(\d{6})", m[0]["text"]).group(1) if m else None
fill(a, "000000", code)
a.page.keyboard.press("Enter"); a.page.wait_for_timeout(8000); a.enable_semantics()
shot(a, "F12_nova_senha")
print("F12 pos-codigo", a.page.url, inputs(a), [l for l in labels(a) if len(l) < 70][:12])
ins = a.page.locator("input")
type_into(a, ins.nth(0), NEW)
type_into(a, ins.nth(1), NEW)
a.page.keyboard.press("Enter"); a.page.wait_for_timeout(2000)
try:
    a.click_text("Salvar", timeout=2500)
except Exception:
    pass
a.page.wait_for_timeout(8000); a.enable_semantics()
shot(a, "F12_pos_troca")
a.close()
r = api("POST", "/auth/v1/token?grant_type=password", {"email": "aluno-rec@ui.test", "password": NEW}, key=K["anon"])
old = api("POST", "/auth/v1/token?grant_type=password", {"email": "aluno-rec@ui.test", "password": PASSWORD}, key=K["anon"])
rec("F12 recuperação de senha pela UI: código por e-mail, nova senha vale e a antiga deixa de valer", "PASSOU" if "access_token" in r and "_status" in old else "FALHOU", f"nova={'access_token' in r} antiga_recusada={'_status' in old}")

# F13: e-mail não confirmado -> volta à tela do código; depois do código entra
purge_mail()
n = cadastra_aluno("Aluno NC", "aluno_nc", "aluno-nc@ui.test", psql("select referral_code from partners where display_name='Prof Alfa UI'"))
n.close()
s = Session(width=1280)
login_ui(s, "aluno-nc@ui.test", path="/login", wait=9000)
shot(s, "F13_nao_confirmado")
ok13 = has(s, "Código de 6 dígitos") or "confirmar-email" in s.page.url
rec("F13 login com e-mail não confirmado leva à tela do código (não entra no app)", "PASSOU" if ok13 else "FALHOU", s.page.url + " " + str([l for l in labels(s) if len(l) < 70][:6]))
mm = mails("aluno-nc@ui.test", wait=8)
if mm:
    fill(s, "000000", re.search(r"(\d{6})", mm[0]["text"]).group(1))
    s.page.keyboard.press("Enter"); s.page.wait_for_timeout(9000); s.enable_semantics()
prova=psql("select method from email_verifications v join auth.users u on u.id=v.user_id where u.email='aluno-nc@ui.test'")
rec("F13b código real confirma o e-mail (prova gravada) e libera o acesso ao app", "PASSOU" if prova=="otp" and has(s,"Perfil") else "FALHOU", f"prova={prova!r}")
s.close()

# F14: exclusão de conta pela UI (aluno vinculado ao Alfa)
mk_user("aluno-del@ui.test", "Aluno Del", "alunodel")
psql("insert into partner_links (partner_id, student_id, source) select p.id, u.id, 'signup' from partners p, auth.users u where p.display_name='Prof Alfa UI' and u.email='aluno-del@ui.test' on conflict do nothing")
before = psql("select count(*) from payments where partner_id is not null")
d = Session(width=1280)
login_ui(d, "aluno-del@ui.test", path="/login", wait=10000)
d.click_text("Perfil"); d.page.wait_for_timeout(2500)
print("F14 perfil", [l for l in labels(d) if "xclu" in l or "conta" in l.lower()][:8])
d.click_text("Excluir"); d.page.wait_for_timeout(2500); d.enable_semantics()
shot(d, "F14a_excluir")
print("F14 dialogo", inputs(d), [l for l in labels(d) if len(l) < 100][:14])
d.click_text("Excluir conta"); d.page.wait_for_timeout(9000); d.enable_semantics()
shot(d, "F14b_pos_exclusao")
gone = psql("select count(*) from auth.users where email='aluno-del@ui.test'")
aggr = psql("select count(*) from payments where partner_id is not null")
rec("F14 aluno exclui a própria conta pela UI (Edge delete-account); sai do app e a conta some", "PASSOU" if gone == "0" and ("login" in d.page.url or has(d, "Entrar")) else "FALHOU", f"restam={gone} url={d.page.url}")
rec("F14b exclusão preserva o histórico financeiro dos professores (pagamentos/comissões)", "PASSOU" if aggr == before else "FALHOU", f"antes={before} depois={aggr}")
d.close()
# F15: login social
g = Session(width=1280)
g.open("/login", 7000)
rec("F15a botões Google/Apple presentes na tela de login", "PASSOU" if has(g, "Google") and has(g, "Apple") else "FALHOU", str([l for l in labels(g) if "oogle" in l or "pple" in l]))
g.close()
print("RESULTADOS", len(RESULTS))
