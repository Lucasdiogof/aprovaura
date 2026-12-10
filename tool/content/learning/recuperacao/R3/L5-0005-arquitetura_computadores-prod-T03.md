## Ideia central

Entrada e saída (E/S) é a comunicação do processador e da memória com os dispositivos: teclado, disco, rede, vídeo. O ponto central é **quem gasta tempo** nessa comunicação. Na E/S **programada** (*polling*) a CPU pergunta repetidamente se o dispositivo está pronto; com **interrupções**, o dispositivo avisa quando precisa; com **DMA**, um controlador copia blocos inteiros entre dispositivo e memória e só avisa a CPU no fim. Os dados viajam por **barramentos** e interconexões, cuja vazão se calcula pela largura e pela frequência.

## Três formas de fazer E/S

**E/S programada (polling).** A CPU lê em laço o registrador de estado do controlador até o dispositivo ficar pronto e então transfere cada dado. É simples, mas desperdiça ciclos esperando quando o dispositivo é lento.

**E/S por interrupção.** A CPU segue com outro trabalho; quando o dispositivo termina, ele envia um sinal de interrupção. A CPU salva o contexto, executa a **rotina de tratamento** e depois retoma o que fazia. Evita a espera ocupada, mas cada interrupção tem custo fixo (salvar e restaurar contexto); com muitos dados pequenos, esse custo pesa.

**DMA (acesso direto à memória).** A CPU programa o controlador de DMA com endereço de origem, destino e quantidade de bytes. O controlador faz a transferência do bloco diretamente com a memória e gera **uma** interrupção ao concluir. É a forma adequada para grandes volumes (disco, rede). Durante a transferência, o DMA disputa o acesso à memória com a CPU.

## Barramentos e vazão

Barramento é o conjunto de linhas compartilhadas que liga componentes; tradicionalmente se distinguem linhas de **dados**, de **endereço** e de **controle**. Interconexões modernas, como o PCI Express, usam ligações seriais ponto a ponto em pistas (*lanes*), mas a ideia de vazão é a mesma.

A taxa de pico de um barramento paralelo é:

$$\text{taxa} = \text{largura (bytes)} \times \text{frequência} \times \text{transferências por ciclo}$$

Memórias DDR fazem duas transferências por ciclo de relógio. Cuidado com unidades: largura costuma vir em **bits**, e a resposta pode ser pedida em **bytes** por segundo ($1\,\text{byte} = 8\,\text{bits}$).

## Disco magnético: tempo de acesso

Num disco rígido, ler um setor exige:

1. **busca** (*seek*): mover o braço até a trilha;
2. **latência rotacional**: esperar o setor passar sob a cabeça; em média, **meia volta**;
3. **transferência**: ler os dados.

$$t_{\mathrm{rot}} = \frac{1}{2} \cdot \frac{60}{\mathrm{rpm}}\,\text{s}$$

Em SSDs não há partes móveis, então busca e latência rotacional não se aplicam.

## RAID

RAID combina vários discos para ganhar desempenho, tolerância a falhas ou ambos. Com $N$ discos iguais de capacidade $C$:

| nível | ideia | capacidade útil | falhas toleradas |
|---|---|---|---|
| RAID 0 | distribuição (*striping*) sem redundância | $N \cdot C$ | nenhuma |
| RAID 1 | espelhamento | $C$ (com 2 discos) | 1 (com 2 discos) |
| RAID 5 | blocos e paridade distribuída | $(N - 1) \cdot C$ | 1 disco |
| RAID 6 | dupla paridade distribuída | $(N - 2) \cdot C$ | 2 discos |

RAID não substitui backup: apagar um arquivo por engano ou ser atingido por ransomware afeta todos os discos do conjunto.

## Exemplo resolvido

**1. Barramento.** Barramento de memória de 64 bits, relógio de 100 MHz, DDR (2 transferências por ciclo). Largura: $64/8 = 8$ bytes. Taxa: $8 \times 100 \cdot 10^{6} \times 2 = 1{,}6 \cdot 10^{9}$ bytes/s, isto é, 1,6 GB/s (12,8 Gbit/s).

**2. Disco.** Disco de 7200 rpm, busca média de 5 ms, leitura de 4 KiB a 200 MB/s. Uma volta: $60/7200 \approx 8{,}33$ ms; latência média $\approx 4{,}17$ ms. Transferência: $4096 / (200 \cdot 10^{6}) \approx 0{,}02$ ms. Total $\approx 5 + 4{,}17 + 0{,}02 \approx 9{,}19$ ms. A parte mecânica domina.

**3. Custo do polling.** Uma CPU de 1 GHz consulta um mouse 1000 vezes por segundo, gastando 400 ciclos por consulta: $1000 \times 400 = 4 \cdot 10^{5}$ ciclos/s, ou $0{,}04\%$ da CPU. Para um dispositivo lento, aceitável. Para um disco que transfere milhões de palavras por segundo, polling por palavra consumiria a CPU inteira, e o DMA é a escolha.

**4. RAID.** Quatro discos de 2 TB: RAID 0 dá 8 TB sem tolerância; RAID 5 dá $3 \times 2 = 6$ TB e suporta a perda de um disco; RAID 6 dá 4 TB e suporta dois.

## Erros comuns

1. **Misturar bits e bytes** na vazão; divida a largura por 8 antes de multiplicar.
2. **Usar a volta inteira** como latência rotacional média; a média é meia volta.
3. **Achar que DMA dispensa interrupção.** O controlador interrompe a CPU ao terminar o bloco.
4. **Dizer que RAID 5 aguenta duas falhas** ou que tem capacidade $N \cdot C$; são uma falha e $(N-1) \cdot C$.
5. **Tratar RAID como backup.** Redundância contra falha de disco não protege contra exclusão ou corrupção dos dados.

## Em resumo

- Polling: CPU espera e consulta; interrupção: dispositivo avisa; DMA: controlador move o bloco e interrompe no fim.
- Vazão do barramento = bytes por transferência × frequência × transferências por ciclo.
- Disco: busca + meia volta + transferência.
- RAID 0 sem redundância; RAID 1 espelha; RAID 5 perde um disco de capacidade e tolera uma falha; RAID 6, duas.
- Dica de prova: escreva as unidades em cada passo da conta.
