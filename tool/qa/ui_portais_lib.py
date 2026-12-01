"""Apoio da homologação dos portais pela INTERFACE REAL (Flutter web + Chrome/Playwright) contra o stack Supabase LOCAL
(GoTrue real, Mailpit, Edge Functions reais). Nunca toca produção. Contas @ui.test, senha de teste só deste banco local."""
import json, os, re, subprocess, sys, time, urllib.request, urllib.parse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import qa_lib
from qa_lib import Session, PASSWORD, labels

# O Playwright síncrono só admite UMA instância por processo: todas as Sessions compartilham a mesma.
_pw = qa_lib.sync_playwright().start()


class _SharedPw:
    def __getattr__(self, n):
        return getattr(_pw, n)

    def start(self):
        return self

    def stop(self):
        pass


qa_lib.sync_playwright = lambda: _SharedPw()
qa_lib.BASE = "http://127.0.0.1:8080"          # a origem permitida pelo GoTrue local (site_url/redirects)
MAIL = "http://127.0.0.1:56324"
TMP = os.environ.get("TEMP", ".")
SHOTS = os.path.join(TMP, "shots")
os.makedirs(SHOTS, exist_ok=True)
K = json.load(open(os.path.join(TMP, "keys_local.json")))
API = "http://127.0.0.1:56321"
RESULTS = []


def api(method, path, body=None, key=None, token=None):
    h = {"apikey": key or K["service"], "Authorization": "Bearer " + (token or key or K["service"]), "Content-Type": "application/json"}
    r = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if body is not None else None, headers=h)
    try:
        return json.load(urllib.request.urlopen(r))
    except urllib.error.HTTPError as e:
        return {"_status": e.code, "_body": e.read().decode()[:300]}


def psql(sql):
    r = subprocess.run(["docker", "exec", "-i", "supabase_db_aura-qa", "psql", "-U", "postgres", "-tA", "-v", "ON_ERROR_STOP=1"], input=sql.encode(), capture_output=True)
    if r.returncode:
        raise RuntimeError(r.stderr.decode()[:300])
    return r.stdout.decode().strip()


def mk_user(email, name, username, confirmed=True):
    u = api("POST", "/auth/v1/admin/users", {"email": email, "password": PASSWORD, "email_confirm": confirmed, "user_metadata": {"name": name, "username": username}})
    if confirmed:
        psql(f"insert into email_verifications (user_id, method, verified_at) values ('{u['id']}','otp',now()) on conflict do nothing")
    return u["id"]


def purge_mail():
    urllib.request.urlopen(urllib.request.Request(f"{MAIL}/api/v1/messages", method="DELETE"))


def mails(to, wait=15):
    """Mensagens do Mailpit para o endereço (mais nova primeiro), com texto completo."""
    end = time.time() + wait
    while True:
        q = urllib.parse.quote(f"to:{to}")
        res = json.load(urllib.request.urlopen(f"{MAIL}/api/v1/search?query={q}"))
        if res["messages"] or time.time() > end:
            break
        time.sleep(1)
    out = []
    for m in res["messages"]:
        d = json.load(urllib.request.urlopen(f"{MAIL}/api/v1/message/{m['ID']}"))
        out.append({"subject": d["Subject"], "text": d.get("Text", ""), "html": d.get("HTML", ""), "created": d["Date"]})
    return out


def rec(flow, status, detail=""):
    """status: PASSOU | FALHOU | CORRIGIDO | PENDENTE-DONO"""
    RESULTS.append((flow, status, detail))
    print(f"[{status}] {flow}" + (f" - {detail}" if detail else ""))


def shot(s, name):
    s.page.screenshot(path=os.path.join(SHOTS, name + ".png"))


def type_into(s, loc, value):
    """Foca e digita de verdade (o fill() às vezes não chega ao controller do Flutter); confere o valor."""
    h = loc.element_handle()  # o aria-label muda depois de digitar: resolve o elemento uma vez só
    for _ in range(3):
        h.click()
        s.page.keyboard.press("Control+A")
        s.page.keyboard.type(value, delay=8)
        s.page.wait_for_timeout(250)
        if h.input_value() == value:
            return
    raise RuntimeError("campo não aceitou o valor")


def login_ui(s, email, password=PASSWORD, path="/partners", wait=9000):
    s.open(path, 8000)
    type_into(s, s.page.locator("input").nth(0), email)
    type_into(s, s.page.locator("input").nth(1), password)
    s.page.keyboard.press("Enter")
    s.page.wait_for_timeout(1500)
    if "/login" in s.page.url:  # Enter não bastou (formulário só habilita após o último campo): clica em Entrar
        try:
            s.click_text("Entrar", timeout=3000)
        except Exception:
            pass
    s.page.wait_for_timeout(wait)
    s.enable_semantics()
    return s.page.url


def body_text(s):
    return s.text()


def has(s, *needles):
    t = s.text().lower()
    return all(n.lower() in t for n in needles)


def inputs(s):
    s.enable_semantics()
    return s.page.evaluate("[...document.querySelectorAll('input,textarea')].map(e=>[e.type,e.getAttribute('aria-label')||''])")


def fill(s, label, value):
    s.enable_semantics()
    el = s.page.locator(f"input[aria-label*=\"{label}\"], textarea[aria-label*=\"{label}\"]").first
    type_into(s, el, value)


def sql_scalar(q):
    return psql(q)


def cadastra_aluno(nome, user, email, code):
    """Cadastro pela UI com ?ref= do professor; devolve a sessão parada na tela do código."""
    a = Session(width=1280)
    a.open("/cadastro?ref=" + code, 7000)
    fill(a, "Seu nome", nome)
    fill(a, "Nome de usuário", user)
    fill(a, "seuemail", email)
    fill(a, "Digite sua senha", PASSWORD)
    fill(a, "Confirmar senha", PASSWORD)
    a.page.locator("flt-semantics[role='checkbox']").first.click()
    a.page.wait_for_timeout(500)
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


def abre_conta(a):
    a.click_text("Perfil")
    a.page.wait_for_timeout(2500)
    a.click_text("Minha conta")
    a.page.wait_for_timeout(3000)


def prof_ve(email, senha=PASSWORD, path="Meus alunos"):
    t = Session(width=1280)
    login_ui(t, email, senha)
    t.click_text(path)
    t.page.wait_for_timeout(3500)
    return t
