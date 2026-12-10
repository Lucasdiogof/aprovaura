"""Volume representativo + benchmark das RPCs de Teoria e Trilhas. FORA do run_all_tests (lento, so manual).
So em Postgres DESCARTAVEL no Docker, montado antes com run_migrations.py. Nunca remoto.
  PGTEST_CONTAINER=pgtest_learn2 python run_migrations.py
  PGTEST_CONTAINER=pgtest_learn2 python perf_learning_seed.py [--seed [--servable 20000] [--sheets 300]] [--bench] [--runs 30] [--explain] [--plans]
Volume: 998 catalog_nodes/82 materias (tool/content/learning/out/catalog_nodes_cache.json); --servable N questoes SERVIVEIS
(padrao 15.577, o volume de 16.600 medido antes) + 6,2% fora de servable_questions (metade quarentena, metade aposentada;
mesma proporcao do volume anterior); --sheets N fichas publicadas (padrao 226; +15% em rascunho), 15 trilhas x 10 etapas,
5.000 usuarios com ~200 respostas cada (~1M linhas em user_question_progress), progresso de teoria/trilha. Gate comercial LIGADO.
--explain: auto_explain aninhado (1 execucao de cada); --plans: EXPLAIN (ANALYZE, BUFFERS) de cada RPC (tempo e buffers)."""
import json, os, subprocess, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
PG = os.environ.get("PGTEST_CONTAINER", "pgtest")
CACHE = os.path.join(AQUI, "..", "..", "..", "tool", "content", "learning", "out", "catalog_nodes_cache.json")


def psql(sql, quiet=True):
    r = subprocess.run(["docker", "exec", "-i", PG, "psql", "-U", "postgres", "-v", "ON_ERROR_STOP=1", "-X"] + (["-q"] if quiet else []),
                       input=sql.encode("utf-8"), capture_output=True)
    out = (r.stdout + r.stderr).decode("utf-8", "replace")
    if r.returncode:
        sys.exit("ERRO psql:\n" + out[-2000:])
    return out


def lit(v):
    return "null" if v is None else "'" + str(v).replace("'", "''") + "'"


