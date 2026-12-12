## Ideia central

Processo é um conjunto de atividades encadeadas que transforma entradas em saídas de valor para um cliente, interno ou externo. **Mapear** é levantar e representar como o processo acontece; **modelar** é representá-lo com uma notação padronizada para analisar, comunicar e melhorar. A notação de referência é a **BPMN** (Business Process Model and Notation), mantida pela OMG e também publicada como norma ISO/IEC 19510.

## Situação atual e situação futura

- **AS-IS (situação atual)**: retrata o processo como ele é hoje, com seus gargalos, retrabalhos e esperas. Serve de diagnóstico.
- **TO-BE (situação futura)**: retrata o processo redesenhado, depois das melhorias propostas.

O ciclo típico de gestão de processos passa por planejar, mapear o AS-IS, analisar, desenhar o TO-BE, implantar, monitorar e refinar. Mapear o TO-BE sem entender o AS-IS costuma reproduzir os mesmos problemas com outra aparência.

## Visão de alto nível: SIPOC

O **SIPOC** resume o processo numa tabela de cinco colunas: fornecedores (Suppliers), entradas (Inputs), etapas principais do processo (Process, em geral de 4 a 7), saídas (Outputs) e clientes (Customers). Ele delimita o escopo antes do detalhamento: onde o processo começa, onde termina e para quem entrega valor.

## Elementos da BPMN

**Objetos de fluxo**

- **Eventos** (círculos): algo que acontece. Evento de início (borda fina), intermediário (borda dupla) e de fim (borda grossa). Podem ter gatilho, como mensagem ou tempo.
- **Atividades** (retângulos de cantos arredondados): trabalho executado. Tarefa é atividade atômica; subprocesso agrupa outras atividades e é marcado com o sinal de mais quando recolhido.
- **Gateways** (losangos): pontos de divisão ou junção do fluxo. **Exclusivo** (XOR, com X ou vazio): segue exatamente um caminho conforme a condição. **Paralelo** (AND, com +): dispara todos os caminhos ao mesmo tempo, e na junção espera todos chegarem. **Inclusivo** (OR, com círculo): segue um ou mais caminhos cuja condição for verdadeira. **Baseado em eventos**: o caminho depende de qual evento ocorre primeiro.

**Objetos de conexão**

- **Fluxo de sequência** (linha cheia com seta): ordem das atividades **dentro** de um mesmo pool.
- **Fluxo de mensagem** (linha tracejada): comunicação **entre** pools, isto é, entre participantes distintos.
- **Associação** (linha pontilhada): liga artefatos aos elementos.

**Raias**

- **Pool (piscina)**: representa um participante do processo, como uma organização ou um cliente externo.
- **Lane (raia)**: subdivisão do pool, normalmente uma área ou papel responsável pelas atividades.

**Artefatos**: objeto de dados, grupo e anotação de texto, que acrescentam informação sem alterar o fluxo.

## Exemplos resolvidos

**Exemplo 1. Modelar um pedido de reembolso.** O empregado envia o pedido; a chefia analisa; se aprovado, o financeiro paga e, ao mesmo tempo, a contabilidade registra; se reprovado, o empregado é avisado.

Resolução:

1. Pool da empresa com três lanes: empregado, chefia, financeiro/contabilidade.
2. Evento de início "pedido enviado" na lane do empregado; tarefa "analisar pedido" na lane da chefia.
3. **Gateway exclusivo** "aprovado?": só um caminho é seguido.
4. No caminho "sim", um **gateway paralelo** divide em "pagar" e "registrar", que ocorrem ao mesmo tempo; outro gateway paralelo junta os dois antes do evento de fim.
5. No caminho "não", tarefa "avisar empregado" e evento de fim próprio.

**Exemplo 2. Achar o erro do diagrama.** Um analista desenhou a loja e o cliente como dois pools e ligou a tarefa "enviar boleto" à tarefa "pagar boleto" do cliente com fluxo de sequência.

Resolução: entre pools a comunicação é por **fluxo de mensagem** (tracejado). O fluxo de sequência não atravessa a fronteira do pool, porque cada pool tem seu próprio controle de fluxo.

**Exemplo 3. Montar o SIPOC da emissão de carteira de estudante.** Fornecedores: escola e estudante. Entradas: foto, comprovante de matrícula, documento. Processo: receber pedido, conferir documentos, emitir, entregar. Saída: carteira emitida. Cliente: estudante.

## Erros comuns

- **Usar fluxo de sequência entre pools.** Atrai porque é a seta "padrão". Correção: entre participantes, fluxo de mensagem.
- **Trocar gateway exclusivo por paralelo.** Atrai porque os dois têm forma de losango. Correção: exclusivo escolhe um caminho; paralelo executa todos.
- **Confundir pool com lane.** Correção: pool é o participante; lane é a área ou o papel dentro dele.
- **Ir direto ao TO-BE.** Atrai pela vontade de melhorar logo. Correção: mapear e analisar o AS-IS primeiro.
- **Detalhar demais no SIPOC.** Correção: o SIPOC é visão macro; o detalhe fica no diagrama BPMN.

## Como cai na prova

As bancas descrevem o símbolo e pedem o nome, cobram a regra do fluxo de mensagem entre pools, perguntam o comportamento de cada gateway ou trocam AS-IS por TO-BE.

## Em resumo

- Processo transforma entradas em saídas de valor para um cliente.
- AS-IS é o estado atual (diagnóstico); TO-BE, o redesenhado.
- SIPOC: fornecedores, entradas, processo, saídas, clientes, em visão macro.
- BPMN: eventos, atividades, gateways, fluxos, pools, lanes e artefatos.
- Gateway exclusivo escolhe um caminho; paralelo segue todos; inclusivo, um ou mais.
- Sequência dentro do pool; mensagem entre pools.
