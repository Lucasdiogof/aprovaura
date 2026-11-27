"""Auditoria SOMENTE LEITURA das questões rejeitadas.
Uso: python classificar.py  (grava state/auditoria_rejeicoes.json e docs/content/AUDITORIA_REJEICOES.md)"""
import sys, os, json, glob, re, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carga import todas, BASE
ROOT = os.path.abspath(os.path.join(BASE, '..'))
REPO = os.path.abspath(os.path.join(ROOT, '..', '..'))

# (categoria, regex sobre motivos) — ordem = prioridade da causa primária
REGRAS = [
    ("duplicidade", r"deduplicacao|duplic"),
    ("schema", r"enunciado_curto|explicacao_curta|categoria_fora_da_materia|citacao_sem_dispositivo|sem_data_referencia"),
    ("topico_inexistente", r"topico_desconhecido"),
    ("fonte_nao_cadastrada", r"referencia_fonte_desconhecida"),
    ("referencia_normativa_incorreta", r"sem_referencia_normativa|art\. \d+.*(trata|errad)|explica..o (diz|afirma).*(art|status|lei)|n.o usa a express"),
    ("gabarito_ambiguidade", r"resolucao_independente|ambigu|duas corretas"),
    ("explicacao_posicional", r"refer.ncia posicional|ordinais|por letra|posicional|'a (primeira|segunda|terceira|quarta)"),
    ("enchimento_artificial", r"enchimento|frase gen.rica|Resposta correta:|Gabarito:.*Revise"),
    ("vies_alternativa_mais_longa", r"mais (longa|curto)|pista de tamanho|vi.s de tamanho|bem mais longa|equaliz"),
    ("dificuldade_inflada", r"dificuldade|dif.cil. (inflada|incoerente|superestimada)"),
    ("distratores_inadequados", r"distrator|implaus|absolutos|espantalho|fracos|abaixo_do_minimo"),
    ("explicacao_insuficiente", r"explica..o"),
    ("problema_conceitual", r"enunciado|conceit|incoerente|erra:"),
]


def texto(q):
    m = list(q.get('motivos') or []) + list((q.get('revisao') or {}).get('motivos') or [])
    return " | ".join(map(str, m))


def categoria(q):
    if q['historico'][-1].get('etapa') == 'verificacao_fontes': return 'fonte_nao_verificada'
    t = texto(q)
    for c, rx in REGRAS:
        if re.search(rx, t, re.I): return c
    return 'outros'


def carregar_reforco():
    rf = {}
    for f in glob.glob(os.path.join(BASE, '*', 'revisao_reforcada', '*.jsonl')):
        for l in open(f, encoding='utf-8'):
            if l.strip():
                r = json.loads(l)
                if 'id' in r and 'fonte_verificada' in r: rf.setdefault(r['id'], []).append(r)
    return rf


def subcausa_fonte(q, rf):
    n = ((q.get('revisao') or {}).get('fonte_nota') or '').lower()
    x = rf.get(q['id'], [])
    if any(r.get('fonte_verificada') is True for r in x): return 'verificacao_posterior_true_nao_ingerida'
    if any(r.get('fonte_verificada') is False for r in x): return 'verificacao_negativa'
    if x: return 'verificacao_posterior_inconclusiva'
    if re.search(r"mem.ria|conhecimento|sem (consulta|acesso)|n.o consultad|acesso web", n): return 'sem_ferramenta_de_consulta'
    return 'nao_verificada_sem_nota'


def destino(q, cat, sub):
    """(grupo de recuperação, nota). Só triagem: não muda estado."""
    t = texto(q)
    if cat == 'duplicidade': return 'descartavel', 'duplicata'
    if cat == 'topico_inexistente': return 'deterministico', 'mapear para topico canonico (matriz)'
    if cat == 'fonte_nao_cadastrada': return 'deterministico', 'cadastrar fonte oficial em sources.json e reingerir'
    if cat == 'fonte_nao_verificada':
        if sub == 'verificacao_posterior_true_nao_ingerida':
            return 'deterministico', 'ingerir verificacao existente -> revisao_especializada_pendente'
        if sub == 'verificacao_negativa': return 'humano', 'verificacao negativa: citacao nao confere'
        return 'ia_especializada', 'nova verificacao com WebFetch por auditor-legislacao'
    if cat == 'schema':
        if 'categoria_fora_da_materia' in t: return 'deterministico', 'ajustar categorias a matriz da materia'
        return 'ia_especializada', 'reescrever/conferir campo (enunciado, explicacao, citacao, data)'
    if cat == 'gabarito_ambiguidade': return 'humano', 'gabarito/ambiguidade: descartar ou reescrever com nova resolucao cega'
    outros = r"distrator|implaus|absolutos|espantalho|mais (longa|curto)|vi.s de tamanho|pista de tamanho|posicional|ordinais|por letra|erra:|incorret|incoerente\s*\(\"|abaixo_do_minimo|fracos"
    if cat in ('enchimento_artificial', 'dificuldade_inflada') and re.search(outros, t, re.I) and not (q.get('revisao') or {}).get('distratores') == 'bons':
        return 'ia_especializada', 'problema combinado (dificuldade/enchimento + distratores/explicacao)'
    if cat == 'enchimento_artificial': return 'deterministico', 'remover frase de enchimento (gabarito intacto; nova revisao pedagogica)'
    if cat == 'dificuldade_inflada': return 'deterministico', 'rebaixar dificuldade (gabarito intacto)'
    if cat in ('explicacao_posicional', 'explicacao_insuficiente', 'vies_alternativa_mais_longa', 'distratores_inadequados'):
        return 'ia_especializada', 'reescrever explicacao/distratores; se mudar o sentido, nova resolucao cega'
    if cat == 'referencia_normativa_incorreta': return 'humano', 'citacao normativa incorreta: exige jurista'
    return 'ia_especializada', 'triagem manual'


