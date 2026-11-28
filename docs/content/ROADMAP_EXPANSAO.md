# Roadmap — Grande expansão do acervo educacional (progresso REAL)

> <!-- TOTAIS-CANONICOS -->**Totais canônicos (28/11; ver `CONTAGEM_CANONICA.md`):** 4.501 questões únicas = 3.476 publicáveis + 631 aguardando revisão humana + 326 rejeitadas + 68 em aberto (152 retiradas por família modificada, 17 duplicadas e 117 linhas não-questão ficam fora). Aprovadas na versão atual: 4.107. **Publicadas em produção: 0.** Meta: 20.000 únicas em 75 matérias.<!-- /TOTAIS-CANONICOS -->




Legenda: ✅ concluído e verificado · 🟡 parcial · ⬜ não iniciado. Planejado ≠ concluído. Atualizado em 2026-11-27 (após a 1ª fila do orquestrador e a auditoria das rejeições).

| # | Etapa | Estado | Evidência / verificação |
|---|---|---|---|
| 1 | Leitura de arquitetura/estado do repositório | ✅ | catálogo = árvore `catalog_nodes` + `questions` (4 alternativas), RPCs i18n, dossiês, mapas |
| 2 | Inventário real (produção, só leitura) | ✅ | `INVENTARIO_ACERVO.md`: **2.609 questões / 572 nós confirmados**; viés de 62% (correta = mais longa) |
| 3 | Matriz curricular | ✅ (proposta) | `MATRIZ_CURRICULAR.md`: 16 existentes + 59 novas incluídas; 3 agrupadas/adiadas |
| 4 | Fontes e licenciamento | 🟡 | `FONTES_E_LICENCAS.md`: 48 fontes; 5 sem verificação (403/404/erro); licenças "a confirmar" tratadas como só-matriz |
| 5 | Infra de classificação/proveniência/lotes | ✅ (não aplicada) | migration + rollback testados em Postgres descartável (`tool/db/content_classification_check.sh`): testes, rollback, reaplicação, carga de staging |
| 6 | Pipeline retomável e auditável | ✅ | `tool/content/pipeline/` (24 testes); estados, checkpoints, dedupe MinHash, verificação sympy, regra jurídica |
| 7 | Lotes 0001–0005 | 🟡 | 2.028 questões novas: **890 publicáveis (staging)**, **89 revisão humana pendente**, 1.001 rejeitadas, 48 reabertas (tabela abaixo) |
| 8 | Relatórios de cobertura | ✅ | `COBERTURA.md` (gerado por `run.py report`, totais únicos) |
| 9 | Documentação futura (tabs, professores, performance) | ✅ (doc) | `PLANO_FUTURO_APP.md` (nada implementado) |
| 10 | Arquitetura permanente de agentes | ✅ | 75 especialistas + 10 transversais em `.claude/agents/`, índice `agentes/INDICE_AGENTES.md`, testes `tool/content/agents` |
| 11 | Aplicar migration em produção / promover lotes | ⬜ | **Depende de autorização do dono** (nada é feito automaticamente) |
| 12 | Backfill de categorias do legado; correção do viés de distratores | ⬜ | decisão do dono; fila de revisão |
| 13 | Revisão humana especializada (jurídico/contábil) | ⬜ | pendente de especialistas humanos |
| 14 | Recuperação das rejeições + lote-0006 | 🟡 preparado | 316 tarefas na fila, nada executado; `plans/2026-11-27-recuperacao-lote-0006.md` |
| 15 | Traduções en/es das questões novas | ⬜ | pendente |
| 16 | Revisão independente de teoria | 🟡 | 125 fichas (8 revisadas); 117 em tarefas `T-rev*`; `AUDITORIA_TEORIA.md` |
| 17 | Implementação no app (tabs, filtro por categoria, matérias novas) | ⬜ | requer código; ver `PLANO_FUTURO_APP.md` |

## Honestidade dos números
- Publicáveis passaram: estrutura, cálculo determinístico, deduplicação, resolução cega e revisão por segundo agente; **nenhuma teve revisão humana**. Jurídico/contábil-normativo nunca fica publicável sem jurista (89 em espera). Conferência de dispositivos por WebFetch é de IA e não substitui jurista.

## Números reais por lote (2026-11-27)
| Lote | Questões | Publicável | Revisão humana pendente | Rejeitada | Aguardando revisão |
|---|---:|---:|---:|---:|---:|
| lote-0001 | 305 | 177 | 89 | 39 | 0 |
| lote-0002 | 663 | 330 | 0 | 331 | 2 |
| lote-0003 | 50 | 41 | 0 | 9 | 0 |
| lote-0004 | 50 | 38 | 0 | 12 | 0 |
| lote-0005 | 960 | 304 | 0 | 610 | 46 |
| **Total novas** | **2.028** | **890** | **89** | **1.001** | **48** |

Legado em produção: 2.609 (inalterado). Hoje: 2.609 + 890 em staging (+ 89 após revisão humana). Nada foi publicado, promovido nem migrado.

