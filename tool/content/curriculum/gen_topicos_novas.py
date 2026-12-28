#!/usr/bin/env python3
"""Gera topicos_novas_local.json: tópicos das 38 disciplinas só do catálogo que já estão em migrations LOCAIS (supabase/migrations/*.sql). Só leitura; sem banco.
É uma foto PARCIAL (a migration F14 só traz os nós novos); a matriz completa vive no servidor. Uso: python gen_topicos_novas.py"""
import collections, glob, json, os, re
D = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(os.path.join(D, "..", "..", ".."))
PAT = re.compile(r"insert into (?:public\.)?catalog_nodes\s*\([^)]*\)\s*(?:select|values)\s*\(?\s*'[0-9a-f-]{36}',\s*'([a-z_0-9]+)',\s*null,\s*'((?:[^']|'')*)'")


def main():
    disc = json.load(open(os.path.join(D, "disciplinas.json"), encoding="utf-8"))["disciplinas"]
    novas = sorted(c for c, v in disc.items() if v["origem_cuidados"] == "perfil_da_area")
    top = collections.defaultdict(list)
    for f in sorted(glob.glob(os.path.join(RAIZ, "supabase", "migrations", "*.sql"))):
        for m in PAT.finditer(open(f, encoding="utf-8", errors="ignore").read()):
            t = m.group(2).replace("''", "'")
            if m.group(1) in novas and t not in top[m.group(1)]: top[m.group(1)].append(t)
    out = {"_nota": "Foto PARCIAL e local (migrations F14, nós raiz novos). Matriz completa: servidor. Disciplina ausente = sem tópico em arquivo; não usar para rejeitar tópico.",
           "sem_topico_local": [c for c in novas if c not in top], "disciplinas": {c: top[c] for c in novas if c in top}}
    json.dump(out, open(os.path.join(D, "topicos_novas_local.json"), "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1, sort_keys=True)
    print(f"{len(out['disciplinas'])} disciplinas com tópico local, {sum(map(len, top.values()))} tópicos; sem tópico local: {out['sem_topico_local']}")


if __name__ == "__main__":
    main()
