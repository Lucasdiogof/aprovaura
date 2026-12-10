## Ideia central

Armazenagem é a gestão do espaço e da movimentação de materiais em depósitos e centros de distribuição (CD). Distribuição é a parte da logística que leva o produto acabado até o cliente. As duas decisões andam juntas: quantos CDs ter, onde ficam, como são organizados por dentro e como a mercadoria sai deles.

## Funções e layout do armazém

As funções básicas, na ordem do fluxo, são: recebimento, conferência, endereçamento e guarda, separação (picking), embalagem e expedição.

Princípios de layout:

- aproveitar o espaço vertical (estruturas porta-paletes, transelevadores);
- reduzir deslocamentos, colocando os itens de **alto giro** perto da expedição;
- separar áreas por tipo de produto (perigosos, refrigerados, volumosos);
- organizar o fluxo em **U** (recebimento e expedição do mesmo lado, docas compartilhadas) ou **linear** (entrada de um lado, saída do outro).

**Endereçamento fixo**: cada item tem sempre o mesmo lugar; é simples, mas desperdiça espaço quando o estoque está baixo. **Endereçamento aleatório (dinâmico)**: o item vai para qualquer posição livre; aproveita melhor o espaço, mas exige um sistema de gerenciamento de armazém (WMS) para saber onde está cada coisa.

## Saída de estoque e separação

Critérios de saída física:

- **PEPS/FIFO**: primeiro a entrar, primeiro a sair;
- **UEPS/LIFO**: último a entrar, primeiro a sair (comum em materiais a granel empilhados);
- **PVPS/FEFO**: primeiro a vencer, primeiro a sair, o critério adequado para perecíveis e medicamentos.

Formas de picking: **por pedido** (um separador monta o pedido inteiro), **por lote** (vários pedidos separados juntos e depois divididos), **por zona** (cada separador cuida de uma área) e **por onda** (pedidos liberados em janelas de tempo ligadas aos horários de expedição).

**Cross-docking**: a mercadoria recebida é transferida para a expedição em poucas horas, sem estocagem. Reduz estoque e tempo, mas depende de sincronia fina entre a chegada dos fornecedores e a saída dos veículos.

## Indicadores do armazém

$$\text{giro} = \frac{\text{custo das mercadorias vendidas}}{\text{estoque médio}} \qquad \text{cobertura (dias)} = \frac{\text{dias do período}}{\text{giro}}$$

$$\text{acuracidade} = \frac{\text{itens com saldo correto}}{\text{itens contados}} \qquad \text{ocupação} = \frac{\text{posições ocupadas}}{\text{posições disponíveis}}$$

A cobertura também pode ser calculada como estoque dividido pelo consumo diário. O período usado (360 ou 365 dias) deve ser declarado.

## Redes de distribuição

Arranjos comuns: entrega direta da fábrica ao cliente, entrega via CD, **milk run** (coleta programada em rota que passa por vários fornecedores) e consolidação de cargas fracionadas em uma carga completa.

Quantos CDs ter? Com mais CDs, cada um fica mais perto dos clientes e o **transporte de distribuição** (saída até o cliente) fica mais barato e rápido. Em compensação, sobem os custos de instalações, de estoque (cada CD mantém seu próprio estoque de segurança) e do **transporte de transferência** que abastece os CDs. A decisão busca o menor custo total para o nível de serviço desejado.

## Exemplo resolvido

**Exemplo 1 (giro e cobertura).** Um CD teve custo das mercadorias vendidas de R\$ 1.200.000 no ano e estoque médio de R\$ 150.000. Usando ano de 360 dias:

$$\text{giro} = \frac{1\,200\,000}{150\,000} = 8 \qquad \text{cobertura} = \frac{360}{8} = 45 \text{ dias}$$

O estoque "gira" oito vezes por ano; em média, a mercadoria fica 45 dias parada.

**Exemplo 2 (acuracidade e ocupação).** No inventário rotativo, foram contados 500 itens e 485 tinham saldo físico igual ao do sistema. O armazém tem 2.000 posições-palete, das quais 1.840 estão ocupadas.

$$\text{acuracidade} = \frac{485}{500} = 0{,}97 = 97\% \qquad \text{ocupação} = \frac{1\,840}{2\,000} = 0{,}92 = 92\%$$

Ocupação de 92% é alta: sobra pouca folga para picos de recebimento e o endereçamento aleatório passa a ser mais vantajoso.

## Erros comuns

1. **Usar faturamento (preço de venda) no numerador do giro com estoque a custo.** Atrai porque a receita está à mão. Corrija: numerador e denominador na mesma base, em regra a custo.
2. **Aplicar PEPS a perecíveis com validades diferentes.** Atrai porque o primeiro que entrou "costuma" vencer antes. Corrija: com validades misturadas, o critério certo é PVPS/FEFO.
3. **Achar que cross-docking é um tipo de armazenagem prolongada.** Corrija: a ideia é justamente não estocar; o produto só muda de veículo.
4. **Dizer que mais CDs sempre reduzem o custo logístico.** Atrai porque o frete até o cliente cai. Corrija: estoque, instalações e transferências sobem; importa o custo total.
5. **Confundir acuracidade com ocupação.** Uma mede se o saldo do sistema bate com o físico; a outra, quanto do espaço está em uso.

## Em resumo

- Funções: receber, conferir, endereçar, guardar, separar, embalar e expedir.
- Alto giro perto da expedição; endereçamento aleatório exige WMS.
- PEPS, UEPS e PVPS; perecíveis seguem PVPS/FEFO.
- Giro é custo das vendas sobre estoque médio; cobertura é o período dividido pelo giro.
- Cross-docking transfere sem estocar.
- Número de CDs equilibra transporte de distribuição com estoque, instalações e transferências.
