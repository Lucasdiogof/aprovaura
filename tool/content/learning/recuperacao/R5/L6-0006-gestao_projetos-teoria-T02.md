## Ideia central

Escopo, prazo e custo são planejados em cadeia: a EAP define **o que** será entregue, o cronograma diz **quando** e a linha de base de custo diz **quanto**. O gerenciamento do valor agregado (EVM) junta os três para dizer, em números, se o projeto está adiantado ou atrasado e acima ou abaixo do custo.

## Escopo e EAP

Escopo do produto são as características do que será entregue; escopo do projeto é o trabalho necessário para entregá-lo. Os requisitos são coletados e documentados, e o escopo é detalhado na declaração de escopo (entregas, critérios de aceitação, exclusões, premissas e restrições).

A estrutura analítica do projeto (EAP, ou WBS) decompõe hierarquicamente o escopo total em entregas e pacotes de trabalho. Regras práticas: a EAP contém todo o trabalho e nada além dele (regra dos 100%), é orientada a entregas (substantivos, não verbos de atividade) e o pacote de trabalho é o nível mais baixo, que pode ser estimado e controlado; só depois ele é decomposto em atividades, no planejamento do cronograma. Controlar o escopo evita a expansão sem controle (scope creep): mudanças passam por controle integrado de mudanças.

## Prazo: rede e caminho crítico

Fluxo: definir atividades, sequenciá-las (dependências término-início, início-início, término-término, início-término), estimar durações e desenvolver o cronograma. Na estimativa de três pontos com distribuição beta (PERT), a duração esperada é

$$t_E = \frac{O + 4M + P}{6}$$

com $O$ otimista, $M$ mais provável e $P$ pessimista.

Método do caminho crítico (CPM): calcula-se a ida (início e término mais cedo) e a volta (início e término mais tarde). Folga total = início mais tarde − início mais cedo. O caminho crítico é o mais longo da rede, define o prazo mínimo do projeto e suas atividades têm, em geral, folga total zero. Atrasar uma atividade crítica atrasa o projeto. Para encurtar prazo: compressão (crashing: mais recursos, aumenta custo) ou paralelismo (fast tracking: sobrepor atividades, aumenta risco e retrabalho).

## Custo e valor agregado (EVM)

A linha de base de custo é o orçamento aprovado distribuído no tempo; $BAC$ é o orçamento no término. Três medidas básicas:

- $PV$ (valor planejado): trabalho que deveria estar feito até a data, em valor orçado.
- $EV$ (valor agregado): valor orçado do trabalho de fato realizado ($EV = \%\,\text{concluído} \cdot BAC$).
- $AC$ (custo real): quanto efetivamente se gastou.

Variações e índices:

- $CV = EV - AC$ (positivo: abaixo do custo); $CPI = EV / AC$ (maior que 1: eficiente em custo).
- $SV = EV - PV$ (positivo: adiantado); $SPI = EV / PV$ (maior que 1: adiantado).
- Se o desempenho de custo atual persistir: $EAC = BAC / CPI$, $ETC = EAC - AC$ e $VAC = BAC - EAC$.

## Exemplos resolvidos

1. **Caminho crítico.** Atividades: A (4 dias), B (6), C (3), D (5), E (2). B e C dependem de A; D depende de B e C; E depende de D.
   Caminhos: A-B-D-E $= 4 + 6 + 5 + 2 = 17$ dias; A-C-D-E $= 4 + 3 + 5 + 2 = 14$ dias. Caminho crítico: **A-B-D-E, 17 dias**. C tem folga $17 - 14 = 3$ dias: pode atrasar até 3 dias sem afetar o prazo. Somar todas as durações ($20$) estaria errado, porque B e C correm em paralelo.
2. **EVM com projeto atrasado e caro.** $BAC = 100.000$; até hoje $PV = 40.000$, $EV = 30.000$ e $AC = 36.000$.
   $CV = 30.000 - 36.000 = -6.000$; $SV = 30.000 - 40.000 = -10.000$; $CPI = 30/36 \approx 0{,}83$; $SPI = 30/40 = 0{,}75$; $EAC = 100.000 / 0{,}8\overline{3} = 120.000$. O projeto está acima do custo e atrasado.
3. **EVM com projeto adiantado e barato.** $PV = 50$, $EV = 60$, $AC = 55$.
   $CV = +5$ (abaixo do custo); $SV = +10$ (adiantado); $CPI = 60/55 \approx 1{,}09$; $SPI = 60/50 = 1{,}20$.
4. **PERT.** $O = 4$, $M = 6$, $P = 14$ dias: $t_E = (4 + 24 + 14)/6 = 7$ dias.

## Erros comuns

- Inverter as fórmulas: $CV = EV - AC$ e $CPI = EV/AC$ (e não $AC/EV$).
- Usar $PV$ no lugar de $EV$ para medir custo, ou confundir $CPI$ (custo) com $SPI$ (prazo).
- Achar que $SPI > 1$ significa estouro de custo: mede prazo.
- Confundir $CV$ (diferença em valor) com $CPI$ (razão).
- Somar todas as durações, ignorando atividades em paralelo; ou achar que o caminho crítico é o de maior custo (é o de maior duração).
- Fazer a EAP por atividades em sequência: ela decompõe **entregas**; ou tratar o pacote de trabalho como atividade do cronograma.
- Confundir escopo do produto com escopo do projeto, ou aceitar mudanças sem controle.
- Tratar $EAC = BAC/CPI$ como válido sempre: pressupõe que a eficiência atual se mantém.

## Em resumo

- EAP: todo o trabalho e nada além, orientada a entregas, até o pacote de trabalho.
- Caminho crítico: o mais longo, folga zero, define o prazo; crashing custa dinheiro, fast tracking aumenta risco.
- EVM: $PV$, $EV$, $AC$; $CV$ e $SV$ em valor, $CPI$ e $SPI$ em razão; $EAC = BAC/CPI$ se a eficiência persistir.
- PERT: $t_E = (O + 4M + P)/6$.
