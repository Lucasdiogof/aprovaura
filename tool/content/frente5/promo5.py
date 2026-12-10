import db,json,sys,collections
files=sys.argv[1].split(",");go=len(sys.argv)>2
LIC="Reutilização autorizada pelo responsável do AprovAura; licença específica da banca não verificada independentemente."
c=db.connect(readonly=False)
cnt=collections.Counter();skip=[]
for f in files:
    for it in json.load(open(f"f5/{f}.json",encoding="utf-8")):
        r=it["resultado"];s=c.execute("select id,source_key,categories,validation_state,promoted_question_id,batch_id from content_question_staging where id=%s",(it["staging_id"],)).fetchone()
        if not s: skip.append((it["source_key"],"sem_staging"));continue
        if s[4]: cnt["ja_promovida"]+=1;continue
        tag=f"frente5 ({'2026-12-10'}) {r}: {it.get('motivo','')}"[:900]
        if r in("aprovada_publicar","reclassificada_publicar"):
            opts=it["options"];lf=it.get("leaf_id_final") or it["leaf_id"]
            if isinstance(opts,str): opts=json.loads(opts)
            ci=int(it["correct_index"])
            if not c.execute("select 1 from catalog_nodes n where id=%s and not exists(select 1 from catalog_nodes x where x.parent_id=n.id)",(lf,)).fetchone(): skip.append((it["source_key"],"folha"));continue
            if c.execute("select 1 from questions where prompt=%s",(it["prompt"],)).fetchone(): skip.append((it["source_key"],"dup_exata"));continue
            if not(4<=len(opts)<=5 and 0<=ci<len(opts) and len(it["explanation"])>=30 and it.get("source_url")): skip.append((it["source_key"],"validacao"));continue
            bid,bver=c.execute("select id,version from content_batches where id=%s",(s[5],)).fetchone()
            qid=c.execute("select md5(%s)::uuid",("aura-content:f5:"+it["source_key"],)).fetchone()[0]
            c.execute("insert into questions (id,catalog_node_id,prompt,options,correct_index,explanation,difficulty,order_index) values (%s,%s,%s,%s,%s,%s,%s,(select coalesce(max(order_index),0)+1 from questions where catalog_node_id=%s)) on conflict (id) do nothing",(qid,lf,it["prompt"].strip().replace("\x00",""),[o.strip() for o in opts],ci,it["explanation"].strip(),it.get("difficulty") or "medio",lf))
            for ct in s[2] or ["concurso"]: c.execute("insert into question_categories (question_id,category) values (%s,%s) on conflict do nothing",(qid,ct))
            note=(it.get("answer_key_note") or "")[:400]
            c.execute("""insert into question_provenance (question_id,origin,institution,banca,exam_year,source_url,license,consulted_at,content_version,validation_state,batch_id,review_note)
              values (%s,'oficial_autorizada',%s,%s,%s,%s,%s,'2026-12-10',%s,'publicavel',%s,%s) on conflict (question_id) do nothing""",(qid,it.get("institution"),it["banca"],int(it["exam_year"]),it["source_url"],LIC,bver,bid,("gabarito: "+note) if note else None))
            c.execute("update content_question_staging set validation_state='publicavel',promoted_question_id=%s,reject_reason=%s where id=%s",(qid,tag,s[0]))
            cnt["publicada_"+r]+=1
        else:
            st="rejeitada" if r in("rejeitada","duplicada","fora_da_matriz") else "revisao_especializada_pendente"
            c.execute("update content_question_staging set validation_state=%s,reject_reason=%s where id=%s",(st,tag,s[0]));cnt[r]+=1
print(dict(cnt),collections.Counter(k for _,k in skip),skip[:10])
if go: c.commit();print("commit")
else: c.rollback();print("dry")
