"""Etapa 02 - validacao em PRODUCAO com JWTs reais por perfil (anon, vencido, trial, premium, parceiro ativo/encerrado, admin, service_role).
Cria usuarios gatetest_*@example.invalid (e linhas em partners/app_admins) e remove tudo ao final. Uso: python etapa02_validate.py [baseline.json]
Ocultas = questoes fora do criterio de app_private.hidden_question_ids()."""
import json, sys, uuid
exec(open("tool/qa/gate_prod_validate.py", encoding="utf8").read().split("res=[]")[0])
H = {"x-aura-client": "1.3.0"}
base = set(json.load(open(sys.argv[1]))) if len(sys.argv) > 1 else set()
res = []


def R(ok, label, s="", t=""):
    res.append((bool(ok), label, s, str(t)[:90].replace("\n", " ")))


def get(p, who=None, key=PUB):
    jwt = users[who][1] if who in users else (key if key != PUB else None)
    return http("GET", B + p, key, jwt, None, H)


def rpc(fn, body, who):
    return http("POST", B + "/rest/v1/rpc/" + fn, PUB, users[who][1] if who in users else None, body, H)


def paged(path, who=None, key=PUB):
    out, off = [], 0
    while True:
        s, t = get(f"{path}&limit=1000&offset={off}", who, key)
        if s != 200:
            return s, t
        j = json.loads(t)
        out += j
        if len(j) < 1000:
            return 200, out
        off += 1000


def arr(l):
    return "array['" + "','".join(l) + "']::uuid[]"