## Cobertura das 75 matérias
Tabela viva: `docs/content/COBERTURA.md` (`run.py report`) e `python tool/content/api/auditoria/cobertura.py`. Aproveitáveis (legado + publicável + revisão humana): 0 em 10 matérias (Redação e 9 normativas 100% rejeitadas, em recuperação); < 10 em 13 normativas; o legado concentra-se nas 16 existentes (Geografia 404, Biologia 348…).

## Rejeições e recuperação (`AUDITORIA_REJEICOES.md`)
- 1.049 rejeitadas auditadas (somente leitura). Causas: fonte não verificada 386, dificuldade inflada 220, distratores 97, viés de tamanho 86, enchimento 59, tópico fora da matriz 43, referência normativa incorreta 21, ambiguidade/gabarito 16.
- **As 386 de fontes não eram, em geral, verificação negativa**: 134 já tinham `fonte_verificada=true` por WebFetch em `revisao_reforcada/`, que o pipeline nunca lia (erro de classificação → `ingest-fontes`); 219 vieram do `revisor-pedagogico` sem ferramenta web (gate inatingível naquela tarefa → tarefas `revisao_fontes` com WebFetch); 31 inconclusivas; 1 negativa real. Nenhuma fonte foi marcada verificada nesta sessão.
- Recuperabilidade: 358 por ajuste determinístico, 640 por IA especializada (inclui as ~250 que exigem nova consulta de fonte), 38 humanas, 13 descartáveis (item a item em `state/auditoria_rejeicoes.json`; "determinístico" ainda passa por nova revisão).
- Feito localmente (backup em `batches/<lote>/versoes/`): 10 tópicos de Redação na matriz (`topicos_extra` em `curriculum.json`), fonte `planalto-lei11101` cadastrada (não verificada), 46 questões reabertas sem regenerar (40 Redação + 6 dir_empresarial; id/hash/histórico preservados), tópicos dos 2 reparos do lote-0002 corrigidos.
- Pipeline: novos `reabrir`, `ingest-fontes`, `herdar-resolucao`; `ingest-review` consome a verificação web posterior (gate mantido: exige `true` de consulta real; normativas seguem para revisão humana).

## Teorias e trilhas
125 fichas (lotes 0001/0002/0005), 8 com revisão independente, nenhuma com revisão humana; 81 citam fonte em texto livre em vez do id de `sources.json` (corrigir nas tarefas `T-rev*`). Trilhas: nenhuma produzida; 15 na fila. Complementos (exemplos resolvidos, resumos, erros comuns) na fila, separados da produção de questões.

## Custos
Registrado: **US$ 32,4109** (178 tarefas, 0 falhas; histórico preservado) + externo US$ 2,70. Custo real médio por tarefa: produção 0,59 (40 q) · cega 0,08 · revisão pedagógica 0,22 · fontes 0,18 · teoria 0,11. Estimativas recalibradas (`CALIBRACAO` em `orquestrador.py`, reserva de 25%; tetos de gasto por tarefa inalterados).
Próxima rodada: estimativa **US$ 81,31** (pior caso 188,24) contra US$ 59,89 disponíveis sob o teto global: a prioridade ordena a execução e o excedente fica pendente. `lote-0002` (pior caso 45,84/teto 42) e `lote-0006` (estimativa 42/teto 15) excedem os tetos de lote; limites não alterados, decisão do dono.
Honestidade: 20 mil segue fora do alcance dos créditos atuais; a aprovação deve subir pelas correções acima, não por relaxar gates.

## Pendências humanas
89 questões de revisão especializada (lote-0001) mais as que a recuperação gerar; 38 itens em `batches/lote-000{2,5}/recuperacao/humano.jsonl`; decisão sobre tetos de lote; promoção/migration só com o dono. Tabs, traduções e backfill seguem não iniciados.

## Próximas etapas
1) Executar por prioridade (comandos abaixo). 2) `relatorio` e `run.py report`. 3) Revisão humana especializada. 4) Decidir tetos de lote. 5) Autoria nas 10 matérias 100% rejeitadas só após verificação das fontes. 6) Promoção a staging/produção com autorização.

## Comandos exatos para retomar (PowerShell; mantém os gates de `orcamento.json` e `orq/AUTORIZADO`)
```powershell
cd C:\Users\lucas\AndroidStudioProjects\aura\tool\content\api
$env:ANTHROPIC_API_KEY = (Read-Host -AsSecureString "chave" | ConvertFrom-SecureString -AsPlainText)
python orquestrador.py dry-run        # hash da fila atual já registrado; repita se a fila mudar
python orquestrador.py executar --concorrencia 3 --lote lote-0005   # fontes + recuperação (prioridades 0-2)
python orquestrador.py executar --concorrencia 3 --lote lote-0002
python orquestrador.py relatorio
Remove-Item Env:ANTHROPIC_API_KEY
```
lote-0006 e teoria depois (`--lote lote-0006`; exige decisão sobre o teto de lote). Reproduzir a preparação: `python auditoria/classificar.py`, `python preparar_rodada.py [--gravar]`, `python estimativa_grupos.py`.
