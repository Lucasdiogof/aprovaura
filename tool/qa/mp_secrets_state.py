"""Estado dos secrets MP_* no Supabase (nomes + comparacao de hash SHA256 com o cofre; nunca valores)."""
import sys,json,hashlib,subprocess,urllib.request; sys.path.insert(0,'.'); sys.path.insert(0,'../../scripts/i18n')
from mp_real_lib import vget
import _db
_db.run("select 1"); pat=_db._pat
def api(m,p,b=None):
    r=urllib.request.Request("https://api.supabase.com/v1/projects/cesuqfgrtcitatxvokez"+p,data=json.dumps(b).encode() if b is not None else None,method=m,headers={"Authorization":"Bearer "+pat,"Content-Type":"application/json","User-Agent":"curl/8"})
    return json.load(urllib.request.urlopen(r))
if __name__=="__main__":
    sh=lambda v:hashlib.sha256(v.encode()).hexdigest()
    ref={"MP_ACCESS_TOKEN":vget("mercadopago.aprovaura.production.app-access-token"),"MP_WEBHOOK_SECRET":vget("mercadopago.aprovaura.production.app-webhook-secret")}
    for s in api("GET","/secrets"):
        if s["name"].startswith("MP_") or s["name"]=="PORTAL_BACK_URL":
            h=s.get("value") ; print(s["name"], ("len/hash-match-vault=%s"%(h==sh(ref[s["name"]]))) if s["name"] in ref else "")
