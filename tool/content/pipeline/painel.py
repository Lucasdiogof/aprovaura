#!/usr/bin/env python3
"""Painel do acervo (só leitura; zero tokens): regenera a contagem canônica e a cobertura curricular e monta
docs/content/PAINEL_ACERVO.md, que a página do roadmap (tool/qa/roadmap_html.py) exibe.
  python painel.py            regenera tudo e escreve o painel
Definições (iguais às de canonica.py): únicas = linhagens reais, sem versões antigas, retiradas, duplicadas nem rejeitadas
por duplicidade; traduções NÃO contam como questão nova. 'Em produção' = acervo legado (2.609 questões); nenhuma questão nova
foi publicada. Meta de 20 mil = legado em produção + novas publicáveis (as aguardando revisão humana não entram até serem aprovadas)."""
import json, os, re, subprocess, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
DOCS = os.path.join(RAIZ, "docs", "content")
META = 20000
LEGADO_PROD = 2609  # INVENTARIO_ACERVO.md (produção, só leitura em 24/11); inalterado


def run(*args):
    env = dict(os.environ, PYTHONIOENCODING="utf-8")
    return subprocess.run([sys.executable, *args], capture_output=True, text=True, encoding="utf-8", env=env, cwd=RAIZ)


def secao(md, titulo):
    m = re.search(r"^## " + re.escape(titulo) + r".*?\n(.*?)(?=^## |\Z)", md, re.S | re.M)
    return m.group(0).strip() if m else ""


