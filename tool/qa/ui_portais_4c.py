from ui_portais_lib import *
s=Session(width=1280); login_ui(s,"admin@ui.test")
s.click_text("Financeiro"); s.page.wait_for_timeout(3000)
s.click_text("Conciliação"); s.page.wait_for_timeout(3000); s.enable_semantics()
def pick(cur, keys):
    s.click_text(cur); s.page.wait_for_timeout(1200)
    for k in keys: s.page.keyboard.press(k)
    s.page.keyboard.press("Enter"); s.page.wait_for_timeout(1500); s.enable_semantics()
pick("Google Play", ["ArrowUp","ArrowUp"] if False else ["ArrowDown","ArrowDown"])
print("PROV", [l for l in labels(s) if l in ("Apple","Google Play","Mercado Pago")], [l for l in labels(s) if "_" in l and len(l)<30])
csv="SOURCE_ID,TRANSACTION_AMOUNT,FEE_AMOUNT,TAX,CURRENCY,DATE\nui-pay-2,29.90,1.20,0,BRL,2026-12-01"
fill(s,"Conteúdo do relatório",csv); s.click_text("Importar e conferir"); s.page.wait_for_timeout(5000); s.enable_semantics()
print("RES", [l for l in labels(s) if len(l)<120 and ("mercado" in l.lower() or "mp" in l.lower() or "Aplicar" in l or "ui-pay" in l)])
shot(s,"F11d_import_mp")
s.click_text("mercadopago"); s.page.wait_for_timeout(3000); s.enable_semantics()
s.click_text("Aplicar linhas prontas"); s.page.wait_for_timeout(2500); s.enable_semantics()
print("APL", [l for l in labels(s) if len(l)<100][:20])
try:
    s.click_text("Aplicar", timeout=3000)
except Exception as e: print("conf", str(e)[:60])
s.page.wait_for_timeout(5000)
r=psql("select reconciliation_status||'/'||tax_cents||'/'||fee_cents from payments where external_id='ui-pay-2'")
rec("F11d conciliação MP: CSV colado, conferido e linhas prontas aplicadas pela UI", "PASSOU" if r.startswith("reconciled") else "FALHOU", r)
