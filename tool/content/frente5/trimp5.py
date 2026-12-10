import db,json,sys
c=db.connect(readonly=False);n=bad=0
for t in json.load(open(f"f5/{sys.argv[1]}.json",encoding="utf-8")):
    if t["decisao"]!="traduzir": continue
    q=c.execute("select options,explanation from questions where id=%s",(t["id"],)).fetchone()
    for loc in("en","es"):
        x=t.get(loc)
        if not x: continue
        if len(x["options"])!=len(q[0]) or not x["prompt"].strip(): bad+=1;continue
        c.execute("insert into question_translations(question_id,locale,prompt,options,explanation) values(%s,%s,%s,%s,%s) on conflict (question_id,locale) do nothing",(t["id"],loc,x["prompt"],x["options"],x.get("explanation") or q[1] or ""));n+=1
c.commit();print("ins",n,"ruins",bad)
