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

## Meta de 100 por matéria — rodada de 10/12/2026 (Redação Oficial, Ética no Serviço Público, Atualidades, Legislação Específica)
Fluxo: staging aprovado por auditoria de agentes (pendentes `revisao_especializada_pendente`) + provas oficiais novas com gabarito definitivo aberto no PDF, transcritas por agentes, validadas por script (4/5 alternativas, sem certo/errado, sem duplicata por enunciado normalizado ou similaridade ≥ 0,92, fonte e gabarito obrigatórios), inseridas direto em `questions` + `question_provenance` (origin `oficial_autorizada`, mesma licença dos lotes anteriores) e registradas em `content_question_staging` com `promoted_question_id`. Lotes: `EXT-<matéria>-20261210`.

| Matéria | Antes | Novas | Agora |
|---|---:|---:|---:|
| Legislação Específica | 69 | 42 | 111 |
| Atualidades | 51 (50 + 1) | 65 | 116 |
| Redação Oficial | 28 | 78 | 106 |
| Ética no Serviço Público | 35 | 66 | 101 |

Total no banco após a rodada: 16.154 questões. Traduções EN/ES: todas as novas traduzidas, exceto 27 de Redação Oficial marcadas `nao_traduzir` por tratarem de formas exclusivas do português (pronomes de tratamento, fechos, grafia de cargos), conforme `GLOSSARIO_TRADUCAO.md`.
Fontes: UFPA/UFRA/UFAM/UTFPR/UFGD/UFF/UFSC, Ifes/IFRS/IFSP/IFPA/IFTO/IFMA/IFPB, Fundatec, FGV (ALE-TO, Dataprev, CPRM, PM-SP, São José dos Campos), Quadrix, Selecon, Consulplan, IDECAN, Instituto Access, Enem (INEP), entre outras (campo `provenance` de cada questão tem banca, ano, prova, URL do caderno e do gabarito).
Ressalvas: parte dos PDFs veio do espelho `arquivos.qconcursos.com`; licença da banca não verificada independentemente (autorização declarada pelo responsável). Gabarito sempre conferido contra PDF oficial/definitivo, algumas explicações redigidas por agente IA. Outras sete matérias (Ética Empresarial, Redação, Educação Inclusiva, Gestão Escolar, Legislação Educacional, Computação em Nuvem, Saúde Pública e SUS) ficaram com outra frente.

## Frente 2 — Ética Empresarial e Computação em Nuvem (10/12/2026)
Mesmo pipeline da rodada anterior (provas oficiais com gabarito definitivo aberto no PDF, validação por script, inserção em `questions` + `question_provenance` + staging com `promoted_question_id`; lotes `EXT-etica_empresarial-20261210` e `EXT-computacao_nuvem-20261210`). Revisão visual por amostragem (9 questões lidas na íntegra) antes da publicação: sem texto truncado ou lixo de extração relevante.

| Matéria | Antes | Novas publicadas | Agora | Faltam |
|---|---:|---:|---:|---:|
| Ética Empresarial | 53 | 66 | 119 | 0 |
| Computação em Nuvem | 90 | 25 | 115 | 0 |

Total bruto do banco: 16.245. Total servável (`servable_questions`): 16.152. Matérias abaixo de 100: 5 (outras frentes: Redação, Educação Inclusiva, Gestão Escolar, Legislação Educacional, Saúde Pública e SUS). Traduções EN/ES: todas as 91 novas traduzidas (97 contando 6 de lotes anteriores), nenhuma pendente nestas duas matérias.
Fontes: Ética Empresarial — ENADE 2018/2022/2025 (Administração, Contábeis e tecnólogos de gestão), exames de suficiência e de qualificação técnica do CFC (FGV) 2024–2026, Cesgranrio (Banese 2025, Banco da Amazônia 2024, BNB 2024, Caixa 2024). Computação em Nuvem — FGV (TJRJ 2026, CVM 2024, TJRR/TJMT/STN 2024), Cebraspe TRT8 2022, IDECAN (UNILAB 2022, SES-PB 2024).
Ressalvas: cadernos de bancos e parte dos gabaritos IDECAN/Cesgranrio vêm do espelho qconcursos; licença das bancas sem verificação independente. Fora da importação, guardadas: 35 questões de nuvem (FGV/ENADE 2021, `ex/out_computacao_nuvem_b.json` no scratchpad da sessão) com dois gabaritos discutíveis.

