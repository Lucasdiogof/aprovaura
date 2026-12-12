## O que este exemplo treina

Calcular o montante acumulado por aportes mensais, estimar a renda que ele sustenta e medir quanto custa adiar a decisão de poupar. É a matemática por trás de qualquer plano de previdência complementar. Aqui usamos **números hipotéticos e uma taxa real constante** (já descontada a inflação), sem tributos nem taxas de administração: as regras tributárias e de custos de cada produto mudam e devem ser vistas na fonte oficial vigente antes de qualquer decisão. Nada aqui é recomendação de produto.

## Fundamentos

- **Previdência** é transformar renda de hoje em renda futura: abre-se mão de consumo agora para ter consumo na aposentadoria.
- **Fase de acumulação**: aportes periódicos rendem juros compostos. **Fase de renda**: o montante é consumido aos poucos, e o saldo restante continua rendendo.
- **O tempo é o fator mais forte**: cada aporte antecipado rende por mais períodos.
- Trabalhar em **taxa real** evita misturar dinheiro de épocas diferentes: o resultado já sai em poder de compra de hoje.

## Fórmulas (variáveis)

Com aportes iguais $A$ no **fim** de cada mês, taxa real mensal $i$ e $n$ aportes:

$$\mathrm{VF} = A \cdot \frac{(1 + i)^{n} - 1}{i}$$

Renda mensal $R_{m}$ sustentável por $k$ meses a partir de um montante $V$:

$$R_{m} = V \cdot \frac{i}{1 - (1 + i)^{-k}}$$

Aporte necessário para atingir uma meta $\mathrm{VF}$ em $n$ meses:

$$A = \mathrm{VF} \cdot \frac{i}{(1 + i)^{n} - 1}$$

## Exemplo resolvido 1: o custo de começar dez anos depois

**Problema.** Taxa real de 0,4% ao mês (cerca de 4,91% ao ano, pois $1{,}004^{12} - 1 \approx 0{,}0491$). Bia poupa R\$ 300 por mês dos 30 aos 60 anos (360 aportes). Caio faz o mesmo aporte, mas só começa aos 40 (240 aportes). Pede-se: (a) montante de cada um aos 60; (b) renda mensal que cada montante sustenta por 25 anos.

**(a) Montantes.**

$$\mathrm{VF}_{\mathrm{Bia}} = 300 \cdot \frac{1{,}004^{360} - 1}{0{,}004} = 300 \cdot 802{,}1475 \approx 240\,644{,}24$$

$$\mathrm{VF}_{\mathrm{Caio}} = 300 \cdot \frac{1{,}004^{240} - 1}{0{,}004} = 300 \cdot 401{,}6750 \approx 120\,502{,}51$$

Bia acumula cerca de R\$ 240.644,24, tendo aportado R\$ 108.000; Caio, cerca de R\$ 120.502,51, tendo aportado R\$ 72.000. Bia aportou 1,5 vez o que Caio aportou, mas acumulou praticamente 2 vezes o montante dele: a diferença vem dos juros sobre juros.

**(b) Renda por 25 anos (300 meses).** O denominador é $1 - 1{,}004^{-300} \approx 0{,}698084$.

- Bia: $R_{m} = 240\,644{,}24 \cdot \dfrac{0{,}004}{0{,}698084} \approx 1378{,}88$, ou seja, R\$ 1.378,88 por mês.
- Caio: $R_{m} = 120\,502{,}51 \cdot \dfrac{0{,}004}{0{,}698084} \approx 690{,}48$, ou seja, R\$ 690,48 por mês.

Como a taxa é real, esses valores estão em poder de compra de hoje.

## Exemplo resolvido 2: quanto Caio precisa aportar

**Problema.** Quanto Caio teria de aportar por mês, em 240 meses, para chegar ao montante de Bia?

$$A = 240\,644{,}24 \cdot \frac{0{,}004}{1{,}004^{240} - 1} \approx 599{,}10$$

São cerca de R\$ 599,10 por mês, quase o dobro do aporte de Bia. Atrasar dez anos exige esforço mensal muito maior para o mesmo resultado.

**Variação.** Se os aportes forem feitos no **início** de cada mês (como na opção de depósitos regulares da Calculadora do Cidadão do Banco Central), cada aporte rende um mês a mais e o montante é multiplicado por $(1 + i)$: o de Bia passaria a cerca de $240\,644{,}24 \cdot 1{,}004 \approx 241\,606{,}82$.

## Erros comuns do estudante (e por que atraem)

- **Somar aportes sem juros** ($300 \times 360$): é a conta mais intuitiva, mas ignora o rendimento.
- **Usar a fórmula de pagamento único** $(1 + i)^{n}$ no lugar da fórmula de série de aportes.
- **Misturar taxa anual com $n$ em meses** (ou o inverso).
- **Misturar taxa nominal com valores "de hoje"**: se a taxa não é real, o resultado fica em dinheiro do futuro e não pode ser lido como poder de compra atual.
- **Ignorar se o aporte é no início ou no fim do mês**: a diferença é o fator $(1 + i)$.
- **Esquecer as premissas**: taxa e aportes constantes são simplificações; na prática há risco, custos e tributos.

## Estratégia

1. Identifique se o problema pede **estoque** (montante), **fluxo** (renda) ou **aporte** (meta).
2. Alinhe unidades: $i$ e $n$ no mesmo período; diga se a taxa é real.
3. Use a fórmula de série de pagamentos, não a de pagamento único.
4. Estime a ordem de grandeza (total aportado contra montante) para detectar erro de digitação.

## Em resumo

- Montante de aportes iguais: $\mathrm{VF} = A \cdot \dfrac{(1 + i)^{n} - 1}{i}$.
- Começar cedo é a variável mais poderosa: dez anos de atraso quase dobram o aporte necessário no exemplo.
- Taxa real dá resultados em poder de compra de hoje.
- Aporte no início do mês multiplica o montante por $(1 + i)$.
- Dica de prova: identifique se a pergunta pede montante, renda ou aporte antes de escolher a fórmula.
