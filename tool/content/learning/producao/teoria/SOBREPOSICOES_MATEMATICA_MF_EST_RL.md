# Sobreposições com Matemática — lote T-matematica_financeira-01

Este relatório registra onde as 18 fichas do lote T-matematica_financeira-01 (Matemática Financeira, Estatística e Raciocínio Lógico) tratam assuntos que também aparecem nos lotes T-matematica-01 e T-matematica-02 (branch `feat/conteudo-teorico-matematica`, commit 1bb6972), e como cada caso foi tratado.

Antes da redação, foram lidos os títulos, a estrutura de seções e os exemplos resolvidos das fichas de Matemática com assuntos próximos, para evitar repetir exemplos, números e frases.

## Critério de diferenciação

| Matéria | Enfoque adotado |
|---|---|
| Matemática | Fundamentos matemáticos e aplicações gerais |
| Matemática Financeira | Operações financeiras: fluxos de caixa, crédito, capitalização, descontos, amortização e decisão de investimento |
| Estatística | Interpretação de dados, distribuições, inferência e análise quantitativa |
| Raciocínio Lógico | Resolução de problemas, dedução, restrições e estratégias típicas de concursos |

## Sobreposições identificadas e tratamento

Similaridade medida por índice de Jaccard sobre 4-gramas de palavras normalizadas (sem acentos e sem caixa). O validador do pacote emite aviso a partir de 0,60 e erro a partir de 0,85.

| Ficha nova | Ficha de Matemática | Jaccard | Tratamento |
|---|---|---|---|
| TMF01-matematica_financeira-0001 (Porcentagem e variação) | TM01-matematica-0013 (Porcentagem) | 0,0128 | Matemática cobre o cálculo básico. A nova ficha trata reajuste de tarifas, índices acumulados, margem sobre custo e sobre preço, descontos encadeados no varejo e variação real. Exemplos com números diferentes. |
| TMF01-matematica_financeira-0002 (Juros simples) | TM02-matematica-0021 (juros simples, compostos, taxas) | 0,0198 | Matemática apresenta juros simples em um parágrafo e um exemplo. A nova ficha aprofunda: juro comercial e exato, taxa e prazo como incógnitas, fração de período, encargos por atraso. |
| TMF01-matematica_financeira-0003 (Descontos) | TM02-matematica-0021 | 0,0018 | Matemática só menciona descontos e parcelamentos. A nova ficha cobre os quatro tipos de desconto, a relação entre comercial e racional e a taxa efetiva. |
| TMF01-matematica_financeira-0004 (Séries de pagamentos) | TM02-matematica-0021; TM02-matematica-0017 (PA e PG) | 0,0054; 0,0017 | Matemática tem um exemplo de à vista ou a prazo com duas parcelas. A nova ficha deduz o fator de valor presente a partir da soma de PG e trata séries antecipadas, diferidas, valor futuro e taxa implícita. |
| TMF01-matematica_financeira-0005 (SAC e Price) | TM02-matematica-0021 | 0,0026 | Assunto ausente em Matemática; sem sobreposição de conteúdo. |
| TMF01-matematica_financeira-0006 (VPL e TIR) | TM02-matematica-0021 | 0,0026 | Assunto ausente em Matemática. |
| TMF01-estatistica-0007 e 0008 (Gráficos e tabelas) | TM02-matematica-0020 (média, mediana, moda, dispersão) | 0,0028; 0,0017 | Matemática trata medidas resumo. As novas fichas tratam tipos de variável, frequências, leitura de tabelas e distorções gráficas. |
| TMF01-estatistica-0009 (Probabilidade básica) | TM02-matematica-0019 (combinatória) | 0,0018 | Matemática não tem ficha de probabilidade. A probabilidade condicional, que já tem ficha original (L2-estat_econ-teo-02), aparece só como noção. |
| TMF01-estatistica-0010 (Binomial e normal) | TM02-matematica-0019 (binômio de Newton) | 0,0012 | Matemática usa $\binom{n}{k}$ só no binômio de Newton. A nova ficha trata as hipóteses do modelo binomial e a distribuição normal. |
| TMF01-estatistica-0011 (Amostragem e inferência) | TM02-matematica-0020 | 0,0022 | Assunto ausente em Matemática. |
| TMF01-estatistica-0012 e 0013 (Correlação e regressão) | TM02-matematica-0020; TM02-matematica-0013 (equação da reta) | 0,0047; 0,0006 | Matemática trata a reta como objeto geométrico. As novas fichas tratam a reta ajustada a dados, resíduos, $R^{2}$ e causalidade. |
| TMF01-raciocinio_logico-0014 (Negação e quantificadores) | TM02-matematica-0024 (proposições, tabelas-verdade, negações) | 0,0426 | Maior sobreposição do lote. Matemática apresenta as negações básicas com seis exemplos curtos. A nova ficha usa outras frases e acrescenta contrário e contraditório, negação da bicondicional e do "ou exclusivo", quantificador com condicional, quantificadores encadeados e negação de frase com conectivo principal composto. Nenhum exemplo foi reaproveitado. |
| TMF01-raciocinio_logico-0015 (Diagramas lógicos) | TM02-matematica-0022 e 0023 (conjuntos) | 0,0116; 0,0225 | Matemática foca operações e contagem com conjuntos. A nova ficha foca proposições categóricas, silogismos e o teste de conclusões por contraexemplo. A contagem com três conjuntos usa outro contexto e outros números. |
| TMF01-raciocinio_logico-0016 (Sequências e padrões) | TM02-matematica-0017 (PA e PG) | 0,0094 | Matemática formaliza PA e PG. A nova ficha trata a identificação de padrões, a ambiguidade de listas finitas, ciclos, letras e figuras. |
| TMF01-raciocinio_logico-0017 (Combinatória e probabilidade) | TM02-matematica-0018 e 0019 (combinatória) | 0,0064; 0,0163 | Matemática apresenta as fórmulas. A nova ficha propõe um roteiro de modelagem, a probabilidade por contagem com critério consistente, retiradas sem reposição e a distribuição de objetos idênticos. |
| TMF01-raciocinio_logico-0018 (Verdade e mentira, associação) | TM02-matematica-0024 | 0,0028 | Assunto ausente em Matemática. |

