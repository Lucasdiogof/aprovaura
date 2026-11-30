"""Acesso ao Supabase do Aura (PAT pelo cofre; nunca imprime segredos)."""
import json, subprocess, urllib.request, urllib.error
_pat = None
def run(sql, write=False):
    global _pat
    if _pat is None:
        _pat = subprocess.check_output(["powershell","-NoProfile","-ExecutionPolicy","Bypass","-File",
          r"C:\Users\lucas\.config\claude-secrets\vault.ps1","get","--service","supabase","--project","aprovaura",
          "--environment","production","--purpose","pat"], text=True).strip().splitlines()[-1]
    ep = "/database/query" if write else "/database/query/read-only"
    r = urllib.request.Request("https://api.supabase.com/v1/projects/cesuqfgrtcitatxvokez"+ep,
        data=json.dumps({"query": sql}).encode(),
        headers={"Authorization":"Bearer "+_pat,"Content-Type":"application/json","User-Agent":"curl/8"})
    try: return json.load(urllib.request.urlopen(r))
    except urllib.error.HTTPError as e: raise SystemExit("HTTP %s %s" % (e.code, e.read().decode()[:600]))