SEED = r"""
set client_min_messages = warning;
select setseed(0.42);
-- questoes: @SERVABLE@ servivel + @HIDDEN@ fora de servable; dificuldade, 4/5 alternativas
insert into questions (catalog_node_id, prompt, options, correct_index, difficulty, order_index)
select na.a[1 + floor(random() * cardinality(na.a))::int], 'Enunciado ' || g,
       case when random() < 0.3 then '{a,b,c,d,e}'::text[] else '{a,b,c,d}'::text[] end, 0,
       (array['facil','medio','dificil'])[1 + floor(random() * 3)::int], g
from generate_series(1, @SERVABLE@ + @HIDDEN@) g cross join (select array_agg(id) a from catalog_nodes) na;
insert into question_categories (question_id, category)
select id, case when r < 0.55 then 'concurso' when r < 0.85 then 'enem' else 'vestibular' end
from (select id, random() r from questions) x where r < 0.92;  -- 8% sem categoria (legado)
create temp table hid as select id, row_number() over () rn from (select id from questions order by random() limit @HIDDEN@) x;
insert into question_quality_flags (question_id, tipo, severidade, evidencia, estado)
select id, 'dependente_de_texto', 'media', 'perf', 'quarentena' from hid where rn % 2 = 0;
insert into question_provenance (question_id, origin, review_state)
select q.id, 'autoral', case when h.rn % 2 = 1 then 'aposentada' else 'vigente' end from questions q left join hid h on h.id = q.id;

-- usuarios (trial ativo; gate ligado), 5.000
insert into auth.users (id, email, email_confirmed_at, created_at)
select ('5e000000-0000-0000-0000-' || lpad(to_hex(g), 12, '0'))::uuid, 'perf' || g || '@t.test', now(), now() - interval '1 hour'
from generate_series(1, 5000) g;
insert into email_verifications (user_id, verified_at, method) select id, now(), 'otp' from auth.users where email like 'perf%' on conflict do nothing;
insert into entitlements (user_id, source, state, starts_at, ends_at)
select id, 'trial', 'active', now() - interval '1 hour', now() + interval '71 hours' from auth.users where email like 'perf%';
update commercial_config set enforcement_enabled = true, launch_marker = now() - interval '30 days';

-- ~200 respostas por usuario (~1M)
insert into user_question_progress (user_id, question_id, is_correct, answered_at)
select u.id, qa.a[1 + floor(random() * cardinality(qa.a))::int], random() < 0.6, now() - random() * interval '90 days'
from auth.users u cross join generate_series(1, 202) g cross join (select array_agg(id) a from questions) qa
where u.email like 'perf%'
on conflict do nothing;

-- fichas base (85% publicadas) em nos aleatorios; completadas ate @SHEETS@ publicadas depois das fichas de etapa
insert into theory_sheets (slug, source_id, catalog_node_id, subject, kind, level, title, body_md, refs, read_minutes, order_index,
                           review_state, published)
select 'perf-ficha-' || g, 'PERF-' || g, n.id, n.subject, 'ficha', 'intermediario', 'Ficha ' || g || ' ' || n.title,
       repeat('Paragrafo de teoria com **negrito** e $x^2$. ', 120), '[{"source":"Ref","citation":"Autor. Obra."}]', 6, g,
       'revisada_ia', random() < 0.85
from generate_series(1, (@SHEETS@ * 0.9)::int) g
cross join lateral (select id, subject, title from catalog_nodes where g > 0 order by random() limit 1) n;
insert into theory_sheet_categories (sheet_id, category)
select id, (array['concurso','enem','vestibular'])[1 + floor(random() * 3)::int] from theory_sheets where random() < 0.7;
insert into theory_sheet_translations (sheet_id, locale, title, body_md)
select id, l, title || ' ' || l, body_md from theory_sheets, unnest(array['en','es']) l where random() < 0.5;

-- 15 trilhas x 10 etapas: cada etapa com 1-2 nos raiz (com descendentes) da materia e ate 2 fichas desses nos
insert into learning_tracks (slug, title, subjects, category, status, published, order_index)
select 'perf-trilha-' || g, 'Trilha ' || s.subject, array[s.subject], (array['concurso','enem',null])[1 + g % 3], 'revisada_ia', true, g
from (select subject, row_number() over (order by count(*) desc) rn from catalog_nodes group by subject) s
join generate_series(1, 15) g on g = s.rn;
insert into learning_tracks (slug, title, subjects, status, published) values ('perf-rascunho', 'Rascunho', '{}', 'rascunho', false);
insert into learning_track_steps (track_id, position, kind, title, practice_target, est_minutes, prerequisite_positions)
select t.id, p, (array['theory','practice','mixed','review'])[1 + p % 4], 'Etapa ' || p, 8, 12, case when p > 1 and p % 3 = 0 then array[p - 1] else '{}' end
from learning_tracks t cross join generate_series(1, 10) p where t.published;
insert into learning_track_step_nodes (step_id, catalog_node_id)
select s.id, n.id from learning_track_steps s join learning_tracks t on t.id = s.track_id
cross join lateral (select id from catalog_nodes c where c.subject = t.subjects[1] and c.parent_id is null and s.id is not null
                    order by random() limit 1 + floor(random() * 2)::int) n
on conflict do nothing;
insert into learning_track_step_sheets (step_id, sheet_id, position)
select step_id, id, rn from (
  select sn.step_id, x.id, row_number() over (partition by sn.step_id order by x.id) rn
  from learning_track_step_nodes sn
  join app_private.catalog_subtree(array(select catalog_node_id from learning_track_step_nodes)) st on st.root_id = sn.catalog_node_id
  join theory_sheets x on x.catalog_node_id = st.node_id) z
where rn <= 3
on conflict do nothing;
-- garante fichas em ~metade das etapas: cria fichas publicadas nos nos das etapas sem ficha
with sem as (select sn.step_id, min(sn.catalog_node_id::text)::uuid node from learning_track_step_nodes sn
             where not exists (select 1 from learning_track_step_sheets ss where ss.step_id = sn.step_id) group by sn.step_id),
ins as (insert into theory_sheets (slug, source_id, catalog_node_id, subject, title, body_md, review_state, published, read_minutes)
        select 'perf-etapa-' || sem.step_id, 'PERF-E-' || sem.step_id, sem.node, c.subject, 'Ficha da etapa', repeat('Texto. ', 600), 'revisada_ia', true, 5
        from sem join catalog_nodes c on c.id = sem.node where random() < 0.5 returning id, catalog_node_id, source_id)
insert into learning_track_step_sheets (step_id, sheet_id, position)
select replace(ins.source_id, 'PERF-E-', '')::uuid, ins.id, 1 from ins;
-- completa ate @SHEETS@ fichas publicadas
insert into theory_sheets (slug, source_id, catalog_node_id, subject, kind, title, body_md, refs, read_minutes, order_index, review_state, published)
select 'perf-extra-' || g, 'PERF-X-' || g, n.id, n.subject, 'resumo', 'Extra ' || g, repeat('Resumo. ', 400), '[]', 4, 1000 + g, 'revisada_ia', true
from generate_series(1, greatest(0, @SHEETS@ - (select count(*) from theory_sheets where published))) g
cross join lateral (select id, subject from catalog_nodes where g > 0 order by random() limit 1) n;

-- progresso de teoria/trilha: ~12 fichas lidas, ~4 abertas, ~3 favoritas por usuario; 60% matriculados em 1-2 trilhas
insert into user_theory_progress (user_id, sheet_id, read_at, read_progress, last_opened_at)
select u.id, s.id, case when random() < 0.75 then now() - random() * interval '30 days' end, round(random()::numeric, 3), now() - random() * interval '30 days'
from auth.users u cross join lateral (select id from theory_sheets where published and u.id is not null order by random() limit 16) s
where u.email like 'perf%';
update user_theory_progress set read_progress = 1 where read_at is not null;
insert into user_theory_favorites (user_id, sheet_id)
select user_id, sheet_id from user_theory_progress where random() < 0.2;
insert into user_track_enrollments (user_id, track_id, last_activity_at)
select u.id, t.id, now() - random() * interval '20 days'
from auth.users u cross join lateral (select id from learning_tracks where published and u.id is not null order by random() limit 1 + floor(random() * 2)::int) t
where u.email like 'perf%' and random() < 0.6;
insert into user_track_step_progress (user_id, step_id, theory_done_at, practice_done_at, completed_at)
select e.user_id, s.id, now(), now(), now()
from user_track_enrollments e join learning_track_steps s on s.track_id = e.track_id
where s.position <= floor(random() * 6)::int;
analyze;
select 'catalog_nodes ' || (select count(*) from catalog_nodes) || ' / materias ' || (select count(distinct subject) from catalog_nodes)
  || ' / questoes ' || (select count(*) from questions) || ' / servable_questions ' || (select count(*) from questions q where q.id not in (select question_id from question_quality_flags where estado = 'quarentena' union select question_id from question_provenance where review_state = 'aposentada')) || ' / fora de servable (quarentena/aposentada) ' || (select count(*) from (select question_id from question_quality_flags where estado = 'quarentena' union select question_id from question_provenance where review_state = 'aposentada') h)
  || ' / fichas ' || (select count(*) from theory_sheets) || ' (publicadas ' || (select count(*) from theory_sheets where published) || ')'
  || ' / trilhas ' || (select count(*) from learning_tracks) || ' / etapas ' || (select count(*) from learning_track_steps)
  || ' / usuarios ' || (select count(*) from auth.users) || ' / respostas ' || (select count(*) from user_question_progress)
  || ' / user_theory_progress ' || (select count(*) from user_theory_progress) || ' / favoritos ' || (select count(*) from user_theory_favorites)
  || ' / matriculas ' || (select count(*) from user_track_enrollments) || ' / marcos ' || (select count(*) from user_track_step_progress) as volume;
"""

