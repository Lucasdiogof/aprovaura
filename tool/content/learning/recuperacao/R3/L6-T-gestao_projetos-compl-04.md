## Ideia central

Todo projeto lida com incerteza e precisa entregar algo que funcione. O gerenciamento de **riscos** prepara o projeto para eventos que podem ou não acontecer; o gerenciamento da **qualidade** garante que as entregas atendam aos requisitos. Os dois se apoiam: defeitos são riscos que se concretizaram por falta de prevenção.

Risco de projeto é um evento ou condição incerta que, se ocorrer, afeta positiva ou negativamente pelo menos um objetivo (escopo, prazo, custo, qualidade). Risco negativo é **ameaça**; positivo é **oportunidade**. Um problema (issue) é diferente: já aconteceu e precisa de solução, não de probabilidade.

## Processo de gerenciamento de riscos

Na sequência do Guia PMBOK (6ª edição): planejar o gerenciamento dos riscos; identificar os riscos (registro de riscos, com causa, evento e efeito); análise **qualitativa** (priorizar por probabilidade e impacto, em geral numa matriz); análise **quantitativa** (estimar numericamente o efeito no projeto, quando o porte justificar); planejar as respostas; implementar as respostas; e monitorar.

Uma medida quantitativa simples é o **valor monetário esperado**:

$$\mathrm{VME} = \sum_{i} p_i \cdot I_i$$

em que $p_i$ é a probabilidade e $I_i$ o impacto em dinheiro (negativo para ameaças, positivo para oportunidades). Na matriz, o nível do risco costuma ser o produto $p \times I$ em escala, e o resultado decide quem age primeiro.

## Respostas e reservas

Respostas a **ameaças**: escalar (levar a quem tem autoridade, quando o risco foge do projeto), prevenir ou evitar (eliminar a causa), transferir (passar o impacto a terceiro, por seguro ou contrato), mitigar (reduzir probabilidade ou impacto) e aceitar (ativamente, com plano de contingência, ou passivamente).

Respostas a **oportunidades**: escalar, explorar (garantir que ocorra), compartilhar (com parceiro mais capaz), melhorar (aumentar probabilidade ou impacto) e aceitar.

Depois da resposta pode sobrar **risco residual**, e a própria resposta pode criar **risco secundário** (por exemplo, terceirizar cria risco de atraso do fornecedor).

Reservas: a **reserva de contingência** cobre riscos identificados (incertezas conhecidas) e integra a linha de base de custos, sob controle do gerente; a **reserva gerencial** cobre riscos não identificados (incertezas desconhecidas), fica fora da linha de base e depende de autorização da gestão superior para uso.

## Qualidade no projeto

Qualidade é o grau em que as características da entrega atendem aos requisitos. Não se confunde com **grau** (categoria ou nível de recursos): um carro popular sem defeitos tem alta qualidade e grau baixo; um carro de luxo cheio de falhas tem grau alto e qualidade baixa.

Três processos: **planejar** a qualidade (padrões, métricas, critérios de aceitação), **gerenciar** a qualidade (garantir que os processos sejam seguidos e melhorados, auditorias de processo) e **controlar** a qualidade (inspecionar entregas, medir e comparar com os requisitos). A regra de ouro é que prevenir custa menos que inspecionar, e inspecionar custa menos que corrigir depois.

O **custo da qualidade** divide-se em custo de conformidade (prevenção, como treinamento e padrões; e avaliação, como testes e inspeções) e custo de não conformidade (falhas internas, como retrabalho e refugo; e falhas externas, como garantia, devolução e perda de reputação).

## Exemplos resolvidos

1. **Valor monetário esperado.** Ameaça A: 30% de chance de multa de R\$ 40 mil. Ameaça B: 10% de chance de perda de R\$ 100 mil. Oportunidade C: 20% de chance de desconto de R\$ 25 mil.
   VME de A $= 0{,}3 \times (-40) = -12$; de B $= 0{,}1 \times (-100) = -10$; de C $= 0{,}2 \times 25 = +5$, em R\$ mil.
   Total: $-12 - 10 + 5 = -17$. Uma reserva de contingência de cerca de R\$ 17 mil cobre o efeito esperado desses riscos identificados. Ela não cobre surpresas fora do registro: para isso existe a reserva gerencial.
2. **Priorização.** Risco X: probabilidade 0,3 e impacto 0,8; risco Y: probabilidade 0,5 e impacto 0,4.
   $0{,}3 \times 0{,}8 = 0{,}24$ e $0{,}5 \times 0{,}4 = 0{,}20$. X vem primeiro, mesmo sendo menos provável, porque o impacto pesa mais.
3. **Custo da qualidade.** Classifique: (a) treinamento da equipe em normas; (b) teste do sistema antes da entrega; (c) retrabalho após teste interno; (d) correção paga após reclamação do cliente.
   Resolução: (a) prevenção e (b) avaliação são custos de conformidade; (c) falha interna e (d) falha externa são custos de não conformidade.

## Erros comuns

- Tratar risco como sempre negativo: oportunidades também são riscos e têm respostas próprias. Atrai porque, no uso comum, risco é perigo.
- Confundir risco com problema: o problema já ocorreu; o risco ainda é incerto.
- Usar a reserva gerencial para riscos identificados, ou achar que ela integra a linha de base de custos.
- Achar que transferir elimina o risco: só desloca o impacto financeiro, e pode criar risco secundário.
- Confundir qualidade com grau, ou achar que mais inspeção resolve tudo: qualidade se planeja e se constrói por prevenção.
- Confundir gerenciar a qualidade (processo) com controlar a qualidade (produto).

## Em resumo

- Risco: incerteza com efeito positivo (oportunidade) ou negativo (ameaça); problema é risco que já ocorreu.
- Processo: planejar, identificar, analisar (qualitativa e quantitativa), planejar e implementar respostas, monitorar.
- Ameaças: escalar, evitar, transferir, mitigar, aceitar; oportunidades: escalar, explorar, compartilhar, melhorar, aceitar.
- Reserva de contingência para riscos identificados; reserva gerencial para os desconhecidos.
- Qualidade não é grau; prevenção vale mais que inspeção; custo da qualidade soma conformidade e não conformidade.
