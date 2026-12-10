## Ideia central

As ferramentas da qualidade organizam dados e ideias para resolver problemas com método, e não com palpite. O **ciclo PDCA** dá o roteiro da melhoria; o **diagrama de Pareto** mostra onde atacar primeiro; o **diagrama de Ishikawa** organiza as causas possíveis de um efeito. Usadas juntas, levam do problema à causa e da causa à ação verificada.

## Ciclo PDCA e SDCA

- **P (Plan, planejar)**: identificar o problema, analisar o fenômeno e as causas, definir meta e plano de ação.
- **D (Do, executar)**: treinar os envolvidos e executar o plano, coletando dados.
- **C (Check, verificar)**: comparar o resultado obtido com a meta.
- **A (Act, agir)**: se a meta foi atingida, padronizar a solução; se não, voltar ao P com o aprendizado.

O PDCA é atribuído a Shewhart e difundido por Deming. Seu par é o **SDCA** (padronizar, executar, verificar, agir), que mantém o resultado já alcançado. Na rotina: o PDCA melhora, o SDCA sustenta.

## Diagrama de Pareto

Gráfico de barras em ordem decrescente de frequência (ou de custo), com uma linha de percentual acumulado. Baseia-se no princípio de que **poucas causas vitais** respondem pela maior parte do efeito, enquanto **muitas triviais** respondem pelo resto. A proporção 80/20 é uma referência, não uma regra fixa. Para cada categoria:

$$\mathrm{participação}_i = \frac{f_i}{\sum f} \times 100\%$$

e o acumulado é a soma das participações até aquela categoria.

## Diagrama de Ishikawa (causa e efeito, espinha de peixe)

O efeito (problema) fica na "cabeça" do peixe; as causas são agrupadas em categorias nas "espinhas". Na indústria usam-se os **6M**: método, máquina, mão de obra, material, medida e meio ambiente. Em serviços, as categorias podem ser adaptadas. O diagrama organiza **hipóteses** de causa; os dados e a técnica dos **5 porquês** ajudam a chegar à causa raiz.

## Outras ferramentas básicas

Folha de verificação (coleta organizada de dados), histograma (distribuição de uma variável), diagrama de dispersão (relação entre duas variáveis), gráfico de controle (variação ao longo do tempo, separando causas comuns de causas especiais), fluxograma (sequência do processo), além do **5W2H** para montar o plano de ação: o quê, por quê, onde, quando, quem, como e quanto custa.

## Exemplos resolvidos

**Exemplo 1. Pareto de reclamações.** Um restaurante registrou 200 reclamações no mês: atraso 84, pedido errado 46, comida fria 30, cobrança 16, embalagem 14, outros 10.

| categoria | frequência | % | % acumulado |
|---|---|---|---|
| atraso | 84 | 42 | 42 |
| pedido errado | 46 | 23 | 65 |
| comida fria | 30 | 15 | 80 |
| cobrança | 16 | 8 | 88 |
| embalagem | 14 | 7 | 95 |
| outros | 10 | 5 | 100 |

Cálculo da primeira linha:

$$\frac{84}{200} \times 100\% = 42\%$$

Leitura: as três primeiras categorias (metade das categorias) somam 80% das reclamações. São as poucas vitais; a ação deve começar por "atraso".

**Exemplo 2. PDCA com verificação.** O restaurante analisou o atraso com um Ishikawa e encontrou causas em **método** (pedidos sem ordem de preparo), **mão de obra** (um só cozinheiro no pico) e **máquina** (forno pequeno). Os 5 porquês confirmaram a falta de ordem de preparo como causa raiz. Meta: reduzir pela metade as reclamações por atraso em um mês. Plano (P) em 5W2H: criar fila por horário de pedido, com início na semana seguinte. Execução (D) por um mês. Verificação (C): as reclamações por atraso caíram de 84 para 30.

$$\frac{84 - 30}{200} \times 100\% = 27\%$$

O total de reclamações caiu 27%, de 200 para 146, e o atraso passou a representar cerca de 20,5% do novo total. Na categoria atraso, a queda foi de 54 em 84, cerca de 64%, acima da meta de 50%. Agir (A): padronizar a fila de preparo e passar ao SDCA; o próximo PDCA ataca "pedido errado".

## Erros comuns

- **Tratar o 80/20 como regra exata.** Atrai pela memorização fácil. Correção: o princípio é qualitativo; a proporção real varia.
- **Ordenar o Pareto de outro jeito.** Correção: barras em ordem decrescente, com "outros" no fim, e linha acumulada.
- **Tomar o Ishikawa como prova da causa.** Atrai porque o diagrama "mostra" causas. Correção: ele lista hipóteses; a confirmação vem dos dados.
- **Pular o C do PDCA.** Atrai porque a ação parece óbvia. Correção: sem verificar contra a meta não se sabe se houve melhoria.
- **Confundir PDCA com SDCA.** Correção: PDCA melhora; SDCA mantém o padrão.

## Como cai na prova

Bancas pedem a fase do PDCA em que ocorre a padronização (A), o nome da ferramenta descrita (espinha de peixe, gráfico de barras ordenado), os 6M do Ishikawa ou a interpretação de uma tabela de Pareto com percentuais acumulados.

## Em resumo

- PDCA: planejar, executar, verificar, agir; SDCA mantém o padrão.
- Pareto: barras decrescentes e acumulado; poucas causas vitais concentram o efeito.
- Ishikawa: efeito na cabeça, causas por categorias (6M); confirmar com dados e 5 porquês.
- 5W2H organiza o plano de ação; folha de verificação, histograma, dispersão e gráfico de controle completam o conjunto.
