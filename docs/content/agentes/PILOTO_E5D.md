# E5d — métricas e controles com 4 ou 5 alternativas; impacto das 38 disciplinas (28/12/2026)

Sem banco, sem migration, sem push, sem rodar agente. `orq/fila.json`, `uso.jsonl` e os relatórios versionados em `docs/content/` não foram regerados.

## O que mudou (`tool/content/pipeline/`)
- `gabaritos.py`: `alertas` e `chi2` recebem o nº de alternativas (limiares χ² 13,28 / 18,47 com 5, gl=4; ciclo e z-score usam 1/k). A tabela separa as questões de 4 e de 5 alternativas em linhas distintas (coluna `alt.`, colunas A–E); antes só contava as de 4 e ignorava as de 5.
- `vies_alternativas.py`: `medir` aceita 4 ou 5 (base esperada = 1/n de cada questão); posto numérico agrupado por (família, nº de alternativas), com χ² e limiar corretos.
- `qualidade_conteudo.py`: letras A–E (regex de "alternativa X correta/incorreta"); letras além do total da questão são ignoradas; pistas de formato, paralelismo e ambiguidade usam n alternativas (antes `range(4)` e `/3`, que não olhavam a quinta); `avaliar` aceita 4 ou 5.
- `controles.py` (controles negativos): pool, mutadores e letras com 4 ou 5.
- `autocheck.py` e `revisao_humana.py`: contagem/impressão com 5 alternativas (`'ABCD'[4]` quebraria).
- `qc.py`: `NORMATIVAS_LEGADO`, `ESPECIALISTA_LEGADO` e `MUTAVEIS_LEGADO` guardam os conjuntos de antes do catálogo, para auditoria.
- Testes: `tool/content/api/test_e5d.py` (9).

## Impacto das 38 disciplinas em NORMATIVAS / ESPECIALISTA / MUTAVEIS
Acrescentadas: 7 em NORMATIVAS (27→34), 18 em ESPECIALISTA (26→44) e 18 em MUTAVEIS (30→48), todas normativas ou de saúde do catálogo. Todas são disciplinas só do catálogo; **nenhuma** das que já tinham matriz em arquivo mudou (teste `test_conjuntos_legados_preservados_e_novos_so_do_catalogo`).

| Consumidor | Itera por | Efeito das novas |
|---|---|---|
| `api/preparar_rodada.py` (`matriz_fontes`, linhas 35/124/149) | `NORMATIVAS` ∪ `LOTE6` e áreas da fila | **Nenhum**: comparei a saída do dry-run com os conjuntos antigos e com os novos: idêntica ("0 tarefas novas"); disciplina nova sem uso/semente de fonte é pulada; nada gravado |
| `api/preparar_autoral.py`, `preparar_recuperacao_0006.py` | matérias de `carregar_curriculo()` (82) ou áreas da fila | Nenhum (as novas não estão nesses conjuntos de entrada) |
| `api/auditoria/teoria.py`, `cobertura.py` | registros existentes de teoria/cobertura | Nenhum enquanto não houver teoria/lote das novas |
| `geradores/gerar_lote.py`, `gerador.py`, `certificar.py` | famílias geradoras (só matérias antigas) | Nenhum |
| `revisao_agentes/revisao_agentes.py` | `qc.ESPECIALISTA` como lista de matérias a revisar | As 18 novas passam a constar como "exigem revisão humana": comportamento desejado |
| `pipeline/run.py`, `revisao_humana.py`, `qc.py` | questão que está sendo validada | As novas passam a exigir referência/data e vão para `revisao_especializada_pendente` (desejado) |

## Validação
- `tool/content/api`: todos os testes OK (inclui `test_e5d.py`; o detector de explicação×gabarito agora enxerga a letra E, o que exigiu corrigir uma fixture do `test_e5c.py`); `tool/content/agents`: OK; `py_compile` dos arquivos alterados OK.
- `tool/content/pipeline`: as mesmas 8 falhas de antes (`Sandbox` e `Calculo`, docker/sandbox indisponível), nenhuma nova.
- `gabaritos.py` e `vies_alternativas.py` rodados sobre o acervo real (10.801 questões, todas de 4 alternativas) em pasta temporária: resultado idêntico ao relatório versionado (1 grupo com alerta de posição, 23 de correta+longa); nenhum relatório foi sobrescrito.

## Pendências para liberar a E6
1. Lote real de medicina/ENADE com 5 alternativas (exige `orq/AUTORIZADO` do dono): as métricas de 5 alternativas só foram testadas com dados sintéticos.
2. Matriz de tópicos das 38 novas (hoje só no servidor).
3. `traduzir.py` e `vies.py` (em `tool/content/`) ainda exigem exatamente 4 alternativas; ficam fora de ENADE/medicina até serem adaptados.
4. Migrar a fila (309 `esp-*`), `auditoria_agentes.py` e `test_agents.py`; autorização do dono para aposentar os 82.
