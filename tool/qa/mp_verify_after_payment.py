"""Verificacao POS-PAGAMENTO do checkout de TESTE do Mercado Pago. Segredos so pelo cofre, nunca impressos.
Somente leitura, exceto: --refund, --cancel-sub (dinheiro/assinatura de TESTE) e o replay idempotente de um evento sandbox ja processado.
Pre-requisito: mp_prepare_checkout.py (grava _mp_state.json).
Uso: python mp_verify_after_payment.py [--payment-id N] [--refund] [--cancel-sub]   (sem pagamento ainda = dry-run)
Saida: PASS/FAIL/SKIP por item (a-g); codigo de saida 1 se algum FAIL."""
import sys, os, json, time, hashlib, urllib.request, urllib.error, urllib.parse
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, '..', '..', 'scripts', 'i18n'))
from mp_real_lib import vget, mp
import _db

STATE = os.path.join(HERE, '_mp_state.json')
P = "mercadopago.aprovaura."
REF = "cesuqfgrtcitatxvokez"
WEBHOOK_URL = "https://%s.supabase.co/functions/v1/mp-webhook" % REF
q = _db.run


def snapshot(uid):
    """Agregados que o teste NAO pode alterar (tudo exceto o usuario de teste e os eventos sandbox)."""
    return q("""select jsonb_build_object(
      'payments_all', (select jsonb_build_object('n', count(*), 'gross', coalesce(sum(gross_cents),0)) from payments),
      'ledger', (select jsonb_build_object('n', count(*), 'sum', coalesce(sum(amount_cents),0)) from commission_ledger),
      'entitlements_others', (select coalesce(jsonb_object_agg(k, c), '{}') from (select source||':'||state k, count(*) c from entitlements where user_id <> '%(u)s' group by 1) t),
      'subs_others', (select coalesce(jsonb_object_agg(k, c), '{}') from (select provider||':'||environment k, count(*) c from provider_subscriptions where user_id <> '%(u)s' group by 1) t),
      'events_production', (select count(*) from payment_events where environment = 'production'),
      'events_sandbox', (select count(*) from payment_events where provider = 'mercadopago' and environment = 'sandbox'),
      'conflicts', (select count(*) from payment_conflicts),
      'tokens', (select count(*) from purchase_account_tokens)) j""" % {'u': uid})[0]['j']


R = []


def rec(k, ok, msg):  # ok: True / False / None (skip)
    R.append((k, ok))
    print("%-5s %s | %s" % ("PASS" if ok else "SKIP" if ok is None else "FAIL", k, msg))


def get(url):
    return json.load(urllib.request.urlopen(urllib.request.Request(url, headers={"Authorization": "Bearer " + _db._pat, "User-Agent": "curl/8"}), timeout=40))


def logs_webhook(since):
    """Chamadas ao mp-webhook (status HTTP) pelos Logs do Supabase (sem corpo nem cabecalhos)."""
    sql = ("select timestamp, response.status_code as sc from function_edge_logs cross join unnest(metadata) as m "
           "cross join unnest(m.response) as response where m.function_id is not null and event_message like '%mp-webhook%' "
           "and timestamp > timestamp '" + since.replace('T', ' ').rstrip('Z') + "' order by timestamp desc limit 20")
    try:
        return get("https://api.supabase.com/v1/projects/%s/analytics/endpoints/logs.all?sql=%s" % (REF, urllib.parse.quote(sql))).get("result", [])
    except Exception as e:
        return "erro:%s" % getattr(e, 'code', e)


