import json,glob,sys,re,os,hashlib,uuid,collections,unicodedata
sys.path.insert(0,'C:/dev/_asas/work'); sys.path.insert(0,'C:/dev/_asas50k')
from taxonomy import T
from clean_opts import suspicious,clean_list
U='utf-8'
RND=sys.argv[1]; N=int(sys.argv[2]) if len(sys.argv)>2 else 300
cand=json.load(open('new_clean.json',encoding=U))
uid=lambda s:str(uuid.UUID(hashlib.md5(s.encode()).hexdigest()))
nid=lambda sub,top:uid(f'aura-content:no-a50k:{sub}:{top}')
leaves=json.load(open('C:/dev/_asas/work/leaves.json',encoding=U)); by=collections.defaultdict(list)
for l in leaves: by[l['subject']].append(l)
def toks(s):
    s=unicodedata.normalize('NFKD',s.lower()); s=''.join(c for c in s if not unicodedata.combining(c))
    return set(t for t in re.findall(r'[a-z0-9]+',s) if len(t)>3)
ELIG=set(os.environ.get('ELIG','').split(','))
load=collections.Counter()
def leaf(sub,kw,prompt):
    best=None
    for l in by[sub]:
        sc=len(toks(kw)&toks(l['title']))*3+len(toks(prompt)&toks(l['title']))-(l['c']+load[l['id']])/10000
        if best is None or sc>best[0]: best=(sc,l)
    load[best[1]['id']]+=1; return best[1]['id']
used=set(json.load(open('used_a50k.json'))) if os.path.exists('used_a50k.json') else set()
NORM=re.compile(r'\b(NBR|NR[-\s]?\d|CONAMA|RDC|ISO[\s/]?\d|ABNT|Portaria|Instru[cç][aã]o Normativa|Resolu[cç][aã]o)',re.I)
hold=[]
C166=set(json.load(open('c166_idx.json'))['p'])
recs=[];drops=collections.Counter();seen=set()
for f in sorted(glob.glob('w/out_*.json')):
    try: out=json.load(open(f,encoding=U))
    except Exception as e: print('ERRO',f,e); continue
    for o in out:
        i=o['i']
        if i in used or i in seen: continue
        if 'drop' in o: drops[o['drop'][:25]]+=1; continue
        x=cand[i]; sub=o.get('subject')
        if len(o.get('explanation',''))<80: drops['expl_curta']+=1; continue
        if sub in T:
            tk=o.get('topic'); 
            if tk not in {t[0] for t in T[sub][4]}: drops['topico_invalido']+=1; continue
            node=nid(sub,tk)
        elif sub in by: node=leaf(sub,o.get('kw',''),x['prompt'])
        else: drops['subject_invalido']+=1; continue
        opts=clean_list(x['options'])
        if re.sub(r'[\W_]+','',x['prompt'].lower())[:60] in C166: drops['dup_c166']+=1; continue
        if NORM.search(x['prompt']+' '+' '.join(opts)+' '+o['explanation']): hold.append({'i':i,'subject':sub,'motivo':'norma_tecnica_nao_verificada'}); continue
        if any(suspicious(a) for a in opts) or 'FGV Conhecimento' in x['prompt']: drops['ruido']+=1; continue
        prov={'origin':'oficial_autorizada','institution':x.get('institution'),'banca':x.get('banca'),'exam':re.sub(r'\s+',' ',str(x.get('exam')))[:200],'exam_year':x.get('year'),'cargo':str(x.get('cargo'))[:80],'caderno':x.get('label'),
          'source_url':x['url'],'source_sha256':x.get('psha'),'answer_key_url':x.get('gurl'),'answer_key_sha256':x.get('gsha'),'official_key':'ABCDE'[x['correct_index']],
          'license':'Prova pública do órgão/banca organizadora; reutilização declarada autorizada pelo responsável do AprovAura; licença institucional específica e direitos de terceiros não verificados independentemente.',
          'license_status':'autorizacao_declarada_pelo_responsavel_sem_verificacao_independente','human_review':False,'explanation_by_ai':True,'origin_round':'a50k','consulted_at':'2026-12-18',
          'review_a50k':'Gabarito do documento oficial pareado por prova/caderno; explicação por IA com descarte de itens incertos; duplicatas verificadas contra o banco inteiro (id, prefixo e alternativas) e entre lotes.'}
        key=f"A50K-{(x.get('psha') or 'x')[:8]}-{x.get('n')}-{hashlib.md5(x['prompt'].encode()).hexdigest()[:6]}"
        seen.add(i)
        recs.append({'i':i,'source_key':key,'subject':sub,'topic_key':node,'prompt':x['prompt'],'options':opts,'correct_index':x['correct_index'],'explanation':o['explanation'].strip(),'provenance':prov})
cnt=collections.Counter(r['subject'] for r in recs)
for r in list(recs):
    if r['subject'] in T and (cnt[r['subject']]<100 or r['subject'] in os.environ.get('EXCL','').split(',')): hold.append({'i':r['i'],'subject':r['subject'],'motivo':'disciplina_menos_100'}); recs.remove(r)
