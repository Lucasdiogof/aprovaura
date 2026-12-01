import json,subprocess,urllib.request,urllib.error,sys,uuid,time
def vget(p):
    o=subprocess.check_output(["powershell","-NoProfile","-ExecutionPolicy","Bypass","-File",r"C:\Users\lucas\.config\claude-secrets\vault.ps1","get","--service","supabase","--project","aprovaura","--environment","production","--purpose",p],text=True).strip().splitlines()[-1]
    return o
SEC=vget("secret-key"); PUB=vget("publishable-key"); PAT=vget("pat")
B="https://cesuqfgrtcitatxvokez.supabase.co"
def http(m,url,key=None,jwt=None,body=None,hdr=None):
    h={"Content-Type":"application/json","User-Agent":"curl/8"}
    if key: h["apikey"]=key
    if jwt: h["Authorization"]="Bearer "+jwt
    if hdr: h.update(hdr)
    r=urllib.request.Request(url,data=json.dumps(body).encode() if body is not None else None,headers=h,method=m)
    try:
        x=urllib.request.urlopen(r); return x.status,x.read().decode()
    except urllib.error.HTTPError as e: return e.code,e.read().decode()
def sql(q):
    r=urllib.request.Request("https://api.supabase.com/v1/projects/cesuqfgrtcitatxvokez/database/query",data=json.dumps({"query":q}).encode(),headers={"Authorization":"Bearer "+PAT,"Content-Type":"application/json","User-Agent":"curl/8"})
    return json.load(urllib.request.urlopen(r))
tag=uuid.uuid4().hex[:8]; users={}
def mk(name,legacy=False):
    em=f"gatetest_{name}_{tag}@example.invalid"; pw=uuid.uuid4().hex+"Aa1!"
    s,t=http("POST",B+"/auth/v1/admin/users",SEC,SEC,{"email":em,"password":pw,"email_confirm":True})
    uid=json.loads(t)["id"]
    sql(f"insert into email_verifications (user_id, verified_at, method) values ('{uid}', now(), 'otp') on conflict do nothing; insert into profiles (id,name,username) values ('{uid}','Gate Test {name}','gt_{name}_{tag}') on conflict do nothing;")
    if legacy: sql(f"update auth.users set created_at = '2026-11-01' where id='{uid}'")
    s,t=http("POST",B+"/auth/v1/token?grant_type=password",PUB,None,{"email":em,"password":pw})
    users[name]=(uid,json.loads(t)["access_token"]); return uid
res=[]
def chk(label,m,path,who,hdr,exp,body=None):
    jwt=users[who][1] if who in users else None
    s,t=http(m,B+path,PUB,jwt,body,hdr)
    ok=(s in exp) ; res.append((ok,label,s,t[:90].replace("\n"," ")))
H0={}; H13={"x-aura-client":"1.3.0"}; HF={"x-aura-client":"fake"}
try:
    mk("trial"); mk("expired"); mk("legacy",True); mk("courtesy"); mk("fresh")
    # trial via app flow
    for n in ("trial","expired","courtesy"): http("POST",B+"/rest/v1/rpc/get_my_access",PUB,users[n][1],{})
    sql(f"update entitlements set state='expired' where user_id='{users['expired'][0]}' and source='trial';")
    sql(f"insert into entitlements (user_id,source,state,plan,starts_at,ends_at) values ('{users['courtesy'][0]}','courtesy','active','monthly',now(),now()+interval '1 day');")
    sql(f"delete from entitlements where user_id='{users['courtesy'][0]}' and source='trial';")
    paths={"questions":("GET","/rest/v1/questions?select=id&limit=1"),"servable":("GET","/rest/v1/servable_questions?select=id&limit=1"),
      "dossiers":("GET","/rest/v1/dossiers?select=id&limit=1"),"essay_themes":("GET","/rest/v1/essay_themes?select=id&limit=1"),
      "qtrans":("GET","/rest/v1/question_translations?select=question_id&limit=1"),
      "rpc_catalog":("POST","/rest/v1/rpc/get_catalog_questions"),"rpc_dossiers":("POST","/rest/v1/rpc/get_dossiers"),"rpc_themes":("POST","/rest/v1/rpc/list_essay_themes_for_user")}
    qid=sql("select catalog_node_id from questions limit 1")[0]["catalog_node_id"]
    for k,(m,p) in paths.items():
        body={"p_catalog_node_id":qid} if k=="rpc_catalog" else ({"p_area":"x"} if k=="rpc_dossiers" else ({} if m=="POST" else None))
        for hn,h in (("sem-header",H0),("header-1.3.0",H13),("header-falso",HF)):
            chk(f"ANON {k} {hn}",m,p,"anon",h,(401,402,403,404),body)
        for hn,h in (("sem-header",H0),("header-falso",HF)):
            chk(f"EXPIRADO {k} {hn}",m,p,"expired",h,(402,401,403),body)
        chk(f"FRESH(sem trial?) {k} sem-header",m,p,"fresh",H0,(200,402,403),body) if False else None
    # legitimos (200 e dados)
    for who in ("trial","legacy","courtesy"):
        for hn,h in (("1.2.0 sem-header",H0),("1.3.0",H13)):
            s,t=http("GET",B+"/rest/v1/questions?select=id&limit=1",PUB,users[who][1],None,h)
            res.append((s==200 and t.startswith("[{"),f"LEGITIMO {who} {hn} questions",s,t[:60]))
            s,t=http("GET",B+"/rest/v1/servable_questions?select=id&limit=1",PUB,users[who][1],None,h)
            res.append((s==200 and t.startswith("[{"),f"LEGITIMO {who} {hn} servable_questions",s,t[:60]))
    # essenciais ao expirado
    for ep in ("get_my_access","get_purchase_config","get_my_subscription","get_legal_status"):
        s,t=http("POST",B+"/rest/v1/rpc/"+ep,PUB,users["expired"][1],{},H0); res.append((s==200,f"EXPIRADO essencial {ep}",s,t[:60]))
    s,t=http("GET",B+"/rest/v1/catalog_nodes?select=id&limit=1",PUB,users["expired"][1],None,H0); res.append((s==200,"EXPIRADO catalog_nodes via RLS publico? (hook bloqueia: 402)",s,t[:40]))
    s,t=http("POST",B+"/rest/v1/rpc/get_catalog_questions",PUB,users["expired"][1],{"p_catalog_node_id":qid},H0); sample=t
    # detalhe estruturado
    res.append(("premium_required" in sample and "update_url" in sample,"EXPIRADO 402 details estruturado",s,sample[:300]))
finally:
    ids=[v[0] for v in users.values()]
    for uid in ids:
        sql(f"delete from entitlements where user_id='{uid}'; delete from user_activity where user_id='{uid}'; delete from email_verifications where user_id='{uid}';")
        http("DELETE",B+f"/auth/v1/admin/users/{uid}",SEC,SEC)
    left=sql("select count(*) c from auth.users where email like 'gatetest%@example.invalid'")
    print("restantes de teste:",left)
for ok,l,s,t in res: print("OK  " if ok else "FAIL",l,s,t)
print("TOTAL",sum(o for o,*_ in res),"/",len(res))
