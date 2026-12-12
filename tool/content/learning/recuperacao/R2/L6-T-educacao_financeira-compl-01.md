## O que este exemplo treina

Calcular o valor futuro com juros compostos, converter taxa mensal em anual (e o inverso), descontar a inflação com a fórmula exata e comparar duas aplicações pelo que realmente importa: o poder de compra no fim do prazo. Todos os números são **hipotéticos**; nada aqui é recomendação de investimento.

## Fundamentos

- **Juros simples**: os juros incidem sempre sobre o capital inicial. Crescimento linear.
- **Juros compostos**: os juros de cada período entram na base do período seguinte. Crescimento exponencial.
- **Taxa nominal e taxa real**: a nominal é a que a instituição informa; a real é a que sobra depois de descontar a inflação.
- **Taxas equivalentes**: taxas em períodos diferentes que levam ao mesmo montante final. Não se somam nem se multiplicam por 12.

## Fórmulas (e o significado de cada variável)

- Valor futuro: $\mathrm{VF} = C \cdot (1 + i)^{n}$, em que $C$ é o capital aplicado, $i$ a taxa por período (em decimal) e $n$ o número de períodos, na **mesma unidade** de $i$.
- Taxa equivalente: $(1 + i_{\mathrm{ano}}) = (1 + i_{\mathrm{mes}})^{12}$, logo $i_{\mathrm{mes}} = (1 + i_{\mathrm{ano}})^{1/12} - 1$.
- Taxa real (relação de Fisher): $1 + r = \dfrac{1 + i}{1 + \pi}$, em que $i$ é a taxa nominal e $\pi$ a inflação do mesmo período.
- Aproximação $r \approx i - \pi$: aceitável só para taxas pequenas; a exata é a que se usa para decidir.

## Exemplo resolvido 1: aplicação mensal contra aplicação anual

**Problema.** Ana aplica R\$ 5.000,00 por 12 meses a 1,0% ao mês (juros compostos). A inflação no período foi de 0,4% ao mês. Uma segunda aplicação paga 12,5% ao ano, no mesmo prazo e com o mesmo risco hipotético (ambas com taxas brutas, sem custos). Pede-se: (a) valor final da primeira; (b) taxa anual equivalente; (c) taxa real anual; (d) qual aplicação preserva mais poder de compra.

**(a) Valor final.**

$$\mathrm{VF} = 5000 \cdot 1{,}01^{12} = 5000 \cdot 1{,}126825 \approx 5634{,}13$$

O resultado é R\$ 5.634,13. Com juros simples seria $5000 \cdot (1 + 0{,}01 \cdot 12) = 5600$, ou seja, R\$ 5.600,00. A diferença de R\$ 34,13 é o efeito dos juros sobre juros.

**(b) Taxa anual equivalente.** $1{,}01^{12} - 1 \approx 0{,}126825$, isto é, **12,6825% ao ano**. Não é 12% ($12 \times 1\%$): multiplicar por 12 é raciocínio de juros simples.

**(c) Taxa real anual.** Inflação acumulada: $1{,}004^{12} - 1 \approx 4{,}9070\%$ ao ano (não 4,8%). Taxa real:

$$r = \frac{1{,}126825}{1{,}049070} - 1 \approx 0{,}074118$$

ou seja, **7,4118% ao ano**. A subtração simples daria cerca de 7,7755%, próxima mas incorreta; o erro cresce com taxas altas.

**(d) Comparação.** A segunda aplicação termina com $5000 \cdot 1{,}125 = 5625$, ou seja, R\$ 5.625,00, contra R\$ 5.634,13 da primeira. Em poder de compra de hoje (dividindo pelo fator de inflação $1{,}049070$): primeira, cerca de R\$ 5.370,59; segunda, cerca de R\$ 5.361,89. A primeira preserva mais poder de compra, com ganho real de R\$ 370,59 sobre os R\$ 5.000 iniciais.

## Exemplo resolvido 2: de anual para mensal

**Problema.** Qual taxa mensal equivale a 12,5% ao ano?

$$i_{\mathrm{mes}} = 1{,}125^{1/12} - 1 \approx 0{,}009864$$

Cerca de **0,986% ao mês**, abaixo de 1,0% ao mês. Isso explica o resultado do item (d): a aplicação "de 12,5% ao ano", que parece maior por exibir um número de dois dígitos, rende menos por mês. Dividir 12,5% por 12 daria 1,042% ao mês, valor errado que inverteria a conclusão.

## Erros comuns neste tipo de questão (e por que atraem)

- **Multiplicar a taxa mensal por 12**: parece natural porque "tem 12 meses", mas ignora a capitalização. Corrija elevando o fator $(1 + i)$ ao número de períodos.
- **Calcular $r = i - \pi$**: as taxas costumam ser pequenas e a diferença passa despercebida. A conta correta usa a razão entre os fatores.
- **Comparar taxas de períodos diferentes sem converter**: 1% ao mês "parece pouco" ao lado de 12,5% ao ano, mas rende mais.
- **Acumular a inflação somando**: a inflação também se compõe, multiplicando fatores mês a mês.
- **Ignorar custos, tributos e liquidez**: o enunciado precisa dizer se as taxas são brutas ou líquidas; sem isso, não compare como se fossem líquidas.

## Estratégia

1. Escreva $C$, $i$, $n$ e $\pi$ e verifique se estão na mesma unidade de tempo.
2. Converta para a unidade da pergunta por potência, nunca multiplicando ou dividindo a taxa.
3. Para poder de compra, divida por $(1 + \pi)$; não subtraia.
4. Teste o sentido: o valor real deve ser menor que o nominal quando $\pi > 0$.
5. Compare alternativas só na mesma base (período, bruto ou líquido, risco, liquidez).

## Em resumo

- Juros compostos: $\mathrm{VF} = C \cdot (1 + i)^{n}$, com $i$ e $n$ na mesma unidade.
- Taxas equivalentes se relacionam por potência: $(1 + i_{\mathrm{ano}}) = (1 + i_{\mathrm{mes}})^{12}$.
- Taxa real exata: $\dfrac{1 + i}{1 + \pi} - 1$; a subtração é só aproximação.
- Compare aplicações pelo poder de compra final, na mesma base de prazo, custos e risco.
- Dica de prova: antes de calcular, converta todas as taxas para o mesmo período.
