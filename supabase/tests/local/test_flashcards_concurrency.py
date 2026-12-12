"""Disposable local DB only. Two independent transactions, same user.
Requires the flashcard migration applied and an empty flashcards table.
Fixtures committed so both connections see them; remove with finally.
"""
import os
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier
from datetime import datetime, timedelta, timezone
from uuid import uuid4
import psycopg
from psycopg.conninfo import conninfo_to_dict
from psycopg.types.json import Jsonb

def main():
    dsn=os.environ["FC_LOCAL_DB_URL"]
    info=conninfo_to_dict(dsn)
    if info.get("host") not in ("127.0.0.1","localhost","::1") or any(k in info for k in ("service","hostaddr","servicefile")) or os.getenv("PGHOSTADDR") or os.getenv("PGSERVICE"):
        raise SystemExit("local explicit host only")
    assert os.environ.get("FC_CONFIRM_DISPOSABLE")=="1", "confirm disposable database"
    owner,node,admin=uuid4(),uuid4(),uuid4()
    card=f"FC-testmat-{str(node)[:8]}-0001"
    previous=None
    with psycopg.connect(dsn) as db:
        assert db.execute("select count(*) from flashcards").fetchone()[0]==0
        db.execute("grant usage on schema public to authenticated")  # o banco de teste recria public sem os grants do Supabase
        previous=db.execute("select enforcement_enabled from commercial_config").fetchone()[0]
        try:
            db.execute("update commercial_config set enforcement_enabled=false")
            db.execute("insert into auth.users(id,email,email_confirmed_at,created_at) values(%s,%s,now(),now()),(%s,%s,now(),now())",(owner,f"{owner}@fixture.test",admin,f"{admin}@fixture.test"))
            db.execute("insert into catalog_nodes(id,subject,title) values(%s,'testmat','SYNTHETIC')",(node,))
            db.execute("""insert into flashcards(id,catalog_node_id,subject,kind,level,front_md,back_md,version,review_state,requires_human_review,published,reviewed_by,reviewed_at)
              values(%s,%s,'testmat','conceito','fundamental','SYNTHETIC FRONT','SYNTHETIC BACK',1,'aprovada',false,true,%s,now())""",(card,node,admin))
            db.commit()
            now=datetime.now(timezone.utc)-timedelta(minutes=2)
            def event(at,grade):
                return {"id":str(uuid4()),"owner_id":str(owner),"flashcard_id":card,"reviewed_at":at.isoformat(),"grade":grade,"content_version":1}
            def race(a,b):
                barrier=Barrier(2)
                def send(e):
                    with psycopg.connect(dsn) as c:
                        c.execute("set local statement_timeout='30s'")
                        c.execute("set local role authenticated")
                        c.execute("select set_config('request.jwt.claim.sub',%s,true)",(str(owner),))
                        barrier.wait(timeout=10)
                        return c.execute("select submit_flashcard_reviews(%s)",(Jsonb([e]),)).fetchone()[0]
                with ThreadPoolExecutor(max_workers=2) as pool:
                    x=pool.submit(send,a);y=pool.submit(send,b)
                    return x.result(timeout=40),y.result(timeout=40)
            first=event(now,3)
            replies=race(first,first)
            assert sum(len(x["accepted"]) for x in replies)==1
            assert sum(len(x["duplicates"]) for x in replies)==1
            assert sum(len(x["accepted"]) for x in race(event(now+timedelta(seconds=30),4),event(now-timedelta(seconds=30),1)))==2
            fields="state,interval_days,ease,reps,lapses,due_at,first_reviewed_at,last_reviewed_at,last_review_id"
            q=f"select {fields} from user_flashcard_state where user_id=%s and flashcard_id=%s"
            before=db.execute(q,(owner,card)).fetchone()
            assert db.execute("select count(*) from user_flashcard_reviews where user_id=%s",(owner,)).fetchone()[0]==3
            db.execute("select app_private.flashcard_replay(%s,%s)",(owner,card))
            assert db.execute(q,(owner,card)).fetchone()==before
            db.rollback()
            print("Concurrent duplicate and out-of-order replay assertions completed")
        finally:
            db.rollback()
            db.execute("delete from user_flashcard_reviews where user_id=%s",(owner,))
            db.execute("delete from user_flashcard_state where user_id=%s",(owner,))
            db.execute("delete from flashcards where id=%s",(card,))
            db.execute("delete from catalog_nodes where id=%s",(node,))
            db.execute("delete from auth.users where id in (%s,%s)",(owner,admin))
            db.execute("update commercial_config set enforcement_enabled=%s",(previous,))
            db.commit()

if __name__=="__main__":
    main()
