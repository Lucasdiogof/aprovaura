"""Homologação pela UI real, parte 4: ativação/desativação, financeiro (repasse, reversão, conciliação), recuperação de
senha, e-mail não confirmado, exclusão de conta, login social. Pré-requisito: partes 1-3 (+ pagamentos semeados)."""
from ui_portais_lib import *


def admin_fin(tab):
    s = Session(width=1280)
    login_ui(s, "admin@ui.test")
    s.click_text("Financeiro"); s.page.wait_for_timeout(3500)
    s.click_text(tab); s.page.wait_for_timeout(3500)
    return s


# F11: financeiro
pay = psql("select count(*) from payments where external_id like 'ui-pay-%'")
s = admin_fin("Repasses")
opened = False
n = s.page.locator("flt-semantics[role='button']").filter(has_text=re.compile(r"^\s*Registrar repasse")).count()
for i in range(n):
    s.page.locator("flt-semantics[role='button']").filter(has_text=re.compile(r"^\s*Registrar repasse")).nth(i).click()
    s.page.wait_for_timeout(2000); s.enable_semantics()
    if has(s, "Registrar repasse"):
        opened = True; break
    s.click_text("Cancelar"); s.page.wait_for_timeout(1500)
shot(s, "F11a_registrar_repasse")
if opened:
    fill(s, "Valor pago", "5,00")
    fill(s, "Referência do Pix", "PIX-UI-TESTE-1")
    s.click_text("Continuar"); s.page.wait_for_timeout(2500); s.enable_semantics()
    shot(s, "F11b_confirmar")
    try:
        s.click_text("Confirmar", timeout=3000)
    except Exception:
        pass
    s.page.wait_for_timeout(4000)
pp = psql("select p.status||'/'||p.amount_cents from payouts p join partners a on a.id=p.partner_id order by p.created_at desc limit 1")
rec("F11a admin registra repasse manual (Pix) pela UI", "PASSOU" if opened and pp.startswith("paid/") else "FALHOU", f"aberto={opened} repasse={pp}")
s.enable_semantics()
shot(s, "F11c_repasses")
# reverter pela UI
try:
    s.click_text("Reverter", timeout=4000); s.page.wait_for_timeout(1500); s.enable_semantics()
    fill(s, "Motivo", "Estorno de teste UI")
    s.click_text("Reverter"); s.page.wait_for_timeout(4000)
except Exception as e:
    print("reverter", str(e)[:100])
pp2 = psql("select p.status||'/'||coalesce(p.reverse_reason,'') from payouts p join partners a on a.id=p.partner_id order by p.created_at desc limit 1")
rec("F11b admin reverte o repasse com motivo (estado reversed preservado; nada apagado)", "PASSOU" if pp2.startswith("reversed/") else "FALHOU", pp2)
cnt = psql("select count(*) from payouts")
rec("F11c rastro financeiro: o repasse continua na tabela após a reversão", "PASSOU" if int(cnt or 0) >= 1 else "FALHOU", cnt)
s.close()

# conciliação por CSV
s = admin_fin("Conciliação")
shot(s, "F11d_conciliacao")
csv = "SOURCE_ID,TRANSACTION_AMOUNT,FEE_AMOUNT,TAX,CURRENCY,DATE\nui-pay-2,29.90,1.20,0,BRL,2026-12-01"
try:
    fill(s, "Conteúdo do relatório", csv)
    s.click_text("Importar e conferir"); s.page.wait_for_timeout(4500); s.enable_semantics()
    shot(s, "F11e_conciliacao_resultado")
    print("CONC", [l for l in labels(s) if len(l)<110][:40])
    ok_imp = has(s, "ui-pay-2") or has(s, "Aplicar") or has(s, "conferid")
    try:
        s.click_text("Aplicar", timeout=3000); s.page.wait_for_timeout(4000)
    except Exception:
        pass
except Exception as e:
    ok_imp = False; print("conc", str(e)[:150])
r = psql("select reconciliation_status||'/'||settlement_status from payments where external_id='ui-pay-2'")
rec("F11d conciliação: CSV colado, conferido e aplicado pela UI", "PASSOU" if ok_imp and r.startswith("reconc") else "FALHOU", f"ok_imp={ok_imp} status={r}")
s.close()
t = Session(width=1280)
login_ui(t, "profalfa@ui.test")
t.click_text("Financeiro"); t.page.wait_for_timeout(3500); t.enable_semantics()
shot(t, "F11e_prof_financeiro")
rec("F11e professor vê o Financeiro próprio (saldo/recebido) sem dados de outros", "PASSOU" if has(t, "Saldo a receber") and not has(t, "Prof Beta") else "FALHOU")
t.close()

