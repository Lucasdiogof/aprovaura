"""Exporta o catalogo curricular de producao (SOMENTE LEITURA) para out/catalogo_snapshot.json.
Usa `supabase db query --read-only` com o PAT do cofre local (vault.ps1), injetado so em variavel de ambiente; nada e impresso.
Contagens vêm de catalog_node_question_stats (servíveis, categoria 'all', diretas por nó). Nao contem dados de usuarios: so nos, categorias, titulos en/es e contagem de questoes servíveis por no/dificuldade.
Uso: python export_catalog_snapshot.py"""
import datetime, json, os, re, shutil, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
REF = "cesuqfgrtcitatxvokez"
SQL = """
with q as (
  select node_id nid, difficulty d, sum(question_count)::int c
  from catalog_node_question_stats where category='all' and five_options is not null group by 1,2),
cnt as (select nid, jsonb_object_agg(d, c) by_difficulty, sum(c)::int total from q group by nid)
select jsonb_build_object(
 'nodes', (select jsonb_agg(jsonb_build_object('id',n.id,'subject',n.subject,'parent_id',n.parent_id,'title',n.title,
     'order_index',n.order_index,
     'categories',(select coalesce(jsonb_agg(c.category order by c.category),'[]') from catalog_node_categories c where c.catalog_node_id=n.id),
     'i18n',(select coalesce(jsonb_object_agg(t.locale,t.title),'{}') from catalog_node_translations t where t.catalog_node_id=n.id),
     'question_categories',(select coalesce(jsonb_object_agg(x.category,x.c),'{}'::jsonb) from (select category, sum(question_count)::int c from catalog_node_question_stats s where s.node_id=n.id and s.category<>'all' group by 1) x),
     'questions_total',coalesce(cnt.total,0),'questions_by_difficulty',coalesce(cnt.by_difficulty,'{}'::jsonb))
     order by n.subject,n.order_index) from catalog_nodes n left join cnt on cnt.nid=n.id),
 'stats_version',(select version from catalog_stats_meta)) j
"""
def vault_pat():
    ps = os.path.join(os.environ["USERPROFILE"], ".config", "claude-secrets", "vault.ps1")
    out = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ps, "get", "--id", "supabase.aprovaura.production.pat"],
                         capture_output=True, text=True).stdout
    m = re.search(r"sbp_[A-Za-z0-9]+", out)
    if not m: sys.exit("PAT do cofre nao encontrado (supabase.aprovaura.production.pat)")
    return m.group(0)
env = dict(os.environ, SUPABASE_ACCESS_TOKEN=vault_pat())
sql = " ".join(SQL.split())  # uma linha: o CLI no Windows quebra argumentos com quebra de linha
r = subprocess.run([shutil.which("supabase") or "supabase", "db", "query", "--read-only", f"--remote={REF}", sql], capture_output=True, text=True, encoding="utf-8", errors="replace", env=env)
t = r.stdout
try:
    rows = json.loads(t[t.find("{"):t.rfind("}") + 1])["rows"]
    snap = rows[0]["j"]
except Exception:
    sys.exit("consulta falhou (codigo %s): %s" % (r.returncode, (r.stderr or t)[-300:]))
# nomes oficiais das materias (curriculo do repositorio); so o nome, nunca as categorias planejadas
cur = json.load(open(os.path.join(HERE, "..", "..", "curriculum", "curriculum.json"), encoding="utf-8"))
titles = {k: v["nome"] for k, v in cur["existentes"].items()}
titles.update({m["slug"]: m["nome"] for m in cur["novas"]})
snap["subject_titles"] = {s_: titles[s_] for s_ in sorted({n["subject"] for n in snap["nodes"]}) if s_ in titles}
snap["gerado_em"] = datetime.datetime.now().isoformat(timespec="seconds")
snap["origem"] = "producao (SELECT, somente leitura)"
with open(os.path.join(HERE, "out", "catalogo_snapshot.json"), "w", encoding="utf-8") as f:
    json.dump(snap, f, ensure_ascii=False, indent=1)
print("nos:", len(snap["nodes"]), "| materias:", len({n["subject"] for n in snap["nodes"]}), "| questoes (servíveis):", sum(n["questions_total"] for n in snap["nodes"]), "| stats_version:", snap["stats_version"])
