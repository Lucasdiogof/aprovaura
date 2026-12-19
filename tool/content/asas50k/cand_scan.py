import json,glob,collections,sys,hashlib,re,os
sys.path.insert(0,'C:/dev/_asas/work')
from fgv_extract import norm
from yield_helpers import classify
idx=json.load(open('dedupe_fresh.json',encoding='utf-8'))
p60={x['p60'] for x in idx}; inv=collections.defaultdict(list)
for k,x in enumerate(idx):
    for h in set(x['oh']): inv[h].append(k)
oh=lambda o:hashlib.md5(norm(o).encode()).hexdigest()[:8]
def dup(q):
    if norm(q['prompt'])[:60] in p60: return True
    c=collections.Counter()
    for o in q['options']:
        for k in inv.get(oh(o),[]): c[k]+=1
    return any(v>=3 for v in c.values())
seen=set();out=[];st=collections.Counter()
for f in sorted(glob.glob('C:/dev/_asas/net/*/cands.json')):
    src=os.path.basename(os.path.dirname(f))
    for q in json.load(open(f,encoding='utf-8')):
        if len(q['options']) not in (4,5): st[src,'nopt']+=1;continue
        c=classify({'prompt':q['prompt'],'options':dict(enumerate(q['options']))})
        if c!='ok': st[src,c]+=1;continue
        if dup(q): st[src,'dup_prod']+=1;continue
        k=norm(q['prompt'])[:60]
        if k in seen: st[src,'dup_int']+=1;continue
        seen.add(k);q['src']=src;out.append(q);st[src,'new']+=1
json.dump(out,open('new_clean.json','w',encoding='utf-8'),ensure_ascii=False)
print(len(out))
for (s,k),v in sorted(st.items()):
    if k=='new': print(s,v)
