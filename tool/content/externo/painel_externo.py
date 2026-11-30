"""Gera a seção EXTERNO + produtividade por lote para o painel (docs/content/PAINEL_EXTERNO.md). Só leitura, zero tokens.
python painel_externo.py   -> imprime e grava docs/content/PAINEL_EXTERNO.md (incluído por pipeline/painel.py)."""
import collections, glob, json, os, sys
D = os.path.dirname(os.path.abspath(__file__)); C = os.path.dirname(D); RAIZ = os.path.abspath(os.path.join(C, "..", ".."))
ST = os.path.join(D, "staging")

def jl(p):
    return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()] if os.path.exists(p) else []

def main():
    v1 = jl(os.path.join(D, "pacote_chatgpt", "aprovaura-acervo-externo", "QUESTOES_RECURSOS_ABERTOS.jsonl"))
    v2 = jl(os.path.join(D, "pacote_v2", "aprovaura-acervo-externo-v2", "QUESTOES_CANONICAS.jsonl"))
    ob = jl(os.path.join(ST, "objetivas_piloto_processado.jsonl")) + [r for f in sorted(glob.glob(os.path.join(ST, "objetivas_lote*_processado.jsonl"))) for r in jl(f)]; di = jl(os.path.join(ST, "discursivas_piloto_processado.jsonl")); pt = jl(os.path.join(ST, "v2_portugues_piloto_processado.jsonl"))
    cego = jl(os.path.join(ST, "externo_cego_respostas.jsonl")) + [r for f in sorted(glob.glob(os.path.join(ST, "lote*_cego_respostas.jsonl"))) for r in jl(f)]
    est = collections.Counter(r.get("estado_externo") for r in ob + di + pt)
    trad = sum(1 for r in ob if (r.get("traducoes") or {}).get("pt")) + sum(1 for r in pt if (r.get("traducoes") or {}).get("es"))
    adapt = est.get("adaptada_aguardando_validacao", 0)
    aprov_ia = est.get("candidata_aprovada_ia", 0) + est.get("candidata_piloto", 0) + adapt
    cand_obj = sum(1 for r in v1 if r.get("piloto_objetivo")) + sum(1 for r in v2 if r["tipo_questao"] in ("multipla_escolha", "certo_errado"))
    L = ["## Acervo externo e adaptações (fluxo próprio; NÃO somado à meta)", "",
         "Itens externos (OpenStax, REAMAT, KS2, LibreTexts, LEIA!, Open Trivia DB) mantêm origem e licença, não são `autoral`, e só entram na contagem canônica após todos os gates e revisão humana.", "",
         "| Indicador externo | Valor |", "|---|---:|",
         f"| Coletadas (pacote v1 + v2, antes de deduplicar com o legado) | **{len(v1) + len(v2):,}** (v1 {len(v1):,} + v2 {len(v2):,}) |",
         f"| Candidatas objetivas (v1 4 alt. + v2 objetivas/CE) | {cand_obj:,} |",
         f"| Curadas em piloto (objetivas v1 {len(ob)} · discursivas {len(di)} · português v2 {len(pt)}) | {len(ob) + len(di) + len(pt)} |",
         f"| Traduzidas (não contam como novas) | {trad} |",
         f"| Adaptadas (discursiva → objetiva), aguardando validação humana | {adapt} |",
         f"| Aprovadas por IA (piloto; resolução cega concordou) | {aprov_ia} |",
         f"| Retidas para revisão / rejeitadas / não adequadas no piloto | {est.get('retida_para_revisao', 0)} / {est.get('rejeitada', 0)} / {est.get('nao_adequada', 0)} |",
         f"| Resolução cega independente (itens / divergências com o gabarito) | {len(cego)} / 1 (+ retidas por ambiguidade) |",
         "| Aguardando revisão humana | todas (nenhuma aprovação humana) |", "| Publicáveis / publicadas | 0 / 0 |", ""]
    # produtividade por lote
    tk = json.load(open(os.path.join(C, "state", "tokens_lotes.json"), encoding="utf-8")) if os.path.exists(os.path.join(C, "state", "tokens_lotes.json")) else {}
    L += ["## Produtividade por lote autoral", "", "| Lote | Registradas | Publicáveis | Humana pendente | Em revisão | Rejeitadas | Aproveitamento (publ.+humana / registradas) | Tokens (mil) | Tokens por publicável (mil) |", "|---|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for f in sorted(glob.glob(os.path.join(C, "batches", "lote-*", "estado", "questoes.jsonl"))):
        lote = f.split(os.sep)[-3]; c = collections.Counter(q["estado"] for q in jl(f)); n = sum(c.values())
        pub, hum, rev, rej = c.get("publicavel", 0), c.get("revisao_especializada_pendente", 0), c.get("em_revisao", 0), c.get("rejeitada", 0)
        t = tk.get(lote); tot = sum(sum(v.values()) for k, v in t.items() if isinstance(v, dict)) if t else None
        L.append(f"| {lote} | {n} | {pub} | {hum} | {rev} | {rej} | {100 * (pub + hum) / n:.0f}% | {tot if tot else '—'} | {f'{tot / pub:.1f}' if tot and pub else '—'} |")
    L += ["", "Tokens: soma reportada por subagente (entrada+saída) quando medida; '—' = não medido. Lote em consolidação: 'em revisão' ainda não passou pelos gates finais.", ""]
    ex = tk.get("externo")
    if ex:
        L += ["Custo medido do fluxo externo (mil tokens): " + "; ".join(f"{k.replace('_', ' ')} {v}" for k, v in ex.items() if k != "nota"), ""]
    open(os.path.join(RAIZ, "docs", "content", "PAINEL_EXTERNO.md"), "w", encoding="utf-8", newline="\n").write("\n".join(L))
    return "\n".join(L)

if __name__ == "__main__":
    print(main())
