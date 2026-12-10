import os, sys, subprocess, urllib.parse, psycopg
V=r"C:\Users\lucas\.config\claude-secrets\vault.ps1"
def dburl():
    return subprocess.run(["powershell","-NoProfile","-ExecutionPolicy","Bypass","-File",V,"get","--id","postgres.aprovaura.production.db-url"],capture_output=True,text=True).stdout.strip()
def connect(readonly=True):
    u=urllib.parse.urlparse(dburl().replace("[","").replace("]",""))
    c=psycopg.connect(user=u.username,password=urllib.parse.unquote(u.password),host=u.hostname,port=u.port or 5432,dbname=u.path[1:],sslmode="require",autocommit=False)
    if readonly: c.execute("set default_transaction_read_only = on")
    return c
