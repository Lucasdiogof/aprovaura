"""Equivalencia RPCs antigas x novas (Praticar), contra um Postgres LOCAL com o conteudo real copiado (nunca producao).

Compara, como papel `authenticated` e com/sem o cabecalho x-aura-options-max=5:
  content_category_subjects      x practice_overview().subjects
  my_subject_activity            x practice_overview().activity
  catalog_children[_with_difficulty] + catalog_node_progress_by_category  x  catalog_children_overview
  get_catalog_questions          x  paginas de get_catalog_questions_page (ids, ordem, texto) e total_count
e confere public.catalog_stats_verify() == vazio (agregados == contagem ao vivo).
Uso: LOCAL_DB="host=127.0.0.1 port=54329 user=supabase_admin password=... dbname=postgres" python tool/perf/equivalence_check.py
"""
import json, os, random, sys, uuid
import psycopg

dsn = os.environ["LOCAL_DB"]
assert "127.0.0.1" in dsn or "localhost" in dsn, "recuso rodar fora de um banco local"
conn = psycopg.connect(dsn, autocommit=True)
CATS = [None, "enem", "vestibular", "concurso"]
DIFFS = [None, "facil", "medio", "dificil"]
fails = 0


def as_user(uid, five=False):
    conn.execute("set role authenticated")
    conn.execute("select set_config('request.jwt.claims', %s, false)", (json.dumps({"sub": uid, "role": "authenticated"}),))
    conn.execute("select set_config('request.headers', %s, false)", (json.dumps({"x-aura-options-max": "5"} if five else {}),))


def reset():
    conn.execute("reset role")


def check(label, ok, extra=""):
    global fails
    if not ok:
        fails += 1
        print("FALHA", label, extra)
    return ok


def seed_users():
    """3 usuarios sinteticos com progresso (so local; FKs desligadas)."""
    conn.execute("set session_replication_role = replica")
    conn.execute("delete from public.user_question_progress")
    ids = [str(r[0]) for r in conn.execute("select id from public.questions order by random() limit 4000").fetchall()]
    users = {"heavy": str(uuid.uuid4()), "light": str(uuid.uuid4()), "none": str(uuid.uuid4())}
    rnd = random.Random(7)
    for name, count in (("heavy", 3000), ("light", 120)):
        rows = [(users[name], qid, rnd.random() < 0.6) for qid in ids[:count]]
        with conn.cursor().copy("copy public.user_question_progress (user_id, question_id, is_correct) from stdin") as cp:
            for r in rows:
                cp.write_row(r)
    conn.execute("set session_replication_role = origin")
    conn.execute("analyze public.user_question_progress")
    return users


def rows(sql, *a):
    return conn.execute(sql, a).fetchall()


def compare_subjects(uid, five):
    as_user(uid, five)
    new = rows("select practice_overview()")[0][0]
    for cat in ("enem", "vestibular", "concurso"):
        old = {r[0]: r[1] for r in rows("select subject, question_count from content_category_subjects(%s)", cat)}
        got = {i["subject"]: i["count"] for i in new["subjects"].get(cat, [])}
        check(f"materias {cat} five={five}", old == got, f"{len(old)} x {len(got)}")
        olda = {r[0]: (r[1], r[2]) for r in rows("select subject, answered, last_answered_at from my_subject_activity(%s)", cat)}
        gota = {i["subject"]: (i["answered"], i["last"]) for i in new["activity"].get(cat, [])}
        same = set(olda) == set(gota) and all(olda[k][0] == gota[k][0] for k in olda)
        check(f"atividade {cat}", same, f"{len(olda)} x {len(gota)}")
    reset()


def parents():
    return rows("""select distinct subject, parent_id from public.catalog_nodes order by 1, 2""")


