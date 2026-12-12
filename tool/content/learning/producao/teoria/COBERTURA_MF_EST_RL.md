# Cobertura teórica — Matemática Financeira, Estatística e Raciocínio Lógico

Lote congelado: `pacote/work/lotes/teoria_T-matematica_financeira-01.json` (16 nós, 18 fichas, 459 questões nos nós sem teoria).
Branch: `feat/conteudo-teorico-matematica-financeira`, criada a partir de `feat/learning-platform-infra` (26dd0f5).
Dados de cobertura: `pacote/work/cobertura_teoria.csv` e `contratos/dados/existentes_fichas.json` do pacote.

Embora o nome do lote mencione apenas Matemática Financeira, ele reúne três matérias. Cada registro mantém o `subject` do seu nó no lote congelado.

## Resumo

| Matéria | Nós | Com teoria antes | Com teoria depois | Questões | Questões cobertas antes | Questões cobertas depois | Fichas novas |
|---|---|---|---|---|---|---|---|
| Matemática Financeira (`matematica_financeira`) | 8 | 2 | 8 | 223 | 102 | 223 | 6 |
| Estatística (`estatistica`) | 8 | 3 | 8 | 483 | 230 | 483 | 7 |
| Raciocínio Lógico (`raciocinio_logico`) | 8 | 3 | 8 | 104 | 19 | 104 | 5 |
| **Total** | **24** | **8** | **24** | **810** | **351** | **810** | **18** |

Lacunas de teoria preenchidas: 16 nós. Questões que passam a ter teoria associada: 459.

## Por nó

### Matemática Financeira

| Nó | Questões | Ficha |
|---|---|---|
| Porcentagem e variação | 44 | TMF01-matematica_financeira-0001 (nova) |
| Juros simples | 28 | TMF01-matematica_financeira-0002 (nova) |
| Juros compostos | 84 | L1-teo-001 (original) |
| Descontos simples e compostos | 18 | TMF01-matematica_financeira-0003 (nova) |
| Taxas equivalentes, nominais e efetivas | 18 | L2-exatas_concurso-teo-03 (original) |
| Séries de pagamentos | 13 | TMF01-matematica_financeira-0004 (nova) |
| Sistemas de amortização (SAC, Price) | 10 | TMF01-matematica_financeira-0005 (nova) |
| Valor presente líquido e taxa interna de retorno | 8 | TMF01-matematica_financeira-0006 (nova) |

### Estatística

| Nó | Questões | Ficha |
|---|---|---|
| Leitura de gráficos e tabelas | 141 | TMF01-estatistica-0007 e TMF01-estatistica-0008 (novas) |
| Média, mediana e moda | 82 | L1-teo-003 (original) |
| Variância e desvio padrão | 133 | L2-estat_econ-teo-01 (original) |
| Probabilidade básica | 4 | TMF01-estatistica-0009 (nova) |
| Probabilidade condicional e Bayes | 15 | L2-estat_econ-teo-02 (original) |
| Distribuição binomial e normal | 15 | TMF01-estatistica-0010 (nova) |
| Amostragem e inferência | 7 | TMF01-estatistica-0011 (nova) |
| Correlação e regressão simples | 86 | TMF01-estatistica-0012 e TMF01-estatistica-0013 (novas) |

### Raciocínio Lógico

| Nó | Questões | Ficha |
|---|---|---|
| Proposições e conectivos | 5 | L1-teo-002 (original) |
| Tabelas-verdade e equivalências | 10 | L2-exatas_concurso-teo-01 (original) |
| Negação de proposições e quantificadores | 5 | TMF01-raciocinio_logico-0014 (nova) |
| Argumentos e validade | 4 | L2-exatas_concurso-teo-02 (original) |
| Diagramas lógicos e conjuntos | 4 | TMF01-raciocinio_logico-0015 (nova) |
| Sequências e padrões | 55 | TMF01-raciocinio_logico-0016 (nova) |
| Análise combinatória e probabilidade | 8 | TMF01-raciocinio_logico-0017 (nova) |
| Problemas de verdade/mentira e associação | 13 | TMF01-raciocinio_logico-0018 (nova) |

## Validação

| Verificação | Resultado |
|---|---|
| Validador do pacote, lote isolado | 18 registros, 0 erros, 0 avisos |
| Validador do repositório, lote isolado | 18 registros, 0 erros, 0 avisos |
| Validação conjunta com os nove lotes anteriores (Física, Matemática, Biologia, Química) | 10 arquivos, 238 registros, 0 erros, 0 avisos, nos dois validadores |
| Ids e slugs | únicos no lote; nenhuma colisão com as 250 originais nem com os 220 registros das matérias anteriores |

## Duplicidade (Jaccard de 4-gramas)

| Comparação | Máximo |
|---|---|
| Dentro do lote | 0,0074 |
| 250 fichas originais | 0,0143 |
| Física (48) | 0,0032 |
| Matemática (46) | 0,0426 |
| Biologia (80) | 0,0049 |
| Química (46) | 0,0025 |

Detalhes por par de fichas em `SOBREPOSICOES_MATEMATICA_MF_EST_RL.md`.

## Estado editorial

Todas as 18 fichas: `review_state = rascunho`, `requires_human_review = true`, `published = false`, `version = 1`. Nenhuma revisão humana foi feita; a conferência numérica e a revisão de texto feitas na produção não substituem a revisão humana.