## Sobreposições com fichas originais

As fichas originais dos três temas que não podiam ser reproduzidas foram mantidas fora do escopo:

| Ficha original | Assunto | Maior Jaccard contra o lote |
|---|---|---|
| L1-teo-001 | Juros compostos | 0,0045 |
| L2-exatas_concurso-teo-03 | Taxas equivalentes, nominais e efetivas | 0,0032 |
| L1-teo-003 | Média, mediana e moda | 0,0008 |
| L2-estat_econ-teo-01 | Variância e desvio padrão | 0,0008 |
| L2-estat_econ-teo-02 | Probabilidade condicional e Bayes | 0,0075 |
| L1-teo-002 | Proposições e conectivos | 0,0110 |
| L2-exatas_concurso-teo-01 | Tabelas-verdade e equivalências | 0,0056 |
| L2-exatas_concurso-teo-02 | Argumentos e validade | 0,0008 |

Onde um tema dessas fichas é necessário como apoio, a nova ficha o menciona em uma frase e não o desenvolve: juros compostos nas séries e na amortização, probabilidade condicional na ficha de probabilidade básica, e equivalência da condicional na ficha de negação.

## Sobreposição interna entre as três matérias

- **Probabilidade**: Estatística (0009) trata a probabilidade como modelo: espaço amostral, regras, independência. Raciocínio Lógico (0017) trata a probabilidade calculada por contagem e a modelagem combinatória. Jaccard entre as duas: 0,0027. O maior valor dentro do lote é 0,0074, entre as fichas 0002 e 0004 de Matemática Financeira.
- **Conjuntos**: a contagem de três conjuntos aparece só em Raciocínio Lógico (0015).
