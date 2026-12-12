## Ideia central

Gerir estoques é responder a duas perguntas: **quanto comprar** de cada vez e **quando comprar**. O lote econômico de compra (LEC) responde à primeira, equilibrando o custo de fazer pedidos com o custo de manter estoque. O ponto de pedido responde à segunda: é o nível de estoque que, quando atingido, dispara um novo pedido. O estoque de segurança protege contra as incertezas de consumo e de prazo de entrega.

## Custos envolvidos e lote econômico

Notação: $D$ é a demanda anual (unidades/ano), $S$ o custo de emitir e receber um pedido, $H$ o custo de manter uma unidade em estoque por um ano e $Q$ o tamanho do lote. Muitas vezes $H = i \cdot P$, em que $i$ é a taxa anual de armazenagem e $P$ o preço unitário.

- Custo anual de pedir: número de pedidos vezes o custo de cada um, $\frac{D}{Q} \cdot S$. Cai quando o lote cresce.
- Custo anual de manter: estoque médio vezes o custo unitário de manter, $\frac{Q}{2} \cdot H$. Sobe quando o lote cresce.

$$CT(Q) = \frac{D}{Q} \cdot S + \frac{Q}{2} \cdot H$$

O mínimo do custo total ocorre quando os dois custos se igualam, o que leva a:

$$\mathrm{LEC} = \sqrt{\frac{2 \cdot D \cdot S}{H}}$$

Hipóteses do modelo básico: demanda conhecida e constante, prazo de reposição constante, recebimento do lote de uma vez, preço sem desconto por quantidade e sem falta de estoque. Quando há desconto por volume, compara-se o custo total (incluindo o valor da compra $D \cdot P$) em cada faixa de preço.

## Ponto de pedido e estoque de segurança

Com consumo diário médio $d$ e tempo de reposição $t_r$ (dias entre emitir o pedido e ter o material disponível):

$$PP = d \cdot t_r + ES$$

O estoque de segurança $ES$ cresce com a variabilidade do consumo, a variabilidade do prazo e o nível de serviço desejado. Quando só o consumo varia, com desvio-padrão diário $\sigma_d$, um cálculo usual é:

$$ES = z \cdot \sigma_d \cdot \sqrt{t_r}$$

em que $z$ é o fator da distribuição normal para o nível de serviço (por exemplo, $z \approx 1{,}65$ para cerca de 95%).

O estoque médio no modelo é a metade do lote mais a proteção:

$$EM = \frac{Q}{2} + ES$$

## Sistemas de reposição

- **Revisão contínua (sistema de ponto de pedido ou de quantidade fixa)**: o saldo é acompanhado a cada movimentação; ao atingir o ponto de pedido, compra-se sempre o mesmo lote (por exemplo, o LEC). O intervalo entre pedidos varia com o consumo.
- **Revisão periódica (sistema de reposição periódica)**: o estoque é verificado em datas fixas, e a quantidade pedida é a necessária para voltar a um nível máximo. O intervalo é fixo e o lote varia. Como fica "cego" entre as revisões, costuma exigir estoque de segurança maior.
- **Duas gavetas (duas caixas)**: versão simples da revisão contínua, usada em itens de baixo valor: quando a primeira caixa acaba, a segunda cobre o consumo até a chegada do novo lote.

A escolha conversa com a curva ABC: itens A costumam ter revisão contínua e controle fino; itens C admitem sistemas simplificados.

## Exemplo resolvido

**Exemplo 1 (LEC e ponto de pedido).** Uma empresa consome 7.200 unidades por ano de um componente. Cada pedido custa R\$ 200,00 e manter uma unidade por ano custa R\$ 8,00. O prazo de reposição é de 10 dias, o estoque de segurança é de 100 unidades e o ano tem 360 dias úteis.

$$\mathrm{LEC} = \sqrt{\frac{2 \cdot 7\,200 \cdot 200}{8}} = \sqrt{360\,000} = 600 \text{ unidades}$$

Pedidos por ano: $7\,200 / 600 = 12$. Custo de pedir: $12 \cdot 200 = \text{R\$}\ 2\,400$. Custo de manter: $\frac{600}{2} \cdot 8 = \text{R\$}\ 2\,400$. Custo total: R\$ 4.800,00 (os dois custos são iguais no LEC, como esperado).

Consumo diário: $7\,200 / 360 = 20$ unidades. Então:

$$PP = 20 \cdot 10 + 100 = 300 \qquad EM = \frac{600}{2} + 100 = 400$$

Sempre que o saldo cair a 300 unidades, emite-se um pedido de 600.

Comparação: com lote de 900 unidades, seriam 8 pedidos ($8 \cdot 200 = \text{R\$}\ 1\,600$) e custo de manter de $450 \cdot 8 = \text{R\$}\ 3\,600$, total de R\$ 5.200,00, ou seja, R\$ 400,00 a mais que o LEC.

**Exemplo 2 (estoque de segurança por nível de serviço).** Mesmo consumo médio de 20 unidades por dia, desvio-padrão diário de 8 unidades, prazo de 9 dias e nível de serviço de cerca de 95%.

$$ES = 1{,}65 \cdot 8 \cdot \sqrt{9} = 1{,}65 \cdot 8 \cdot 3 = 39{,}6 \approx 40$$

$$PP = 20 \cdot 9 + 40 = 220$$

Arredonda-se o estoque de segurança para cima, para não reduzir a proteção.

## Erros comuns

1. **Misturar unidades de tempo.** Atrai porque os dados vêm em períodos diferentes. Corrija: $D$ e $H$ no mesmo período (em geral, ano); no ponto de pedido, consumo e prazo na mesma unidade (em geral, dias).
2. **Esquecer a raiz quadrada ou o fator 2 no LEC.** Corrija: $\sqrt{2DS/H}$; confira se, no resultado, custo de pedir e de manter ficam iguais.
3. **Usar o preço unitário no lugar de $H$.** Atrai porque o preço aparece no enunciado. Corrija: $H$ é custo de manter por unidade e por ano; se vier em percentual, $H = i \cdot P$.
4. **Calcular o ponto de pedido sem o estoque de segurança.** Corrija: o consumo durante o prazo cobre a média; o estoque de segurança cobre as variações.
5. **Achar que o LEC vale com desconto por quantidade.** Corrija: o modelo básico supõe preço fixo; com desconto, compare o custo total em cada faixa.

## Como cai na prova

Os enunciados costumam dar demanda, custo de pedido e custo de manter (às vezes em percentual do preço) e pedir o LEC, o número de pedidos por ano, o ponto de pedido ou o estoque médio. Também aparecem afirmações sobre as hipóteses do modelo e sobre o efeito de mudar um parâmetro: se o custo de pedir quadruplica, o LEC dobra, porque está sob a raiz.

## Em resumo

- Custo de pedir cai e custo de manter sobe quando o lote aumenta; o LEC é o ponto de equilíbrio.
- $\mathrm{LEC} = \sqrt{2DS/H}$, com hipóteses de demanda e prazo constantes e sem desconto.
- Ponto de pedido: consumo durante o prazo mais estoque de segurança.
- Estoque de segurança cresce com a incerteza e com o nível de serviço.
- Estoque médio: metade do lote mais o estoque de segurança.
