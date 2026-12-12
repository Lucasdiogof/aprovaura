# Lote T-matematica_financeira-01 — Matemática Financeira, Estatística e Raciocínio Lógico

18 fichas teóricas novas em português do Brasil, no contrato 1.1.0, para os 16 nós do lote congelado `pacote/work/lotes/teoria_T-matematica_financeira-01.json`. O lote reúne **três matérias**, e cada registro mantém o `subject` do seu nó.

Estado de todas as fichas: `review_state = rascunho`, `requires_human_review = true`, `published = false`, `version = 1`. A validação estrutural e a conferência numérica feitas na produção **não** são revisão humana nem aprovação pedagógica.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `lotes/T-matematica_financeira-01.json` | Envelope do contrato com os 18 registros |
| `MANIFESTO_T-matematica_financeira-01.json` | Itens, validação, conferência numérica, similaridade, sobreposições, decisões de mapeamento, referências, validação conjunta, pendências |
| `relatorios/T-matematica_financeira-01/` | Relatório do validador do pacote para o lote |
| `relatorios/conjunto-mf-est-rl/` | Validação conjunta com os nove lotes das matérias anteriores (os caminhos dos outros lotes aparecem como `outras-branches/`) |
| `COBERTURA_MF_EST_RL.md` | Cobertura consolidada das três matérias, antes e depois |
| `SOBREPOSICOES_MATEMATICA_MF_EST_RL.md` | Sobreposições com os lotes de Matemática e com as fichas originais, e como foram tratadas |
| `LACUNAS_CURRICULARES_MF_EST_RL.md` | Assuntos sem nó próprio no catálogo atual |

## Fichas

| source_id | subject | Nó | Nível |
|---|---|---|---|
| TMF01-matematica_financeira-0001 | matematica_financeira | Porcentagem e variação | intermediário |
| TMF01-matematica_financeira-0002 | matematica_financeira | Juros simples | fundamental |
| TMF01-matematica_financeira-0003 | matematica_financeira | Descontos simples e compostos | intermediário |
| TMF01-matematica_financeira-0004 | matematica_financeira | Séries de pagamentos | avançado |
| TMF01-matematica_financeira-0005 | matematica_financeira | Sistemas de amortização (SAC, Price) | avançado |
| TMF01-matematica_financeira-0006 | matematica_financeira | Valor presente líquido e taxa interna de retorno | avançado |
| TMF01-estatistica-0007 | estatistica | Leitura de gráficos e tabelas (1 de 2: leitura) | fundamental |
| TMF01-estatistica-0008 | estatistica | Leitura de gráficos e tabelas (2 de 2: leitura crítica) | intermediário |
| TMF01-estatistica-0009 | estatistica | Probabilidade básica | fundamental |
| TMF01-estatistica-0010 | estatistica | Distribuição binomial e normal | avançado |
| TMF01-estatistica-0011 | estatistica | Amostragem e inferência | intermediário |
| TMF01-estatistica-0012 | estatistica | Correlação e regressão simples (1 de 2: correlação) | intermediário |
| TMF01-estatistica-0013 | estatistica | Correlação e regressão simples (2 de 2: regressão) | intermediário |
| TMF01-raciocinio_logico-0014 | raciocinio_logico | Negação de proposições e quantificadores | intermediário |
| TMF01-raciocinio_logico-0015 | raciocinio_logico | Diagramas lógicos e conjuntos | intermediário |
| TMF01-raciocinio_logico-0016 | raciocinio_logico | Sequências e padrões | intermediário |
| TMF01-raciocinio_logico-0017 | raciocinio_logico | Análise combinatória e probabilidade | intermediário |
| TMF01-raciocinio_logico-0018 | raciocinio_logico | Problemas de verdade/mentira e associação | intermediário |

O prefixo `TMF01` e a numeração contínua de 0001 a 0018 evitam colisão com os ids das matérias anteriores (TF, TM, TB, TQ) e com as 250 fichas originais.

## Cuidados de precisão adotados

