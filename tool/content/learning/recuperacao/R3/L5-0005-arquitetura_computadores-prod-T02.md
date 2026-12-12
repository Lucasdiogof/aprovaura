## Ideia central

O desempenho de um processador se mede pelo **tempo** que ele leva para executar um programa. Esse tempo depende de três fatores: quantas instruções são executadas, quantos ciclos cada instrução gasta em média e quanto dura cada ciclo. As técnicas de projeto atacam esses fatores: o **pipeline** sobrepõe a execução de instruções, e a **cache** reduz o tempo médio de acesso à memória. A **Lei de Amdahl** lembra que melhorar só uma parte tem limite.

## Equação do tempo de CPU

Sejam $N$ o número de instruções executadas, $\mathrm{CPI}$ a média de ciclos por instrução e $f$ a frequência do relógio (ciclos por segundo):

$$T_{\mathrm{CPU}} = \frac{N \cdot \mathrm{CPI}}{f} = N \cdot \mathrm{CPI} \cdot T_{\mathrm{ciclo}}$$

Frequência alta, sozinha, não garante desempenho: um processador mais rápido no relógio pode ter CPI maior ou exigir mais instruções para o mesmo programa. A comparação correta é pelo tempo. Quando A leva $T_A$ e B leva $T_B$, "B é $T_A / T_B$ vezes mais rápido que A".

## Lei de Amdahl

Se uma fração $p$ do tempo de execução é acelerada por um fator $s$ e o resto não muda, o ganho total (*speedup*) é:

$$S = \frac{1}{(1 - p) + \dfrac{p}{s}}$$

Mesmo com $s$ infinito, o ganho fica limitado a $\frac{1}{1 - p}$. A parte que não foi melhorada passa a dominar o tempo.

## Pipeline

O pipeline divide a execução em **estágios** (num projeto clássico de 5: busca da instrução, decodificação e leitura de registradores, execução, acesso à memória, escrita do resultado). Cada estágio trabalha numa instrução diferente ao mesmo tempo, como numa linha de montagem. Com $k$ estágios de um ciclo cada e $n$ instruções, sem paradas:

$$\text{ciclos} = k + (n - 1)$$

A primeira instrução leva $k$ ciclos para sair; depois, sai uma por ciclo. O pipeline **não reduz** o tempo de cada instrução; aumenta a **vazão** (instruções concluídas por unidade de tempo).

As paradas vêm dos **conflitos** (*hazards*):

- **estruturais**: duas instruções precisam do mesmo recurso no mesmo ciclo;
- **de dados**: uma instrução precisa de um resultado que a anterior ainda não produziu; atenuados por **adiantamento** (*forwarding*), que entrega o valor direto da saída de um estágio;
- **de controle**: um desvio só é resolvido mais tarde; atenuados por **predição de desvios**.

Cada parada insere uma **bolha** (ciclo sem trabalho útil) e eleva o CPI acima de 1.

## Hierarquia de memória e cache

Memória rápida é cara e pequena; memória grande é lenta. A hierarquia (registradores, caches L1, L2, L3, memória principal, armazenamento) funciona porque os programas têm **localidade**: **temporal** (o dado usado agora tende a ser usado de novo) e **espacial** (dados vizinhos tendem a ser usados em seguida). A cache traz **blocos** inteiros da memória.

O tempo médio de acesso (*AMAT*) é:

$$\mathrm{AMAT} = t_{\mathrm{acerto}} + \text{taxa de falha} \cdot \text{penalidade de falha}$$

Numa cache de mapeamento direto, o endereço se divide em **tag**, **índice** e **deslocamento** (*offset*): o deslocamento escolhe o byte dentro do bloco ($\log_2$ do tamanho do bloco), o índice escolhe a linha ($\log_2$ do número de linhas) e a tag, o resto, confirma se o bloco guardado é o procurado.

## Exemplo resolvido

**1. Tempo de CPU.** Um programa executa $2 \cdot 10^{9}$ instruções. Na máquina A, $\mathrm{CPI} = 1{,}5$ e $f = 3\,\text{GHz}$; na máquina B, $\mathrm{CPI} = 1{,}2$ e $f = 2{,}5\,\text{GHz}$.

$$T_A = \frac{2 \cdot 10^{9} \times 1{,}5}{3 \cdot 10^{9}} = 1{,}0\,\text{s} \qquad T_B = \frac{2 \cdot 10^{9} \times 1{,}2}{2{,}5 \cdot 10^{9}} = 0{,}96\,\text{s}$$

B, com relógio mais lento, é mais rápida: $1{,}0 / 0{,}96 \approx 1{,}04$ vez.

**2. Amdahl.** 80% do tempo de um programa está num trecho que fica 4 vezes mais rápido: $S = 1 / (0{,}2 + 0{,}8/4) = 1/0{,}4 = 2{,}5$. Com aceleração ilimitada do trecho, o teto seria $1/0{,}2 = 5$.

**3. Pipeline.** Com 5 estágios e 100 instruções, sem conflitos: $5 + 99 = 104$ ciclos. Sem pipeline, cada instrução gastaria 5 ciclos: 500 ciclos. Ganho: $500/104 \approx 4{,}8$, que se aproxima de 5 quando $n$ cresce.

**4. Cache.** Acerto em 1 ns, taxa de falha de 5% e penalidade de 100 ns: $\mathrm{AMAT} = 1 + 0{,}05 \times 100 = 6\,\text{ns}$. Numa cache de 32 KiB com blocos de 64 bytes e endereço de 32 bits: deslocamento de 6 bits ($2^6 = 64$), $32\,768 / 64 = 512$ linhas, índice de 9 bits, tag de $32 - 6 - 9 = 17$ bits.

## Erros comuns

1. **Comparar processadores só pela frequência.** O tempo depende também de CPI e do número de instruções.
2. **Dizer que o pipeline encurta cada instrução.** Ele aumenta a vazão; a latência de uma instrução isolada não cai (pode até subir um pouco).
3. **Esquecer o termo $(1-p)$ na Lei de Amdahl** e somar ganhos como se todo o programa fosse acelerado.
4. **Calcular AMAT com a taxa de acerto no lugar da taxa de falha.**
5. **Usar o tamanho total da cache para o deslocamento.** O deslocamento vem do tamanho do bloco; o índice, do número de linhas.

## Em resumo

- $T_{\mathrm{CPU}} = N \cdot \mathrm{CPI} / f$: compare máquinas pelo tempo.
- Amdahl: ganho limitado por $1/(1-p)$.
- Pipeline de $k$ estágios: $k + n - 1$ ciclos; conflitos estruturais, de dados e de controle geram bolhas.
- Cache explora localidade temporal e espacial; $\mathrm{AMAT} = t_{\mathrm{acerto}} + \text{falha} \cdot \text{penalidade}$.
- Dica de prova: em contas de cache, escreva primeiro tamanho do bloco e número de linhas, depois divida o endereço.
