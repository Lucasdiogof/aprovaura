## Ideia central

Classificar materiais é agrupá-los por critérios comuns para que cada grupo receba o tratamento adequado de compra, guarda e controle. A curva ABC é a classificação mais cobrada: ordena os itens pelo **valor de consumo** no período e mostra que poucos itens concentram a maior parte do dinheiro investido, enquanto muitos itens representam pouco valor. O gestor então dedica controle rigoroso a quem pesa mais.

## Critérios de classificação

Uma boa classificação deve ser **abrangente** (cobre todos os itens), **flexível** (admite novos itens) e **prática** (fácil de usar no dia a dia). Critérios usuais:

- **por tipo de demanda e uso**: matérias-primas, produtos em processo, produtos acabados, materiais de manutenção, reparo e operação (MRO) e materiais de consumo;
- **por aplicação contábil**: material de consumo (gasto com o uso) e material permanente (bem durável, controlado como patrimônio);
- **por perecibilidade e periculosidade**: definem condições de armazenagem e manuseio;
- **por importância operacional (essencialidade)**: o quanto a falta do item para a operação;
- **por valor de consumo**: a curva ABC.

Classificar vem antes de **codificar**: o código (por exemplo, grupo, classe e item) identifica cada material de forma única e evita compras duplicadas de um mesmo item com nomes diferentes.

## Como montar a curva ABC

1. Para cada item, calcule o valor de consumo no período:

$$V_i = q_i \cdot p_i$$

em que $q_i$ é a quantidade consumida e $p_i$ o custo unitário.

2. Ordene os itens do maior para o menor $V_i$.
3. Calcule a participação de cada item e o percentual acumulado:

$$\%_i = \frac{V_i}{\sum V} \cdot 100\% \qquad \%\mathrm{acum}_k = \sum_{i=1}^{k} \%_i$$

4. Aplique os cortes declarados. Uma convenção comum é classe **A** com cerca de 80% do valor (poucos itens), **B** com cerca de 15% e **C** com cerca de 5% (muitos itens). Os limites variam por organização e precisam ser informados.

Tratamento típico: itens A com previsão cuidadosa, compras frequentes em lotes menores, negociação intensa e inventário frequente; itens C com controle simplificado, lotes maiores e reposição automática.

## ABC não é criticidade

A curva ABC mede **dinheiro**, não importância operacional. Um parafuso barato pode parar uma linha de produção. Por isso a ABC é combinada com a classificação **XYZ** (ou de essencialidade): **Z** é o item vital, cuja falta paralisa a operação e não tem substituto; **Y** é importante, mas tem substituto; **X** tem baixa criticidade. Um item C e Z merece estoque de segurança, mesmo valendo pouco.

## Exemplo resolvido

**Exemplo 1.** Corte declarado: classe A até 85% acumulado, B acima de 85% até 95%, C acima de 95% (o item entra na classe pelo acumulado depois de somado).

| Item | Quantidade | Custo (R\$) | Valor (R\$) | % | % acumulado | Classe |
|---|---|---|---|---|---|---|
| P1 | 1.000 | 120,00 | 120.000 | 60,0 | 60,0 | A |
| P2 | 500 | 100,00 | 50.000 | 25,0 | 85,0 | A |
| P3 | 2.000 | 6,00 | 12.000 | 6,0 | 91,0 | B |
| P4 | 400 | 20,00 | 8.000 | 4,0 | 95,0 | B |
| P5 | 1.500 | 2,00 | 3.000 | 1,5 | 96,5 | C |
| P6 | 300 | 10,00 | 3.000 | 1,5 | 98,0 | C |
| P7 | 1.000 | 2,50 | 2.500 | 1,25 | 99,25 | C |
| P8 | 600 | 2,50 | 1.500 | 0,75 | 100,0 | C |

Total: R\$ 200.000. Resultado: classe A com 2 itens (25% dos itens) e 85% do valor; B com 2 itens (25%) e 10%; C com 4 itens (50%) e 5%. Note que P3 tem a maior quantidade e mesmo assim não é A: o critério é valor, não volume.

**Exemplo 2.** O custo de P3 sobe para R\$ 15,00, e seu valor passa a R\$ 30.000. O novo total é R\$ 218.000. Refazendo a ordem: P1 com 55,05% (acumulado 55,05%), P2 com 22,94% (77,98%), P3 com 13,76% (91,74%), P4 com 3,67% (95,41%).

$$\%_{P3} = \frac{30\,000}{218\,000} \cdot 100\% \approx 13{,}76\%$$

Com os mesmos cortes, P1 e P2 continuam A, P3 continua B, mas **P4 passa de B para C**, pois agora o acumulado com ele ultrapassa 95%. A curva é relativa: muda quando preços e consumos mudam, e deve ser refeita periodicamente.

## Erros comuns

1. **Ordenar pela quantidade consumida.** Atrai porque volume parece importância. Corrija: ordene por valor ($q \cdot p$).
2. **Tratar 80/15/5 como regra legal fixa.** Atrai porque os números aparecem em quase todo livro. Corrija: são referências; a organização define e declara seus cortes.
3. **Concluir que item C pode faltar.** Atrai porque C "vale pouco". Corrija: avalie também a criticidade (XYZ); item C e Z precisa de proteção.
4. **Montar a curva uma vez e nunca mais revisar.** Corrija: preços e consumos mudam, e a classe muda junto, como no exemplo 2.
5. **Somar percentuais sem ordenar antes.** O acumulado só faz sentido com os itens em ordem decrescente de valor.

## Em resumo

- Classificação boa é abrangente, flexível e prática; vem antes da codificação.
- Curva ABC: valor de consumo, ordem decrescente, percentual acumulado e cortes declarados.
- A concentra a maior parte do valor em poucos itens; C reúne muitos itens de pouco valor.
- ABC mede valor; criticidade se mede com XYZ ou essencialidade.
- A classificação é relativa e deve ser revista periodicamente.
