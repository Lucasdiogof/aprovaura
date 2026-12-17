import sys,json,hashlib,collections,os,re
sys.path.insert(0,'.')
from te.validate import check
U='utf-8'
P={r['id']:r for r in json.load(open('C:/dev/_trad/prod_sheets_clean.json',encoding=U))}
c=json.load(open('C:/dev/_trad/pkg/traducoes_consolidadas.json',encoding=U))
sh=lambda s:hashlib.sha256(s.encode()).hexdigest()
rep=collections.Counter(); bad=collections.defaultdict(list); seen=set(); ok=[]
# SHA256SUMS
for ln in open('C:/dev/_trad/pkg/SHA256SUMS.txt',encoding=U):
    p=ln.strip().split(None,1)
    if len(p)==2:
        f='C:/dev/_trad/pkg/'+p[1].strip().lstrip('*')
        if not os.path.exists(f): rep['sums_arquivo_ausente']+=1
        elif hashlib.sha256(open(f,'rb').read()).hexdigest()!=p[0]: rep['sums_divergente']+=1
        else: rep['sums_ok']+=1
for t in c:
    k=(t['sheet_id'],t['locale'])
    if k in seen: bad['duplicada'].append(k); continue
    seen.add(k)
    r=P.get(t['sheet_id'])
    if not r: bad['uuid_inexistente'].append(k); continue
    if t['locale'] not in ('en','es'): bad['locale'].append(k); continue
    if str(r['content_version'])!=str(t['source_version']): bad['versao'].append(k+(r['content_version'],t['source_version'])); continue
    if sh(r['title']+'\n'+r['body_md'])!=t['source_sha256']: bad['hash_fonte'].append(k); continue
    if sh(t['title']+'\n'+t['body_md'])!=t['translation_sha256'] and sh(t['body_md'])!=t['translation_sha256']: rep['hash_traducao_nao_reproduzido']+=1
    if not t['title'].strip() or not t['body_md'].strip(): bad['vazia'].append(k); continue
    ratio=len(t['body_md'])/max(1,len(r['body_md']))
    if ratio<0.6 or ratio>1.8: bad['tamanho'].append(k+(round(ratio,2),)); continue
    errs=[e for e in check('sheet',{'title':r['title'],'body_md':r['body_md']},{'title':t['title'],'body_md':t['body_md']},t['locale']) if e['sev']=='error']
    if errs: bad['validador'].append(k+(errs[0]['msg'][:80],)); continue
    ok.append(t)
for k,v in bad.items(): rep['rej_'+k]=len(v)
miss=[(i,l) for i in P for l in ('en','es') if (i,l) not in seen]
rep['faltando_par']=len(miss); rep['ok']=len(ok); rep['total']=len(c)
print(dict(rep)); json.dump({k:v for k,v in bad.items()},open('C:/dev/_trad/rej.json','w'),ensure_ascii=False)
for k,v in bad.items(): print(k,v[:4])
json.dump(ok,open('C:/dev/_trad/ok.json','w',encoding=U),ensure_ascii=False)
