"""Gera docs/content/CONCILIACAO_PARES_2026-12-01.md a partir das varreduras de similaridade (leitura local dos JSON em C:\dev\aura-backups\20261201_conciliacao)."""
import collections, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import aposentar as A
U = A.unicos(); ap = A.propostas(); out_ids = {p["sai"] for p in ap}
t = lambda s, n=90: (s or "").replace("|", "/").replace(chr(10), " ")[:n]
L = ["# Pares muito semelhantes: varredura e acoes (01/12/2026)", "",
     "Varredura em `questions` de producao (10.501; todo o staging remoto ja esta promovido) + pool local nao promovido (289 candidatas). Metodo: MinHash/LSH (128 perms, 3-gramas, Jaccard >= 0,6) e TF-IDF uni+bigramas (cosseno >= 0,80, mesma materia), classificados por codigo (`tool/content/conciliacao/similaridade.py`, `semantica.py`, `aposentar.py`). Nada foi apagado.", "",
     "## Resumo (uniao das duas varreduras em producao)", "", "| Classe | Pares | Acao |", "|---|---|---|"]
c = collections.Counter(r["classe"] for r in U)
L += [f"| variacao_parametros | {c['variacao_parametros']} | MANTER: mesmo molde com numeros/contexto diferentes (testam o mesmo conceito de forma diferente); ex.: lote-0014-v10-090 x v10-094 (comissao com pelo menos um; 5 homens/2 mulheres x 3 engenheiros/2 arquitetos) |",
      f"| similaridade_lexical_sem_equivalencia | {c['similaridade_lexical_sem_equivalencia']} | MANTER: enunciado parecido, problema/alternativa correta diferentes (inclui coincidencias de resultado) |",
      f"| mesmo_conceito_reformulado | {c['mesmo_conceito_reformulado']} | APOSENTAR uma (ver abaixo) |", "",
      f"Aposentadorias aplicadas em producao: **{len(ap)}** (`question_provenance.review_state='aposentada'`, reversivel com `review_state='vigente'`). Criterio: mesmos numeros, mesma correta, mesmo conjunto de alternativas e enunciado com os mesmos tokens (operandos trocados) ou quase identico; nunca se a questao tem historico de usuario.", "",
      "## Aposentadas", "", "| Materia | Motivo | Sai | Fica | Enunciado (sai) |", "|---|---|---|---|---|"]
L += [f"| {p['materia']} | {p['motivo']} | `{p['sai']}` | `{p['fica']}` | {t(p['prompt_sai'], 110)} |" for p in ap]
L += ["", "## Variacoes de parametros por materia (todas MANTIDAS)", "", "| Materia | Pares |", "|---|---|"]
L += [f"| {m} | {n} |" for m, n in collections.Counter(r["materia"] for r in U if r["classe"] == "variacao_parametros").most_common()]
L += ["", "Observacao: familias com dezenas de variacoes (estatistica, sistemas operacionais, logica de programacao, matematica) sao geradas por molde; manter e a decisao pedida. Se o dono quiser reduzir repeticao, a acao seria limitar a N variacoes por molde nos sorteios (nao feito).", "",
      "## Similaridade lexical sem equivalencia (MinHash, 79 pares; manter)", "", "| Materia | jp | jf | mesma correta | A | B |", "|---|---|---|---|---|---|"]
for r in json.load(open(os.path.join(A.S.OUT, "pares_similares.json"), encoding="utf-8")):
    if r["classe"] == "similaridade_lexical_sem_equivalencia": L.append(f"| {r['materia']} | {r['jp']} | {r['jf']} | {r['mesma_correta']} | {t(r['prompt_a'])} | {t(r['prompt_b'])} |")
open(os.path.join(A.S.C, "..", "..", "docs", "content", "CONCILIACAO_PARES_2026-12-01.md"), "w", encoding="utf-8", newline=chr(10)).write(chr(10).join(L) + chr(10))
print(len(L))
