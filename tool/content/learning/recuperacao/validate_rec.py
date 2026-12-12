#!/usr/bin/env python3
"""Validador das recuperacoes de fichas (recuperacao/<lote>/<source_id>.json + .md). Nao escreve nada.

  python validate_rec.py [R5 ...]        # sem argumento: todos os lotes em recuperacao/R*/

Formato e checklist: docs/learning/expansao/PIPELINE_RECUPERACAO.md. Erro bloqueia o build; aviso vai para o relatorio.
Checagens: esquema e coerencia das decisoes (alvo existe, alvo lista a fundida), estado de revisao (nunca 'aprovada',
nunca revisao humana marcada por IA), estrutura minima por tipo, LaTeX (delimitadores e chaves balanceados, formula
em texto plano fora de $), referencias (presentes, https, verificacao com data e situacao), tamanho, termos suspeitos
(meta-texto de processo), duplicidade (linhas repetidas no corpo; similaridade com outras fichas do seed).
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
L = os.path.dirname(HERE)
sys.path.insert(0, L)
from build_theory_seed import plain_words  # noqa: E402
from import_theory import META  # noqa: E402

ACOES = {"fundir", "descartar", "reclassificar", "mapear", "receber_fusao", "recuperar", "nova"}  # nova = ficha inedita (lote aditivo)
NOVA_ARQ = {}  # source_id de ficha nova -> arquivos que a declaram (unicidade)
SLUG = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
APOSENTA = {"fundir", "descartar"}
ESTADOS = {"rascunho", "revisada_ia", "revisao_humana_pendente"}  # 'aprovada' so por humano, fora deste pipeline
ETAPAS = {"ia_rodada_1", "ia_rodada_2", "humana"}
SITUACOES = {"verificada", "parcial", "nao_verificada", "nao_verificavel"}
KINDS = {"ficha", "resumo", "exemplo_resolvido", "erros_comuns"}
LEVELS = {"fundamental", "intermediario", "avancado"}
UUID = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
DATA = re.compile(r"^\d{4}-\d{2}-\d{2}$")
FAIXA = {"ficha": (250, 1300), "exemplo_resolvido": (150, 900), "resumo": (80, 500), "erros_comuns": (80, 600)}
SECOES = {  # estrutura minima por tipo (regex sobre os titulos ##)
    "ficha": {"ideia central": r"ideia central|objetivo|conceito|para que serve|contexto",
              "exemplo resolvido": r"exemplo",
              "erros comuns": r"erros comuns|armadilhas",
              "resumo": r"em resumo|resumo"},
    "exemplo_resolvido": {"exemplo resolvido": r"exemplo", "erros comuns": r"erros comuns|armadilhas",
                          "resumo": r"em resumo|resumo|dica de prova"},
}
SUSPEITOS = re.compile(r"n[ãa]o verificad|conferir (antes|edi|o texto)|antes de aprovar|\ba confirmar|\ba identificar|"
                       r"(?-i:\bTODO\b|\bIA\b)|lorem|como (um )?modelo de linguagem|Progress[ãa]o:|\bL\d-[\w-]+|"
                       r"\[(?:ref|fonte)\]", re.I)
# formula em texto plano: "X = Y / Z", "a^b" ou "raiz(" fora de $...$
PLANA = re.compile(r"(?<![\w$])[A-Za-z]{1,4}\s*=\s*[\w(]+\s*[/*^·×]\s*[\w(]|\w\^\w|raiz\(")
NORMA = re.compile(r"\b(Lei|Decreto|EC|LC|CF|CDC|LDB|CLT)\b\s*n?º?\s*[\d./]+|\bart(s)?\.\s*\d", re.I)


def rd(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def load_lote(d):
    """Devolve {source_id: rec} com o corpo .md ja carregado em rec['_body'] (quando ha ficha)."""
    out = {}
    for p in sorted(glob.glob(os.path.join(d, "*.json"))):
        r = rd(p)
        r["_arquivo"] = os.path.relpath(p, L).replace("\\", "/")
        f = r.get("ficha")
        if f and f.get("body_md_arquivo"):
            mp = os.path.join(d, f["body_md_arquivo"])
            r["_body"] = open(mp, encoding="utf-8").read() if os.path.exists(mp) else None
        if r.get("acao") == "nova": NOVA_ARQ.setdefault(r.get("source_id"), []).append(r["_arquivo"])
        out[r.get("source_id")] = r
    return out


def catalogo():
    return {n["id"]: n for n in rd(os.path.join(L, "out", "catalog_nodes_cache.json"))}


def math_spans(md):
    """Separa texto e trechos $...$/$$...$$ (respeitando \\$). Devolve (texto_fora, [formulas], erro|None)."""
    fora, forms, i, n = [], [], 0, len(md)
    while i < n:
        if md[i] == "\\" and i + 1 < n:
            fora.append(md[i:i + 2]); i += 2; continue
        if md[i] == "$":
            dl = "$$" if md.startswith("$$", i) else "$"
            j = md.find(dl, i + len(dl))
            while j != -1 and md[j - 1] == "\\":
                j = md.find(dl, j + 1)
            if j == -1:
                return "".join(fora), forms, f"delimitador {dl} sem fechamento perto de: {md[i:i + 40]!r}"
            forms.append(md[i + len(dl):j]); i = j + len(dl); fora.append(" "); continue
        fora.append(md[i]); i += 1
    return "".join(fora), forms, None


def latex_erros(f):
    e, prof = [], 0
    for k, c in enumerate(f):
        if c == "{" and (k == 0 or f[k - 1] != "\\"): prof += 1
        if c == "}" and (k == 0 or f[k - 1] != "\\"): prof -= 1
        if prof < 0: break
    if prof: e.append(f"chaves desbalanceadas em ${f}$")
    if len(re.findall(r"\\left\b", f)) != len(re.findall(r"\\right\b", f)): e.append(f"\\left/\\right desbalanceados em ${f}$")
    if not f.strip(): e.append("formula vazia")
    if "\n\n" in f: e.append("formula atravessa paragrafo")
    return e


def shingles(t, k=5):
    w = re.findall(r"[\wÀ-ÿ]+", t.lower())
    return {" ".join(w[i:i + k]) for i in range(max(0, len(w) - k + 1))}


def jacc(a, b):
    return len(a & b) / len(a | b) if a and b else 0.0


def check(recs, seed):
    """recs: {sid: rec} (todos os lotes); seed: {sid: registro} (base). Devolve (erros, avisos)."""
    E, W = [], []
    cat = catalogo(); slugs_novos = {}
    slugs_seed = {x.get("slug"): s_ for s_, x in seed.items()}
    for sid, r in recs.items():
        p = f"{r.get('_arquivo', sid)}"
        for k in ("schema", "lote", "source_id", "acao", "motivo", "procedencia", "revisao", "log"):
            if r.get(k) in (None, "", []): E.append(f"{p}: falta {k}")
        if r.get("schema") != "rec/1": E.append(f"{p}: schema deve ser rec/1")
        if r.get("acao") not in ACOES: E.append(f"{p}: acao invalida {r.get('acao')}")
        nova = r.get("acao") == "nova"
        if nova:
            if sid in seed: E.append(f"{p}: ficha nova reutiliza source_id existente {sid}")
            if len(set(NOVA_ARQ.get(sid, []))) > 1: E.append(f"{p}: source_id novo declarado em mais de um arquivo {NOVA_ARQ[sid]}")
            if r.get("lote") in ("R0", "R1", "R2", "R3", "R4", "R5"): E.append(f"{p}: ficha nova deve usar lote proprio (R6, R7, ...), nao {r.get('lote')}")
        elif sid not in seed: E.append(f"{p}: source_id fora do seed")
        rv, pr = r.get("revisao") or {}, r.get("procedencia") or {}
        if rv.get("humana") is not False and rv.get("humana_por") is None:
            E.append(f"{p}: revisao.humana so pode ser true com humana_por/humana_em preenchidos por pessoa")
        if pr.get("etapa") not in ETAPAS: E.append(f"{p}: procedencia.etapa invalida")
        if pr.get("etapa") == "humana" and not rv.get("humana_por"): E.append(f"{p}: etapa humana sem revisor")
        for ev in r.get("log") or []:
            if not DATA.match(str(ev.get("data", ""))) or ev.get("etapa") not in ETAPAS or not ev.get("evento"):
                E.append(f"{p}: evento de log incompleto {ev}")
        a, alvo = r.get("acao"), r.get("alvo")
        if nova:
            f0 = r.get("ficha") or {}
            for k in ("slug", "subject", "title", "kind", "level", "categories", "catalog_node_id"):
                if not f0.get(k): E.append(f"{p}: ficha nova sem {k}")
            if f0.get("slug") and not SLUG.match(f0["slug"]): E.append(f"{p}: slug invalido {f0['slug']!r}")
            if f0.get("slug") in slugs_seed: E.append(f"{p}: slug duplicado com {slugs_seed[f0['slug']]}")
            elif f0.get("slug"):
                if f0["slug"] in slugs_novos and slugs_novos[f0["slug"]] != sid: E.append(f"{p}: slug duplicado com ficha nova {slugs_novos[f0['slug']]}")
                slugs_novos[f0["slug"]] = sid
            nd = cat.get(f0.get("catalog_node_id"))
            if f0.get("catalog_node_id") and not nd: E.append(f"{p}: catalog_node_id inexistente no catalogo")
            elif nd and nd["subject"] != f0.get("subject"): E.append(f"{p}: materia {f0.get('subject')} difere da do no ({nd['subject']})")
            if set(f0.get("categories") or []) - {"enem", "vestibular", "concurso"}: E.append(f"{p}: categories invalidas {f0.get('categories')}")
        if a in APOSENTA:
            if r.get("ficha"): E.append(f"{p}: ficha aposentada nao deve trazer conteudo")
            if rv.get("estado") != "aposentada": E.append(f"{p}: revisao.estado deve ser 'aposentada'")
            t = recs.get(alvo)
            if not alvo or (alvo not in seed and not UUID.match(alvo)): E.append(f"{p}: alvo inexistente {alvo}")
            elif not t or sid not in ((t.get("procedencia") or {}).get("fundidas") or []):
                E.append(f"{p}: alvo {alvo} nao registra esta ficha em procedencia.fundidas")
            continue
        f = r.get("ficha")
        if not f:
            E.append(f"{p}: acao {a} exige ficha"); continue
        if rv.get("estado") not in ESTADOS: E.append(f"{p}: revisao.estado invalido ({rv.get('estado')})")
        for fs in pr.get("fundidas") or []:
            o = recs.get(fs)
            if not o or o.get("alvo") != sid: E.append(f"{p}: fundida {fs} nao aponta para este alvo")
        b = r.get("_body")
        if not b: E.append(f"{p}: corpo .md ausente"); continue
        kind = f.get("kind") or seed.get(sid, {}).get("kind")
        if kind not in KINDS: E.append(f"{p}: kind invalido")
        if (f.get("level") or seed.get(sid, {}).get("level")) not in LEVELS: E.append(f"{p}: level invalido")
        nid = f.get("catalog_node_id") or seed.get(sid, {}).get("catalog_node_id")
        if not nid or not UUID.match(nid): E.append(f"{p}: catalog_node_id ausente/invalido")
        heads = [h.strip().lower() for h in re.findall(r"^##\s+(.+)$", b, re.M)]
        for nome, rx in SECOES.get(kind, {}).items():
            if not any(re.search(rx, h) for h in heads): E.append(f"{p}: falta secao '{nome}'")
        fora, forms, err = math_spans(b)
        if err: E.append(f"{p}: LaTeX: {err}")
        for fm in forms:
            E += [f"{p}: LaTeX: {x}" for x in latex_erros(fm)]
        for m in PLANA.finditer(re.sub(r"`[^`]*`", " ", fora)):
            W.append(f"{p}: possivel formula em texto plano: {fora[max(0, m.start() - 15):m.end() + 15]!r}")
        if re.search(r"(?<![\\$])\$\s*\d", fora) or re.search(r"R\$(?!\\)", b.replace("R\\$", "")):
            E.append(f"{p}: cifrao de moeda sem escape (use R\\$)")
        if META.search(b) or META.search(f.get("title", "")): E.append(f"{p}: meta-texto de processo (regex do import_theory)")
        for m in SUSPEITOS.finditer(b + "\n" + f.get("title", "")):
            E.append(f"{p}: termo suspeito {m.group(0)!r}")
        nw, (lo, hi) = plain_words(b), FAIXA.get(kind, (0, 10 ** 6))
        if not lo <= nw <= hi: W.append(f"{p}: {nw} palavras fora da faixa {lo}-{hi} para {kind}")
        linhas = [re.sub(r"\W+", " ", x).strip().lower() for x in b.splitlines() if len(x) > 40]
        dup = {x for x in linhas if linhas.count(x) > 1}
        if dup: E.append(f"{p}: linhas repetidas no corpo: {sorted(dup)[:2]}")
        refs = f.get("references") or []
        if not refs: E.append(f"{p}: sem referencias")
        for x in refs:
            v = x.get("verificacao") or {}
            if not x.get("source") or not x.get("citation"): E.append(f"{p}: referencia sem source/citation")
            if x.get("url") and not x["url"].startswith("https://"): E.append(f"{p}: url nao https {x['url']}")
            if v.get("situacao") not in SITUACOES or not DATA.match(str(v.get("data", ""))):
                E.append(f"{p}: referencia sem verificacao valida: {x.get('citation', '')[:50]}")
            if v.get("situacao") == "verificada" and not (x.get("url") or x.get("isbn") or v.get("evidencia")):
                E.append(f"{p}: 'verificada' sem url/isbn/evidencia: {x.get('citation', '')[:50]}")
            if SUSPEITOS.search(x.get("citation", "") + " " + x.get("source", "")):
                E.append(f"{p}: meta-texto na referencia: {x.get('citation', '')[:60]}")
        if not any((x.get("verificacao") or {}).get("situacao") in ("verificada", "parcial") for x in refs):
            W.append(f"{p}: nenhuma referencia verificada")
        if NORMA.search(b):
            if not f.get("expires_at") and not seed.get(sid, {}).get("expires_at"):
                E.append(f"{p}: conteudo normativo sem expires_at (vigencia)")
            if not any("planalto.gov.br" in (x.get("url") or "") or "gov.br" in (x.get("url") or "") for x in refs):
                W.append(f"{p}: conteudo normativo sem referencia oficial com URL")
    # similaridade: corpo recuperado x outras fichas que continuam no seed (exceto as fundidas nele)
    apos = {s for s, r in recs.items() if r.get("acao") in APOSENTA}
    base = {s: shingles(x.get("body_md", "")) for s, x in seed.items() if s not in apos}
    for sid, r in recs.items():
        if not r.get("_body"): continue
        sh, fund = shingles(r["_body"]), set((r.get("procedencia") or {}).get("fundidas") or []) | {sid}
        for o, osh in base.items():
            if o in fund: continue
            j = jacc(sh, osh)
            if j >= 0.5: E.append(f"{r['_arquivo']}: similaridade {j:.2f} com {o} (duplicidade)")
            elif j >= 0.3: W.append(f"{r['_arquivo']}: similaridade {j:.2f} com {o}")
    return E, W


def base_seed():
    """theory_seed.json (260) com os registros do seed final por cima (versao revisada pela IA)."""
    seed = {x["source_id"]: x for x in rd(os.path.join(L, "out", "theory_seed.json"))}
    for x in rd(os.path.join(L, "out", "theory_seed_final.json")):
        seed[x["source_id"]] = x
    return seed


def selftest():
    """Garante que as checagens disparam (python validate_rec.py --selftest)."""
    assert math_spans("a $x^{2}$ b R\\$ 5")[2] is None and math_spans("a $x b")[2]
    assert latex_erros("\\frac{1}{2") and not latex_erros("\\frac{1}{2}")
    seed = {"S1": {"kind": "ficha", "level": "intermediario", "catalog_node_id": "00000000-0000-0000-0000-000000000000", "body_md": "x"},
            "S2": {"kind": "resumo", "body_md": "y"}}
    ok_ref = [{"source": "s", "citation": "c", "url": "https://x", "verificacao": {"data": "2026-12-10", "situacao": "verificada"}}]
    base = {"schema": "rec/1", "lote": "RT", "motivo": "m", "log": [{"data": "2026-12-10", "etapa": "ia_rodada_1", "evento": "e"}],
            "procedencia": {"etapa": "ia_rodada_1", "fundidas": ["S2"]}, "revisao": {"estado": "revisao_humana_pendente", "humana": False, "humana_por": None}}
    r1 = dict(base, source_id="S1", acao="receber_fusao", ficha={"references": ok_ref}, _arquivo="t",
              _body="## Ideia central\nconferir antes de aprovar; $\\frac{1}{2$ e CPI = EV / AC\n## Resumo\nfim")
    r2 = dict(base, source_id="S2", acao="fundir", alvo="S1", ficha=None, _arquivo="t2", procedencia={"etapa": "ia_rodada_1", "fundidas": []},
              revisao={"estado": "aposentada", "humana": False, "humana_por": None})
    E, W = check({"S1": r1, "S2": r2}, seed)
    txt = "\n".join(E + W)
    for esperado in ("falta secao 'exemplo resolvido'", "falta secao 'erros comuns'", "chaves desbalanceadas", "termo suspeito", "texto plano"):
        assert esperado in txt, (esperado, txt)
    assert not any("t2:" in e for e in E), E
    r1["revisao"] = dict(r1["revisao"], estado="aprovada")
    assert any("revisao.estado invalido" in e for e in check({"S1": r1, "S2": r2}, seed)[0])
    print("selftest ok")


def main():
    if "--selftest" in sys.argv:
        selftest(); return 0
    lotes = sys.argv[1:] or sorted((os.path.basename(d) for d in glob.glob(os.path.join(HERE, "R*")) if os.path.isdir(d)), key=lambda x: (x != "R5", x))
    recs = {}
    for lt in lotes:
        recs.update(load_lote(os.path.join(HERE, lt)))
    E, W = check(recs, base_seed())
    print(f"lotes {', '.join(lotes)}: {len(recs)} registros; erros {len(E)}; avisos {len(W)}")
    for e in E: print("  ERRO", e)
    for w in W: print("  aviso", w)
    return 1 if E else 0


if __name__ == "__main__":
    sys.exit(main())
