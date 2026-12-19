import subprocess,re,json,glob,sys
B='origin/feat/questoes-oficiais-c166-ufpr'
R='C:/dev/asas-work'
files=[f for f in subprocess.check_output(['git','-C',R,'ls-tree','-r','--name-only',B],text=True,encoding='utf-8').split('\n') if re.search(r'batches/oficial-c1(6[6-9]|7\d)',f) and f.endswith('.sql')]
norm=lambda s:re.sub(r'[\W_]+','',s.lower())
P=set();O=set();n=0
for f in files:
    t=subprocess.check_output(['git','-C',R,'show',f'{B}:{f}'],text=True,encoding='utf-8')
    for m in re.finditer(r'\$data\$(.*?)\$data\$',t,re.S):
        for q in json.loads(m.group(1)):
            n+=1;P.add(norm(q['prompt'])[:60]);O.add(frozenset(norm(o) for o in q['options']))
print(len(files),'arquivos',n,'questoes c166+')
json.dump({'p':list(P)},open('c166_idx.json','w'))
cand=json.load(open('new_clean.json',encoding='utf-8'))
hit=0
for d in glob.glob('C:/dev/asas-work/tool/content/batches/oficial-a50kr*/ids.json'):
    for i in json.load(open(d)):
        x=cand[i]
        if norm(x['prompt'])[:60] in P or sum(norm(o) in set().union(*O) for o in x['options'])>=3: hit+=1
print('dup com c166+:',hit)
