import json,collections,sys
from map_new import tag
from taxonomy import T
d=json.load(open('new_clean.json',encoding='utf-8'))
by=collections.defaultdict(list)
for i,q in enumerate(d):
    k=tag(q)
    if k and k in T: by[k].append(i)
pool={}
n=0
for k,ids in sorted(by.items(),key=lambda x:-len(x[1])):
    ids.sort(key=lambda i:(str(d[i].get('cargo')),d[i].get('n') or 0))
    for j in range(0,len(ids),60):
        ch=ids[j:j+60]; n+=1
        name=f'{k}_{j//60}'
        json.dump([{'i':i,'prompt':d[i]['prompt'],'options':d[i]['options'],'correct_index':d[i]['correct_index'],'cargo':str(d[i].get('cargo'))[:60],'exam':str(d[i].get('exam'))[:80]} for i in ch],open(f'w/in_{name}.json','w',encoding='utf-8'),ensure_ascii=False)
        pool[name]=ch
json.dump(pool,open('w/pool.json','w'))
print(n,'chunks',sum(len(v) for v in pool.values()))
