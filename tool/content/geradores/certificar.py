#!/usr/bin/env python3
"""Certificação por FAMÍLIA do gerador determinístico (não substitui revisão humana; não publica nada).
  python certificar.py registrar <revisao_familias.jsonl>   grava certificacao.json: família certificada = parecer 'certificar' do revisor independente
                                                            + hash do código da função revisada (mudou o código => perde a certificação)
  python certificar.py aplicar <lote> <amostra_revisada.jsonl> [--sim]   promove questões `aguardando_revisao` de famílias certificadas, SE a amostra
                                                            independente de questões efetivamente geradas da família estiver 100% 'aprovado' e a verificação
                                                            computacional (verificacao.codigo) passar. Sem --sim só mostra o que faria.
Questão de família certificada fica marcada (tag `familia_certificada:<nome>@<hash>`, resolucao.metodo=verificacao_computacional,
revisao.parecer=aprovado_por_familia) — distinguível das autorais convencionais. Risco residual: lógica pedagógica só é revisada por
família + amostra; ambiguidade semântica fora da amostra não é vista pelo código."""
import hashlib, inspect, json, os, sys, collections

AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI); sys.path.insert(0, os.path.join(AQUI, "..", "pipeline"))
REG = os.path.join(AQUI, "certificacao.json")
import gerador as G  # noqa: E402


def hash_familia(nome): return hashlib.sha256(inspect.getsource(G.FAMILIAS[nome][3]).encode("utf-8")).hexdigest()[:12]


def registrar(path):
    reg = json.load(open(REG, encoding="utf-8")) if os.path.exists(REG) else {}  # mescla: revisões novas atualizam só as famílias que citam
    for l in open(path, encoding="utf-8"):
        if not l.strip(): continue
        r = json.loads(l); n = r["familia"]
        if n not in G.FAMILIAS: continue
        reg[n] = {"status": "certificada" if r["parecer"] == "certificar" else "ajustada_aguardando_nova_revisao", "hash_codigo": hash_familia(n) if r["parecer"] == "certificar" else None,
                  "parecer": r["parecer"], "capacidade": r.get("capacidade_pedagogica"), "pendencias": r.get("problemas", []) if r["parecer"] != "certificar" else []}
    json.dump(reg, open(REG, "w", encoding="utf-8"), ensure_ascii=False, indent=1); print(collections.Counter(v["status"] for v in reg.values()))


def certificada(nome, reg):
    r = reg.get(nome); return bool(r and r["status"] == "certificada" and r["hash_codigo"] == hash_familia(nome))


def aplicar(lote, amostra, sim):
    import run
    reg = json.load(open(REG, encoding="utf-8")); qs = run.load(lote)
    am = collections.defaultdict(list)
    for l in open(amostra, encoding="utf-8"):
        if l.strip(): r = json.loads(l); q = qs.get(r["id"]); fam = next((t[8:] for t in (q or {}).get("tags", []) if t.startswith("gerador:")), None); am[fam].append(r["parecer"])
    n = 0; resumo = collections.Counter()
    for q in qs.values():
        fam = next((t[8:] for t in q.get("tags", []) if t.startswith("gerador:")), None)
        if not fam or q["estado"] != "aguardando_revisao": continue
        if not certificada(fam, reg): resumo["familia_nao_certificada:" + fam] += 1; continue
        if not am.get(fam) or any(p != "aprovado" for p in am[fam]): resumo["amostra_ausente_ou_reprovada:" + fam] += 1; continue
        ns = {}
        try: exec(q["verificacao"]["codigo"], ns); ok = [i for i, v in enumerate(ns["valores"]) if abs(v - ns["correta"]) < 1e-9] == [q["gabarito"]]
        except Exception: ok = False
        if not ok: resumo["verificacao_falhou"] += 1; continue
        resumo["promovida"] += 1
        if sim:
            q["resolucao"] = {"metodo": "verificacao_computacional", "resposta": q["gabarito"], "confianca": "alta", "ambigua": False}; q["resolucao_ok"] = True
            q["revisao"] = {"parecer": "aprovado_por_familia", "qualidade_explicacao": None, "distratores": None, "fonte_verificada": None, "fonte_nota": "familia certificada + amostra independente aprovada", "motivos": []}
            q.setdefault("tags", []).append(f"familia_certificada:{fam}@{reg[fam]['hash_codigo']}")
            run.mover(q, "em_revisao", "verificacao_computacional"); run.mover(q, "aprovada_validacao_automatizada", "revisao_por_familia"); run.mover(q, "publicavel", "gates_concluidos"); n += 1
    if sim: run.save(lote, qs)
    print(dict(resumo), "APLICADO" if sim else "(simulação; use --sim)")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["registrar"]: registrar(a[1])
    elif a[:1] == ["aplicar"]: aplicar(a[1], a[2], "--sim" in a)
    else: print(__doc__)