- **Matemática Financeira**: fatores multiplicativos e variações sucessivas; pontos percentuais distintos de variação percentual; taxa e prazo na mesma unidade; descontos comercial e racional com a relação entre eles e a taxa efetiva; séries postecipadas, antecipadas e diferidas; SAC (amortização constante, prestação decrescente) e Price (prestação constante, juros decrescentes, amortização crescente) nas hipóteses do modelo; múltiplas TIR e ausência de TIR real em fluxos não convencionais; TIR não apresentada como critério universal; modelos distintos de operações reais com tarifas, tributos e seguros; exemplos em reais sem recomendação de investimento; critério de arredondamento explícito (por linha, com ajuste na última parcela).
- **Estatística**: frequências absoluta, relativa e acumulada; escalas, eixos e gráficos enganosos; população e amostra, parâmetro e estatística; independência distinta de exclusão mútua; hipóteses da binomial; normal como modelo, não como regra para toda variável; interpretação frequentista do intervalo de confiança; correlação distinta de causalidade; extrapolação, pontos influentes e limites do modelo linear.
- **Raciocínio Lógico**: negação da condicional distinta da recíproca e da contrapositiva; leis de De Morgan; quantificadores; diagramas para testar conclusões; uma lista finita de termos admite várias regras; problemas de verdade e mentira e de associação resolvidos com verificação de unicidade.

## Validação

| Verificação | Resultado |
|---|---|
| Validador do pacote | 18 registros, 0 erros, 0 avisos |
| Validador do repositório | 18 registros, 0 erros, 0 avisos |
| Validação conjunta (10 lotes, 238 registros) | 0 erros, 0 avisos nos dois validadores |
| Duplicidade (Jaccard de 4-gramas) | máximo 0,0426 (contra Matemática); 0,0143 contra as 250 originais |

O script de produção monta o lote, roda os dois validadores e só faz commit se ambos retornarem 0 erros **e** 0 avisos. Ele também bloqueia títulos de nível 4 e completa o manifesto depois da validação, interrompendo o commit se algum bloco obrigatório estiver ausente. Durante a produção, o bloqueio barrou duas versões em que a expressão "a conferir" aparecia no meio de uma frase e era lida pelo validador como nota interna.

## Referências

52 citações em 40 endereços distintos, todas com verificação registrada:

- OpenStax, **Contemporary Mathematics**: seções 1.3, 1.5, 2.1, 2.3, 2.6, 2.7, 3.10, 3.11, 6.1, 6.2, 6.3, 6.8, 7.1, 7.3, 7.6 e 8.2.
- OpenStax, **Introductory Statistics 2e**: seções 1.2, 1.3, 2.2, 3.1, 3.2, 4.3, 6.1, 6.2, 8.1, 12.2, 12.3, 12.5 e 12.6.
- OpenStax, **Principles of Finance**: seções 7.2, 8.2, 8.3, 16.2 e 16.3.
- Banco Central do Brasil: Caderno de Educação Financeira (Gestão de Finanças Pessoais) e página da Calculadora do Cidadão no gov.br.
- CVM: página da Calculadora do Investidor no gov.br.
- IBGE Educa: Principais tipos de gráficos para a educação básica.
- Enap: Matemática Financeira, Módulo 2 (Fluxo de Caixa e Valor Presente), 2015.
- Vasconcellos, C. F. Matemática Financeira. Cadernos do IME, UERJ, 2010.

Nível de verificação: em todas as fontes, a página ou o PDF foi aberto e o título e as seções foram conferidos; em algumas, também um ponto específico (detalhes no manifesto). Nenhuma afirmação das fichas foi conferida linha a linha contra as fontes. Os nomes de autores dos livros da OpenStax foram omitidos porque não foram conferidos nas páginas abertas.

## Pendências editoriais

Ver `pendencias_lote` no manifesto. Em síntese: revisão humana das 18 fichas; confirmação das convenções usadas nos exemplos; fonte para a afirmação sobre o alfabeto de 26 letras; exemplo de encargos por atraso fictício; leitura parcial de dois PDFs; lacunas curriculares que dependem de decisão de catálogo.
