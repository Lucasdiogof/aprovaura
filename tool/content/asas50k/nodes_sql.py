import sys,hashlib,uuid,json
sys.path.insert(0,'C:/dev/_asas50k')
from taxonomy import T
uid=lambda s:str(uuid.UUID(hashlib.md5(s.encode()).hexdigest()))
q=lambda s:"'"+str(s).replace("'","''")+"'"
only=set(sys.argv[1].split(',')) if len(sys.argv)>1 and sys.argv[1] else set(T)
s=['BEGIN;']
for sub,(pt,en,es,ic,tops) in T.items():
    if sub not in only: continue
    for k,(key,tpt,ten,tes) in enumerate(tops):
        n=uid(f'aura-content:no-a50k:{sub}:{key}')
        s.append(f"insert into catalog_nodes (id,subject,parent_id,title,description,icon,order_index) values ({q(n)},{q(sub)},null,{q(tpt)},{q(pt)},{q(ic)},{k}) on conflict (id) do nothing;")
        for loc,t,d in (('en',ten,en),('es',tes,es)):
            s.append(f"insert into catalog_node_translations (catalog_node_id,locale,title,description) values ({q(n)},'{loc}',{q(t)},{q(d)}) on conflict do nothing;")
        s.append(f"insert into catalog_node_categories (catalog_node_id,category) values ({q(n)},'concurso') on conflict do nothing;")
s.append('COMMIT;'); print('\n'.join(s))