## Frente 3 — Redação (objetivas) (10/12/2026)
Alvo: ≥100 questões objetivas reais e serváveis em `redacao` (os 100 temas de produção não foram tocados). Mesmo pipeline: provas oficiais com gabarito conferido no PDF, validação por script, dedup exata/similaridade, provenance `oficial_autorizada`, revisão visual por amostragem.

| Item | Qtde |
|---|---:|
| Redação antes da rodada | 60 |
| Recuperadas do staging (aderentes, conferidas nos PDFs: FGV ALEAM Q70; UFT 18/2026 Q4 e Q2; PND 2025 LP T1 Q33, T5 Q33/Q53/Q78) | 7 |
| Novas publicadas (FGV Câmara de Fortaleza Revisão/Redação, FGV SEDUC-MT, UFG Câmara de Goiânia; ENEM Linguagens 2017–2025) | 67 (36 + 31) |
| Total final de Redação | 134 |

- Staging de Redação: das 40 pendentes, 7 aproveitadas; 27 eram gramática/literatura de Língua Portuguesa (ALEAM Redator) e 6 rejeitadas na auditoria anterior; as 33 restantes seguem em staging sem publicação (reclassificação para `portugues` prevista na auditoria de 09/12, não aplicada nesta rodada).
- Descartadas pelos agentes: anuladas, dependentes de imagem/charge, gabarito discutível (ex.: Fortaleza Revisão 2, 8, 32, 33, 47, 50–52; ENEM 2024 Q39), PDFs ilegíveis (ENEM 2020/2021). Removida 1 questão ENEM 2022 inserida com enunciado corrompido (duas questões mescladas). Um terceiro lote (ENEM/ENADE Letras, 33 itens, `ex/out_redacao_b.json` do scratchpad) não foi importado por redundância com o ENEM já usado.
- Traduções EN/ES: 103 das 134 traduzidas; 31 `nao_traduzir` (objeto é a língua portuguesa: norma-padrão, registro, coesão com pronomes, cacófato etc.).
- Total bruto do banco: 16.319; servável (`servable_questions`): 16.226; matérias abaixo de 100: 4 (Educação Inclusiva 72, Gestão Escolar 73, Legislação Educacional 77, Saúde Pública e SUS 93 — outra sessão).
- Ressalvas: tópicos Repertório, Tema e fuga, Estrutura dissertativa, Competências do ENEM e Proposta de intervenção não têm cobertura nas provas objetivas (ENEM Linguagens não cobre); gabaritos PND 2025 (INEP) não se declaram "definitivos" e a licença de reprodução do INEP não foi confirmada; ENEM 2018 Q14 e CFC/ENEM com gabaritos discutíveis mantidos por serem oficiais; licenças das bancas sem verificação independente.
- Auditoria da divergência da Frente 2: não houve erro de contagem. As 97 traduções são as 91 questões novas (66 + 25) mais 6 questões de lotes de triagem anteriores (ALEAM, IFES, ENADE 2025 e IFMG) que estavam sem tradução e foram traduzidas junto.

## Frente 4 — Fechamento da meta de 100 por matéria (10/12/2026)
Resultado da consulta global ao Supabase após a rodada: **82 de 82 matérias com ≥100 questões serváveis** (menor: 100). Pipeline idêntico ao das frentes anteriores (provas oficiais, gabarito conferido no PDF, filtro de vigência normativa, dedup, provenance `oficial_autorizada`, revisão visual por amostragem, EN/ES pelo glossário).