def main():
    a = sys.argv[1:]
    st = json.load(open(STATE)); uid = st['qa_user_id']; tok = vget(P + "sandbox.app-test-access-token-2026-12")
    q("select 1")  # carrega o PAT
    sh = lambda v: hashlib.sha256(v.encode()).hexdigest()
    # (a) pagamento pela API oficial
    pid = a[a.index('--payment-id') + 1] if '--payment-id' in a else None
    if not pid:
        s, j = mp("GET", "/v1/payments/search?sort=date_created&criteria=desc&external_reference=" + st['purchase_token'], tok)
        ps = j.get('results', []) if s == 200 else []
        ok = [p for p in ps if p['status'] == 'approved']
        pid = str((ok or ps or [{}])[0].get('id') or '') or None
    pay = mp("GET", "/v1/payments/" + pid, tok)[1] if pid else None
    rec("a.pagamento aprovado (API oficial)", None if not pay else pay.get('status') == 'approved',
        "sem pagamento para este external_reference ainda (dry-run)" if not pay else
        "id=%s status=%s/%s metodo=%s valor=%s" % (pid, pay['status'], pay.get('status_detail'), pay.get('payment_method_id'), pay.get('transaction_amount')))
    pre = mp("GET", "/preapproval/" + st['pre_id'], tok)[1]
    print("      preapproval %s status=%s | preferencia %s" % (st['pre_id'], pre.get('status'), st['pref_id']))
    # (c) collector
    sec = {s['name']: s.get('value') for s in get("https://api.supabase.com/v1/projects/%s/secrets" % REF)}
    col = str(st['collector_id']); me = mp("GET", "/users/me", tok)[1]
    rec("c.collector = conta vendedora de TESTE", str(me.get('id')) == col and 'test_user' in (me.get('tags') or []),
        "token=%s tag test_user collector_preferencia=%s" % (me.get('id'), col))
    rec("c.MP_SANDBOX_COLLECTOR_ID (Supabase) == collector real", sec.get('MP_SANDBOX_COLLECTOR_ID') == sh(col), "hash do secret confere com o collector da preferencia")
    for k in ('MP_SANDBOX_ACCESS_TOKEN', 'MP_SANDBOX_WEBHOOK_SECRET'):
        print("      secret %s no Supabase: %s" % (k, "presente" if k in sec else "AUSENTE (webhook nao processa sandbox sem ele)"))
    if pay:
        pc = str(pay.get('collector_id') or (pay.get('collector') or {}).get('id'))
        rec("c.pagamento.collector == collector", pc == col, "pagamento.collector=%s live_mode=%s (vendedor de teste opera live_mode=true; ambiente = collector)" % (pc, pay.get('live_mode')))
        rec("c.sem cobranca real: pagador = comprador de teste", str((pay.get('payer') or {}).get('id')) == str(st['buyer_id']), "payer=%s esperado=%s" % ((pay.get('payer') or {}).get('id'), st['buyer_id']))
    # (b) webhook real
    ev = q("select event_id,type,status,last_error,original_ref,occurred_at from payment_events where provider='mercadopago' and environment='sandbox' and received_at >= '%s' order by id" % st['created_at'])
    lg = logs_webhook(st['created_at'])
    print("      logs mp-webhook desde a preparacao:", lg if isinstance(lg, str) else [(x.get('timestamp'), x.get('sc')) for x in lg][:8])
    rec("b.evento sandbox registrado/processado pelo webhook REAL", None if not pay else bool(ev) and all(e['status'] == 'processed' for e in ev),
        "%d evento(s): %s" % (len(ev), [(e['type'], e['status'], e['last_error']) for e in ev]))
    try:
        urllib.request.urlopen(urllib.request.Request(WEBHOOK_URL + "?data.id=1", data=b'{"type":"payment","data":{"id":"1"}}', method="POST",
                               headers={"content-type": "application/json"}), timeout=30); c = 200
    except urllib.error.HTTPError as e:
        c = e.code
    rec("b.webhook recusa chamada sem assinatura", c == 401, "HTTP %s" % c)
    # (d) Premium
    ents = q("select state,plan,ends_at,external_ref from entitlements where user_id='%s' and source='web'" % uid)
    live = [e for e in ents if e['state'] in ('active', 'canceled', 'grace') and e['ends_at'] and e['ends_at'] > time.strftime('%Y-%m-%dT%H:%M:%S')]
    rec("d.Premium liberado ao usuario de teste (web, ref sandbox:*)", None if not pay else bool(live) and all(e['external_ref'].startswith('sandbox:') for e in live),
        "entitlements web: %s" % [(e['state'], e['plan'], e['ends_at'], e['external_ref'][:22]) for e in ents])
    # (e) idempotencia + financeiro
    cnt = lambda: q("select (select count(*) from entitlements where user_id='%s') e,(select count(*) from payment_events where provider='mercadopago' and environment='sandbox') v,"
                    "(select count(*) from provider_subscriptions where user_id='%s') s" % (uid, uid))[0]
    sub = q("select plan,state,period_end from provider_subscriptions where environment='sandbox' and original_ref='%s'" % ev[0]['original_ref'].replace("'", '')) if ev else []
    if ev and sub:
        e0, s0, c0 = ev[0], sub[0], cnt()
        r = q("select payments_ingest_event('mercadopago','sandbox','%s','%s','%s'::timestamptz,'%s'::uuid,'%s','%s','%s',null,%s,null,null,null) r" % (
            e0['event_id'].replace("'", ''), e0['type'].replace("'", ''), e0['occurred_at'], st['purchase_token'], e0['original_ref'].replace("'", ''),
            s0['plan'], s0['state'], "'%s'::timestamptz" % s0['period_end'] if s0['period_end'] else 'null'), write=True)[0]['r']
        rec("e.idempotencia: mesmo evento reenviado nao duplica", r.get('duplicate') is True and cnt() == c0, "resposta=%s contagens %s -> %s" % (r, c0, cnt()))
    else:
        rec("e.idempotencia", None, "sem evento processado ainda")
    n = q("select count(*) n from payments where provider='mercadopago' and external_id='%s'" % (pid or 'x'))[0]['n']
    rec("e.sandbox NAO gera receita/comissao (so producao)", n == 0, "linhas em payments para este id = %s (ledger conferido em g)" % n)
    # (f) reembolso / cancelamento (opt-in; so recursos de teste)
    if '--refund' in a and pid:
        s, j = mp("POST", "/v1/payments/%s/refunds" % pid, tok, {}, headers={"X-Idempotency-Key": "mpverify-refund-" + pid})
        rec("f.reembolso sandbox", s in (200, 201), "HTTP %s %s" % (s, {k: j.get(k) for k in ('id', 'status', 'message')}))
    else:
        rec("f.reembolso", None, "use --refund depois de aprovar")
    if '--cancel-sub' in a:
        s, j = mp("PUT", "/preapproval/" + st['pre_id'], tok, {"status": "cancelled"})
        rec("f.cancelamento da assinatura sandbox", s == 200 and j.get('status') == 'cancelled', "HTTP %s status=%s" % (s, j.get('status')))
    else:
        rec("f.cancelamento", None, "use --cancel-sub")
    # (g) nada afetou usuarios reais nem producao
    now, b = snapshot(uid), st['baseline']
    same = {k: now[k] == b[k] for k in ('payments_all', 'ledger', 'entitlements_others', 'subs_others', 'events_production', 'conflicts')}
    rec("g.agregados de producao/usuarios reais inalterados", all(same.values()),
        "%s | eventos sandbox %s -> %s | tokens de compra %s -> %s" % (same, b['events_sandbox'], now['events_sandbox'], b['tokens'], now['tokens']))
    bad = [x for x in R if x[1] is False]
    print("\nRESUMO: %d PASS, %d SKIP, %d FAIL" % (sum(1 for x in R if x[1]), sum(1 for x in R if x[1] is None), len(bad)))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