try:
    for n in ("trial", "premium", "expired", "pactive", "pended", "admin"):
        mk(n)
    for n in users:
        http("POST", B + "/rest/v1/rpc/get_my_access", PUB, users[n][1], {})
    sql(f"update entitlements set state='expired' where user_id='{users['expired'][0]}' and source='trial';")
    sql(f"insert into entitlements (user_id,source,state,plan,starts_at,ends_at) values ('{users['premium'][0]}','courtesy','active','monthly',now(),now()+interval '1 day'); delete from entitlements where user_id='{users['premium'][0]}' and source='trial';")
    sql(f"insert into partners (user_id,display_name,referral_code,status,started_at) values ('{users['pactive'][0]}','Gate Test Ativo','GTA{tag[:6].upper()}','active',now()-interval '30 days');")
    sql(f"insert into partners (user_id,display_name,referral_code,status,started_at,ended_at) values ('{users['pended'][0]}','Gate Test Encerrado','GTE{tag[:6].upper()}','ended',now()-interval '60 days',now()-interval '1 day');")
    sql(f"insert into app_admins (user_id) values ('{users['admin'][0]}');")
    hidden = [r["id"] for r in sql("select id::text from questions q where id in (select p.question_id from question_provenance p where p.review_state in ('em_revisao','aposentada') or (p.expires_at is not null and p.expires_at < current_date) union select question_id from question_quality_flags where estado='quarentena')")]
    total = sql("select count(*) c from questions")[0]["c"]
    nserv = total - len(hidden)
    ex = sql(f"select q.id::text id, q.catalog_node_id::text node, cn.subject from questions q join catalog_nodes cn on cn.id=q.catalog_node_id where q.id <> all({arr(hidden)}) limit 1")[0]
    htr = sql(f"select count(*) c from question_translations where question_id = any({arr(hidden)})")[0]["c"]
    area = sql("select area from dossiers limit 1")[0]["area"]
    R(True, f"fixtures: {len(hidden)} ocultas, {total} questions, {htr} traducoes de ocultas")
    hs = ",".join(hidden[:30])
    for p in ("questions", "servable_questions", "question_translations", "question_categories"):
        s, t = get(f"/rest/v1/{p}?select=*&limit=1", None)
        R(s in (401, 402, 403), f"ANON {p} negado", s, t)
        s, t = get(f"/rest/v1/{p}?select=*&limit=1", "expired")
        R(s in (401, 402, 403), f"EXPIRADO {p} negado", s, t)
    for fn, b in (("award_quiz_xp", {"p_attempt_id": str(uuid.uuid4()), "p_correct_count": 1}), ("create_mock_exam", {"p_config": []}), ("register_question_answered", {"p_question_id": ex["id"], "p_is_correct": True})):
        s, t = rpc(fn, b, "anon")
        R(s in (401, 402, 403, 404), f"ANON rpc {fn} negado", s, t)
    for w in ("trial", "premium", "pactive", "pended", "admin"):
        s, q = paged("/rest/v1/questions?select=id&order=id", w)
        R(s == 200, f"{w} questions 200", s, q if s != 200 else f"{len(q)} linhas")
        if s == 200:
            got = {x["id"] for x in q}
            R(not got & set(hidden), f"{w} questions: 0 ocultas vazadas", 0, len(got & set(hidden)))
            R(abs(len(got) - nserv) <= 20, f"{w} questions == servaveis (tolera import)", 0, f"{len(got)} vs {nserv}")
        for label, path in (("ocultas por id direto", f"/rest/v1/questions?select=id,correct_index,explanation&id=in.({hs})"),
                            ("traducoes de ocultas", f"/rest/v1/question_translations?select=question_id&question_id=in.({hs})"),
                            ("categorias de ocultas", f"/rest/v1/question_categories?select=question_id&question_id=in.({hs})"),
                            ("view servable ocultas", f"/rest/v1/servable_questions?select=id&id=in.({hs})")):
            s, t = get(path, w)
            R(s == 200 and t == "[]", f"{w} {label} = []", s, t)
        s, t = get(f"/rest/v1/questions?select=id,question_translations(question_id)&id=in.({hs})", w)
        R(t == "[]" or s >= 400, f"{w} embed questions->translations ocultas", s, t)
        s, t = get(f"/rest/v1/question_translations?select=question_id,questions(id,prompt)&question_id=in.({hs})", w)
        R(t == "[]" or s >= 400, f"{w} embed translations->questions ocultas", s, t)
    for loc in ("pt-BR", "en", "es"):
        exp = sql(f"select count(*) c from question_translations t where t.locale='{loc}' and t.question_id <> all({arr(hidden)})")[0]["c"]
        s, tr = paged(f"/rest/v1/question_translations?select=question_id&locale=eq.{loc}&order=question_id", "premium")
        R(s == 200 and abs(len(tr) - exp) <= 20, f"premium traducoes {loc} servaveis", s, f"{len(tr) if s == 200 else tr} vs {exp}")
    for w in ("premium", "pactive", "admin"):
        for fn, b in (("get_catalog_questions", {"p_catalog_node_id": ex["node"]}), ("get_quick_practice_questions", {}), ("get_dossiers", {"p_area": area, "p_locale": "pt-BR"}), ("list_pending_error_topics", {}), ("list_favorite_topics", {}), ("my_subject_activity", {"p_category": None}), ("get_profile_stats", {})):
            s, t = rpc(fn, b, w)
            R(s == 200, f"{w} rpc {fn}", s, t)
    u = users["premium"][0]
    h = hidden[0]
    hn = sql(f"select catalog_node_id::text n from questions where id='{h}'")[0]["n"]
    sql(f"insert into user_question_progress (user_id,question_id,is_correct,source) values ('{u}','{h}',false,'practice') on conflict do nothing; insert into user_question_favorites (user_id,question_id) values ('{u}','{h}') on conflict do nothing;")
    s, t = get("/rest/v1/user_question_progress?select=question_id&question_id=eq." + h, "premium")
    R(s == 200 and h in t, "historico do aluno preservado (linha propria)", s, t)
    for fn in ("get_wrong_questions_for_node", "get_favorite_questions_for_node"):
        s, t = rpc(fn, {"p_catalog_node_id": hn}, "premium")
        R(s == 200 and h not in t, f"{fn} nao devolve oculta", s, t)
    s, t = rpc("create_mock_exam", {"p_config": [{"subject": ex["subject"], "difficulty": "misto", "question_count": 1}]}, "premium")
    R(s == 200, "create_mock_exam", s, t)
    if s == 200:
        eid = json.loads(t)
        s, t = rpc("get_mock_exam_items", {"p_mock_exam_id": eid}, "premium")
        R(s == 200 and t.startswith("[{"), "get_mock_exam_items", s, t)
        s, t = rpc("finish_mock_exam", {"p_mock_exam_id": eid}, "premium")
        R(s == 200, "finish_mock_exam", s, t)
        s, t = rpc("get_mock_exam_items", {"p_mock_exam_id": eid}, "premium")
        R(s == 200 and t.startswith("[{"), "get_mock_exam_items pos-finalizacao", s, t)
    s, t = rpc("register_question_answered", {"p_question_id": ex["id"], "p_is_correct": True, "p_answered_at": None}, "premium")
    R(s in (200, 204), "register_question_answered (authenticated)", s, t)
    s, t = rpc("award_quiz_xp", {"p_attempt_id": str(uuid.uuid4()), "p_correct_count": 1}, "premium")
    R(s == 200, "award_quiz_xp (authenticated, uso legitimo)", s, t)
    PER = {"p_from": "2026-11-01T00:00:00Z", "p_to": "2026-12-01T00:00:00Z"}
    s, t = rpc("partner_dashboard", PER, "pactive")
    R(s == 200, "parceiro ATIVO partner_dashboard", s, t)
    s, t = rpc("partner_portal_me", {}, "pactive")
    R(s == 200, "parceiro ATIVO partner_portal_me", s, t)
    for w in ("pended", "premium"):
        s, t = rpc("partner_dashboard", PER, w)
        R(s >= 400, f"{w} partner_dashboard negado", s, t)
    s, t = rpc("admin_assert", {}, "admin")
    R(s == 200, "ADMIN admin_assert", s, t)
    s, t = rpc("admin_list_question_validity", {}, "admin")
    R(s == 200, "ADMIN admin_list_question_validity", s, t)
    for w in ("premium", "pactive", "pended", "expired"):
        s, t = rpc("admin_assert", {}, w)
        R(s >= 400, f"{w} admin_assert negado", s, t)
        s, t = rpc("admin_grant_premium", {"p_user": users[w][0], "p_days": 1}, w)
        R(s >= 400, f"{w} admin_grant_premium negado", s, t)
    s, q = paged("/rest/v1/questions?select=id&order=id", None, SEC)
    R(s == 200 and len(q) >= total - 20, "SERVICE_ROLE questions inclui ocultas (importacao)", s, f"{len(q) if s == 200 else q} vs {total}")
    s, t = get(f"/rest/v1/question_translations?select=question_id&question_id=in.({hs})", None, SEC)
    R(s == 200 and (htr == 0 or t != "[]"), "SERVICE_ROLE traducoes de ocultas visiveis", s, t)
finally:
    for uid in [v[0] for v in users.values()]:
        sql(f"delete from user_question_favorites where user_id='{uid}'; delete from user_question_progress where user_id='{uid}'; delete from mock_exams where user_id='{uid}'; delete from xp_awards where user_id='{uid}'; delete from user_xp where user_id='{uid}'; delete from app_admins where user_id='{uid}'; delete from partners where user_id='{uid}'; delete from entitlements where user_id='{uid}'; delete from user_activity where user_id='{uid}'; delete from email_verifications where user_id='{uid}';")
        http("DELETE", B + f"/auth/v1/admin/users/{uid}", SEC, SEC)
    print("restantes:", sql("select (select count(*) from auth.users where email like 'gatetest%@example.invalid') u, (select count(*) from partners where display_name like 'Gate Test%') p"))
for ok, l, s, t in res:
    print("OK  " if ok else "FAIL", l, s, t)
print("TOTAL", sum(o for o, *_ in res), "/", len(res))