def compare_children(uid, five, sample=None):
    as_user(uid, five)
    pairs = parents()
    if sample:
        pairs = random.Random(3).sample(pairs, min(sample, len(pairs)))
    n = 0
    for subject, parent in pairs:
        for cat in CATS:
            for diff in DIFFS:
                old_kids = rows("select id, title, order_index from catalog_children_with_difficulty(%s,%s,%s,'pt-BR',%s)", subject, parent, diff, cat) \
                    if diff else rows("select id, title, order_index from catalog_children(%s,%s,'pt-BR',%s)", subject, parent, cat)
                ids = [r[0] for r in old_kids]
                prog = {r[0]: (r[1], r[2]) for r in rows("select node_id, total, completed from catalog_node_progress_by_category(%s::uuid[], %s, %s)",
                                                            ids, diff, cat)} if ids else {}
                new = rows("select id, title, order_index, total, completed from catalog_children_overview(%s,%s,'pt-BR',%s,%s)", subject, parent, cat, diff)
                old_view = [(r[0], r[1], r[2], *prog.get(r[0], (0, 0))) for r in old_kids]
                n += 1
                if not check(f"filhos {subject}/{parent}/{cat}/{diff} five={five}", old_view == [tuple(r) for r in new],
                             f"antigo={old_view[:2]} novo={[tuple(r) for r in new][:2]}"):
                    reset()
                    return n
    reset()
    return n


def compare_questions(uid, five, sample=60):
    as_user(uid, five)
    nodes = [r[0] for r in rows("select catalog_node_id from public.questions group by 1 order by count(*) desc limit 10")]
    nodes += [r[0] for r in rows("select catalog_node_id from public.questions group by 1 order by random() limit %s", sample)]
    n = 0
    for node in nodes:
        for cat in CATS:
            for diff in (None, "medio", "dificil"):
                old = rows("select id, prompt, options, correct_index, explanation, difficulty from get_catalog_questions(%s,%s,'pt-BR',%s)", node, diff, cat)
                for locale in ("pt-BR", "en"):
                    if locale == "en" and (cat, diff) != (None, None):
                        continue
                    ref = old if locale == "pt-BR" else rows("select id, prompt, options, correct_index, explanation, difficulty from get_catalog_questions(%s,%s,'en',%s)", node, diff, cat)
                    got, cur, total = [], (None, None), 0  # pagina vazia nao traz total: vazio == 0
                    for _ in range(200):
                        page = rows("select id, prompt, options, correct_index, explanation, difficulty, order_index, total_count from get_catalog_questions_page(%s,%s,%s,%s,%s,%s,20)",
                                    node, diff, locale, cat, cur[0], cur[1])
                        if not page:
                            break
                        total = page[0][7]
                        got += [r[:6] for r in page]
                        cur = (page[-1][6], page[-1][0])
                        if len(page) < 20:
                            break
                    n += 1
                    # a ordem do antigo dentro de order_index repetido e indefinida: compara como conjunto e checa ordem do novo
                    same = sorted(map(str, ref)) == sorted(map(str, got))
                    check(f"questoes {node}/{cat}/{diff}/{locale} five={five}", same and total == len(ref),
                          f"antigo={len(ref)} novo={len(got)} total={total}")
                    oi = [r[1] for r in rows("select id, order_index from get_catalog_questions_page(%s,%s,%s,%s,null,null,100)", node, diff, locale, cat)]
                    check(f"ordem {node}", oi == sorted(oi))
    reset()
    return n


if __name__ == "__main__":
    users = seed_users()
    print("verificacao dos agregados:", rows("select count(*) from catalog_stats_verify()")[0][0], "divergencias")
    check("catalog_stats_verify vazio", rows("select count(*) from catalog_stats_verify()")[0][0] == 0)
    for five in (False, True):
        for name, uid in users.items():
            compare_subjects(uid, five)
    sample = int(os.environ.get("CHILD_SAMPLE", "0")) or None
    total = 0
    for five in (False, True):
        total += compare_children(users["heavy"], five, sample)
    total += compare_children(users["none"], False, sample)
    nq = compare_questions(users["light"], False) + compare_questions(users["light"], True)
    print(f"comparacoes de filhos: {total}; de questoes: {nq}")
    print("RESULTADO:", "TUDO OK" if not fails else f"{fails} falha(s)")
    sys.exit(1 if fails else 0)
