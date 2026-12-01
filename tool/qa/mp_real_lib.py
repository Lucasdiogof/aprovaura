"""Helpers MP real-sandbox (segredos so por vault; nunca impressos)."""
import json, subprocess, urllib.request, urllib.error
VP = r"C:\Users\lucas\.config\claude-secrets\vault.ps1"
def vget(i):
    return subprocess.check_output(["powershell","-NoProfile","-ExecutionPolicy","Bypass","-File",VP,"get","--id",i],text=True).strip().splitlines()[-1]
def vadd(purpose, value, env="sandbox"):
    subprocess.run(["powershell","-NoProfile","-ExecutionPolicy","Bypass","-File",VP,"add","--service","mercadopago","--project","aprovaura","--environment",env,"--purpose",purpose,"--stdin"],input=value,text=True,check=True,capture_output=True)
def mp(method, path, token=None, body=None, form=False, headers=None):
    h = {"accept":"application/json"}
    if token: h["Authorization"]="Bearer "+token
    data=None
    if body is not None:
        data=json.dumps(body).encode(); h["content-type"]="application/json"
    h.update(headers or {})
    r=urllib.request.Request("https://api.mercadopago.com"+path,data=data,method=method,headers=h)
    try:
        with urllib.request.urlopen(r,timeout=40) as x: return x.status, json.loads(x.read() or b"{}")
    except urllib.error.HTTPError as e:
        t=e.read().decode()
        try: return e.code, json.loads(t)
        except Exception: return e.code, {"raw":t[:300]}
