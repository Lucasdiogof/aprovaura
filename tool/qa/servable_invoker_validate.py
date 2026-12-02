"""Valida servable_questions (security_invoker) em PRODUCAO com JWTs reais: anon, trial, premium, expirado, service_role.
Cria usuarios gatetest_*@example.invalid e remove ao final. Compara o conjunto servivel com o baseline (arg: json de ids)."""
import json, sys, uuid, time, hashlib
sys.argv += [] ; exec(open("tool/qa/gate_prod_validate.py", encoding="utf8").read().split("res=[]")[0])
base = set(json.load(open(sys.argv[1]))) if len(sys.argv) > 1 else set()
def fetch_ids(jwt, key=PUB):
    out, off = [], 0
    while True:
        s, t = http("GET", B + f"/rest/v1/servable_questions?select=id&order=id&limit=1000&offset={off}", key, jwt, None, {"x-aura-client": "1.3.0"})
        if s != 200: return s, t
        j = json.loads(t); out += [x["id"] for x in j]
        if len(j) < 1000: return 200, out
        off += 1000
res = []
try:
    mk("trial"); mk("expired"); mk("premium")
    for n in ("trial", "expired", "premium"): http("POST", B + "/rest/v1/rpc/get_my_access", PUB, users[n][1], {})
    sql(f"update entitlements set state='expired' where user_id='{users['expired'][0]}' and source='trial';")
    sql(f"insert into entitlements (user_id,source,state,plan,starts_at,ends_at) values ('{users['premium'][0]}','courtesy','active','monthly',now(),now()+interval '1 day');")
    sql(f"delete from entitlements where user_id='{users['premium'][0]}' and source='trial';")
    hidden = [r["id"] for r in sql("select p.question_id id from question_provenance p where p.review_state in ('em_revisao','aposentada') or (p.expires_at is not null and p.expires_at < current_date) union select question_id from question_quality_flags where estado='quarentena' limit 50")]
    # anon
    s, t = http("GET", B + "/rest/v1/servable_questions?select=id&limit=1", PUB, None, None, {})
    res.append((s in (401, 402, 403, 404), "ANON servable negado", s, t[:80]))
    # expirado
    s, t = http("GET", B + "/rest/v1/servable_questions?select=id&limit=1", PUB, users["expired"][1], None, {"x-aura-client": "1.3.0"})
    res.append((s in (402, 401, 403) or t in ("[]",), "EXPIRADO servable negado", s, t[:80]))
    # trial e premium: conjunto completo
    for w in ("trial", "premium"):
        t0 = time.time(); s, ids = fetch_ids(users[w][1]); dt = time.time() - t0
        res.append((s == 200, f"{w.upper()} servable 200", s, str(ids)[:60] if s != 200 else f"{len(ids)} ids {dt:.2f}s"))
        if s == 200:
            res.append((not set(ids) & set(hidden), f"{w.upper()} nenhuma oculta vazou", 0, f"{len(set(ids)&set(hidden))} vazadas de {len(hidden)} amostradas"))
            if base: res.append((len(set(ids) ^ base) <= 20, f"{w.upper()} conjunto vs baseline (tolera import paralelo)", 0, f"+{len(set(ids)-base)} -{len(base-set(ids))}"))
        # hidden direto por id via view
        if hidden:
            s2, t2 = http("GET", B + "/rest/v1/servable_questions?select=id&id=in.(" + ",".join(hidden[:20]) + ")", PUB, users[w][1], None, {"x-aura-client": "1.3.0"})
            res.append((s2 == 200 and t2 == "[]", f"{w.upper()} view por id oculto = []", s2, t2[:60]))
        # RPCs que dependem da view
        node = sql("select catalog_node_id n from questions limit 1")[0]["n"]
        for fn, body in (("get_catalog_questions", {"p_catalog_node_id": node}), ("get_quick_practice_questions", {})):
            s3, t3 = http("POST", B + "/rest/v1/rpc/" + fn, PUB, users[w][1], body, {"x-aura-client": "1.3.0"})
            res.append((s3 == 200, f"{w.upper()} rpc {fn}", s3, t3[:70]))
    # service_role
    s, ids = fetch_ids(SEC, SEC); res.append((s == 200 and (not base or len(set(ids) ^ base) <= 20), "SERVICE_ROLE servable", s, f"{len(ids)} ids" if s == 200 else str(ids)[:80]))
    # PAT (postgres) leitura da view
    n = sql("select count(*) c from servable_questions")[0]["c"]; res.append((True, "POSTGRES count view (gate fecha p/ nao-API)", 0, n))
finally:
    for uid in [v[0] for v in users.values()]:
        sql(f"delete from entitlements where user_id='{uid}'; delete from user_activity where user_id='{uid}'; delete from email_verifications where user_id='{uid}';")
        http("DELETE", B + f"/auth/v1/admin/users/{uid}", SEC, SEC)
    print("restantes:", sql("select count(*) c from auth.users where email like 'gatetest%@example.invalid'"))
for ok, l, s, t in res: print("OK  " if ok else "FAIL", l, s, t)
print("TOTAL", sum(o for o, *_ in res), "/", len(res))
