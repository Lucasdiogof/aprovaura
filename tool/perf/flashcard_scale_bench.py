#!/usr/bin/env python3
"""Synthetic flashcard scale benchmark; local disposable PostgreSQL only.
Uses rollback per size; no real educational text, no production endpoints.
Example: FC_LOCAL_DB_URL=postgresql://postgres:postgres@127.0.0.1:54399/postgres
python tool/perf/flashcard_scale_bench.py --confirm-disposable --json out.json
"""
import argparse
import json
import os
from pathlib import Path
import statistics
import time

import psycopg
from psycopg.conninfo import conninfo_to_dict

SIZES = (5000, 50000, 100000, 500000)
USER = "fcbe0000-0000-0000-0000-000000000001"
ADMIN = "fcbe0000-0000-0000-0000-000000000009"


def measure(conn, query, reps):
    timings, sizes = [], []
    for _ in range(reps):
        start = time.perf_counter()
        result = conn.execute(query).fetchone()[0]
        timings.append(round((time.perf_counter()-start)*1000, 3))
        sizes.append(len(json.dumps(result, ensure_ascii=False, default=str).encode("utf-8")))
    plan = conn.execute("explain (analyze, buffers, format json) " + query).fetchone()[0][0]
    sorted_ms = sorted(timings)
    return {"samples": reps, "first_ms": timings[0], "median_ms": statistics.median(timings),
            "p95_ms": sorted_ms[max(0, (95*reps+99)//100-1)], "max_ms": max(timings),
            "payload_bytes": max(sizes), "explain": plan}


def fixture(conn, n):
    conn.execute("update commercial_config set enforcement_enabled=false")
    conn.execute("insert into auth.users(id,email,email_confirmed_at,created_at) values(%s,'bench@fixture.test',now(),now()),(%s,'benchadmin@fixture.test',now(),now())", (USER,ADMIN))
    # 100 unique node prefixes, 5k per node max (within contract's four-digit suffix).
    conn.execute("""insert into catalog_nodes(id,subject,title)
        select (lpad(to_hex(4240000+i),8,'0')||'-0000-0000-0000-000000000001')::uuid,
        'fcbench_'||(i%10), 'SYNTHETIC NODE '||i from generate_series(1,100) i""")
    conn.execute("""insert into flashcards(id,catalog_node_id,subject,kind,level,front_md,back_md,
        version,review_state,requires_human_review,published,reviewed_by,reviewed_at)
        select 'FC-'||cn.subject||'-'||left(cn.id::text,8)||'-'||lpad((((g-1)/100)+1)::text,4,'0'),
        cn.id,cn.subject,'conceito','fundamental','SYNTHETIC FRONT '||g,
        'SYNTHETIC BACK '||g,1,'aprovada',false,true,%s,now()
        from generate_series(1,%s) g
        join catalog_nodes cn on cn.id=(lpad(to_hex(4240000+((g-1)%%100)+1),8,'0')||'-0000-0000-0000-000000000001')::uuid""", (ADMIN,n))
    conn.execute("insert into flashcard_categories select id,'enem' from flashcards where subject like 'fcbench_%'")
    # Sparse per-user state; half due, half future. Add one review per sampled card.
    k = min(n//10, 20000)
    conn.execute("""insert into user_flashcard_reviews(user_id,id,flashcard_id,grade,reviewed_at)
        select %s,gen_random_uuid(),id,4,now()-interval '2 days'
        from flashcards where subject like 'fcbench_%%' order by id limit %s""",(USER,k))
    conn.execute("""insert into user_flashcard_state(user_id,flashcard_id,state,due_at,interval_days,ease,reps,
        first_reviewed_at,last_reviewed_at,last_review_id)
        select user_id,flashcard_id,'review',now()+case when row_number() over(order by flashcard_id)%%2=0
        then interval '1 day' else interval '-1 day' end,4,2.65,1,reviewed_at,reviewed_at,id
        from user_flashcard_reviews where user_id=%s""",(USER,))
    for table in ("flashcards","flashcard_categories","user_flashcard_reviews","user_flashcard_state"):
        conn.execute("analyze "+table)
    return k


def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--confirm-disposable",action="store_true",required=True)
    ap.add_argument("--sizes",nargs="+",type=int,choices=SIZES,default=list(SIZES))
    ap.add_argument("--reps",type=int,default=10)
    ap.add_argument("--json",type=Path,required=True)
    a=ap.parse_args()
    if not 3<=a.reps<=50: ap.error("--reps must be 3..50")
    dsn=os.environ["FC_LOCAL_DB_URL"]
    info=conninfo_to_dict(dsn)
    if info.get("host") not in ("localhost","127.0.0.1","::1") or any(k in info for k in ("service","hostaddr","servicefile")) or os.getenv("PGHOSTADDR") or os.getenv("PGSERVICE"):
        raise SystemExit("REFUSED: local explicit host only")
    out={"sizes":{},"notes":"Synthetic benchmark; round-trip client time and payload, outer EXPLAIN; no network/mobile timing."}
    with psycopg.connect(dsn,autocommit=False) as conn:
        for n in a.sizes:
            if conn.execute("select count(*) from flashcards").fetchone()[0]:
                raise SystemExit("REFUSED: flashcards table must be empty")
            try:
                start=time.perf_counter()
                k=fixture(conn,n)
                setup_ms=(time.perf_counter()-start)*1000
                conn.execute("set local statement_timeout='120s'")
                conn.execute("set local role authenticated")
                conn.execute("select set_config('request.jwt.claim.sub',%s,true)",(USER,))
                queries={"overview":"select public.get_flashcard_overview('enem','pt-BR')",
                         "due_summary":"select public.get_due_summary('enem')",
                         "session_mixed":"select public.get_flashcard_session(p_category=>'enem',p_limit=>20)",
                         "session_new":"select public.get_flashcard_session(p_category=>'enem',p_limit=>20,p_mode=>'new')",
                         "stats":"select public.get_flashcard_stats('enem')",
                         "history":"select public.get_flashcard_history(p_limit=>50)"}
                out["sizes"][str(n)]={"state_rows":k,"setup_ms":setup_ms,"queries":{name:measure(conn,q,a.reps) for name,q in queries.items()}}
                print(n,{name:round(v["median_ms"],2) for name,v in out["sizes"][str(n)]["queries"].items()})
            finally:
                conn.rollback()
                a.json.write_text(json.dumps(out,indent=2,default=str)+"\n",encoding="utf-8")


if __name__=="__main__":
    main()