BENCH = r"""
set client_min_messages = notice;
-- o esqueleto de teste nao tem os default privileges do Supabase (mesmo ajuste de test_learning_theory_tracks.sql)
grant usage on schema public to anon, authenticated, service_role;
grant select on all tables in schema public to authenticated;
-- usuario "pesado": matriculado numa trilha de 10 etapas, ~200 respostas, fichas lidas/abertas
select e.user_id as uid, t.slug as tslug, t.id as tid from user_track_enrollments e join learning_tracks t on t.id = e.track_id
 where e.completed_at is null order by (select count(*) from user_question_progress p where p.user_id = e.user_id) desc limit 1 \gset
select s.id as sid, s.slug as sslug, s.catalog_node_id as snode, s.subject as ssubj from theory_sheets s
 join learning_track_step_sheets ss on ss.sheet_id = s.id join learning_track_steps st on st.id = ss.step_id
 where st.track_id = :'tid' and s.published order by st.position limit 1 \gset
select st.id as stepid from learning_track_steps st where st.track_id = :'tid' and st.position = 1 \gset
select n.id as rootnode from catalog_nodes n where n.subject = :'ssubj' and n.parent_id is null
 order by (select count(*) from app_private.catalog_subtree(array[n.id])) desc limit 1 \gset
create or replace function pg_temp.bench(p_label text, p_sql text, p_n int) returns void language plpgsql as $$
declare t0 timestamptz; ms float8[] := '{}'; i int;
begin
  execute p_sql;  -- aquecimento
  for i in 1 .. p_n loop
    t0 := clock_timestamp(); execute p_sql; ms := ms || extract(epoch from clock_timestamp() - t0) * 1000;
  end loop;
  raise notice 'BENCH|%|%|%|%', p_label,
    (select round(percentile_cont(0.5) within group (order by x)::numeric, 2) from unnest(ms) x),
    (select round(percentile_cont(0.95) within group (order by x)::numeric, 2) from unnest(ms) x),
    (select round(min(x)::numeric, 2) from unnest(ms) x);
end $$;
reset role;
select set_config('request.jwt.claim.sub', :'uid', false);
select set_config('request.jwt.claim.role', 'authenticated', false);
select set_config('request.headers', '{"x-aura-options-max":"5"}', false);  -- app atual aceita 5 alternativas
set role authenticated;
@CALLS@
reset role;
"""

