import json,glob,os
BASE=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','batches')
def todas():
    rows=[]
    for f in sorted(glob.glob(os.path.join(BASE,'*','estado','questoes.jsonl'))):
        lote=os.path.basename(os.path.dirname(os.path.dirname(f)))
        for l in open(f,encoding='utf-8'):
            if l.strip():
                q=json.loads(l);q['_lote']=lote;rows.append(q)
    return rows