def main():
    r = run(os.path.join(AQUI, "canonica.py"), "--md", os.path.join(DOCS, "CONTAGEM_CANONICA.md"))
    j = json.loads(r.stdout[r.stdout.index("{"):])
    run(os.path.join(AQUI, "cobertura_curricular.py"), "--md", os.path.join(DOCS, "COBERTURA_CURRICULAR.md"))
    cob = open(os.path.join(DOCS, "COBERTURA_CURRICULAR.md"), encoding="utf-8").read()
    teo = open(os.path.join(DOCS, "TEORIA_STATUS.md"), encoding="utf-8").read() if os.path.exists(os.path.join(DOCS, "TEORIA_STATUS.md")) else ""

    sys.path.insert(0, os.path.join(AQUI, "..", "agents"))
    import auditoria_agentes as AA, gabaritos as GB
    mp, falta_ag, _, tem_ag = AA.mapa(); alert_pos, alert_long = GB.main()
    import vies_alternativas as VA; vies_grupos = VA.main()
    sys.path.insert(0, os.path.join(AQUI, "..", "fontes")); import fontes as FT
    _pf = {m: FT.preflight(m) for m in json.load(open(FT.EXIG, encoding="utf-8"))}; bloq = sorted(m for m, (ok, _) in _pf.items() if not ok)
    _con = FT.con(); fdocs = dict(_con.execute("select status,count(*) from docs group by status").fetchall())
    try: _pn = json.load(open(os.path.join(AQUI, '..', 'state', 'posto_numerico.json'), encoding='utf-8')); PN = f"{_pn['previsiveis']} de {_pn['total']} (rodar `geradores/posto_numerico.py --todas --salvar`)"
    except OSError: PN = '? (rodar geradores/posto_numerico.py --todas --salvar)'
    n_transv = len(os.listdir(AA.AG)) - len(tem_ag)
    pub, hum, aberto, rej, unicas = j["publicavel"], j["aguardando_revisao_humana"], j["em_aberto"], j["rejeitadas_versao_atual"], j["questoes_unicas"]
    apto = LEGADO_PROD + pub
    # famílias
    sys.path.insert(0, os.path.join(AQUI, "..", "geradores")); sys.path.insert(0, AQUI)
    import certificar as C, gerador as G
    reg = json.load(open(C.REG, encoding="utf-8"))
    cert = sum(1 for n in G.FAMILIAS if C.certificada(n, reg))
    fam = len(G.FAMILIAS)
    ind = lambda k: (re.search(k, cob) or [None, "?"])[1] if re.search(k, cob) else "?"
    topicos = re.search(r"Tópicos cobertos \(≥3 aprovadas\): \*\*(\d+)/(\d+)\*\*", cob)
    mats = re.search(r"Matérias no currículo: \*\*(\d+)\*\*; com ao menos 1 questão aprovada: \*\*(\d+)\*\*", cob)
    n_fichas = re.search(r"Fichas: \*\*(\d+)\*\*", teo); n_apr = re.search(r"aprovada_ia \| (\d+)", teo); n_hum = re.search(r"Requer revisão humana especializada: \*\*(\d+)\*\*", teo)
    n_tri = re.search(r"Trilhas: \*\*(\d+)\*\*", teo)
    idi = {m.group(1): int(m.group(2)) for m in re.finditer(r"^\| (pt-BR|en|es) \| (\d+) \|", cob, re.M)}
    pct = lambda a, b: f"{100 * a / b:.1f}%"

    md = f"""## Acervo educacional: números reais

Gerado por `tool/content/pipeline/painel.py` (contagem canônica, sem duplicatas, versões antigas, rejeitadas nem traduções). Revisão humana especializada continua exigida onde indicado.

| Indicador | Valor |
|---|---|
| Em produção hoje (acervo legado) | **{LEGADO_PROD:,}** |
| Novas questões únicas publicáveis (não publicadas) | **{pub:,}** |
| Publicáveis bloqueadas por qualidade (fora da contagem até corrigir e revalidar) | {j['bloqueada_qualidade']:,} |
| Novas aguardando revisão humana (jurídico/contábil) | **{hum:,}** |
| Novas em aberto (no pipeline) | {aberto:,} |
| Novas rejeitadas (versão atual) | {rej:,} |
| Novas questões únicas registradas | {unicas:,} |
| **Aptas hoje (produção + novas publicáveis)** | **{apto:,}** |
| **Progresso da meta de {META:,}** | **{pct(apto, META)}** |
| Faltam para a meta | {max(META - apto, 0):,} |
| Com as pendentes de revisão humana aprovadas | {apto + hum:,} ({pct(apto + hum, META)}) |

| Frente | Estado |
|---|---|
| Matérias com questões aprovadas | {mats.group(2) if mats else '?'} de {mats.group(1) if mats else '75'} |
| Tópicos curriculares cobertos (≥ 3 aprovadas) | {topicos.group(1) if topicos else '?'} de {topicos.group(2) if topicos else '617'} |
| Famílias geradoras no código / certificadas válidas | {fam} / {cert} |
| Teorias (fichas) / aprovadas por IA / exigem revisão humana | {n_fichas.group(1) if n_fichas else '?'} / {n_apr.group(1) if n_apr else '?'} / {n_hum.group(1) if n_hum else '?'} |
| Especialistas: matérias mapeadas / sem agente | {len(mp)} / {len(falta_ag)} ({len(tem_ag)} especialistas + {n_transv} transversais = {len(tem_ag) + n_transv} agentes; 1 por matéria, sem agrupamento) |
| Gabaritos: grupos com alerta de posição / correta+longa (visão exportada) | {alert_pos} / {alert_long} (legado 62% com a correta mais longa) |
| Viés de redação das alternativas (grupos com alerta; legado 58% correta+longa) | {vies_grupos} (ver VIES_ALTERNATIVAS.md) |
| Fontes oficiais no cache local (ok / pendentes de download manual ou falha) | {fdocs.get('ok', 0)} / {sum(v for k, v in fdocs.items() if k != 'ok')} |
| Matérias normativas com preflight de fontes aprovado / bloqueadas por fonte | {len(_pf) - len(bloq)} / {len(bloq)}{(' (' + ', '.join(bloq) + ')') if bloq else ''} |
| Famílias geradoras com pista de posto numérico (correta sempre no mesmo posto por valor) | {PN} |
| Trilhas de aprendizagem | {n_tri.group(1) if n_tri else '?'} (revisadas por IA; humana pendente) |
| Traduções aprovadas (não contam como novas) | EN {idi.get('en', 0)} · ES {idi.get('es', 0)} (de {sum(idi.values()):,} aprovadas) |

{secao(cob, 'Categoria')}

{secao(cob, 'Dificuldade')}

{secao(cob, 'Idioma')}

{secao(cob, 'Matéria')}

{secao(cob, 'Tópicos sem nenhuma')}
"""
    sys.path.insert(0, os.path.join(AQUI, "..", "externo")); import painel_externo as PE
    md += "\n" + PE.main()
    sys.path.insert(0, os.path.join(AQUI, "..", "qualidade")); import painel_qualidade as PQ
    md += "\n" + PQ.main()
    open(os.path.join(DOCS, "PAINEL_ACERVO.md"), "w", encoding="utf-8", newline="\n").write(md)
    print(f"painel: aptas {apto} ({pct(apto, META)}) · publicáveis {pub} · humana {hum} · famílias {cert}/{fam}")


if __name__ == "__main__":
    main()