CALLS = [
    ("list_theory_sheets(materia)", "format('select count(*) from list_theory_sheets(p_subject => %L)', :'ssubj')"),
    ("list_theory_sheets(no raiz+descendentes)", "format('select count(*) from list_theory_sheets(p_catalog_node_id => %L)', :'rootnode')"),
    ("list_theory_sheets(no, categoria concurso, en)", "format('select count(*) from list_theory_sheets(p_catalog_node_id => %L, p_locale => %L, p_category => %L)', :'rootnode', 'en', 'concurso')"),
    ("list_theory_sheets(todas)", "'select count(*) from list_theory_sheets()'"),
    ("get_theory_sheet", "format('select get_theory_sheet(%L)', :'sslug')"),
    ("get_theory_sheet(categoria enem)", "format('select get_theory_sheet(%L, %L, %L)', :'sslug', 'pt-BR', 'enem')"),
    ("list_learning_tracks", "'select count(*) from list_learning_tracks()'"),
    ("get_learning_track(10 etapas)", "format('select get_learning_track(%L)', :'tslug')"),
    ("get_learning_track(10 etapas, enem)", "format('select get_learning_track(%L, %L, %L)', :'tslug', 'pt-BR', 'enem')"),
    ("get_continue_learning", "'select get_continue_learning()'"),
    ("get_learning_availability", "'select get_learning_availability()'"),
    ("get_learning_availability(enem)", "'select get_learning_availability(''enem'')'"),
    ("start_learning_track", "format('select start_learning_track(%L)', :'tid')"),
    ("mark_theory_read", "format('select mark_theory_read(%L)', :'sid')"),
    ("set_theory_favorite", "format('select set_theory_favorite(%L, true)', :'sid')"),
    ("touch_theory_sheet", "format('select touch_theory_sheet(%L, 0.5)', :'sid')"),
    ("record_track_step_progress(theory_done)", "format('select t_rec(%L)', :'stepid')"),
]
BENCH = BENCH.replace("@CALLS@", "\n".join(f"select pg_temp.bench('{l}', {q}, :runs);" for l, q in CALLS))
# EXPLAIN (ANALYZE, BUFFERS) de cada RPC: tempo e buffers totais da chamada (inclui o que a funcao executa por dentro)
PLANS = BENCH.split("create or replace function pg_temp.bench")[0] + """
create or replace function pg_temp.plan(p_label text, p_sql text) returns void language plpgsql as $$
declare l text; v_t text; v_b text;
begin
  execute p_sql;  -- aquecimento
  for l in execute 'explain (analyze, buffers, format text) ' || p_sql loop
    if l ~ 'Execution Time' then v_t := substring(l from '([0-9.]+) ms'); end if;
    if v_b is null and l ~ 'Buffers:' then v_b := btrim(substring(l from 'Buffers: (.*)$')); end if;
  end loop;
  raise notice 'PLAN|%|%|%', p_label, v_t, coalesce(v_b, '-');
end $$;
reset role;
select set_config('request.jwt.claim.sub', :'uid', false);
select set_config('request.jwt.claim.role', 'authenticated', false);
select set_config('request.headers', '{"x-aura-options-max":"5"}', false);
set role authenticated;
""" + "\n".join(f"select pg_temp.plan('{l}', {q});" for l, q in CALLS) + "\nreset role;\n"

