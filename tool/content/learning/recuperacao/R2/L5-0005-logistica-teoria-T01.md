## Ideia central

A cadeia de suprimentos (supply chain) é a rede de organizações que, juntas, levam um produto ou serviço da matéria-prima ao cliente final: fornecedores, fabricantes, distribuidores, varejistas e o próprio consumidor. Esses elos estão ligados por três fluxos:

- **de materiais e produtos**, em geral a jusante (do fornecedor para o cliente), com retorno no caso da logística reversa;
- **de informação**, nos dois sentidos (pedidos e previsões sobem; programações e avisos de embarque descem);
- **financeiro**, em geral a montante (o pagamento do cliente remunera os elos anteriores).

Gerenciar a cadeia (SCM, supply chain management) é coordenar esses fluxos entre empresas diferentes para que o conjunto atenda o cliente com o menor custo total, e não cada elo isoladamente.

## Logística e gestão da cadeia

Logística é a parte da gestão da cadeia que planeja, executa e controla o fluxo e a armazenagem de bens, serviços e informações entre a origem e o consumo. O SCM é mais amplo: inclui a integração entre parceiros (compras, desenvolvimento de produtos, previsão compartilhada, contratos).

Costuma-se dividir a logística em três etapas:

- **suprimentos** (entrada): compra e abastecimento de insumos;
- **produção** (interna): movimentação dentro da fábrica;
- **distribuição** (saída): entrega dos produtos acabados ao cliente.

A **logística reversa** trata do caminho inverso: devoluções, recolhimento de embalagens, reciclagem e descarte adequado de resíduos.

## Efeito chicote

O efeito chicote (bullwhip) é a ampliação da variabilidade dos pedidos à medida que se sobe na cadeia: uma pequena oscilação nas vendas ao consumidor vira oscilações cada vez maiores nos pedidos do varejista ao distribuidor e do distribuidor ao fabricante. Lee, Padmanabhan e Whang apontam quatro causas:

1. previsões feitas sobre os pedidos recebidos, e não sobre a demanda real;
2. pedidos em lotes (consolidação para reduzir custo de pedido ou frete);
3. flutuação de preços e promoções, que antecipam compras;
4. racionamento em períodos de falta, que leva os clientes a pedirem mais do que precisam.

Mitigação típica: compartilhar dados de vendas reais entre os elos, reduzir lead times e tamanhos de lote, estabilizar preços (preço baixo todo dia), estoque gerenciado pelo fornecedor (VMI) e planejamento colaborativo (CPFR).

## Estratégias e indicadores

Fisher associa o tipo de produto ao desenho da cadeia: produtos **funcionais** (demanda estável, margem baixa) combinam com cadeias **eficientes**, focadas em custo; produtos **inovadores** (demanda incerta, ciclo de vida curto) pedem cadeias **responsivas**, focadas em velocidade e flexibilidade. A **postergação** (postponement) adia a diferenciação final do produto até o pedido do cliente, reduzindo estoque de versões que não vendem.

Indicadores frequentes: giro de estoque, nível de serviço (taxa de atendimento ou fill rate), pedido perfeito, lead time e custo logístico como percentual da receita.

## Exemplo resolvido

**Exemplo 1 (efeito chicote).** As vendas semanais de uma loja oscilam entre 90 e 110 unidades. Os pedidos da loja ao distribuidor oscilam entre 70 e 130, e os pedidos do distribuidor ao fabricante, entre 40 e 160. Medindo a variabilidade pela amplitude:

$$A_{\mathrm{vendas}} = 110 - 90 = 20 \qquad A_{\mathrm{loja}} = 130 - 70 = 60 \qquad A_{\mathrm{distrib}} = 160 - 40 = 120$$

A amplitude dos pedidos da loja é $60/20 = 3$ vezes a das vendas, e a do distribuidor é $120/20 = 6$ vezes. A demanda final é quase estável; a instabilidade foi criada dentro da cadeia, o que caracteriza o efeito chicote.

**Exemplo 2 (indicadores de serviço).** Em um mês, clientes pediram 1.000 unidades e foram entregues 950 de imediato. A taxa de atendimento é:

$$\text{fill rate} = \frac{950}{1\,000} = 0{,}95 = 95\%$$

Se 98% dos pedidos chegam no prazo, 97% chegam completos e 99% sem avaria ou erro de documento, e supondo que essas falhas sejam independentes, a taxa de pedido perfeito é aproximadamente:

$$0{,}98 \times 0{,}97 \times 0{,}99 \approx 0{,}941 = 94{,}1\%$$

Repare que o pedido perfeito fica abaixo de cada indicador isolado, pois exige acertar tudo ao mesmo tempo.

## Erros comuns

1. **Tratar logística e SCM como sinônimos.** Atrai porque os dois falam de fluxo de materiais. Corrija: logística é parte do SCM; o SCM inclui a coordenação entre empresas.
2. **Dizer que o fluxo financeiro vai do fornecedor ao cliente.** Atrai porque os produtos vão nesse sentido. Corrija: o dinheiro, em regra, sobe a cadeia, do cliente para os fornecedores.
3. **Culpar o consumidor pelo efeito chicote.** Atrai porque a variação começa na demanda. Corrija: a ampliação nasce das decisões internas (previsão sobre pedidos, lotes, promoções, racionamento).
4. **Aplicar cadeia eficiente a produto inovador.** Atrai porque cortar custo parece sempre bom. Corrija: com demanda incerta, o custo de falta e de sobra pesa mais; a cadeia precisa ser responsiva.
5. **Confundir logística reversa com devolução apenas.** Corrija: inclui também embalagens, reciclagem e destinação de resíduos.

## Como cai na prova

As bancas costumam pedir a direção dos fluxos, a diferença entre logística e SCM, as causas e formas de reduzir o efeito chicote e a associação entre tipo de produto e estratégia da cadeia. Cálculos aparecem em indicadores simples (taxa de atendimento, pedido perfeito).

## Em resumo

- Cadeia de suprimentos: rede de empresas ligadas por fluxos de materiais, informação e dinheiro.
- Logística é parte do SCM; o SCM integra os parceiros.
- Efeito chicote: variabilidade dos pedidos cresce a montante; combate-se com informação compartilhada, lotes menores e preços estáveis.
- Produto funcional pede cadeia eficiente; produto inovador pede cadeia responsiva.
- Pedido perfeito exige prazo, quantidade e qualidade corretos ao mesmo tempo.
