import sys,subprocess,json,urllib.request,os,hashlib
sys.path.insert(0,'C:/dev/_asas'); sys.path.insert(0,'C:/dev/_asas/work')
from fgv_extract import norm
v=os.path.expandvars(r"%USERPROFILE%\.config\claude-secrets\vault.ps1")
pat=subprocess.run(["powershell","-NoProfile","-ExecutionPolicy","Bypass","-File",v,"get","--id","supabase.aprovaura.production.pat"],capture_output=True,text=True).stdout.strip().splitlines()[-1].strip()
def q(sql):
    r=urllib.request.Request("https://api.supabase.com/v1/projects/cesuqfgrtcitatxvokez/database/query",data=json.dumps({"query":sql}).encode(),headers={"Authorization":"Bearer "+pat,"Content-Type":"application/json","User-Agent":"curl/8"})
    return json.loads(urllib.request.urlopen(r,timeout=120).read())
out=[];last='00000000-0000-0000-0000-000000000000'
while True:
    rows=q(f"select id,prompt,options from questions where id>'{last}' order by id limit 2500")
    if not rows: break
    for r in rows:
        o=r['options']; o=json.loads(o) if isinstance(o,str) else o
        vals=list(o.values()) if isinstance(o,dict) else o
        out.append({'id':r['id'],'p60':norm(r['prompt'])[:60],'oh':[hashlib.md5(norm(x).encode()).hexdigest()[:8] for x in vals]})
    last=rows[-1]['id']; print(len(out),flush=True)
json.dump(out,open('dedupe_fresh.json','w',encoding='utf-8'))