json.dump(hold,open('hold_'+RND+'.json','w'))
json.dump(sorted({r['subject'] for r in recs if r['subject'] in T}),open('elig_'+RND+'.json','w'))
print('hold',collections.Counter((h['subject'],h['motivo']) for h in hold))
print('registros',len(recs),dict(drops))
by_sub=collections.Counter(r['subject'] for r in recs); print(dict(by_sub))
nb=max(1,round(len(recs)/N)); size=-(-len(recs)//nb); L='abcdefghijklmnop'
base='C:/dev/asas-work/tool/content/batches' ; res=[]
for b in range(nb):
    part=recs[b*size:(b+1)*size]
    if not part: continue
    t=f"a50k{RND}{L[b]}"; code=f"oficial:{t}"
    tk=json.dumps({r['topic_key']:r['topic_key'] for r in part},separators=(',',':'))
    js=json.dumps([{k:v for k,v in r.items() if k!='i'} for r in part],ensure_ascii=False,separators=(',',':')); assert '$approved$' not in js
    n=len(part)
    sql=f"""BEGIN;
CREATE TEMP TABLE {t}_approved ON COMMIT DROP AS SELECT * FROM jsonb_to_recordset($approved${js}$approved$::jsonb) a(source_key text,subject text,topic_key text,prompt text,options text[],correct_index int,explanation text,provenance jsonb);
INSERT INTO content_batches(code,version,description,status) VALUES ('{code}',1,'Operação Asas de Águia 50K/120 - rodada {RND}','em_staging');
WITH cand AS MATERIALIZED (SELECT a.*,regexp_replace(lower(prompt),'[^[:alnum:]]','','g') norm,ARRAY(SELECT regexp_replace(lower(o),'[^[:alnum:]]','','g') FROM unnest(options) o) opts FROM {t}_approved a WHERE NOT EXISTS(SELECT 1 FROM content_question_staging s WHERE s.source_key=a.source_key) AND EXISTS(SELECT 1 FROM catalog_nodes n WHERE n.id::text=a.topic_key AND n.subject=a.subject AND NOT EXISTS(SELECT 1 FROM catalog_nodes c WHERE c.parent_id=n.id))),
base AS MATERIALIZED (SELECT id,regexp_replace(lower(prompt),'[^[:alnum:]]','','g') norm,ARRAY(SELECT regexp_replace(lower(o),'[^[:alnum:]]','','g') FROM unnest(options) o) opts FROM questions),
eligible AS (SELECT c.* FROM cand c WHERE NOT EXISTS (SELECT 1 FROM base b WHERE left(c.norm,60)=left(b.norm,60) OR (c.opts&&b.opts AND (SELECT count(*) FROM unnest(c.opts) x WHERE x=ANY(b.opts))>=3)) AND NOT EXISTS(SELECT 1 FROM cand d WHERE d.source_key<>c.source_key AND (left(c.norm,60)=left(d.norm,60) OR (c.opts&&d.opts AND (SELECT count(*) FROM unnest(c.opts) x WHERE x=ANY(d.opts))>=3))))
INSERT INTO content_question_staging(batch_id,source_key,subject,topic_key,categories,locale,prompt,options,correct_index,explanation,difficulty,provenance,validation_state)
SELECT b.id,a.source_key,a.subject,a.topic_key,ARRAY['concurso'],'pt-BR',a.prompt,a.options,a.correct_index,a.explanation,'medio',a.provenance,'publicavel' FROM eligible a CROSS JOIN content_batches b WHERE b.code='{code}' AND cardinality(a.options) IN (4,5) AND a.correct_index BETWEEN 0 AND cardinality(a.options)-1 AND a.correct_index=ascii(a.provenance->>'official_key')-65;
DO $guard$ BEGIN IF (SELECT count(*) FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='{code}' AND s.validation_state='publicavel')>{n} THEN RAISE EXCEPTION '{t} guard'; END IF; END $guard$;
SELECT public.content_promote_batch('{code}','{tk}'::jsonb);
DO $guard$ DECLARE a int; p int; BEGIN SELECT count(*) INTO a FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id WHERE b.code='{code}' AND s.validation_state='publicavel'; SELECT count(*) INTO p FROM content_question_staging s JOIN content_batches b ON b.id=s.batch_id JOIN questions q ON q.id=s.promoted_question_id JOIN question_provenance qp ON qp.question_id=q.id JOIN servable_questions v ON v.id=q.id WHERE b.code='{code}' AND q.options=s.options AND q.correct_index=s.correct_index; IF a<>p OR a=0 THEN RAISE EXCEPTION '{t} guard promotion % %',a,p; END IF; END $guard$;
COMMIT;
"""
    d=f"{base}/oficial-{t}"; os.makedirs(d,exist_ok=True); open(d+'/01_promover.sql','w',encoding=U,newline='\n').write(sql)
    json.dump([r['i'] for r in part],open(d+'/ids.json','w')); res.append((t,n,len(sql)))
print(res)