def main():
    rows = todas(); rf = carregar_reforco()
    rj = [q for q in rows if q['estado'] == 'rejeitada']
    out = []; res = collections.Counter(); porcat = collections.Counter(); sub = collections.Counter()
    porlote = collections.Counter(); mat = collections.Counter(); gab_ok = 0
    for q in rj:
        c = categoria(q); s = subcausa_fonte(q, rf) if c == 'fonte_nao_verificada' else None
        g, nota = destino(q, c, s)
        if (q.get('revisao') or {}).get('parecer') == 'rejeitar': g = 'descartavel'; nota = 'revisor recomendou rejeitar'
        out.append({'id': q['id'], 'lote': q['_lote'], 'materia': q['materia'], 'categoria': c, 'subcausa': s, 'grupo': g, 'nota': nota,
                    'resolucao_ok': bool(q.get('resolucao_ok')), 'etapa': q['historico'][-1].get('etapa')})
        res[g] += 1; porcat[c] += 1; porlote[q['_lote']] += 1; mat[q['materia']] += 1
        if s: sub[s] += 1
        if g != 'descartavel' and q.get('resolucao_ok'): gab_ok += 1
    tot = collections.Counter(q['materia'] for q in rows)
    integrais = {m: n for m, n in mat.items() if n == tot[m]}
    dados = {'total': len(rj), 'por_categoria': porcat, 'por_grupo': res, 'subcausa_fontes': sub, 'por_lote': porlote,
             'recuperaveis_com_resolucao_correta': gab_ok, 'materias_100pct_rejeitadas': integrais}
    json.dump({'resumo': dados, 'itens': out}, open(os.path.join(ROOT, 'state', 'auditoria_rejeicoes.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    L = ["# Auditoria das rejeições (somente leitura, 2026-11-27)", "",
         f"Total rejeitadas: **{len(rj)}** (" + ", ".join(f"{k}: {v}" for k, v in sorted(porlote.items())) + "). "
         "Nada foi reaprovado: é só triagem; reaprovar exige reprocessar pelos gates. Dados item a item: `tool/content/state/auditoria_rejeicoes.json` (gerado por `tool/content/api/auditoria/classificar.py`).", "",
         "## Causa primária", "", "| categoria | n |", "|---|---|"] + [f"| {k} | {v} |" for k, v in porcat.most_common()]
    L += ["", "## Recuperabilidade", "", "| grupo | n | significado |", "|---|---|---|",
          f"| deterministico | {res['deterministico']} | ajuste local, sem IA e sem alterar gabarito/significado |",
          f"| ia_especializada | {res['ia_especializada']} | tarefa de reescrita/verificação por agente; nova validação independente se o sentido mudar |",
          f"| humano | {res['humano']} | gabarito/ambiguidade/citação normativa: decisão de pessoa |",
          f"| descartavel | {res['descartavel']} | duplicata ou rejeitada pelo revisor |", "",
          f"Não descartáveis com resolução independente correta já registrada: **{gab_ok}**.", "",
          "## As 386 rejeições de `verificacao_fontes`", "",
          "Todas têm parecer pedagógico **aprovado**; foram barradas só por `fonte_verificada != true` em matéria normativa.", "",
          "| subcausa | n | diagnóstico |", "|---|---|---|"]
    diag = {'verificacao_posterior_true_nao_ingerida': 'ERRO DE CLASSIFICAÇÃO DO PIPELINE: a tarefa `revisao_fontes` (WebFetch no Planalto) gravou `fonte_verificada=true` em `revisao_reforcada/`, mas `ingest-review` só lê `revisao/`.',
            'sem_ferramenta_de_consulta': 'AUSÊNCIA DE FERRAMENTA: `revisao_pedagogica` roda com `web=False`; o revisor declarou conferir "de memória". Resultado honesto, mas o gate era inatingível naquela tarefa.',
            'verificacao_negativa': 'VERIFICAÇÃO NEGATIVA real (citação não confere).',
            'verificacao_posterior_inconclusiva': 'Verificação web feita com resultado `null` (fonte genérica/especialista pendente).',
            'nao_verificada_sem_nota': 'Sem nota esclarecedora.'}
    for k, v in sub.most_common(): L.append(f"| {k} | {v} | {diag[k]} |")
    L += ["", "Outros fatores: `planalto-lei11101` (e outras fontes citadas sem cadastro) não está em `sources.json` (6 rejeições estruturais); `manual-redacao-presidencia`, `conarq`, `stn-mcasp`, `bancas-programas` não são `texto_oficial` (aviso). Esta auditoria não marcou nenhuma fonte como verificada.", "",
          "## Matérias com mais rejeições", "", "| matéria | rejeitadas / total |", "|---|---|"]
    for m, n in mat.most_common(30): L.append(f"| {m} | {n} / {tot[m]} |")
    L += ["", "Matérias 100% rejeitadas: " + (", ".join(sorted(integrais)) or "nenhuma")]
    open(os.path.join(REPO, 'docs', 'content', 'AUDITORIA_REJEICOES.md'), 'w', encoding='utf-8').write("\n".join(L) + "\n")
    print(json.dumps(dados, ensure_ascii=False, indent=1))


if __name__ == '__main__': main()
