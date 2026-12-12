"""Pacote complementar de fichas EXISTENTES para traducao/revisao editorial por outra equipe.
Uso: python build_complementar.py [--saida out/complementar]
Gera (sem julgar nem editar nada; so copia os registros reais, completos):
  fichas_existentes.jsonl      1 linha por ficha canonica (texto original, referencias com metadados de verificacao, estado, versao)
  conflitos_source_id.json     para cada source_id presente em varios arquivos R*: TODAS as variantes completas (+ a versao canonica do build)
  duplicidades_pares.json      pares com mesmo no+tipo (e titulo similar): os dois registros completos
  MANIFESTO.json               contagens e sha256 (determinismo)
Fonte canonica: a mesma de build_pacote.py (importa dele; nao ha segunda regra)."""
import argparse, glob, hashlib, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_pacote as B

L = os.path.dirname(HERE)


def sha(s): return hashlib.sha256((s or "").encode("utf-8")).hexdigest()


def cru_recuperado(base):
    p = os.path.join(base, "out", "theory_seed_recuperado.json")
    return {x["source_id"]: x for x in B.jload(p)}


def cru_rec(base):
    """{source_id: [ {arquivo, lote, registro rec/1 completo, body_md lido do .md ao lado} ]} (ordem de arquivo estavel)."""
    out = {}
    for f in sorted(glob.glob(os.path.join(base, "recuperacao", "R*", "*.json"))):
        r = B.jload(f)
        if not isinstance(r, dict) or r.get("schema") != "rec/1":
            continue
        md = (r.get("ficha") or {}).get("body_md_arquivo")
        body = B.ler_md(os.path.join(os.path.dirname(f), md)) if md else ""
        out.setdefault(r["source_id"], []).append({"arquivo": os.path.relpath(f, base).replace("\\", "/"), "lote": r.get("lote"),
                                                    "registro": r, "body_md": body})
    return out


def ficha_completa(sid, F, rec, recs):
    """Registro completo da ficha canonica: seed (se houver) ou o rec/1 'nova' que o build usou."""
    if sid in rec:
        x = dict(rec[sid]); origem = "out/theory_seed_recuperado.json"
        body = x.get("body_md", "")
    else:
        v = [r for r in recs.get(sid, []) if r["registro"].get("acao") == "nova"]
        v = v[0]; fi = v["registro"]["ficha"]
        x = {**{k: val for k, val in fi.items() if k != "body_md_arquivo"}, "source_id": sid, "body_md": v["body_md"],
             "revisao": v["registro"].get("revisao"), "procedencia": v["registro"].get("procedencia")}
        origem = v["arquivo"]; body = v["body_md"]
    return {"source_id": sid, "origem_arquivo": origem, "content_version_atual": 1, "body_sha256": sha(body),
            "nota_versao": "fichas ainda nao importadas: content_version = 1; source_version das traducoes deve repetir o valor vigente",
            "ficha": x}


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--saida", default=os.path.join(HERE, "out", "complementar"))
    a = ap.parse_args(argv)
    os.makedirs(a.saida, exist_ok=True)
    F, apos, info = B.carregar_fichas(L)
    rec, recs = cru_recuperado(L), cru_rec(L)
    fichas = [ficha_completa(sid, F, rec, recs) for sid in sorted(F)]
    with open(os.path.join(a.saida, "fichas_existentes.jsonl"), "w", encoding="utf-8", newline="\n") as f:
        for x in fichas:
            f.write(json.dumps(x, ensure_ascii=False, sort_keys=True) + "\n")
    conf = []
    for sid, arqs in sorted(info["source_id_em_varios_arquivos_R"].items()):
        conf.append({"source_id": sid, "arquivos_R": arqs,
                     "versao_no_seed_recuperado": rec.get(sid),
                     "variantes_rec": recs.get(sid, []),
                     "ficha_canonica_no_build": next((x for x in fichas if x["source_id"] == sid), None),
                     "aposentada_por_fusao": sid in apos})
    B.jdump(os.path.join(a.saida, "conflitos_source_id.json"), conf)
    por = {x["source_id"]: x for x in fichas}
    pares = []
    for p in B.duplicadas(F):
        pares.append({**p, "ficha_a": por[p["a"]], "ficha_b": por[p["b"]]})
    B.jdump(os.path.join(a.saida, "duplicidades_pares.json"), pares)
    man = {"fichas": len(fichas), "conflitos_source_id": len(conf), "pares_duplicidade": len(pares),
           "sha256": {n: hashlib.sha256(open(os.path.join(a.saida, n), "rb").read()).hexdigest()
                      for n in ("fichas_existentes.jsonl", "conflitos_source_id.json", "duplicidades_pares.json")}}
    B.jdump(os.path.join(a.saida, "MANIFESTO.json"), man)
    print(json.dumps({k: v for k, v in man.items() if k != "sha256"}))


if __name__ == "__main__":
    main()
