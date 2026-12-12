"""Inventario das 15 trilhas antigas -> catalog_nodes reais, questoes servaveis e fichas. Somente SELECT."""
import sys, json, glob, os, unicodedata, re
SP = r"C:\Users\lucas\AppData\Local\Temp\claude\s\518213104957\scratchpad"
sys.path.insert(0, SP)
import db
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
OUT = os.path.join(os.path.dirname(__file__), "out")

def norm(s):
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", " ", s).strip()

def load_db():
    c = db.connect()
    nodes = c.execute("select id::text,subject,parent_id::text,title,order_index from catalog_nodes").fetchall()
    q = dict(c.execute("select catalog_node_id::text,count(*) from servable_questions group by 1").fetchall())
    return nodes, q

def fuzzy(m, tail, nodes):
    tk = set(norm(tail.replace("_", " ")).split()) - {"de", "e", "do", "da"}
    best = []
    for i, s, p, t, o in nodes:
        if s != m: continue
        nk = set(norm(t).split())
        sc = sum(1 for a in tk if any(b.startswith(a[:5]) or a.startswith(b[:5]) for b in nk if len(b) > 3 and len(a) > 3))
        if sc: best.append((sc, i))
    best.sort(reverse=True)
    return [best[0][1]] if best and (len(best) == 1 or best[0][0] > best[1][0]) else []

def main():
    nodes, qdirect = load_db()
    children = {}
    for i, s, p, t, o in nodes:
        children.setdefault(p, []).append(i)
    def total(i):
        return qdirect.get(i, 0) + sum(total(k) for k in children.get(i, []))
    by_key = {}
    for i, s, p, t, o in nodes:
        by_key.setdefault((s, norm(t)), []).append(i)
    inv = json.load(open(os.path.join(SP, "learning", "fichas_inventario.json"), encoding="utf-8"))
    fichas = {}
    for f in inv:
        if f["catalog_node_id"]:
            fichas.setdefault(f["catalog_node_id"], []).append(f)
    topmap = {f["topico"]: f["catalog_node_id"] for f in inv if f["catalog_node_id"] and f["topico"]}
    res = []
    for fp in sorted(glob.glob(os.path.join(ROOT, "tool/content/curriculum/trilhas/*.json"))):
        d = json.load(open(fp, encoding="utf-8"))
        m = d["materia"]
        for e in d["etapas"]:
            tail = e["topico"].split(".", 1)[1]
            ids = by_key.get((m, norm(tail)), []) or by_key.get((m, norm(e["objetivo"])), [])
            how = "titulo" if ids else None
            if not ids and e["topico"] in topmap:
                ids = [topmap[e["topico"]]]; how = "ficha_inventario"
            if not ids:
                ids = fuzzy(m, tail, nodes); how = "aproximado" if ids else None
            nid = ids[0] if len(ids) == 1 else None
            fs = fichas.get(nid, []) if nid else []
            res.append(dict(materia=m, ordem=e["ordem"], topico=e["topico"], nivel=e["nivel"], objetivo=e["objetivo"],
                subtopicos=e.get("subtopicos", []), prerequisitos=e.get("prerequisitos", []), horas=e.get("estimativa_horas"),
                match_n=len(ids), como=how, node_id=nid, questoes=total(nid) if nid else None,
                fichas=[dict(id=f["id"], parecer=f["parecer_ia"], humana=f["requer_revisao_humana"], titulo=f["titulo"]) for f in fs]))
    json.dump(res, open(os.path.join(OUT, "inventario_trilhas_antigas.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    # catalogo completo com contagens (insumo da construcao)
    cat = []
    for i, s, p, t, o in nodes:
        fs = fichas.get(i, [])
        cat.append(dict(id=i, subject=s, parent=p, title=t, order=o, q_total=total(i), q_direct=qdirect.get(i, 0), fichas=[f["id"] for f in fs],
                        fichas_ok=[f["id"] for f in fs if f["parecer_ia"] == "aprovado" and not f["requer_revisao_humana"]]))
    json.dump(cat, open(os.path.join(OUT, "catalogo_contagens.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    miss = [r for r in res if not r["node_id"]]
    print(len(res), "etapas;", len(miss), "sem no")
    for r in res:
        print(r["materia"], r["ordem"], r["topico"].split(".")[1], r["como"], r["match_n"], r["questoes"], len(r["fichas"]), sum(1 for f in r["fichas"] if f["parecer"]=="aprovado" and not f["humana"]))
main()
