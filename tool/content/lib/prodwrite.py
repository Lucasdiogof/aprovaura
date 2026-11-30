"""ESCRITA em produção (Management API). Só para ferramentas com autorização explícita do dono e backup prévio. Token do cofre; nunca impresso."""
import json, urllib.request
from prodread import REF, _pat

def run(sql, timeout=300):
    req = urllib.request.Request(f"https://api.supabase.com/v1/projects/{REF}/database/query",
        data=json.dumps({"query": sql}).encode(), headers={"Authorization": "Bearer " + _pat(), "Content-Type": "application/json", "User-Agent": "aura-content-editorial/1"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode("utf-8"))