| Matéria | Antes | Recuperadas do staging | Novas publicadas | Agora (servíveis) | Faltam |
|---|---:|---:|---:|---:|---:|
| Educação Inclusiva | 72 | 2 | 31 | 105 | 0 |
| Gestão Escolar | 72 (73 brutas, 1 oculta) | 0 | 34 | 106 | 0 |
| Legislação Educacional | 77 | 2 | 25 | 104 | 0 |
| Saúde Pública e SUS | 93 | 1 | 12 | 106 | 0 |
| Política Comparada (descoberta na auditoria: 102 brutas, 9 ocultas) | 93 | 0 | 10 | 103 | 0 |

- Total bruto: 16.436. Total servável: 16.343 (93 ocultas por `em_revisao`/`aposentada`/quarentena, inalteradas). Registros pendentes no staging: 266 (não contam como publicados).
- Traduções: todas as questões novas traduzidas EN/ES (210 nesta rodada, incluindo itens antigos sem tradução das cinco matérias). Questões sem tradução no banco: 100, quase todas `nao_traduzir` (Redação 31, Redação Oficial 27, mais itens de língua portuguesa isolados).
- Fontes: FGV (Macaé/AEE, Salvador, SEDUC-RS/TO/MT, SEPLAG-MG, SJC, SEEC-RN, Vitória, Canaã dos Carajás), Ifes 2024 (AEE), Vunesp (SEDUC-SP), CEV/UECE, UFES, INEP/PND 2025 (Pedagogia, Ciências Sociais), UFT 18/2026, AOCP/IADES/SMS-Rio (SUS), FCC/FUMARC/IFMT (Política Comparada).
- Ressalvas: Ifes 2023 AEE (14), FGV Jaboatão 2023 e Fundatec/Fundep/Nucepe sem gabarito definitivo ficaram de fora; Gestão Escolar tem pouco conteúdo de financiamento puro (2 novas); Política Comparada entrou com questões de Estado/regimes/federalismo (sem provas reais de Congresso dos EUA/sistemas eleitorais, já que o CACD é certo/errado); 3 itens de Gestão Escolar do PND (aderência fraca) e as FANS 2025 (sem fonte) ficaram em staging; cadernos de bancos e do Vunesp/SEDUC-SP vêm de espelhos (QConcursos/estudegratis); licenças das bancas sem verificação independente; gabaritos INEP/PND não se declaram "definitivos".

## Frente 5 — Auditoria, regularização e qualidade do conteúdo (10/12/2026)
Relatório completo em `docs/content/AUDITORIA_QUALIDADE.md`. Resumo: 216 questões do staging promovidas (165 aprovadas + 51 reclassificadas; PND 2025 Pedagogia/Letras/Ciências Sociais, FANS 2025, ALEAM/FGV, UFT 18/2026, IFES, IFSP, ENADE 2025, ENEM 2022, Unoesc); 40 registros rejeitados/duplicados/fora da matriz e 10 ainda aguardando revisão, fonte ou gabarito; 20 das 93 ocultas reativadas com fonte primária (PNE 2026–2036 e 9 de Política Comparada incluídas); 2 duplicatas exatas aposentadas e 1 caractere de controle corrigido; 100 traduções obrigatórias pendentes zeradas (EN/ES para 68 antigas e 216 novas; 56 `nao_traduzir` justificadas); 113 questões INEP já publicadas conferidas com o gabarito oficial (0 divergentes); levantamento de licenças (indeterminadas/restritas listadas para decisão do responsável); Redação: 0 questões aceitas para os 5 tópicos descobertos (lacuna documentada).

| Indicador | Antes | Depois | Pendentes |
|---|---:|---:|---:|
| Brutas | 16.436 | 16.652 | — |
| Serváveis | 16.343 | 16.577 | — |
| Ocultas | 93 | 75 | 75 |
| Staging pendente | 266 | 10 | 10 |
| Traduções obrigatórias pendentes | 100 | 0 | 0 |
| Tópicos estudáveis vazios | 22 | 22 | 22 (mapas de Geografia) |
| Duplicatas exatas confirmadas | 2 | 0 | 0 |
| Problemas estruturais comprovados | 1 | 0 | 0 |
| Matérias < 100 | 0 | 0 | 0 |