EXPLAIN = r"""
load 'auto_explain';
set auto_explain.log_min_duration = 0; set auto_explain.log_analyze = on; set auto_explain.log_buffers = on;
set auto_explain.log_nested_statements = on; set auto_explain.log_level = notice; set auto_explain.log_format = text;
"""


def main():
    a = sys.argv[1:]
    runs = a[a.index("--runs") + 1] if "--runs" in a else "30"
    servable = int(a[a.index("--servable") + 1]) if "--servable" in a else 15577
    sheets = int(a[a.index("--sheets") + 1]) if "--sheets" in a else 226
    hidden = round(servable * 0.062 / 0.938)  # mesma proporcao oculta do volume de 16.600 (1.023 ocultas)
    if "--seed" in a:
        nodes = json.load(open(CACHE, encoding="utf-8"))
        vals = ",\n".join(f"({lit(n['id'])}::uuid, {lit(n['subject'])}, {lit(n['parent_id'])}::uuid, {lit(n['title'])}, {int(n.get('order_index') or 0)})" for n in nodes)
        out = psql("insert into catalog_nodes (id, subject, parent_id, title, order_index) values\n" + vals + ";\n" + SEED.replace("@SERVABLE@", str(servable)).replace("@HIDDEN@", str(hidden)).replace("@SHEETS@", str(sheets)))
        print([l.strip() for l in out.splitlines() if "catalog_nodes" in l][0])
    if "--bench" in a or "--plans" in a:
        # record_track_step_progress recusa (PT422 theory_not_read) quando a teoria nao foi lida: o wrapper mede o caminho completo mesmo assim
        psql("create or replace function public.t_rec(p uuid) returns jsonb language plpgsql as $$ begin return record_track_step_progress(p, 'theory_done');"
             " exception when sqlstate 'PT422' or sqlstate 'PT409' then return null; end $$; grant execute on function public.t_rec(uuid) to authenticated;")
        if "--plans" in a:
            out = psql(PLANS, quiet=False)
            print("| RPC | Execution Time ms | Buffers (topo) |\n|---|---|---|")
            for l in out.splitlines():
                if "PLAN|" in l:
                    label, t, b = l.split("PLAN|", 1)[1].split("|")[:3]
                    print(f"| {label} | {t} | {b} |")
            return
        pre = EXPLAIN if "--explain" in a else ""
        out = psql(f"\\set runs {runs if not pre else 1}\n" + pre + BENCH, quiet=False)
        if pre:
            print(out)
        else:
            print("| RPC | p50 ms | p95 ms | min ms |\n|---|---|---|---|")
            for l in out.splitlines():
                if "BENCH|" in l:
                    label, p50, p95, mn = l.split("BENCH|", 1)[1].split("|")[:4]
                    print(f"| {label} | {p50} | {p95} | {mn} |")


if __name__ == "__main__":
    main()
