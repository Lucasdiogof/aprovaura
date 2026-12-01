"""Prepara o checkout hospedado de TESTE do Mercado Pago (sem cobranca real) e deixa a tela pronta no Edge.
Usa a aplicacao de teste (vendedor de teste) e o comprador de teste do cofre. Segredos nunca sao impressos.
Uso: python mp_prepare_checkout.py [--open pre|pref|none]   -> grava tool/qa/_mp_state.json (nao commitar)."""
import sys, os, json, uuid, time, subprocess
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, '..', '..', 'scripts', 'i18n'))
from mp_real_lib import vget, mp
import _db
from mp_verify_after_payment import snapshot, STATE, P, WEBHOOK_URL

PRICE = 19.90  # = payment_catalog monthly (1990 centavos); o webhook so aceita valor do catalogo
BACK = "https://aprovaura.lucksrei.com/minha-assinatura"


def main():
    opn = sys.argv[sys.argv.index('--open') + 1] if '--open' in sys.argv else 'pre'
    tok = vget(P + "sandbox.app-test-access-token-2026-12")
    me = mp("GET", "/users/me", tok)[1]
    assert 'test_user' in (me.get('tags') or []), "token NAO e de usuario de teste - abortado"
    buyer = json.loads(vget(P + "sandbox.test-user-buyer-creds"))
    qa_email = vget("supabase-auth-test.aprovaura.production.qa-redacao-aluno-email").replace("'", "")
    uid = _db.run("select id from auth.users where email='%s'" % qa_email)[0]['id']
    _db.run("insert into purchase_account_tokens(user_id) values ('%s') on conflict do nothing" % uid, write=True)
    ptoken = _db.run("select token from purchase_account_tokens where user_id='%s'" % uid)[0]['token']
    base = snapshot(uid)
    pref = mp("POST", "/checkout/preferences", tok, {
        "items": [{"id": "aprovaura_premium_monthly", "title": "Aprovaura Premium (monthly) - TESTE", "quantity": 1, "currency_id": "BRL", "unit_price": PRICE}],
        "payer": {"email": buyer["email"]}, "external_reference": ptoken, "notification_url": WEBHOOK_URL,
        "back_urls": {"success": BACK, "failure": BACK, "pending": BACK}, "auto_return": "approved"},
        headers={"X-Idempotency-Key": str(uuid.uuid4())})
    pre = mp("POST", "/preapproval", tok, {
        "reason": "Aprovaura Premium (monthly) - TESTE", "external_reference": ptoken, "payer_email": buyer["email"], "back_url": BACK,
        "status": "pending", "auto_recurring": {"frequency": 1, "frequency_type": "months", "transaction_amount": PRICE, "currency_id": "BRL"}},
        headers={"X-Idempotency-Key": str(uuid.uuid4())})
    assert pref[0] == 201 and pre[0] == 201, (pref[0], pre[0])
    st = dict(created_at=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), qa_user_id=uid, purchase_token=ptoken,
              collector_id=pref[1]['collector_id'], app_id=pref[1]['client_id'], buyer_id=buyer['id'], buyer_nickname=buyer['nickname'],
              buyer_email=buyer['email'], pref_id=pref[1]['id'], pref_url=pref[1]['init_point'], pref_sandbox_url=pref[1]['sandbox_init_point'],
              pre_id=pre[1]['id'], pre_url=pre[1]['init_point'], baseline=base)
    json.dump(st, open(STATE, 'w'), indent=1)
    print(json.dumps({k: v for k, v in st.items() if k not in ('purchase_token', 'baseline')}, indent=1))
    url = {'pre': st['pre_url'], 'pref': st['pref_url']}.get(opn)
    if url:
        subprocess.Popen(['powershell', '-NoProfile', '-Command', 'Start-Process msedge -ArgumentList "%s"' % url])


if __name__ == "__main__":
    main()
