"""Sonda do mp-webhook DEPLOYADO com segredo real (do cofre) e pagamentos REAIS lidos (somente leitura) da conta.
Prova: HMAC valido aceito (nao 401), invalido 401, e pagamento real de outra origem => 'foreign/ignored' sem efeito."""
import sys,time,hmac,hashlib,uuid,json,urllib.request,urllib.error; sys.path.insert(0,'.')
from mp_real_lib import *
URL="https://cesuqfgrtcitatxvokez.supabase.co/functions/v1/mp-webhook"
pt=vget("mercadopago.aprovaura.production.app-access-token"); sec=vget("mercadopago.aprovaura.production.app-webhook-secret")
def post(id_,type_,secret=sec,sign=True):
    ts=str(int(time.time()*1000)); rid=str(uuid.uuid4())
    v1=hmac.new(secret.encode(),f"id:{id_.lower()};request-id:{rid};ts:{ts};".encode(),hashlib.sha256).hexdigest()
    h={"content-type":"application/json","x-request-id":rid}
    if sign: h["x-signature"]=f"ts={ts},v1={v1}"
    r=urllib.request.Request(URL+"?data.id="+id_,data=json.dumps({"type":type_,"data":{"id":id_}}).encode(),headers=h,method="POST")
    try:
        with urllib.request.urlopen(r,timeout=60) as x: return x.status,x.read().decode()[:200]
    except urllib.error.HTTPError as e: return e.code,e.read().decode()[:200]
s,j=mp("GET","/v1/payments/search?sort=date_created&criteria=desc&limit=5",pt)
rs=[(p["id"],p["status"],p.get("payment_method_id"),p.get("live_mode"),bool(p.get("external_reference"))) for p in j.get("results",[])]
print("pagamentos reais (leitura)",s,rs)
print("sem assinatura",post("1","payment",sign=False))
print("segredo errado",post("1","payment",secret="x"))
print("assinado, id inexistente",post("1","payment"))
for pid,*_ in rs[:3]: print("assinado, pagamento real",pid,post(str(pid),"payment"))
