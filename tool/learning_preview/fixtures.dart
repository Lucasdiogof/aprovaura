// GERADO por gen_fixtures.py; nao editar a mao.
// ignore_for_file: lines_longer_than_80_chars

const kSheetFixtures = <Map<String, Object?>>[
  <String, Object?>{
    'id': 'L2-humanas_ex-teo-03',
    'slug':
        'atualidades-clima-e-acordos-internacionais-do-protocolo-de-montreal-ao-acordo-de-paris',
    'title':
        'Clima e acordos internacionais: do Protocolo de Montreal ao Acordo de Paris',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 1,
    'catalog_node_id': '51245ff4-3bc7-ffb7-f8f3-faf5eee5fa27',
    'node_title': 'Meio ambiente e clima',
    'subject': 'atualidades',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nOs problemas ambientais globais exigem acordos entre Estados. Eles diferem pelo tema, pelo grau de obrigação e pela divisão de responsabilidades.\n\n## Marcos\n\n- **Rio-92**: reconheceu o princípio das **responsabilidades comuns, porém diferenciadas**: todos agem, mas os países desenvolvidos têm maior responsabilidade histórica.\n- **Protocolo de Montreal (1987)**: elimina gradualmente as substâncias que destroem a camada de ozônio, como os CFCs.\n- **Protocolo de Quioto (1997)**: metas de redução de gases do efeito estufa para países desenvolvidos.\n- **Acordo de Paris (2015)**: limitar o aquecimento bem abaixo de 2 °C em relação aos níveis pré-industriais, buscando limitar a 1,5 °C, com contribuições definidas por cada país.\n\n## Erros comuns\n\n- Confundir **camada de ozônio** (Montreal) com **efeito estufa** (Quioto e Paris).\n- Achar que o Acordo de Paris impõe cotas iguais: as contribuições são nacionais.\n\n## Estratégia\n\nMonte uma linha do tempo com o tema de cada acordo. Em questões de atualidades, confira sempre a data do fato descrito.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'UNEP Ozone Secretariat — The Montreal Protocol',
        'citation':
            'Protocolo de Montreal (1987), eliminacao progressiva de substancias que destroem a camada de ozonio.',
        'url': 'https://ozone.unep.org/treaties/montreal-protocol',
      },
      <String, Object?>{
        'source':
            'UN Audiovisual Library of International Law - Kyoto Protocol to the UNFCCC',
        'citation':
            'Protocolo de Quioto, adotado em 11/12/1997 (COP3); Partes do Anexo I: reducao de pelo menos 5% abaixo dos niveis de 1990 em 2008-2012 (art. 3.1); em vigor desde 16/02/2005.',
        'url': 'https://legal.un.org/avl/ha/kpccc/kpccc.html',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': '2027-05-26',
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-ti_tecnica-teo-01',
    'slug': 'banco-dados-transacoes-e-propriedades-acid',
    'title': 'Transações e propriedades ACID',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'e1601fec-106b-1f00-b60e-a4932df22fbd',
    'node_title': 'Transações e ACID',
    'subject': 'banco_dados',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nUma **transação** é um conjunto de operações tratado como unidade lógica de trabalho: ou tudo vale, ou nada vale. As propriedades **ACID** descrevem o que o SGBD deve garantir.\n\n## As quatro propriedades\n\n- **Atomicidade**: todas as operações são aplicadas ou nenhuma é (em erro, faz-se *rollback*).\n- **Consistência**: a transação leva o banco de um estado válido a outro estado válido, respeitando restrições de integridade.\n- **Isolamento**: transações concorrentes não enxergam efeitos intermediários umas das outras, como se fossem executadas em série.\n- **Durabilidade**: após o *commit*, os efeitos sobrevivem a falhas (em geral por log em armazenamento estável).\n\n## Exemplo: transferência bancária\n\nDebitar R\\\$ 100 da conta A e creditar R\\\$ 100 na conta B. Se o sistema cair entre as duas operações, a atomicidade desfaz o débito. Se outra transação ler os saldos no meio do processo, o isolamento impede ver um estado intermediário.\n\n## Anomalias de concorrência\n\n- **Leitura suja**: lê dado de transação ainda não confirmada.\n- **Leitura não repetível**: a mesma linha, lida duas vezes, muda de valor porque outra transação a alterou e confirmou.\n- **Leitura fantasma**: consulta repetida por condição passa a retornar linhas novas.\n\nNíveis de isolamento (READ COMMITTED, REPEATABLE READ, SERIALIZABLE) permitem ou evitam cada anomalia, com custo crescente em concorrência.\n\n## Deadlock\n\nOcorre quando transações formam um ciclo de espera por bloqueios. O SGBD costuma detectar o ciclo e abortar uma vítima. O bloqueio em duas fases garante serializabilidade, mas não impede deadlock.\n\n## Erros comuns\n\n1. Confundir atomicidade (tudo ou nada) com durabilidade (persistência após o commit).\n2. Achar que consistência é só do SGBD: as regras de negócio também contam.\n3. Supor que isolamento total é sempre usado: o padrão costuma ser mais fraco.\n\n## Dica de prova\n\nAssocie cada palavra-chave: tudo ou nada = atomicidade; estado válido = consistência; não enxerga o intermediário = isolamento; sobrevive à falha = durabilidade.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'SILBERSCHATZ, A.; KORTH, H. F.; SUDARSHAN, S. Database System Concepts, 6th ed. McGraw-Hill, 2010 (pt: Sistema de Banco de Dados, Elsevier)',
        'citation':
            'Capitulos de gerenciamento de transacoes (ACID, serializabilidade, concorrencia); numeracao varia por edicao.',
      },
      <String, Object?>{
        'source': 'PostgreSQL Documentation: Transaction Isolation',
        'citation':
            'Níveis de isolamento e anomalias (leitura suja, não repetível, fantasma).',
        'url': 'https://www.postgresql.org/docs/current/transaction-iso.html',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-natureza_ex-teo-01',
    'slug': 'biologia-mitose-e-meiose-o-que-muda-no-numero-de-cromossomos',
    'title': 'Mitose e meiose: o que muda no número de cromossomos',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '4c802fad-3592-4adb-9031-5b7f4cf48fe0',
    'node_title': 'Ciclo celular, mitose e meiose',
    'subject': 'biologia',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nO **ciclo celular** tem a **interfase** (G1, S e G2) e a **divisão**. Na fase S o DNA é replicado: cada cromossomo passa a ter **duas cromátides-irmãs**. O número de cromossomos não muda na replicação; muda o número de cromátides.\n\n## Mitose\n\nUma divisão que gera **duas células geneticamente iguais** à inicial (2n -> 2n). Fases: prófase, metáfase, anáfase e telófase. Na **anáfase** as cromátides-irmãs se separam. Serve para crescimento, regeneração e reprodução assexuada.\n\n## Meiose\n\nDuas divisões seguidas (meiose I e II) que geram **quatro células haploides** (2n -> n), os gametas nos animais.\n\n- **Meiose I**: separa os cromossomos **homólogos**; é aqui que o número cai pela metade. Na prófase I ocorre o **crossing-over**.\n- **Meiose II**: separa cromátides-irmãs, como numa mitose.\n\n## Exemplo resolvido\n\nCélula humana 2n = 46 em prófase (após a fase S): **46 cromossomos** e **92 cromátides**. Ao fim da meiose I, cada célula tem 23 cromossomos (ainda duplicados, 46 cromátides). Ao fim da meiose II, 23 cromossomos de uma cromátide cada.\n\n## Variabilidade genética\n\nVem do **crossing-over** (prófase I) e da **segregação independente** dos homólogos (metáfase I e anáfase I), além da fecundação.\n\n## Erros comuns\n\n1. Confundir cromossomo com cromátide.\n2. Achar que a redução ocorre na meiose II.\n3. Dizer que a mitose reduz a ploidia.\n4. Esquecer que o DNA é replicado uma única vez, mesmo na meiose.\n\n## Dica de prova\n\nCompare sempre **número de cromossomos** e **quantidade de DNA** em cada fase: o DNA dobra na fase S, cai pela metade ao fim da mitose ou da meiose I, e pela metade de novo ao fim da meiose II.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'INEP — Matriz de Referência do ENEM (documento oficial, 2012), Objetos de conhecimento associados às Matrizes de Referência',
        'citation':
            'INEP. Matriz de Referência ENEM. Brasília: MEC/INEP, 2012. Biologia: \'Moléculas, células e tecidos — Divisão celular\'; \'Hereditariedade e diversidade da vida\'; Ciências da Natureza H13 (mecanismos de transmissão da vida).',
        'url':
            'https://download.inep.gov.br/educacao_basica/enem/downloads/2012/matriz_referencia_enem.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-economia-teoria-T01',
    'slug':
        'economia-elasticidade-preco-da-demanda-o-que-mede-e-como-ler-a-receita-total',
    'title':
        'Elasticidade-preço da demanda: o que mede e como ler a receita total',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '1cdd89c4-a4a7-afbd-7692-658a61f22db8',
    'node_title': 'Oferta, demanda e elasticidade',
    'subject': 'economia',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nA elasticidade-preço da demanda mede a sensibilidade da quantidade demandada a variações no preço do próprio bem, mantidos constantes os demais fatores (renda, preço de outros bens, preferências).\n\n## Cálculo\n\nE = (variação percentual da quantidade demandada) / (variação percentual do preço)\n\nComo a curva de demanda é decrescente, E é negativo; costuma-se usar o valor absoluto |E|. Exemplo: o preço sobe 10% e a quantidade cai 5% → |E| = 0,5.\n\n## Classificação\n\n- |E| > 1: demanda elástica (a quantidade reage mais que proporcionalmente ao preço).\n- |E| < 1: demanda inelástica (reage menos que proporcionalmente).\n- |E| = 1: elasticidade unitária.\n\n## Elasticidade e receita total\n\nReceita total = preço x quantidade.\n\n- Demanda elástica: aumento de preço reduz a receita; redução de preço aumenta a receita.\n- Demanda inelástica: aumento de preço aumenta a receita; redução de preço reduz a receita.\n- Elasticidade unitária: a receita não muda com pequenas variações de preço.\n\n## De que depende\n\nTende a ser mais elástica quando há bons substitutos próximos, quando o bem não é essencial, quando pesa muito no orçamento e quando o consumidor tem tempo para se adaptar. Bens essenciais, sem substitutos e de baixo peso no orçamento tendem a ter demanda mais inelástica.\n\n## Erros comuns\n\n- Confundir elasticidade com inclinação da curva: em uma reta de demanda, a inclinação é constante, mas a elasticidade varia ao longo da curva (é maior nos preços altos e menor nos baixos).\n- Esquecer o sinal ou usar variações absolutas em vez de percentuais.\n- Afirmar que \'inelástica\' significa que a quantidade não muda: significa que muda menos que proporcionalmente.\n- Tratar a elasticidade-renda e a elasticidade-cruzada como se fossem a elasticidade-preço: são conceitos diferentes (a primeira relaciona quantidade e renda; a segunda, quantidade de um bem e preço de outro).\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'Referência bibliográfica',
        'citation':
            'MANKIW. Introdução à Economia. São Paulo: Cengage Learning (cap. elasticidade)',
      },
      <String, Object?>{
        'source': 'Referência bibliográfica',
        'citation':
            'VASCONCELLOS. Economia: micro e macro. São Paulo: Atlas (teoria do consumidor e elasticidades)',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug':
        'economia-pib-nominal-pib-real-e-deflator-separando-preco-de-quantidade',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-economia-teoria-T02',
    'slug':
        'economia-pib-nominal-pib-real-e-deflator-separando-preco-de-quantidade',
    'title': 'PIB nominal, PIB real e deflator: separando preço de quantidade',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '6b3ac679-73a9-f95c-188a-720812d7ac7b',
    'node_title': 'Contas nacionais, PIB e inflação',
    'subject': 'economia',
    'order_index': 1,
    'body_md':
        '## Ideia central\n\nO Produto Interno Bruto (PIB) mede o valor, a preços de mercado, dos bens e serviços finais produzidos dentro do território de um país em um período. Contar apenas bens finais evita a dupla contagem dos insumos intermediários.\n\n## Três óticas equivalentes\n\n- Produção: soma do valor adicionado pelos setores (mais impostos sobre produtos, líquidos de subsídios).\n- Despesa: PIB = C + I + G + (X - M), isto é, consumo das famílias, investimento, gastos do governo e exportações líquidas.\n- Renda: remunerações, excedente operacional e impostos líquidos de subsídios.\n\n## Nominal x real\n\n- PIB nominal: valorado a preços correntes do próprio ano; cresce tanto com a produção quanto com a alta de preços.\n- PIB real: valorado a preços de um ano-base (ou encadeado); isola a variação de volume produzido.\n- Deflator implícito do PIB = (PIB nominal / PIB real) x 100. Mede a variação média dos preços de tudo o que o país produz.\n\n## Exemplo numérico\n\nEm um ano, o PIB nominal passou de 1.000 para 1.155 (unidades monetárias) e o deflator subiu 5%. Crescimento nominal: 15,5%. Crescimento real = 1,155 / 1,05 - 1 = 10%. Dividir (e não subtrair) as taxas é o procedimento correto; a subtração (15,5% - 5% = 10,5%) é só uma aproximação.\n\n## PIB x PIB per capita\n\nPIB per capita = PIB / população. Sinaliza o produto médio por habitante, mas não mostra distribuição de renda nem bem-estar.\n\n## Erros comuns\n\n- Somar bens intermediários ao PIB (dupla contagem).\n- Comparar PIB nominal de anos diferentes como se fosse crescimento da produção.\n- Confundir PIB (produto produzido no território) com renda recebida por residentes (que inclui rendas enviadas e recebidas do exterior).\n- Entender transferências (como benefícios previdenciários) e a compra de ativos já existentes como produção: não entram no PIB.\n- Tratar inflação ao consumidor (índice de preços de uma cesta de consumo) como igual ao deflator do PIB: cestas e métodos diferem.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'IBGE',
        'citation':
            'IBGE. Sistema de Contas Nacionais: Brasil, ano de referência 2010. 3. ed. Rio de Janeiro: IBGE, 2016. 236 p. (Relatórios Metodológicos, v. 24). ISBN 978-85-240-4388-8',
        'url':
            'https://biblioteca.ibge.gov.br/visualizacao/livros/liv98142.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'economia-elasticidade-preco-da-demanda-o-que-mede-e-como-ler-a-receita-total',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-educacao_financeira-teoria-T01',
    'slug': 'educacao-financeira-orcamento-pessoal-receitas-despesas-e-saldo',
    'title': 'Orçamento pessoal: receitas, despesas e saldo',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '45ff86f7-78cc-8aa7-51b0-186ada603022',
    'node_title': 'Orçamento e planejamento',
    'subject': 'educacao_financeira',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nOrçamento é o plano que compara o que entra (receitas) com o que sai (despesas) em um período, normalmente o mês. O objetivo é decidir conscientemente para onde vai o dinheiro, em vez de descobrir isso depois.\n\n## Componentes\n\n- **Receitas**: salário, renda de trabalho autônomo, benefícios, rendimentos.\n- **Despesas fixas**: valor igual ou muito parecido todo mês (aluguel, mensalidade escolar, plano de saúde).\n- **Despesas variáveis**: mudam conforme o uso e a escolha (alimentação, transporte, lazer).\n- **Despesas eventuais**: não mensais, mas previsíveis (IPTU, matrícula, seguro anual, presentes). Dividir o valor anual por 12 evita o susto.\n- **Saldo** = receitas − despesas. Saldo positivo é sobra; negativo é déficit, coberto por reserva, corte de gastos ou dívida.\n\n## Como montar\n\n1. Registrar todos os gastos por 1 a 3 meses (caderno, planilha ou aplicativo).\n2. Classificar em categorias e separar necessidades de desejos.\n3. Definir limites por categoria e **incluir a poupança como item do orçamento**, não como o que sobra.\n4. Revisar periodicamente e ajustar.\n\n## Reserva de emergência\n\nÉ um valor guardado, em aplicação de fácil resgate e baixo risco, para imprevistos (perda de renda, saúde, reparos). O tamanho ideal depende da estabilidade da renda e das obrigações de cada pessoa; não existe número único válido para todos.\n\n## Exemplo hipotético\n\nRenda de R\\\$ 3.000, despesas fixas de R\\\$ 1.800 e variáveis de R\\\$ 900: saldo = 3.000 − 2.700 = R\\\$ 300. Se uma despesa eventual de R\\\$ 600 surge no ano, guardar R\\\$ 50 por mês a cobre sem recorrer a crédito. (Valores fictícios, só para ilustrar.)\n\n## Dica de prova\n\nAtenção à diferença entre fixa e variável, ao cálculo do saldo e à conversão de despesa anual em mensal. Cuidado com percentuais: calcule sempre sobre a base indicada no enunciado (por exemplo, a renda líquida).\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'MEC',
        'citation':
            'BRASIL. Ministério da Educação. Temas Contemporâneos Transversais na BNCC: Educação Financeira e Fiscal (Macroárea Economia) – Caderno Economia, 2022.',
        'url':
            'https://basenacionalcomum.mec.gov.br/images/implementacao/cadernos_tematicos/caderno_economia_consolidado_v_final_09_03_2022.pdf',
      },
      <String, Object?>{
        'source': 'BCB',
        'citation':
            'BANCO CENTRAL DO BRASIL. Caderno de Educação Financeira (Cuidando do seu dinheiro: Gestão de Finanças Pessoais), versão 2026, 2. ed. revisada. Brasília: BCB.',
        'url':
            'https://www.bcb.gov.br/content/cidadaniafinanceira/documentos_cidadania/Cuidando_do_seu_dinheiro_Gestao_de_Financas_Pessoais/caderno_cidadania_financeira.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug':
        'educacao-financeira-inflacao-indices-de-precos-e-poder-de-compra',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-educacao_financeira-teoria-T03',
    'slug': 'educacao-financeira-inflacao-indices-de-precos-e-poder-de-compra',
    'title': 'Inflação, índices de preços e poder de compra',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '6b914930-9e9a-945d-8d46-9700968cf1a3',
    'node_title': 'Inflação e poder de compra',
    'subject': 'educacao_financeira',
    'order_index': 1,
    'body_md':
        '## Ideia central\n\nInflação é o aumento generalizado e contínuo dos preços. Com ela, a mesma quantia compra menos: o **poder de compra** cai. Deflação é a queda generalizada de preços.\n\n## Como se mede\n\nÍndices de preços acompanham o custo de uma cesta representativa de bens e serviços ao longo do tempo. No Brasil, o IPCA, calculado pelo IBGE, é o índice oficial de inflação ao consumidor, usado como referência pelo regime de metas de inflação do Banco Central. Há outros índices (como o INPC e índices de preços de institutos privados), com cestas e públicos diferentes.\n\n## Cálculos básicos\n\n- Variação percentual = (preço final − preço inicial) / preço inicial × 100.\n- Inflação acumulada em vários períodos **não se soma**: compõe-se. Duas taxas mensais i1 e i2 resultam em (1 + i1)·(1 + i2) − 1.\n- **Rendimento real**: aproximadamente a taxa nominal menos a inflação; o cálculo exato é (1 + nominal)/(1 + inflação) − 1. Se o dinheiro rende menos do que a inflação, o poder de compra diminui mesmo com saldo nominal crescente.\n\nExemplo hipotético: preços sobem 2% e depois 3%. Acumulado = 1,02 · 1,03 − 1 = 5,06%, e não 5%. Um salário que subiu 4% nesse mesmo período perdeu poder de compra.\n\n## Efeitos e causas\n\nA inflação corrói salários e poupança parada, afeta mais quem tem renda fixa e pode ser alimentada por excesso de demanda, aumento de custos ou expectativas. Instrumentos como a taxa básica de juros são usados para controlá-la.\n\n## Dica de prova\n\nAtenção a juntar taxas por composição, à diferença entre taxa nominal e real e a interpretar "inflação caiu" (preços ainda sobem, só mais devagar). Valores de índices atuais devem ser buscados nas fontes oficiais; os números aqui são fictícios.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'IBGE',
        'citation':
            'IBGE. Sistema Nacional de Índices de Preços ao Consumidor: métodos de cálculo. 8. ed. Rio de Janeiro: IBGE, 2020. 149 p. (Relatórios Metodológicos, v. 14). ISBN 978-65-87201-30-6',
        'url':
            'https://biblioteca.ibge.gov.br/visualizacao/livros/liv101767.pdf',
      },
      <String, Object?>{
        'source': 'Legislação',
        'citation':
            'BRASIL. Decreto nº 12.079, de 26 de junho de 2024 (nova sistemática de meta para a inflação, aplicável a partir de 1º/1/2025), que revogou integralmente o Decreto nº 3.088/1999 em 1º/1/2025.',
        'url':
            'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2024/decreto/d12079.htm',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'educacao-financeira-orcamento-pessoal-receitas-despesas-e-saldo',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-linguagens_ex-teo-03',
    'slug': 'espanhol-ser-e-estar-dois-verbos-para-o-portugues-ser-estar',
    'title': 'Ser e estar em espanhol: identidade, localização e estados',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'd4284e49-2e73-550b-b182-9d95e7a2c30e',
    'node_title': 'Ser e estar',
    'subject': 'espanhol',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nEm espanhol, **ser** e **estar** correspondem aos verbos portugueses de mesmo nome, mas o uso nem sempre coincide. Regra prática: **ser** identifica e classifica; **estar** localiza e descreve estados.\n\n## Quando usar SER\n\n1. **Identidade e profissão**: *"Mi madre es cocinera."*\n2. **Origem e nacionalidade**: *"Somos de Chile."*\n3. **Características permanentes**: *"El cielo es azul."*\n4. **Hora e data**: *"Son las cuatro."*\n5. **Matéria de que algo é feito**: *"La mesa es de madera."*\n6. **Localização de eventos**: *"La reunión es en la sala 3."* (o lugar de um evento vem com ser)\n\n## Quando usar ESTAR\n\n1. **Localização de pessoas e coisas**: *"El libro está en la mesa."*\n2. **Estados transitórios**: *"Hoy estoy cansada."*\n3. **Resultado de uma ação**: *"La puerta está abierta."*\n4. **Ação em curso (gerúndio)**: *"Estamos estudiando."*\n5. **Avaliação de um estado momentâneo, como a temperatura da comida**: *"La sopa está fría."*\n\n## Adjetivos que mudam de sentido\n\n- *"Es aburrido"* (é chato) x *"Está aburrido"* (está entediado).\n- *"Es listo"* (é esperto) x *"Está listo"* (está pronto).\n- *"Es malo"* (é mau) x *"Está malo"* (está doente).\n\n## Erros comuns\n\n1. Usar **ser** para localização de pessoas e coisas.\n2. Usar **estar** para profissão ou origem.\n3. Esquecer que eventos usam **ser** para lugar.\n4. Ignorar a mudança de sentido de adjetivos como *listo*, *aburrido* e *malo*.\n\n## Dica de prova\n\nPergunte: "estou dizendo **o que algo é** (ser) ou **como está/onde está** (estar)?" Para eventos, lembre que o lugar vem com **ser**.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'REAL ACADEMIA ESPAÑOLA; ASOCIACIÓN DE ACADEMIAS DE LA LENGUA ESPAÑOLA. Nueva gramática de la lengua española. Madrid: Espasa, 2009-2011 (oraciones copulativas; ser y estar).',
        'citation':
            'Tratamento de ser e estar como verbos copulativos e da escolha entre eles.',
        'url': 'https://www.rae.es/gtg/oración-copulativa',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L1-teo-003',
    'slug': 'estatistica-media-mediana-e-moda-medidas-de-tendencia-central',
    'title': 'Média, mediana e moda: medidas de tendência central',
    'kind': 'ficha',
    'level': 'fundamental',
    'read_minutes': 2,
    'catalog_node_id': 'e3c998b1-4236-a9f1-2eed-ba861c007c13',
    'node_title': 'Média, mediana e moda',
    'subject': 'estatistica',
    'order_index': 0,
    'body_md':
        '## Três formas de resumir dados\n\nAs **medidas de tendência central** indicam um valor típico de um conjunto de dados.\n\n- **Média aritmética**: soma dos valores dividida pela quantidade de valores.\n- **Mediana**: valor central dos dados ordenados. Com quantidade par, é a média dos dois valores centrais.\n- **Moda**: valor que mais se repete (pode haver mais de uma, ou nenhuma).\n\n## Exemplo resolvido\n\nDados: 2, 4, 4, 6, 9.\n\n- Média: (2 + 4 + 4 + 6 + 9) / 5 = 25 / 5 = **5**.\n- Mediana: já ordenados, o termo central é **4**.\n- Moda: **4**, que aparece duas vezes.\n\nCom número par: 3, 5, 7, 9. A mediana é (5 + 7) / 2 = **6**.\n\n## Efeito de valores extremos\n\nTroque o 9 por 100 no primeiro conjunto: 2, 4, 4, 6, 100. A média sobe para 116 / 5 = **23,2**, enquanto a mediana continua **4**. A média é sensível a valores extremos; a mediana é mais **resistente**. Por isso, em situações como renda de uma população, a mediana costuma representar melhor o caso típico.\n\n## Média ponderada\n\nQuando os valores têm pesos diferentes: soma(valor × peso) / soma(pesos). Exemplo: notas 6 (peso 1) e 9 (peso 2): (6 + 18) / 3 = **8**. A média simples seria 7,5; o peso maior deslocou o resultado.\n\n## Dados em tabela de frequências\n\nSe o valor 3 aparece 4 vezes e o valor 5 aparece 6 vezes, a média é (3·4 + 5·6) / 10 = 4,2. A mediana é o valor da posição central na lista ordenada (neste caso, entre a 5ª e a 6ª posições, ambas valendo 5).\n\n## Erros comuns\n\n1. Calcular a mediana **sem ordenar** os dados.\n2. Dividir a soma pela quantidade errada (esquecer valores repetidos).\n3. Em tabela de frequências, tratar cada linha como um único dado.\n4. Dizer que a moda é o "maior valor"; ela é o de maior **frequência**.\n5. Confundir média ponderada com média simples quando há pesos.\n\n## Dica de prova\n\nCompare média e mediana: se forem muito diferentes, há assimetria ou valores extremos influenciando.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'OpenStax — Introductory Statistics 2e, seção 2.5 Measures of the Center of the Data',
        'citation':
            'Illowsky, B.; Dean, S. Introductory Statistics 2e. OpenStax, 2023, seção 2.5 (média, mediana, moda).',
        'url':
            'https://openstax.org/books/introductory-statistics-2e/pages/2-5-measures-of-the-center-of-the-data',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug':
        'estatistica-variancia-e-desvio-padrao-medindo-o-quanto-os-dados-se-espalham',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-estat_econ-teo-01',
    'slug':
        'estatistica-variancia-e-desvio-padrao-medindo-o-quanto-os-dados-se-espalham',
    'title': 'Variância e desvio padrão: medindo o quanto os dados se espalham',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '4d8f0057-308e-9a66-2a0c-eff6aa449ff1',
    'node_title': 'Variância e desvio padrão',
    'subject': 'estatistica',
    'order_index': 1,
    'body_md':
        '## Ideia central\n\nDuas turmas podem ter a mesma média e comportamentos muito diferentes: em uma, todos têm notas parecidas; na outra, há notas muito altas e muito baixas. A **dispersão** mede esse espalhamento em torno da média.\n\n## Passo a passo\n\n1. Calcule a média \$\\bar{x}\$.\n2. Calcule o desvio de cada valor: \$x - \\bar{x}\$.\n3. Eleve os desvios ao quadrado (para que não se anulem).\n4. Some os quadrados: \$\\mathrm{SQ} = \\sum (x - \\bar{x})^{2}\$.\n5. Divida:\n   - **população inteira**: variância \$\\sigma^{2} = \\mathrm{SQ} / n\$;\n   - **amostra**: variância \$s^{2} = \\mathrm{SQ} / (n - 1)\$.\n6. O **desvio padrão** é a raiz quadrada da variância e tem a mesma unidade dos dados.\n\n## Exemplo resolvido\n\nDados: 3, 5, 7, 9, 11 (toda a população). Média 7; desvios −4, −2, 0, 2, 4; quadrados 16, 4, 0, 4, 16; SQ = 40.\n\n- Variância populacional: 40/5 = 8.\n- Se fosse amostra: 40/4 = 10.\n- Desvio padrão populacional: √8 ≈ 2,83.\n\n## Atalho útil\n\n\$\\mathrm{SQ} = \\sum x^{2} - (\\sum x)^{2}/n\$. Nos mesmos dados (n = 5): Σx = 35 e Σx² = 9 + 25 + 49 + 81 + 121 = 285, logo SQ = 285 − 35²/5 = 285 − 245 = 40, o mesmo resultado.\n\n## Efeito de transformações\n\nSe \$y = a x + b\$: a média vira \$a\\bar{x} + b\$; o desvio padrão vira \$|a|\\,s\$ (somar constante não altera a dispersão); a variância vira \$a^{2} s^{2}\$.\n\n## Erros comuns\n\n1. Dividir por n quando os dados são amostra (ou o contrário).\n2. Confundir variância (unidade ao quadrado) com desvio padrão.\n3. Somar uma constante e achar que o desvio padrão muda.\n4. Esquecer de elevar ao quadrado e obter soma de desvios igual a zero.\n\n## Dica de prova\n\nLeia se o enunciado diz \'população\' ou \'amostra\' e se pede variância ou desvio padrão. Verifique a unidade da resposta.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'OpenStax — Introductory Statistics 2e, seção 2.7 Measures of the Spread of the Data',
        'citation':
            'Illowsky, B.; Dean, S. Introductory Statistics 2e. OpenStax, 2023 (2e), seção 2.7. Licença CC BY-NC-SA 4.0 (não CC BY).',
        'url':
            'https://openstax.org/books/introductory-statistics-2e/pages/2-7-measures-of-the-spread-of-the-data',
      },
      <String, Object?>{
        'source':
            'INEP — Matriz de Referência do ENEM (documento oficial, 2012), Objetos de conhecimento associados às Matrizes de Referência',
        'citation':
            'INEP. Matriz de Referência ENEM. Brasília: MEC/INEP, 2012. Matemática: \'Conhecimentos de estatística e probabilidade: ... desvios e variância\'; H27 (medidas de dispersão).',
        'url':
            'https://download.inep.gov.br/educacao_basica/enem/downloads/2012/matriz_referencia_enem.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'estatistica-media-mediana-e-moda-medidas-de-tendencia-central',
    'next_slug': 'estatistica-probabilidade-condicional-e-teorema-de-bayes',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-estat_econ-teo-02',
    'slug': 'estatistica-probabilidade-condicional-e-teorema-de-bayes',
    'title': 'Probabilidade condicional e teorema de Bayes',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '018c0998-41ed-04ae-d617-ee91ad64ab2a',
    'node_title': 'Probabilidade condicional e Bayes',
    'subject': 'estatistica',
    'order_index': 2,
    'body_md':
        '## Ideia central\n\nA **probabilidade condicional** P(A | B) é a chance de A ocorrer sabendo que B já ocorreu. A informação de B **reduz o espaço amostral** ao próprio B.\n\n## Fórmula\n\n\$P(A \\mid B) = P(A \\cap B) / P(B)\$, com P(B) > 0.\n\nEm tabelas de contingência, basta contar: casos de A e B dividido pelos casos de B.\n\n## Probabilidade total e Bayes\n\nSe os eventos \$B_{1}, B_{2}, \\ldots\$ formam uma **partição** do espaço amostral (são mutuamente exclusivos, cobrem todo o espaço e têm probabilidade positiva), então \$P(A) = \\sum P(B_{i}) \\cdot P(A \\mid B_{i})\$. O **teorema de Bayes** inverte a condição:\n\n\$\$P(B_{i} \\mid A) = P(B_{i}) \\cdot P(A \\mid B_{i}) / P(A)\$\$\n\n## Exemplo resolvido\n\nUma doença atinge 2% da população; o exame dá positivo em 90% dos doentes e em 10% dos saudáveis.\n\n- Doente e positivo: 0,02 × 0,90 = 0,018.\n- Saudável e positivo: 0,98 × 0,10 = 0,098.\n- P(doente | positivo) = 0,018 / 0,116 ≈ 15,5%.\n\nMesmo com exame "bom", o resultado positivo isoladamente pode indicar baixa chance de doença se a doença for rara.\n\n## Independência\n\nA e B são independentes quando P(A | B) = P(A), ou seja, P(A ∩ B) = P(A)·P(B).\n\n## Erros comuns\n\n1. Trocar P(A | B) por P(B | A).\n2. Esquecer de dividir pelo total (probabilidade conjunta não é condicional).\n3. Ignorar a probabilidade inicial (prevalência) ao interpretar um teste.\n4. Supor independência sem que o enunciado a garanta.\n\n## Dica de prova\n\nMonte uma tabela ou árvore de probabilidades; identifique o que é "dado" (depois da barra) e use-o como denominador.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'OpenStax — Introductory Statistics 2e, seções 3.4 Contingency Tables e 3.5 Tree and Venn Diagrams',
        'citation':
            'Illowsky, B.; Dean, S. Introductory Statistics 2e. OpenStax, 2023, seções 3.4 e 3.5. Licença CC BY-NC-SA 4.0.',
        'url':
            'https://openstax.org/books/introductory-statistics-2e/pages/3-5-tree-and-venn-diagrams',
      },
      <String, Object?>{
        'source':
            'INEP — Matriz de Referência do ENEM (documento oficial, 2012), Objetos de conhecimento associados às Matrizes de Referência',
        'citation':
            'INEP. Matriz de Referência ENEM. Brasília: MEC/INEP, 2012. Matemática: \'noções de probabilidade\'; H28-H30 (estatística e probabilidade).',
        'url':
            'https://download.inep.gov.br/educacao_basica/enem/downloads/2012/matriz_referencia_enem.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'estatistica-variancia-e-desvio-padrao-medindo-o-quanto-os-dados-se-espalham',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-T-filosofia-compl-02',
    'slug':
        'filosofia-nietzsche-apolineo-dionisiaco-e-transvaloracao-dos-valores',
    'title': 'Nietzsche: apolíneo, dionisíaco e transvaloração dos valores',
    'kind': 'exemplo_resolvido',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'dd3a9919-5d53-5c89-a0a0-e96d66435b09',
    'node_title': 'Nietzsche',
    'subject': 'filosofia',
    'order_index': 0,
    'body_md':
        '## Fundamentos\n\n- Friedrich Nietzsche (1844-1900). Em *O nascimento da tragédia*, descreve duas forças da arte grega: o **apolíneo** (ordem, forma, medida, clareza) e o **dionisíaco** (embriaguez, instinto, desmesura, êxtase). A tragédia grega nasce da união de ambos.\n- Em *Genealogia da moral*, distingue **moral dos senhores** (afirmação da vida) e **moral dos escravos** (ressentimento); critica a moral cristã como negação da vida.\n- **Transvaloração dos valores**: reavaliar os valores tradicionais a partir da afirmação da vida. **Vontade de potência**: impulso de crescimento e superação.\n- **Além-do-homem** (*Übermensch*, em *Assim falou Zaratustra*): figura criadora de valores, que supera o niilismo; não é ideal biológico ou racial.\n- \'Deus está morto\' (em *A gaia ciência*): diagnóstico de que a crença cristã perdeu a força de fundamento cultural, não comemoração simples.\n\n## Exemplo resolvido 1\n\nUma pessoa vive segundo regras recebidas sem questioná-las. O que Nietzsche diria?\n**Resolução:** estaria presa a valores herdados; ele propõe examinar a origem (genealogia) e criar valores próprios, afirmando a vida.\n\n## Exemplo resolvido 2\n\nQual o sentido de \'Deus está morto\'?\n**Resolução:** a perda de credibilidade dos fundamentos metafísicos e religiosos da cultura ocidental, o que exige criar novos sentidos (niilismo a superar).\n\n## Erros comuns\n\n1. Ler \'Deus está morto\' como mera afirmação ateísta ou festiva.\n2. Confundir \'além-do-homem\' (*Übermensch*) com superioridade biológica ou racial: é o criador de valores.\n\n## Estratégia\n\nPalavras-chave: genealogia, ressentimento, afirmação da vida, vontade de potência.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Nietzsche, O nascimento da tragédia (1872); Genealogia da moral (1887); A gaia ciência (1882); Assim falou Zaratustra (1883-85)',
        'citation': 'Obras primarias dos conceitos tratados.',
      },
      <String, Object?>{
        'source':
            'Stanford Encyclopedia of Philosophy - Nietzsche\'s Aesthetics',
        'citation':
            'Distincao apolineo/dionisiaco em O nascimento da tragedia (sec. 2.2).',
        'url': 'https://plato.stanford.edu/entries/nietzsche-aesthetics/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug':
        'filosofia-teoria-do-conhecimento-o-que-e-saber-e-de-onde-vem-o-saber',
    'question_count': 12,
    'is_read': true,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-exatas_hum_ex-teo-03',
    'slug':
        'filosofia-teoria-do-conhecimento-o-que-e-saber-e-de-onde-vem-o-saber',
    'title': 'Teoria do conhecimento: o que é saber e de onde vem o saber',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '03fd0820-41a9-5f12-ae35-299579f84f9a',
    'node_title': 'Teoria do conhecimento',
    'subject': 'filosofia',
    'order_index': 1,
    'body_md':
        '## Ideia central\n\nA **teoria do conhecimento** (ou epistemologia) investiga **o que é conhecer**, **quais são as fontes** do conhecimento e **até onde ele alcança**.\n\n## A definição tradicional\n\nDesde Platão, conhecimento costuma ser definido como **crença verdadeira justificada**: para saber que p, é preciso (1) acreditar em p, (2) p ser verdadeira e (3) ter boas razões para acreditar. Casos como o de **Gettier** mostram que as três condições podem estar presentes e a verdade ser obra do acaso, o que levou a discutir se é preciso uma quarta condição.\n\n## Fontes do conhecimento\n\n- **Racionalismo** (Descartes, Spinoza, Leibniz): a razão é a fonte principal; há ideias inatas e verdades alcançadas por dedução, como as da matemática.\n- **Empirismo** (Locke, Berkeley, Hume): todo conhecimento nasce da experiência; a mente ao nascer é como uma folha em branco, e as ideias vêm dos sentidos e da reflexão.\n- **Kant** propõe uma síntese: sem experiência, os conceitos são vazios; sem conceitos do entendimento, as intuições são cegas. Conhecemos os **fenômenos** (como as coisas nos aparecem), não a **coisa em si**.\n\n## Ceticismo\n\nO **ceticismo** duvida da possibilidade de conhecimento seguro. O cético antigo (Pirro) recomenda **suspender o juízo**. A **dúvida metódica** de Descartes é diferente: duvida-se de tudo para encontrar uma certeza indubitável, o *cogito* (penso, logo existo).\n\n## Exemplo\n\nAo dizer que o Sol nascerá amanhã porque sempre nasceu, apoia-se na experiência. Hume observa que a experiência passada não garante logicamente o futuro (problema da indução), o que ilustra um limite do empirismo.\n\n## Erros comuns\n\n- Tratar **dúvida metódica** (instrumento para chegar à certeza) como se fosse **ceticismo** (conclusão de que nada se sabe).\n- Dizer que Kant é puramente racionalista ou puramente empirista: ele combina razão e experiência.\n- Confundir **crença** com **conhecimento**: acreditar não basta; é preciso verdade e justificação.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Stanford Encyclopedia of Philosophy — The Analysis of Knowledge',
        'citation':
            'Crenca verdadeira justificada e problema de Gettier (1963).',
        'url': 'https://plato.stanford.edu/entries/knowledge-analysis/',
      },
      <String, Object?>{
        'source': 'Stanford Encyclopedia of Philosophy — Epistemology',
        'citation': 'Racionalismo, empirismo, ceticismo.',
        'url': 'https://plato.stanford.edu/entries/epistemology/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'filosofia-nietzsche-apolineo-dionisiaco-e-transvaloracao-dos-valores',
    'next_slug': 'filosofia-contratualismo-hobbes-locke-e-rousseau',
    'question_count': 12,
    'is_read': false,
    'is_favorite': true,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-filosofia-teoria-T03',
    'slug': 'filosofia-contratualismo-hobbes-locke-e-rousseau',
    'title': 'Contratualismo: Hobbes, Locke e Rousseau',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 1,
    'catalog_node_id': '140f3cc9-4b63-51f6-8116-fc2d90926190',
    'node_title': 'Contratualistas',
    'subject': 'filosofia',
    'order_index': 2,
    'body_md':
        '## Ideia central\n\nContratualistas explicam a origem legítima do Estado e da sociedade política por um pacto (contrato) entre indivíduos, partindo de uma hipótese: o estado de natureza, situação anterior à sociedade civil. É um recurso teórico para justificar o poder, não um relato histórico.\n\n## Comparações\n\n| Autor | Estado de natureza | Finalidade do pacto | Resultado político |\n|---|---|---|---|\n| Thomas Hobbes (Leviatã, 1651) | "guerra de todos contra todos"; vida insegura | sair do medo da morte violenta e garantir a paz | soberano com poder forte e indivisível (absolutismo) |\n| John Locke (Segundo tratado sobre o governo civil, 1689) | liberdade com lei natural, mas sem juiz imparcial | proteger vida, liberdade e propriedade | governo limitado, com consentimento; direito de resistir à tirania |\n| Jean-Jacques Rousseau (Do contrato social, 1762) | o ser humano é bom por natureza, corrompido pela desigualdade social | criar a vontade geral e a liberdade civil | soberania popular |\n\n## Pontos de atenção\n\n- Hobbes: o pacto é de submissão ao soberano para garantir a segurança.\n- Locke: governo existe para proteger direitos naturais; se os viola, pode ser contestado.\n- Rousseau: o povo é soberano e a lei expressa a vontade geral.\n- Não confundir "estado de natureza" com época histórica real.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Hobbes, Leviatã (1651); Locke, Segundo tratado sobre o governo civil (1689); Rousseau, Do contrato social (1762)',
        'citation': 'Obras primarias.',
      },
      <String, Object?>{
        'source':
            'Stanford Encyclopedia of Philosophy - Hobbes\'s Moral and Political Philosophy; Locke\'s Political Philosophy; Jean Jacques Rousseau',
        'citation':
            'Estado de natureza, consentimento e vontade geral nos tres contratualistas classicos.',
        'url':
            'https://plato.stanford.edu/entries/hobbes-moral/ ; https://plato.stanford.edu/entries/locke-political/ ; https://plato.stanford.edu/entries/rousseau/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'filosofia-teoria-do-conhecimento-o-que-e-saber-e-de-onde-vem-o-saber',
    'next_slug':
        'filosofia-existencialismo-liberdade-angustia-e-responsabilidade',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-T-filosofia-compl-04',
    'slug': 'filosofia-existencialismo-liberdade-angustia-e-responsabilidade',
    'title': 'Existencialismo: liberdade, angústia e responsabilidade',
    'kind': 'resumo',
    'level': 'intermediario',
    'read_minutes': 1,
    'catalog_node_id': 'a07e6784-aeb7-594e-81e8-53b90dbe31f1',
    'node_title': 'Existencialismo',
    'subject': 'filosofia',
    'order_index': 3,
    'body_md':
        '## Ideia central\n\nCorrente filosófica e literária do século XX (com precursores como Kierkegaard, no século XIX) centrada na **existência concreta** do indivíduo. Para Sartre (versão ateia), \'a existência precede a essência\': o ser humano não tem natureza prévia, define-se por suas escolhas.\n\n## Conceitos\n\n- **Liberdade radical**: estamos \'condenados a ser livres\'; não há desculpa externa para as escolhas.\n- **Responsabilidade**: ao escolher, escolhemos também uma imagem de humanidade.\n- **Angústia**: consciência do peso da liberdade.\n- **Má-fé**: negar a própria liberdade, fingindo ser determinado por papéis ou circunstâncias.\n- Simone de Beauvoir, em *O segundo sexo*: \'ninguém nasce mulher, torna-se mulher\'; analisa a condição feminina como construída socialmente.\n\n## Observação\n\nO existencialismo tem vertentes distintas (por exemplo, Kierkegaard, precursor, é cristão; Sartre é ateu).\n\n## Erros comuns\n\nLiberdade em Sartre não é \'fazer o que quiser sem consequências\': implica responsabilidade e compromisso.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Sartre, O existencialismo é um humanismo (1946); O ser e o nada (1943); Beauvoir, O segundo sexo (1949)',
        'citation': 'Obras primarias.',
      },
      <String, Object?>{
        'source': 'Stanford Encyclopedia of Philosophy — Existentialism',
        'citation': 'Visao geral academica.',
        'url': 'https://plato.stanford.edu/entries/existentialism/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': 'filosofia-contratualismo-hobbes-locke-e-rousseau',
    'next_slug':
        'filosofia-platao-mundo-sensivel-mundo-inteligivel-e-a-alegoria-da-caverna',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{
      'en': <String, Object?>{
        'title': 'Existentialism: freedom, anguish and responsibility',
        'body_md':
            '## Core idea\n\nA 20th-century current centered on the **concrete existence** of the individual. For Sartre (the atheist version), \'existence precedes essence\': human beings have no prior nature and define themselves through their choices.\n\n## Concepts\n\n- **Radical freedom**: we are \'condemned to be free\'; there is no external excuse for our choices.\n- **Responsibility**: when choosing, we also choose an image of humanity.\n- **Anguish**: awareness of the weight of freedom.\n- **Bad faith**: denying one\'s own freedom, pretending to be determined by roles or circumstances.\n- Simone de Beauvoir, in *The Second Sex*: \'one is not born, but rather becomes, a woman\'; she analyzes the female condition as socially constructed.\n\n## Note\n\nExistentialism has distinct strands (for example, Kierkegaard is Christian; Sartre is atheist).\n\n## Common mistakes\n\nFreedom in Sartre is not \'doing whatever you want without consequences\': it implies responsibility and commitment.\n',
      },
      'es': <String, Object?>{
        'title': 'Existencialismo: libertad, angustia y responsabilidad',
        'body_md':
            '## Idea central\n\nCorriente del siglo XX centrada en la **existencia concreta** del individuo. Para Sartre (versión atea), \'la existencia precede a la esencia\': el ser humano no tiene una naturaleza previa y se define por sus elecciones.\n\n## Conceptos\n\n- **Libertad radical**: estamos \'condenados a ser libres\'; no hay excusa externa para nuestras elecciones.\n- **Responsabilidad**: al elegir, elegimos también una imagen de la humanidad.\n- **Angustia**: conciencia del peso de la libertad.\n- **Mala fe**: negar la propia libertad, fingiendo estar determinado por roles o circunstancias.\n- Simone de Beauvoir, en *El segundo sexo*: \'no se nace mujer, se llega a serlo\'; analiza la condición femenina como construida socialmente.\n\n## Observación\n\nEl existencialismo tiene vertientes distintas (por ejemplo, Kierkegaard es cristiano; Sartre es ateo).\n\n## Errores comunes\n\nLa libertad en Sartre no es \'hacer lo que uno quiera sin consecuencias\': implica responsabilidad y compromiso.\n',
      },
    },
  },
  <String, Object?>{
    'id': 'L6-0006-filosofia-teoria-T01',
    'slug':
        'filosofia-platao-mundo-sensivel-mundo-inteligivel-e-a-alegoria-da-caverna',
    'title':
        'Platão: mundo sensível, mundo inteligível e a alegoria da caverna',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'e02ad558-a198-5a7b-8d8e-8b565666f666',
    'node_title': 'Platão',
    'subject': 'filosofia',
    'order_index': 4,
    'body_md':
        '## Ideia central\n\nPara Platão (Atenas, c. 428/427–348/347 a.C.), o conhecimento verdadeiro não vem dos sentidos, que apreendem coisas particulares e mutáveis, mas da razão, que alcança realidades estáveis: as Ideias (ou Formas).\n\n## Dois mundos\n\n- **Mundo sensível:** das coisas que mudam, nascem e perecem; só permite opinião (doxa).\n- **Mundo inteligível:** das Ideias, eternas e imutáveis (o Belo, o Justo, o Bem); permite ciência/conhecimento verdadeiro (episteme).\n- As coisas sensíveis "participam" das Ideias e são cópias imperfeitas delas. No topo do mundo inteligível está a Ideia do Bem.\n\n## A alegoria da caverna\n\nNarrada na República (livro VII), descreve prisioneiros acorrentados que só veem sombras projetadas na parede e as tomam pela realidade. Um deles se liberta, sobe, enxerga os objetos e por fim o Sol. Interpretação usual: as sombras são a opinião e as aparências; a saída é a educação filosófica (dialética), que reorienta a alma; o Sol representa a Ideia do Bem. Ao voltar, o filósofo pode ser rejeitado por quem permanece preso às sombras.\n\n## Dica de prova\n\nQuestões pedem relacionar a alegoria à distinção opinião x conhecimento, à crítica das aparências e ao papel da educação. Cuidado: Platão não nega que o mundo sensível exista; ele o considera menos real e menos cognoscível que o inteligível.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'Platão, A República, livro VII (514a-521b)',
        'citation': 'Alegoria da caverna.',
      },
      <String, Object?>{
        'source': 'Stanford Encyclopedia of Philosophy — Plato',
        'citation': 'Teoria das Formas e epistemologia platonica.',
        'url': 'https://plato.stanford.edu/entries/plato/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'filosofia-existencialismo-liberdade-angustia-e-responsabilidade',
    'next_slug': 'filosofia-kant-o-que-e-esclarecimento-e-a-autonomia-da-razao',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-filosofia-teoria-T02',
    'slug': 'filosofia-kant-o-que-e-esclarecimento-e-a-autonomia-da-razao',
    'title': 'Kant: o que é Esclarecimento e a autonomia da razão',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '0b283daf-de23-528e-ae67-779667037a10',
    'node_title': 'Kant e o Iluminismo',
    'subject': 'filosofia',
    'order_index': 5,
    'body_md':
        '## Ideia central\n\nEm "Resposta à pergunta: o que é Esclarecimento?" (1784), Immanuel Kant (1724–1804) define o Esclarecimento (Aufklärung) como a saída do ser humano de sua menoridade, da qual ele próprio é culpado. Menoridade é a incapacidade de servir-se do próprio entendimento sem a direção de outro.\n\n## Lema e condições\n\n- Lema: Sapere aude! — "Ousa saber", tenha coragem de usar teu próprio entendimento.\n- Causas da menoridade: preguiça e covardia, que tornam cômodo deixar que tutores (livros, diretores espirituais, médicos) pensem pela pessoa.\n- Condição do esclarecimento: liberdade para fazer uso público da razão, isto é, expor publicamente, como estudioso, as próprias ideias. Kant distingue esse uso do uso privado, restrito ao exercício de uma função (por exemplo, o oficial deve obedecer na função, mas pode criticar como cidadão letrado).\n\n## Ligação com a ética\n\nA ideia de autonomia (dar a si a própria lei pela razão) reaparece na ética kantiana: o imperativo categórico manda agir segundo máximas que se possam querer como lei universal e tratar a humanidade sempre também como fim, nunca apenas como meio.\n\n## Cuidado\n\nEsclarecimento, para Kant, não é obedecer à autoridade da ciência nem rejeitar toda autoridade, e sim pensar por si mesmo, com liberdade de crítica pública. Kant não diz que sua época já era esclarecida, mas que vivia "em uma época de esclarecimento", em processo.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'Kant, Resposta à pergunta: o que é Esclarecimento? (1784)',
        'citation':
            'Texto primario; lema Sapere aude, menoridade, uso publico e privado da razao.',
      },
      <String, Object?>{
        'source': 'Stanford Encyclopedia of Philosophy — Immanuel Kant',
        'citation': 'Autonomia e imperativo categorico.',
        'url': 'https://plato.stanford.edu/entries/kant/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'filosofia-platao-mundo-sensivel-mundo-inteligivel-e-a-alegoria-da-caverna',
    'next_slug':
        'filosofia-platao-alegoria-da-caverna-e-teoria-das-ideias-passo-a-passo',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-T-filosofia-compl-01',
    'slug':
        'filosofia-platao-alegoria-da-caverna-e-teoria-das-ideias-passo-a-passo',
    'title': 'Platão: alegoria da caverna e teoria das Ideias, passo a passo',
    'kind': 'exemplo_resolvido',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'e02ad558-a198-5a7b-8d8e-8b565666f666',
    'node_title': 'Platão',
    'subject': 'filosofia',
    'order_index': 6,
    'body_md':
        '## Fundamentos\n\n- Platão (c. 428-348 a.C.) distingue o mundo **sensível** (mutável, de aparências) do mundo **inteligível** (Ideias, eternas e imutáveis). O conhecimento verdadeiro (*episteme*) é das Ideias; do sensível só há opinião (*doxa*).\n- Na *República* (livro VII), a **alegoria da caverna**: prisioneiros veem sombras na parede e as tomam por realidade.\n\n## Exemplo resolvido 1\n\nPergunta: o que simbolizam as sombras, a saída da caverna e o Sol?\n\n- **Sombras**: aparências sensíveis e opiniões comuns, tomadas por verdade.\n- **Saída/ascensão**: processo de educação filosófica, de passagem da opinião ao conhecimento.\n- **Sol**: a Ideia do Bem, fonte de inteligibilidade e verdade.\n- Retorno do prisioneiro libertado: o filósofo que volta a educar encontra resistência, o que remete ao destino de Sócrates.\n\n## Exemplo resolvido 2\n\nSituação: alguém diz que \'o belo\' é apenas o que cada um acha belo. Como Platão responderia?\n**Resolução:** diria que as coisas belas particulares participam da Ideia de Belo, que não depende de gosto individual; reduzir o belo à opinião fica no nível da doxa.\n\n## Erros comuns\n\n1. Atribuir a Platão a tese de que o conhecimento vem dos sentidos (isso é empirismo).\n2. Dizer que o mundo sensível \'não existe\': ele existe, mas é cópia imperfeita das Ideias.\n\n## Estratégia\n\nSempre associe: caverna = sensível/opinião; fora da caverna = inteligível/conhecimento.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'Platão, A República, livro VII',
        'citation': 'alegoria da caverna',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'filosofia-kant-o-que-e-esclarecimento-e-a-autonomia-da-razao',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-natureza_ex-teo-02',
    'slug': 'fisica-trabalho-de-uma-forca-e-conservacao-da-energia-mecanica',
    'title': 'Trabalho de uma força e conservação da energia mecânica',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'f394659b-6de0-4d60-a1bf-4935db2b35b5',
    'node_title': 'Trabalho e energia',
    'subject': 'fisica',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nO **trabalho** mede a energia transferida por uma força ao longo de um deslocamento. Para força constante:\n\n\$\$W = F \\cdot d \\cdot \\cos\\theta\$\$\n\nem que \$\\theta\$ é o ângulo entre a força e o deslocamento. Unidade no SI: joule (J). Se a força é perpendicular ao deslocamento (\$\\theta = 90^\\circ\$), o trabalho é nulo; se \$\\theta > 90^\\circ\$ (força "contra" o movimento, como o atrito), o trabalho é negativo.\n\nExemplo: \$F = 10\\ \\mathrm{N}\$, \$d = 5\\ \\mathrm{m}\$, \$\\theta = 60^\\circ\$: \$W = 10 \\cdot 5 \\cdot 0{,}5 = 25\\ \\mathrm{J}\$.\n\n## Energias\n\n- **Cinética**: \$E_{c} = \\dfrac{m v^{2}}{2}\$\n- **Potencial gravitacional** (perto da superfície): \$E_{p} = m g h\$\n- **Potencial elástica**: \$E_{el} = \\dfrac{k x^{2}}{2}\$\n\n**Teorema trabalho-energia**: o trabalho da força resultante é igual à variação da energia cinética, \$W_{res} = \\Delta E_{c}\$.\n\n## Conservação da energia mecânica\n\nSe só forças conservativas (peso, elástica) realizam trabalho (as demais, como a normal numa superfície lisa, são perpendiculares ao deslocamento e não realizam), a energia mecânica \$E_{m} = E_{c} + E_{p}\$ se mantém constante. Sem atrito, um corpo solto do repouso de altura \$h\$ chega à base com \$v = \\sqrt{2 g h}\$, independente da massa.\n\n## Exemplo resolvido\n\nBloco de 2 kg solto do repouso de \$h = 1{,}8\\ \\mathrm{m}\$, sem atrito, \$g = 10\\ \\mathrm{m/s^{2}}\$: \$m g h = \\dfrac{m v^{2}}{2}\$, logo \$v^{2} = 2 \\cdot 10 \\cdot 1{,}8 = 36\$ e \$v = 6\\ \\mathrm{m/s}\$. A massa se cancela.\n\n## Erros comuns\n\n1. Esquecer o cosseno (ou usar seno no lugar).\n2. Dar \$v^{2}\$ como se fosse \$v\$ (faltou a raiz).\n3. Achar que a massa influencia a velocidade na queda sem atrito.\n4. Ignorar a energia dissipada quando há atrito: nesse caso \$E_{m}\$ diminui.\n\n## Dica de prova\n\nAntes de usar equações de movimento, veja se a conservação da energia resolve de uma vez: costuma ser o caminho mais curto.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'INEP — Matriz de Referência do ENEM (documento oficial, 2012), Objetos de conhecimento associados às Matrizes de Referência',
        'citation':
            'INEP. Matriz de Referência ENEM. Brasília: MEC/INEP, 2012. Física: \'Energia, trabalho e potência — conceituação de trabalho, energia e potência; energia potencial e cinética; conservação de energia mecânica e dissipação\'.',
        'url':
            'https://download.inep.gov.br/educacao_basica/enem/downloads/2012/matriz_referencia_enem.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-humanas_ex-teo-01',
    'slug': 'historia-brasil-colonial-acucar-ouro-e-o-pacto-colonial',
    'title': 'Brasil Colonial: açúcar, ouro e o pacto colonial',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 1,
    'catalog_node_id': 'ad10464d-0d11-4255-9fef-d341a0f856d6',
    'node_title': 'Brasil Colonial',
    'subject': 'historia',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nDurante o período colonial (1500-1822), o Brasil foi organizado para fornecer produtos de alto valor à metrópole. A lógica era o **pacto colonial**: a colônia só podia comerciar com Portugal, que revendia à Europa com lucro.\n\n## Ciclos econômicos\n\n- **Pau-brasil** (início do século XVI): extração por escambo com os indígenas.\n- **Açúcar** (séculos XVI-XVII): engenhos no Nordeste, grande propriedade, monocultura e trabalho escravizado.\n- **Ouro** (século XVIII): região das Minas, com cobrança do quinto e da derrama, deslocando o eixo econômico para o Centro-Sul.\n\n## Ocupação e governo\n\nAs capitanias hereditárias transferiram custos a donatários; o governo-geral (1549) centralizou a administração. A pecuária ocupou o sertão e a mineração gerou conflitos, como a Guerra dos Emboabas.\n\n## Erros comuns\n\n- Confundir pacto colonial com livre comércio: a colônia não negociava com outros países.\n- Tratar o trabalho escravizado como exclusivo do açúcar: ele esteve presente também na mineração e em outras atividades.\n- Achar que o ouro acabou com a escravidão: ele a ampliou.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'Boris Fausto, História do Brasil (Edusp)',
        'citation': 'Periodo colonial: acucar, mineracao, administracao.',
      },
      <String, Object?>{
        'source': 'Caio Prado Júnior, Formação do Brasil Contemporâneo (1942)',
        'citation': 'Sentido da colonizacao e pacto colonial.',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-ti_basica-teo-01',
    'slug': 'informatica-planilhas-referencias-e-funcoes-essenciais',
    'title': 'Planilhas: referências e funções essenciais',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'c10973d2-9214-0802-8758-b4ad52a145c6',
    'node_title': 'Planilhas eletrônicas e fórmulas',
    'subject': 'informatica',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nUma planilha eletrônica organiza dados em **células** (coluna + linha, como B2) e permite calcular com **fórmulas**, que sempre começam com o sinal **=**. Quando um valor muda, todas as fórmulas que dependem dele são recalculadas.\n\n## Referências\n\n- **Relativa** (B2): ao copiar a fórmula, a referência acompanha o deslocamento. Copiar =B2*2 uma linha abaixo gera =B3*2.\n- **Absoluta** (\\\$B\\\$2): o cifrão trava coluna e linha; a referência não muda na cópia.\n- **Mista** (\\\$B2 ou B\\\$2): trava só a coluna ou só a linha.\n\nUse a absoluta para um valor fixo (por exemplo, uma taxa guardada em uma célula) usado em muitas linhas.\n\n## Funções mais cobradas\n\n- **SOMA(B2:B5)**: soma o intervalo.\n- **MÉDIA(B2:B5)**: soma dividida pela quantidade de valores. Com 12, 8, 15 e 5, resulta em 10.\n- **MÁXIMO** e **MÍNIMO**: maior e menor valor.\n- **CONT.NÚM**: conta células com números; **CONT.SE** conta as que atendem a um critério.\n- **SE(teste; se verdadeiro; se falso)**: decide entre dois resultados. Exemplo: =SE(A1>=6;"Aprovado";"Reprovado").\n- **SOMASE(intervalo_critério; critério; intervalo_soma)**: soma só as linhas que atendem ao critério.\n\n## Cuidados\n\n- No português do Brasil, os argumentos costumam ser separados por ponto e vírgula.\n- Intervalos usam dois-pontos (A2:A6).\n- Texto em fórmulas vai entre aspas.\n- Em testes, confira se o limite é inclusivo (>=) ou não (>).\n\n## Resumo\n\nEntenda o que a fórmula calcula e o que acontece quando ela é copiada: referência relativa se desloca, absoluta fica fixa. Conhecer a diferença entre SOMA, SOMASE, CONT.SE e SE resolve a maioria das questões.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Microsoft Support (pt-BR). Função SOMASE; lista de funções do Excel',
        'citation':
            'Sintaxe SOMASE(intervalo; critérios; [intervalo_soma]); demais funções na lista alfabética de funções.',
        'url':
            'https://support.microsoft.com/pt-br/Excel/functions/sumif-function',
      },
      <String, Object?>{
        'source':
            'LibreOffice Help (The Document Foundation): Addresses and References, Absolute and Relative',
        'citation': 'Referencias relativas, absolutas e mistas no Calc.',
        'url':
            'https://help.libreoffice.org/latest/en-US/text/scalc/guide/relativ_absolut_ref.html',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-linguagens_ex-teo-02',
    'slug':
        'ingles-tempos-verbais-em-ingles-simple-past-present-perfect-e-past-perfect',
    'title':
        'Tempos verbais em inglês: simple past, present perfect e past perfect',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '3b8260fc-beeb-554b-8d8c-779f743b0be7',
    'node_title': 'Tempos verbais',
    'subject': 'ingles',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nO inglês escolhe o tempo verbal pela **relação do fato com um ponto de referência no tempo**, e não pela tradução literal para o português. Três tempos aparecem muito em prova: **simple past**, **present perfect** e **past perfect**.\n\n## Simple past: fato terminado em momento definido\n\nForma-se com o verbo no passado (*worked*, *went*). É usado com marcadores de tempo concluído: *yesterday, last year, in 2010, two days ago*.\n\n- *"I **visited** my aunt yesterday."*\n\n## Present perfect: fato passado com relação com o presente\n\nForma: **have/has + particípio** (*have worked, has gone*). Usa-se quando:\n\n1. o momento do fato **não é dito**: *"She has traveled to Chile."*\n2. a ação **continua até agora**, com **for** (duração) ou **since** (início): *"I have lived here for ten years / since 2016."*\n3. o resultado importa no presente: *"I have lost my keys."* (e ainda não os encontrei)\n\n**Não se usa** o present perfect com marcadores de passado concluído: *"I have visited yesterday"* é incorreto.\n\n## Past perfect: o passado do passado\n\nForma: **had + particípio**. Mostra que um fato aconteceu **antes** de outro fato (ou momento) no passado.\n\n- *"By the time we arrived, the movie **had** already **started**."* Primeiro o filme começou; depois nós chegamos.\n\n## Como escolher\n\n| Pista | Tempo |\n|---|---|\n| yesterday, ago, last, in + ano | simple past |\n| for, since, already, yet, ever, never (relação com agora) | present perfect |\n| by the time, before, after + fato passado | past perfect |\n\n## Erros comuns\n\n1. Traduzir "tenho morado" ou "já morei" sem observar o marcador de tempo.\n2. Usar **since** com duração (*since five years*) em vez de **for**.\n3. Usar simple past no lugar do past perfect quando a ordem entre dois fatos passados é essencial.\n4. Esquecer a forma irregular do particípio (*gone, seen, written*).\n\n## Dica de prova\n\nSublinhe o marcador de tempo e a ordem dos fatos. Se há dois fatos no passado, pergunte qual veio primeiro: o anterior tende a pedir past perfect.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'BRITISH COUNCIL. LearnEnglish: English grammar reference — Past simple, Present perfect, Past perfect.',
        'citation':
            'Uso de past simple (tempo finalizado), present perfect (ligacao com o presente) e past perfect (anterior a outro passado).',
        'url':
            'https://learnenglish.britishcouncil.org/free-resources/grammar/english-grammar-reference/past-perfect',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-literatura-teoria-T01',
    'slug':
        'literatura-figuras-de-linguagem-sentido-figurado-e-efeitos-de-sentido',
    'title': 'Figuras de linguagem: sentido figurado e efeitos de sentido',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '568bb871-cde8-5186-83b7-c0d7f350c8a0',
    'node_title': 'Figuras de linguagem',
    'subject': 'literatura',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nFiguras de linguagem são recursos que afastam a expressão do uso literal para produzir efeito expressivo. Em prova, o que se cobra é reconhecer a figura **e** explicar o efeito que ela cria no texto.\n\n## Figuras de palavra (alteram o sentido)\n\n- **Comparação:** aproxima dois elementos com conectivo (como, tal qual): "Seus olhos são como o mar."\n- **Metáfora:** aproximação sem conectivo; um termo é tomado pelo outro: "Seus olhos são um mar."\n- **Metonímia:** troca por relação de contiguidade (autor pela obra, parte pelo todo, continente pelo conteúdo): "Li Machado de Assis"; "Bebi dois copos."\n- **Catacrese:** metáfora já desgastada e incorporada ao idioma, por falta de termo próprio: "pé da mesa", "braço da cadeira".\n- **Sinestesia:** mistura de sensações de ordens diferentes: "voz suave e aveludada", "cheiro doce".\n- **Perífrase:** expressão que designa algo por suas características: "a Cidade Maravilhosa" (Rio de Janeiro).\n\n## Figuras de pensamento (alteram a ideia)\n\n- **Antítese:** oposição de ideias: "Era dia e era noite na mesma sala."\n- **Paradoxo:** ideias contraditórias que se fundem num sentido surpreendente: "Amor é fogo que arde sem se ver" (Camões).\n- **Ironia:** dizer o contrário do que se pensa, com intenção crítica.\n- **Hipérbole:** exagero; **eufemismo:** suavização ("ele nos deixou", por "morreu").\n- **Prosopopeia (personificação):** atribuição de ações ou sentimentos humanos a seres não humanos.\n- **Gradação:** sequência de ideias em intensidade crescente ou decrescente.\n\n## Figuras de som e de construção (sintaxe)\n\n- **Aliteração:** repetição de consoantes; **assonância:** repetição de vogais; **onomatopeia:** imitação de som.\n- **Anáfora:** repetição de palavra no início de versos ou frases.\n- **Elipse:** omissão de termo facilmente subentendido; **zeugma:** omissão de termo já enunciado.\n- **Polissíndeto:** repetição de conectivos; **assíndeto:** ausência deles.\n- **Hipérbato (inversão):** alteração da ordem direta dos termos; **pleonasmo:** redundância com valor enfático.\n\n## Como identificar\n\n1. Pergunte se o sentido literal é possível; se não, há figura.\n2. Veja se há conectivo comparativo (comparação) ou não (metáfora).\n3. Diferencie metáfora (semelhança) de metonímia (relação de proximidade).\n4. Responda sempre: que efeito a figura produz (ênfase, crítica, lirismo, humor)?\n\n## Erros comuns\n\n- Antítese opõe termos; paradoxo opõe e ainda cria um sentido novo.\n- Catacrese não é "metáfora criativa": é a que já virou uso comum.\n- Aliteração é repetição de som consonantal, não de letra na escrita.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'INEP — Matriz de Referência do ENEM',
        'citation':
            'Linguagens, Códigos e suas Tecnologias: uso apenas como estrutura de temas; texto autoral.',
        'url':
            'https://download.inep.gov.br/enem/outros_documentos/enem_matriz_de_referencia_v1.pdf',
      },
      <String, Object?>{
        'source':
            'BECHARA, Evanildo. Moderna gramática portuguesa. 40. ed. Rio de Janeiro: Nova Fronteira; Lucerna, 2024.',
        'citation':
            'Gramática normativa de referência (tópicos: estilística/figuras e sintaxe de concordância).',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug':
        'literatura-barroco-contraste-culto-das-formas-e-a-visao-de-mundo-do-seculo-xvii',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-literatura-teoria-T02',
    'slug':
        'literatura-barroco-contraste-culto-das-formas-e-a-visao-de-mundo-do-seculo-xvii',
    'title':
        'Barroco: contraste, culto das formas e a visão de mundo do século XVII',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'acf068eb-2d0b-5e69-ba74-5c88b9811fee',
    'node_title': 'Barroco',
    'subject': 'literatura',
    'order_index': 1,
    'body_md':
        '## Contexto\n\nO Barroco surge na Europa do século XVII, em meio à Contrarreforma e a tensões entre fé e razão, espírito e matéria. No Brasil, o ponto de partida tradicional é a publicação de *Prosopopeia*, de Bento Teixeira (1601), embora esse marco seja discutido pelos estudiosos.\n\n## Traços principais\n\n- **Dualismo e conflito:** tensão entre o divino e o terreno, o pecado e a salvação, o prazer e a culpa, a efemeridade da vida e o desejo de eternidade.\n- **Linguagem rebuscada:** abundância de figuras, em especial antítese, paradoxo, hipérbole, metáfora e hipérbato.\n- **Cultismo (gongorismo):** jogo de palavras, ornamento e sensorialidade, ligado ao espanhol Luis de Góngora.\n- **Conceptismo:** jogo de ideias, raciocínio lógico e argumentação engenhosa, associado a Quevedo e, no Brasil, ao Padre Antônio Vieira.\n- Temas recorrentes: fugacidade do tempo, morte, desengano, carpe diem (aproveitar o momento).\n\n## Autores brasileiros centrais\n\n- **Gregório de Matos (Bahia, século XVII):** conhecido como "Boca do Inferno", escreveu poesia lírica (amorosa), religiosa e satírica (crítica a autoridades, ao clero e à sociedade colonial), com forte dualismo entre pecado e arrependimento.\n- **Padre Antônio Vieira (1608–1697):** autor de sermões, como o *Sermão da Sexagésima* (sobre a arte de pregar) e o *Sermão de Santo Antônio aos Peixes* (crítica, em alegoria, à exploração dos indígenas pelos colonos). Representa o conceptismo.\n\n## Como reconhecer em prova\n\n- Antítese e paradoxo ligados ao conflito entre fé e desejo, ou à brevidade da vida.\n- Vocabulário elevado, inversões sintáticas e construção argumentativa elaborada.\n- Sátira social em linguagem direta indica a vertente satírica de Gregório de Matos.\n\n## Erros comuns\n\n- Cultismo é ornamento verbal; conceptismo é engenho de raciocínio. Ambos podem coexistir num mesmo autor.\n- Barroco não é sinônimo de "exagero decorativo": é uma visão de mundo marcada pelo conflito.\n- Não confundir com o Arcadismo, que o sucede e valoriza simplicidade, razão e natureza.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'INEP — Matriz de Referência do ENEM',
        'citation':
            'Linguagens, Códigos e suas Tecnologias: uso apenas como estrutura de temas; texto autoral.',
        'url':
            'https://download.inep.gov.br/enem/outros_documentos/enem_matriz_de_referencia_v1.pdf',
      },
      <String, Object?>{
        'source':
            'BOSI, Alfredo. História concisa da literatura brasileira. São Paulo: Cultrix.',
        'citation': 'Panorama dos períodos literários brasileiros.',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'literatura-figuras-de-linguagem-sentido-figurado-e-efeitos-de-sentido',
    'next_slug':
        'literatura-semana-de-arte-moderna-de-1922-e-a-primeira-geracao-modernista',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-literatura-teoria-T03',
    'slug':
        'literatura-semana-de-arte-moderna-de-1922-e-a-primeira-geracao-modernista',
    'title': 'Semana de Arte Moderna de 1922 e a primeira geração modernista',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'ad409cff-6ca3-5a64-bef1-d6368c380c57',
    'node_title': 'Semana de 22 e primeira geração',
    'subject': 'literatura',
    'order_index': 2,
    'body_md':
        '## Contexto\n\nA Semana de Arte Moderna ocorreu no Teatro Municipal de São Paulo, em fevereiro de 1922, reunindo escritores, artistas plásticos e músicos. Propunha renovar a arte brasileira, romper com padrões acadêmicos (como o Parnasianismo) e valorizar uma expressão nacional. Não criou o Modernismo do nada: dialogou com as vanguardas europeias (Futurismo, Cubismo, Expressionismo, Dadaísmo, Surrealismo) e com manifestações anteriores, como a exposição de Anita Malfatti (1917).\n\n## Participantes e nomes associados\n\n- Literatura: Mário de Andrade, Oswald de Andrade, Manuel Bandeira, Menotti del Picchia, Ronald de Carvalho.\n- Artes plásticas: Anita Malfatti, Di Cavalcanti, Victor Brecheret.\n- Música: Heitor Villa-Lobos.\n\n## Primeira geração (1922–1930): traços\n\n- **Liberdade formal:** verso livre, ausência de rima obrigatória, quebra da métrica rígida.\n- **Linguagem coloquial:** aproximação com a fala brasileira.\n- **Nacionalismo crítico:** redescoberta do Brasil, do folclore e da cultura popular, com humor, paródia e irreverência.\n- **Poema-piada**, valorizando o cotidiano.\n\n## Obras e manifestos\n\n- Mário de Andrade: *Pauliceia Desvairada* (1922), com o "Prefácio Interessantíssimo"; *Macunaíma* (1928), "herói sem nenhum caráter", rapsódia que mistura lendas indígenas e cultura popular.\n- Oswald de Andrade: *Manifesto da Poesia Pau-Brasil* (1924) e *Manifesto Antropófago* (1928), que propõe "devorar" criticamente a cultura estrangeira e transformá-la em algo próprio.\n- Manuel Bandeira: o poema "Os Sapos", sátira ao Parnasianismo, associado à Semana; *Libertinagem* (1930), com cotidiano, humor e lirismo.\n\n## Como reconhecer em prova\n\n- Verso livre, tom coloquial, humor e paródia de símbolos nacionais indicam a primeira geração.\n- Crítica ao rebuscamento parnasiano e valorização do cotidiano.\n- Antropofagia: assimilar e reinventar influências externas, não rejeitá-las nem copiá-las.\n\n## Erros comuns\n\n- A Semana é o marco simbólico, não o início isolado do Modernismo.\n- A primeira geração (1922–1930) é experimental e polêmica; a segunda (a partir de 1930, com Drummond, Graciliano Ramos, Jorge Amado, Rachel de Queiroz, Cecília Meireles e outros) é mais voltada a temas sociais e existenciais.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'INEP — Matriz de Referência do ENEM',
        'citation':
            'Linguagens, Códigos e suas Tecnologias: uso apenas como estrutura de temas; texto autoral.',
        'url':
            'https://download.inep.gov.br/enem/outros_documentos/enem_matriz_de_referencia_v1.pdf',
      },
      <String, Object?>{
        'source':
            'BOSI, Alfredo. História concisa da literatura brasileira. São Paulo: Cultrix.',
        'citation': 'Panorama dos períodos literários brasileiros.',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'literatura-barroco-contraste-culto-das-formas-e-a-visao-de-mundo-do-seculo-xvii',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-exatas_hum_ex-teo-01',
    'slug': 'matematica-funcao-quadratica-parabola-raizes-e-vertice',
    'title': 'Função quadrática: parábola, raízes e vértice',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'a8a0b1df-a556-4d34-ac80-99f5e750921e',
    'node_title': 'Funções',
    'subject': 'matematica',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nUma **função quadrática** tem a forma \$f(x) = ax^{2} + bx + c\$, com \$a \\neq 0\$. Seu gráfico é uma **parábola**. Se \$a > 0\$, a concavidade é para cima e a função tem **mínimo**; se \$a < 0\$, a concavidade é para baixo e a função tem **máximo**.\n\n## Raízes\n\nAs raízes são os valores de x em que f(x) = 0. Usa-se a fórmula de Bhaskara:\n\n- \$\\Delta = b^{2} - 4ac\$\n- \$x = (-b \\pm \\sqrt{\\Delta }) / (2a)\$\n\nO discriminante diz quantas raízes reais existem: \$\\Delta > 0\$, duas raízes distintas; \$\\Delta = 0\$, uma raiz dupla (a parábola toca o eixo x); \$\\Delta < 0\$, nenhuma raiz real.\n\nRelações entre raízes e coeficientes: **soma = −b/a** e **produto = c/a**.\n\n## Vértice\n\nO vértice é o ponto de máximo ou de mínimo:\n\n- \$x_{v} = -b / (2a)\$\n- \$y_{v} = -\\Delta / (4a)\$\n\nO eixo de simetria da parábola é a reta \$x = x_{v}\$. Esse é o caminho mais rápido em problemas de **otimização** (lucro máximo, altura máxima, área máxima).\n\n## Exemplo resolvido\n\nSeja f(x) = −x² + 6x − 5.\n\n- Δ = 36 − 20 = 16, então as raízes são x = (−6 ± 4)/(−2), isto é, **x = 1 e x = 5**.\n- Vértice: \$x_{v} = -6/(-2) = 3\$ e \$y_{v} = -9 + 18 - 5 = \$ **4** (igual a \$-\\Delta/(4a) = -16/(-4)\$).\n- Como a < 0, o valor máximo da função é **4**, atingido em x = 3 (ponto médio entre as raízes).\n- Conferência: soma das raízes \$1 + 5 = 6 = -b/a\$ e produto \$1 \\cdot 5 = 5 = c/a\$.\n\n## Erros comuns\n\n- Esquecer de dividir por **2a** inteiro (e não só por 2).\n- Usar Δ/(2a) no lugar de \$\\Delta /(4a)\$ para o valor extremo.\n- Confundir o **valor máximo** (\$y_{v}\$) com o **ponto** onde ele ocorre (\$x_{v}\$).\n- Errar o sinal de b ao calcular −b.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'INEP — Matriz de Referência do ENEM (documento oficial, 2012), Objetos de conhecimento associados às Matrizes de Referência',
        'citation':
            'INEP. Matriz de Referência ENEM. Brasília: MEC/INEP, 2012. Matemática: \'Conhecimentos algébricos: gráficos e funções; funções algébricas do 1.º e do 2.º graus\'; H19-H21.',
        'url':
            'https://download.inep.gov.br/educacao_basica/enem/downloads/2012/matriz_referencia_enem.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': 'matematica-probabilidade-condicional-e-teorema-de-bayes',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{
      'en': <String, Object?>{
        'title': 'Quadratic function: parabola, roots and vertex',
        'body_md':
            '## Core idea\n\nA **quadratic function** has the form \$f(x) = ax^{2} + bx + c\$, with \$a \\neq 0\$. Its graph is a **parabola**. If \$a > 0\$ it opens upward and the function has a **minimum**; if \$a < 0\$ it opens downward and the function has a **maximum**.\n\n## Roots\n\nThe roots are the values of x where f(x) = 0. Use the quadratic formula:\n\n- \$\\Delta = b^{2} - 4ac\$\n- \$x = (-b \\pm \\sqrt{\\Delta }) / (2a)\$\n\nThe discriminant tells how many real roots exist: \$\\Delta > 0\$, two distinct roots; \$\\Delta = 0\$, one double root (the parabola touches the x axis); \$\\Delta < 0\$, no real roots.\n\nRelations between roots and coefficients: **sum = -b/a** and **product = c/a**.\n\n## Vertex\n\nThe vertex is the maximum or minimum point:\n\n- \$xv = -b / (2a)\$\n- \$yv = -\\Delta / (4a)\$\n\nThe axis of symmetry is the line x = xv. This is the fastest route in **optimization** problems (maximum profit, maximum height, maximum area).\n\n## Worked example\n\nLet f(x) = -x² + 6x - 5.\n\n- Δ = 36 - 20 = 16, so the roots are x = (-6 ± 4)/(-2), that is, **x = 1 and x = 5**.\n- Vertex: xv = -6/(-2) = 3 and yv = -9 + 18 - 5 = **4**.\n- Since a < 0, the maximum value is **4**, reached at x = 3 (midpoint between the roots).\n\n## Common mistakes\n\n- Dividing by 2 only instead of the whole **2a**.\n- Using Δ/(2a) instead of \$\\Delta /(4a)\$ for the extreme value.\n- Mixing up the **maximum value** (yv) with the **point** where it occurs (xv).\n- Getting the sign of b wrong when computing -b.\n',
      },
      'es': <String, Object?>{
        'title': 'Función cuadrática: parábola, raíces y vértice',
        'body_md':
            '## Idea central\n\nUna **función cuadrática** tiene la forma \$f(x) = ax^{2} + bx + c\$, con \$a \\neq 0\$. Su gráfico es una **parábola**. Si \$a > 0\$ se abre hacia arriba y la función tiene un **mínimo**; si \$a < 0\$ se abre hacia abajo y tiene un **máximo**.\n\n## Raíces\n\nLas raíces son los valores de x en que f(x) = 0. Se usa la fórmula general:\n\n- \$\\Delta = b^{2} - 4ac\$\n- \$x = (-b \\pm \\sqrt{\\Delta }) / (2a)\$\n\nEl discriminante indica cuántas raíces reales existen: \$\\Delta > 0\$, dos raíces distintas; \$\\Delta = 0\$, una raíz doble (la parábola toca el eje x); \$\\Delta < 0\$, ninguna raíz real.\n\nRelaciones entre raíces y coeficientes: **suma = -b/a** y **producto = c/a**.\n\n## Vértice\n\nEl vértice es el punto máximo o mínimo:\n\n- \$xv = -b / (2a)\$\n- \$yv = -\\Delta / (4a)\$\n\nEl eje de simetría es la recta x = xv. Es el camino más rápido en problemas de **optimización** (ganancia máxima, altura máxima, área máxima).\n\n## Ejemplo resuelto\n\nSea f(x) = -x² + 6x - 5.\n\n- Δ = 36 - 20 = 16, así que las raíces son x = (-6 ± 4)/(-2), es decir, **x = 1 y x = 5**.\n- Vértice: xv = -6/(-2) = 3 y yv = -9 + 18 - 5 = **4**.\n- Como a < 0, el valor máximo es **4**, alcanzado en x = 3 (punto medio entre las raíces).\n\n## Errores comunes\n\n- Dividir solo por 2 y no por **2a** completo.\n- Usar Δ/(2a) en lugar de \$\\Delta /(4a)\$ para el valor extremo.\n- Confundir el **valor máximo** (yv) con el **punto** donde ocurre (xv).\n- Equivocarse con el signo de b al calcular -b.\n',
      },
    },
  },
  <String, Object?>{
    'id': 'L2-exatas_hum_ex-teo-02',
    'slug': 'matematica-probabilidade-condicional-e-teorema-de-bayes',
    'title': 'Probabilidade condicional e teorema de Bayes',
    'kind': 'ficha',
    'level': 'avancado',
    'read_minutes': 2,
    'catalog_node_id': '184775e6-5bcb-4648-80d5-e7d97ee02af7',
    'node_title': 'Probabilidade',
    'subject': 'matematica',
    'order_index': 1,
    'body_md':
        '## Ideia central\n\nA **probabilidade condicional** de A dado que B ocorreu é a chance de A olhando só para o universo em que B é verdadeiro:\n\n\$P(A \\mid B) = P(A \\cap B) / P(B)\$, com P(B) > 0.\n\nDois eventos são **independentes** quando saber de um não altera a chance do outro: \$P(A \\cap B) = P(A) \\cdot P(B)\$.\n\n## Probabilidade total\n\nSe os eventos \$B_{1}, B_{2}, \\ldots\$ formam uma partição do espaço amostral (são exclusivos e cobrem tudo), então\n\n\$\$P(A) = P(B_{1}) \\cdot P(A \\mid B_{1}) + P(B_{2}) \\cdot P(A \\mid B_{2}) + \\ldots\$\$\n\n## Teorema de Bayes\n\nEle inverte a condição: conhecendo \$P(A \\mid B_{i})\$, obtém-se \$P(B_{i} \\mid A)\$:\n\n\$\$P(B_{i} \\mid A) = \\frac{P(B_{i}) \\cdot P(A \\mid B_{i})}{P(A)}\$\$\n\n## Exemplo resolvido\n\nUma fábrica tem duas máquinas. A máquina 1 produz 60% das peças, com 2% de defeito. A máquina 2 produz 40%, com 5% de defeito. Uma peça sorteada está defeituosa. Qual a chance de vir da máquina 1?\n\n- P(defeito e M1) = 0,60 · 0,02 = 0,012\n- P(defeito e M2) = 0,40 · 0,05 = 0,020\n- P(defeito) = 0,012 + 0,020 = 0,032\n- P(M1 | defeito) = 0,012 / 0,032 = \$0{,}375 = 3/8\$\n\nApesar de a máquina 1 produzir mais peças, a máquina 2 contribui com mais defeitos, por isso a resposta é menor que 50%.\n\n## Erros comuns\n\n- Confundir **P(A | B)** com **P(B | A)**.\n- Esquecer de dividir pelo total P(A), usando só a probabilidade conjunta.\n- Supor independência sem que o enunciado a garanta.\n- Somar probabilidades de eventos que não são exclusivos.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'INEP — Matriz de Referência do ENEM (documento oficial, 2012), Objetos de conhecimento associados às Matrizes de Referência',
        'citation':
            'INEP. Matriz de Referência ENEM. Brasília: MEC/INEP, 2012. Matemática: \'noções de probabilidade\'; H28-H30.',
        'url':
            'https://download.inep.gov.br/educacao_basica/enem/downloads/2012/matriz_referencia_enem.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': 'matematica-funcao-quadratica-parabola-raizes-e-vertice',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L1-teo-001',
    'slug': 'matematica-financeira-juros-compostos-o-juro-que-rende-juro',
    'title': 'Juros compostos: o juro que rende juro',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '22a3c3fe-5f54-cae6-99c7-671fb97c9414',
    'node_title': 'Juros compostos',
    'subject': 'matematica_financeira',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nNos **juros compostos**, o juro de cada período é calculado sobre o saldo do período anterior, e não só sobre o capital inicial. Por isso o valor cresce de forma exponencial.\n\n## Fórmula\n\n\$\$M = C \\cdot (1 + i)^{n}\$\$\n\n- **M**: montante (valor final);\n- **C**: capital (valor inicial);\n- **i**: taxa por período, em forma decimal (10% = 0,10);\n- **n**: número de períodos.\n\nO juro total é \$J = M - C\$.\n\n## Exemplo resolvido\n\nUm capital de R\\\$ 1.000,00 é aplicado a 10% ao mês por 3 meses, a juros compostos.\n\n- Mês 1: 1.000 × 1,10 = 1.100\n- Mês 2: 1.100 × 1,10 = 1.210\n- Mês 3: 1.210 × 1,10 = 1.331\n\nPela fórmula: 1.000 × 1,10³ = 1.331. Os juros foram R\\\$ 331,00. Em juros simples (10% sobre 1.000 em cada mês), seriam R\\\$ 300,00 e o montante, R\\\$ 1.300,00. A diferença de R\\\$ 31,00 é o "juro sobre juros".\n\n## Taxa e prazo precisam estar na mesma unidade\n\nSe a taxa é mensal, **n** deve ser em meses. Se o enunciado dá taxa anual e prazo em meses, converta antes. Taxas compostas **não** se convertem dividindo ou multiplicando: 10% ao mês **não** equivale a 120% ao ano. A taxa anual equivalente é \$(1{,}10)^{12} - 1\$, aproximadamente 213,8%.\n\n## Taxa equivalente\n\nPara trocar de período, eleve o fator: \$(1 + i_{anual}) = (1 + i_{mensal})^{12}\$. Exemplo: 2% ao mês equivale a \$1{,}02^{12} - 1 \\approx 26{,}8\\%\$ ao ano.\n\n## Erros comuns\n\n1. Usar a taxa em porcentagem na fórmula (colocar 10 em vez de 0,10).\n2. Misturar unidades de taxa e de tempo.\n3. Somar taxas de períodos diferentes (dois reajustes de 10% dão 21%, não 20%).\n4. Confundir montante com juros: a fórmula entrega M; os juros são M − C.\n5. Aplicar juros simples por hábito quando o enunciado diz "compostos" ou "capitalização".\n\n## Dica de prova\n\nQuando o prazo é curto (um período), juros simples e compostos coincidem. Para n maior que 1 e taxa positiva, os compostos rendem mais. Use essa lógica para eliminar alternativas.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'ENAP — Matemática Financeira, Unidade 1: Taxas de Juros (Programa Avaliação Socioeconômica de Projetos)',
        'citation':
            'Cavalcanti, A. P. (conteudista, 2013). Matemática Financeira. Brasília: Enap, 2015, Unidade 1 — Taxas de Juros.',
        'url':
            'https://repositorio.enap.gov.br/bitstream/1/2704/1/Unidade%201%20-%20Taxa%20de%20Juros.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': 'matematica-financeira-taxas-equivalentes-nominais-e-reais',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-exatas_concurso-teo-03',
    'slug': 'matematica-financeira-taxas-equivalentes-nominais-e-reais',
    'title': 'Taxas equivalentes, nominais, efetivas e reais',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'e627e51b-81f3-d81a-e301-edef66c414a6',
    'node_title': 'Taxas equivalentes, nominais e efetivas',
    'subject': 'matematica_financeira',
    'order_index': 1,
    'body_md':
        '## Ideia central\n\nEm juros compostos, taxas de períodos diferentes são **equivalentes** quando, aplicadas ao mesmo capital pelo mesmo prazo total, produzem o mesmo montante. A conversão se faz pelos **fatores** \$(1 + i)\$, nunca somando ou multiplicando as taxas.\n\n## Fórmulas\n\n- **Equivalência**: \$(1 + i_{maior}) = (1 + i_{menor})^{k}\$, em que \$k\$ é o número de períodos menores dentro do maior. Exemplo: de mensal para anual, \$1 + i_{a} = (1 + i_{m})^{12}\$.\n- **Taxa nominal**: é declarada para um período e capitalizada em período menor, usando a taxa **proporcional**. 24% ao ano com capitalização mensal significa 2% ao mês.\n- **Taxa efetiva**: a que realmente age no período. No exemplo, \$1{,}02^{12} - 1 \\approx 26{,}82\\%\$ ao ano.\n- **Taxa real**: \$(1 + i_{real}) = \\dfrac{1 + i_{nominal}}{1 + i_{inflação}}\$.\n\n## Exemplo resolvido\n\n5% ao trimestre equivale a \$(1{,}05)^{4} - 1 \\approx 21{,}55\\%\$ ao ano. Dizer "20% ao ano" seria multiplicar 5 por 4, o que só vale em juros simples.\n\nTaxa real: rendimento nominal de 12% ao ano com inflação de 5% ao ano. \$1{,}12 / 1{,}05 \\approx 1{,}0667\$, logo a taxa real é cerca de **6,67% ao ano** (e não 12% − 5% = 7%).\n\n## Erros comuns\n\n1. Converter taxas compostas por multiplicação ou divisão simples.\n2. Tomar o fator (1,2155) como se fosse a taxa, esquecendo de subtrair 1.\n3. Calcular a taxa real subtraindo a inflação da taxa nominal, em vez de dividir os fatores.\n4. Tratar a taxa nominal como efetiva.\n\n## Dica de prova\n\nEscreva sempre o **fator** primeiro \$(1 + i)\$, converta o período com a potência e só no fim volte à porcentagem. Confira se o prazo e a taxa estão na mesma unidade antes de usar qualquer fórmula.\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'ENAP — Matemática Financeira, Unidade 1: Taxas de Juros',
        'citation':
            'Cavalcanti, A. P. (conteudista, 2013). Matemática Financeira. Brasília: Enap, 2015, Unidade 1 — Taxas de Juros.',
        'url':
            'https://repositorio.enap.gov.br/bitstream/1/2704/1/Unidade%201%20-%20Taxa%20de%20Juros.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'matematica-financeira-juros-compostos-o-juro-que-rende-juro',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-linguagens_ex-teo-01',
    'slug': 'portugues-concordancia-verbal-o-verbo-acompanha-o-sujeito',
    'title': 'Concordância verbal: o verbo acompanha o sujeito',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': 'bab8c7fa-d87c-40af-9233-15430973131c',
    'node_title': 'Concordância verbal',
    'subject': 'portugues',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nNa **concordância verbal**, o verbo se ajusta ao **sujeito** em número (singular ou plural) e em pessoa. O primeiro passo é sempre encontrar o sujeito, que nem sempre está colado ao verbo nem vem antes dele.\n\n## Regra geral\n\n- Sujeito simples: o verbo concorda com o núcleo. *"Os resultados da pesquisa **surpreenderam** os alunos."* O núcleo é "resultados", e não "pesquisa".\n- Sujeito composto antes do verbo: plural. *"Ana e Bia **chegaram**."*\n- Sujeito posposto: o verbo ainda concorda com ele. *"Chegaram os convidados."*\n\n## Verbos impessoais (não têm sujeito: ficam no singular)\n\n- **Haver** no sentido de existir ou de tempo decorrido: *"**Houve** muitos candidatos."* / *"**Há** dois anos que moro aqui."*\n- **Fazer** indicando tempo decorrido ou fenômeno da natureza: *"**Faz** dois anos que a loja mudou."*\n- O verbo auxiliar de um verbo impessoal também fica no singular: *"**Deve haver** soluções."*\n\n## Voz passiva sintética e sujeito indeterminado\n\n- Com verbo transitivo direto + **se** (partícula apassivadora), o verbo concorda com o sujeito paciente: *"Vendem-se casas."*\n- Com verbo intransitivo, transitivo indireto ou de ligação + **se** (índice de indeterminação do sujeito), o verbo fica no singular: *"Precisa-se de motoristas."*\n\n## Casos frequentes\n\n1. **Coletivo**: *"A multidão gritou."* (singular).\n2. **Porcentagem**: concorda com o número ou com o especificador: *"20% dos eleitores votaram em branco."*\n3. **Mais de um**: singular (*"Mais de um aluno faltou."*), salvo reciprocidade (*"Mais de um se ajudaram."*).\n\n## Erros comuns\n\n- Concordar com o termo mais próximo do verbo e não com o núcleo do sujeito.\n- Flexionar **haver** impessoal: *"Houveram problemas"* é incorreto.\n- Flexionar **fazer** de tempo: *"Fazem anos"* é incorreto.\n- Esquecer que **se** pode ser apassivador (verbo no plural, se o sujeito for plural) ou indeterminador (verbo no singular).\n\n## Dica de prova\n\nIsole o verbo, pergunte "quem pratica ou sofre a ação?" e só depois decida singular ou plural. Desconfie de verbo impessoal (haver, fazer de tempo) e do pronome **se**.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'BECHARA, Evanildo. Moderna gramática portuguesa. 40. ed. Rio de Janeiro: Nova Fronteira; Lucerna, 2024.',
        'citation': 'Concordância verbal (sintaxe de concordância).',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-natureza_ex-teo-03',
    'slug': 'quimica-estequiometria-mol-proporcao-rendimento-e-limitante',
    'title': 'Estequiometria: mol, proporção, rendimento e limitante',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '1694b662-d892-4687-8727-9f74c2715b11',
    'node_title': 'Estequiometria',
    'subject': 'quimica',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nA equação balanceada fornece a **proporção em mols** entre reagentes e produtos. O mol é a ponte entre massa e quantidade de partículas: \$n = \\dfrac{m}{M}\$ (M é a massa molar em g/mol).\n\n## Roteiro de resolução\n\n1. Escreva e **balanceie** a equação.\n2. Converta a massa dada em mols (\$n = m / M\$).\n3. Use a **proporção dos coeficientes** para achar os mols do que se pede.\n4. Converta para massa (\$m = n \\cdot M\$) ou volume.\n\n## Exemplo resolvido\n\n\$2\\,\\mathrm{H_2} + \\mathrm{O_2} \\rightarrow 2\\,\\mathrm{H_2O}\$. De 4 g de \$\\mathrm{H_2}\$ (\$M = 2\$ g/mol): \$n = 2\$ mol. Proporção 2:2, então 2 mol de \$\\mathrm{H_2O}\$, ou \$2 \\cdot 18 = \$ **36 g**.\n\n## Rendimento\n\nO **rendimento** compara o real com o teórico: rendimento = massa obtida / massa teórica. Se a massa teórica de um produto é 112 g e o rendimento é 80%, obtêm-se \$0{,}8 \\cdot 112 = \$ **89,6 g**. O valor real é sempre menor ou igual ao teórico. Para saber quanto reagente é necessário para obter certa massa real, o raciocínio se inverte: calcula-se a massa teórica correspondente (real dividida pelo rendimento).\n\n## Reagente limitante\n\nÉ o reagente que acaba primeiro e determina a quantidade de produto. Para achá-lo, divida os mols de cada reagente pelo seu coeficiente: o menor quociente indica o limitante. O outro está em excesso.\n\nExemplo: 3 mol de \$\\mathrm{H_2}\$ e 1 mol de \$\\mathrm{O_2}\$. Quocientes: \$3/2 = 1{,}5\$ e \$1/1 = 1\$. O \$\\mathrm{O_2}\$ é o limitante e formam-se 2 mol de \$\\mathrm{H_2O}\$ (sobram 1 mol de \$\\mathrm{H_2}\$).\n\n## Erros comuns\n\n1. Usar a equação sem balancear.\n2. Comparar massas diretamente, em vez de mols.\n3. Aplicar o rendimento no sentido errado (multiplicar a massa teórica para obter a real; dividir a real para obter a teórica).\n4. Calcular produto a partir do reagente em excesso.\n\n## Dica de prova\n\nMonte uma tabela com coeficiente, massa molar e dado do problema; o cálculo vira regra de três entre mols.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'INEP — Matriz de Referência do ENEM (documento oficial, 2012), Objetos de conhecimento associados às Matrizes de Referência',
        'citation':
            'INEP. Matriz de Referência ENEM. Brasília: MEC/INEP, 2012. Química: \'Representação das transformações químicas — aspectos quantitativos, grandezas químicas: massa, volume, mol, massa molar, constante de Avogadro. Cálculos estequiométricos\'; H25 (rendimentos).',
        'url':
            'https://download.inep.gov.br/educacao_basica/enem/downloads/2012/matriz_referencia_enem.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-exatas_concurso-teo-01',
    'slug': 'raciocinio-logico-tabelas-verdade-e-equivalencias-logicas',
    'title': 'Tabelas-verdade e equivalências lógicas',
    'kind': 'ficha',
    'level': 'fundamental',
    'read_minutes': 2,
    'catalog_node_id': '62b3725b-9911-11b5-8865-7b740b17199d',
    'node_title': 'Tabelas-verdade e equivalências',
    'subject': 'raciocinio_logico',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nUma **tabela-verdade** lista todas as combinações de valores V/F das proposições simples e mostra o valor da proposição composta em cada uma. Com **n** proposições simples há \$2^{n}\$ linhas.\n\n## Conectivos\n\n| Conectivo | Símbolo | É falso exatamente quando |\n|---|---|---|\n| Negação | ¬p | p é verdadeira |\n| Conjunção ("e") | p ∧ q | pelo menos uma é falsa (verdadeira só se as duas forem V) |\n| Disjunção inclusiva ("ou") | p ∨ q | as duas são falsas |\n| Condicional ("se p, então q") | p → q | p é V e q é F |\n| Bicondicional ("p se e somente se q") | p ↔ q | p e q têm valores diferentes |\n\n## Equivalências essenciais\n\n- **Condicional**: p → q ≡ ¬p ∨ q ≡ ¬q → ¬p (contrapositiva).\n- **De Morgan**: ¬(p ∧ q) ≡ ¬p ∨ ¬q e ¬(p ∨ q) ≡ ¬p ∧ ¬q.\n- **Negação da condicional**: ¬(p → q) ≡ p ∧ ¬q.\n- **Bicondicional**: p ↔ q ≡ (p → q) ∧ (q → p).\n\n## Exemplo resolvido\n\nMostrar que p → q ≡ ¬p ∨ q. Linhas (p, q): VV, VF, FV, FF. A condicional dá V, F, V, V. Já ¬p ∨ q dá V, F, V, V. As colunas coincidem, logo são equivalentes.\n\n## Classificação\n\n- **Tautologia**: todas as linhas V.\n- **Contradição**: todas as linhas F.\n- **Contingência**: há linhas V e linhas F.\n\n## Erros comuns\n\n1. Confundir a recíproca (q → p) e a inversa (¬p → ¬q) com a contrapositiva: só a contrapositiva é equivalente à original.\n2. Esquecer que condicional com antecedente falso é verdadeira.\n3. Ler "ou" como exclusivo sem que o enunciado diga "ou... ou".\n\n## Dica de prova\n\nPara testar uma condicional (ou uma equivalência, vista como duas condicionais), procure a **única linha** que a falsificaria (antecedente V e consequente F): se ela for impossível, a condicional vale sem montar a tabela inteira.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Tribunal de Justiça de SP (EJUS) — Apostila 3: Raciocínio Lógico',
        'citation':
            'TJSP/EJUS. Apostila 3 — Raciocínio Lógico (21 págs.). Capacitação AVAS.',
        'url':
            'https://www.tjsp.jus.br/Download/EJUS/AVAS/Capacitacao/Apostila03RaciocinioLogico.pdf',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug':
        'raciocinio-logico-argumentos-validade-modus-ponens-e-falacias',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L2-exatas_concurso-teo-02',
    'slug': 'raciocinio-logico-argumentos-validade-modus-ponens-e-falacias',
    'title': 'Argumentos: validade, modus ponens e falácias',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '4cdcb433-c339-66cd-27db-b280baf1b4ba',
    'node_title': 'Argumentos e validade',
    'subject': 'raciocinio_logico',
    'order_index': 1,
    'body_md':
        '## Ideia central\n\nUm **argumento** é um conjunto de premissas e uma conclusão. Ele é **válido** quando é impossível as premissas serem todas verdadeiras e a conclusão falsa. Validade trata da **forma**, não de a conclusão ser verdadeira no mundo real.\n\n## Formas válidas\n\n- **Modus ponens**: p → q; p; logo q.\n- **Modus tollens**: p → q; ¬q; logo ¬p.\n- **Silogismo hipotético**: p → q; q → r; logo p → r.\n- **Silogismo disjuntivo**: p ∨ q; ¬p; logo q.\n\n## Falácias frequentes\n\n- **Afirmação do consequente**: p → q; q; logo p. (Inválido: q pode ter outra causa.)\n- **Negação do antecedente**: p → q; ¬p; logo ¬q. (Inválido.)\n- **Recíproca da cadeia**: p → q; q → r; logo r → p. (Inválido.)\n\n## Exemplo resolvido\n\nPremissas: "Se chove, a rua molha" e "A rua não molhou". Pela contrapositiva, ¬(rua molha) → ¬(chove). Conclusão válida: não choveu (modus tollens). Já concluir "choveu" a partir de "a rua molhou" seria afirmar o consequente.\n\n## Como testar a validade\n\n1. Atribua V às premissas e veja se a conclusão fica obrigatoriamente V; ou\n2. Tente tornar a conclusão F mantendo todas as premissas V: se conseguir, o argumento é inválido.\n\n## Erros comuns\n\n1. Julgar o argumento pela plausibilidade da conclusão.\n2. Tratar "alguns" como "todos" em argumentos com quantificadores.\n3. Esquecer que "alguns A são B" não permite concluir "alguns A não são B".\n\n## Dica de prova\n\nEm argumentos com quantificadores, desenhe diagramas de conjuntos e procure a configuração que **quebra** a conclusão.\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Stanford Encyclopedia of Philosophy — Classical Logic (rev. 17/06/2026) e Fallacies (rev. 30/08/2024)',
        'citation':
            'Stanford Encyclopedia of Philosophy. \'Classical Logic\' (1ª ed. 2000; rev. 2026) e \'Fallacies\' (1ª ed. 2015; rev. 2024).',
        'url': 'https://plato.stanford.edu/entries/logic-classical/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'raciocinio-logico-tabelas-verdade-e-equivalencias-logicas',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-sociologia-teoria-T01',
    'slug':
        'sociologia-durkheim-fato-social-solidariedade-mecanica-e-organica-anomia',
    'title': 'Durkheim: fato social, solidariedade mecânica e orgânica, anomia',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '213689ca-27ba-5f68-b58f-05b18725e2ee',
    'node_title': 'Émile Durkheim',
    'subject': 'sociologia',
    'order_index': 0,
    'body_md':
        '## Ideia central\n\nÉmile Durkheim (França, 1858–1917) é um dos fundadores da sociologia como ciência autônoma. Em As regras do método sociológico (1895), defende que a sociedade é uma realidade própria, distinta da soma dos indivíduos, e que o objeto da sociologia são os **fatos sociais**, que devem ser tratados "como coisas", isto é, observados de fora, sem juízos prévios.\n\n## Fato social\n\nManeiras de agir, pensar e sentir com três características:\n\n- **Coercitividade:** impõem-se ao indivíduo, que sofre sanção (formal ou informal) se as desrespeita.\n- **Exterioridade:** existem fora das consciências individuais.\n- **Generalidade:** são comuns ao grupo ou à sociedade.\n\nExemplos: normas jurídicas, costumes, a língua, crenças e práticas religiosas, regras de etiqueta.\n\n## Divisão do trabalho e solidariedade\n\nEm Da divisão do trabalho social (1893), distingue duas formas de coesão:\n\n- **Solidariedade mecânica:** típica de sociedades pouco diferenciadas, em que os indivíduos se assemelham e compartilham fortemente crenças e valores (consciência coletiva forte).\n- **Solidariedade orgânica:** típica de sociedades com intensa divisão do trabalho, em que a coesão nasce da interdependência entre funções especializadas.\n\n## Anomia e suicídio\n\nAnomia é a fragilidade ou ausência de normas que regulem a conduta, comum em momentos de mudança rápida e quando a divisão do trabalho não é acompanhada de regras adequadas. Em O suicídio (1897), mostra que as taxas de suicídio variam conforme o grau de integração e regulação social, o que torna o fenômeno um fato social explicável sociologicamente (tipos: egoísta, altruísta, anômico e fatalista).\n\n## Dica de prova\n\nQuestões pedem identificar um exemplo de fato social, diferenciar solidariedade mecânica de orgânica e reconhecer a abordagem que prioriza a sociedade sobre o indivíduo. Cuidado: não confundir com Weber (ação social, compreensão do sentido) nem com Marx (conflito de classes).\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Durkheim, As regras do método sociológico (1895); Da divisão do trabalho social (1893); O suicídio (1897)',
        'citation': 'Obras primarias.',
      },
      <String, Object?>{
        'source':
            'Internet Encyclopedia of Philosophy - Emile Durkheim (1858-1917)',
        'citation': 'Fato social, solidariedade mecanica e organica, anomia.',
        'url': 'https://iep.utm.edu/emile-durkheim/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug': null,
    'next_slug':
        'sociologia-weber-acao-social-tipos-ideais-dominacao-legitima-e-racionalizacao',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-0006-sociologia-teoria-T02',
    'slug':
        'sociologia-weber-acao-social-tipos-ideais-dominacao-legitima-e-racionalizacao',
    'title':
        'Weber: ação social, tipos ideais, dominação legítima e racionalização',
    'kind': 'ficha',
    'level': 'intermediario',
    'read_minutes': 2,
    'catalog_node_id': '4d145211-b6d8-5e9f-ab2c-c7a21a1c8832',
    'node_title': 'Max Weber',
    'subject': 'sociologia',
    'order_index': 1,
    'body_md':
        '## Ideia central\n\nMax Weber (Alemanha, 1864–1920) propõe uma sociologia **compreensiva**: busca interpretar o **sentido subjetivo** que os indivíduos atribuem às suas ações e, a partir disso, explicar causalmente seu curso e efeitos. O ponto de partida é o indivíduo e a **ação social**, orientada pela conduta de outros.\n\n## Tipos de ação social\n\n- **Racional com relação a fins:** escolha de meios adequados para atingir um objetivo calculado.\n- **Racional com relação a valores:** ação guiada pela convicção em um valor (ético, religioso, estético), independentemente do êxito.\n- **Afetiva:** motivada por emoções.\n- **Tradicional:** motivada por hábito e costume arraigados.\n\n## Tipo ideal\n\nConstrução conceitual que acentua traços de um fenômeno para servir de instrumento de comparação e análise; não é descrição fiel nem modelo moral do "ideal".\n\n## Dominação legítima\n\nWeber distingue três tipos puros de dominação, segundo a base da legitimidade: **tradicional** (crença no caráter sagrado de tradições), **carismática** (devoção a qualidades extraordinárias de um líder) e **legal-racional** (obediência a regras impessoais e a cargos, base da burocracia moderna). Define o Estado moderno pelo monopólio do uso legítimo da força física em um território.\n\n## Racionalização e ética protestante\n\nEm A ética protestante e o espírito do capitalismo (1904–1905), relaciona certos valores do protestantismo ascético (trabalho como vocação, disciplina, poupança) à formação do espírito do capitalismo moderno, sem afirmar causa única. A modernidade seria marcada por crescente **racionalização** e "desencantamento do mundo".\n\n## Dica de prova\n\nQuestões pedem identificar o tipo de ação ou de dominação em uma situação e distinguir Weber (sentido da ação) de Durkheim (fato social) e Marx (materialismo histórico).\n',
    'references': <Object?>[
      <String, Object?>{
        'source':
            'Weber, Economia e sociedade (1922); A ética protestante e o espírito do capitalismo (1904-1905); A política como vocação (1919)',
        'citation': 'Obras primarias.',
      },
      <String, Object?>{
        'source': 'Stanford Encyclopedia of Philosophy — Max Weber',
        'citation': 'Acao social, tipos ideais, dominacao.',
        'url': 'https://plato.stanford.edu/entries/weber/',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'sociologia-durkheim-fato-social-solidariedade-mecanica-e-organica-anomia',
    'next_slug':
        'sociologia-max-weber-acao-social-e-tipos-de-dominacao-passo-a-passo',
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
  <String, Object?>{
    'id': 'L6-T-sociologia-compl-01',
    'slug':
        'sociologia-max-weber-acao-social-e-tipos-de-dominacao-passo-a-passo',
    'title': 'Max Weber: ação social e tipos de dominação, passo a passo',
    'kind': 'exemplo_resolvido',
    'level': 'intermediario',
    'read_minutes': 1,
    'catalog_node_id': '4d145211-b6d8-5e9f-ab2c-c7a21a1c8832',
    'node_title': 'Max Weber',
    'subject': 'sociologia',
    'order_index': 2,
    'body_md':
        '## Fundamentos\n\n- Weber (1864-1920) propõe a sociologia **compreensiva**: interpretar o **sentido** que os indivíduos atribuem às ações.\n- **Ação social** é a ação orientada pelo comportamento de outros. Tipos: **racional com relação a fins** (meios calculados para um objetivo), **racional com relação a valores** (guiada por convicção, independentemente do resultado), **afetiva** (emoção) e **tradicional** (hábito).\n- **Dominação legítima**: **tradicional** (costume), **carismática** (qualidades excepcionais do líder) e **legal-racional** (regras impessoais; típica da burocracia moderna).\n\n## Exemplo resolvido 1\n\nUm empresário reduz custos para ampliar o lucro, calculando os meios mais eficientes. Tipo de ação?\n**Resolução:** racional com relação a fins.\n\n## Exemplo resolvido 2\n\nUm líder religioso é obedecido pela confiança em seus dons extraordinários. Tipo de dominação?\n**Resolução:** carismática. Se a obediência decorresse de normas escritas e cargos impessoais, seria legal-racional.\n\n## Erros comuns\n\n1. Confundir ação racional com relação a valores com racional com relação a fins: a primeira ignora o cálculo de resultado em nome de convicção.\n2. Atribuir a Weber a ideia de \'fato social\' (é Durkheim).\n\n## Estratégia\n\nPergunte: a ação é calculada, convicta, emocional ou habitual? A legitimidade vem do costume, do dom ou da lei?\n',
    'references': <Object?>[
      <String, Object?>{
        'source': 'Weber, Economia e sociedade',
        'citation': 'tipos de ação social e de dominação',
      },
    ],
    'reference_date': '2026-11-27',
    'expires_at': null,
    'previous_slug':
        'sociologia-weber-acao-social-tipos-ideais-dominacao-legitima-e-racionalizacao',
    'next_slug': null,
    'question_count': 12,
    'is_read': false,
    'is_favorite': false,
    'translations': <String, Object?>{},
  },
];

const kTrackFixtures = <Map<String, Object?>>[
  <String, Object?>{
    'id': 'trk-matematica-financeira',
    'slug': 'matematica-financeira',
    'title': 'Matemática financeira para concursos',
    'description':
        'Porcentagem, juros simples e compostos, descontos, taxas, séries de pagamento e amortização, em ordem crescente de dificuldade.',
    'subjects': <Object?>['matematica_financeira'],
    'category': 'concurso',
    'est_minutes': 179,
    'objectives': <Object?>[
      'Calcular variações percentuais e juros simples e compostos',
      'Converter taxas equivalentes, nominais e efetivas',
      'Resolver problemas de desconto, séries de pagamento e sistemas de amortização (SAC e Price)',
    ],
    'enrolled': true,
    'steps': <Object?>[
      <String, Object?>{
        'id': 'matematica-financeira-s1',
        'position': 1,
        'kind': 'practice',
        'title': 'Porcentagem e variação: prática',
        'objective':
            'Resolver questões de Porcentagem e variação; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'completed',
        'node_ids': <Object?>['61b9825a-c81c-099b-0b3f-6bd56d0785c5'],
        'sheet_slugs': <Object?>[],
        'theory_done': true,
        'practice_target': 15,
        'practice_answered': 15,
        'practice_available': 15,
        'est_minutes': 23,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s2',
        'position': 2,
        'kind': 'practice',
        'title': 'Juros simples: prática',
        'objective':
            'Resolver questões de Juros simples; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'completed',
        'node_ids': <Object?>['6d9cf758-23ac-3173-5e31-1576554553bd'],
        'sheet_slugs': <Object?>[],
        'theory_done': true,
        'practice_target': 10,
        'practice_answered': 10,
        'practice_available': 10,
        'est_minutes': 15,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s3',
        'position': 3,
        'kind': 'mixed',
        'title': 'Juros compostos: teoria e prática',
        'objective':
            'Ler a teoria de Juros compostos e resolver questões para fixar.',
        'state': 'in_progress',
        'node_ids': <Object?>['22a3c3fe-5f54-cae6-99c7-671fb97c9414'],
        'sheet_slugs': <Object?>[
          'matematica-financeira-juros-compostos-o-juro-que-rende-juro',
        ],
        'theory_done': true,
        'practice_target': 15,
        'practice_answered': 6,
        'practice_available': 15,
        'est_minutes': 31,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s4',
        'position': 4,
        'kind': 'practice',
        'title': 'Descontos simples e compostos: prática',
        'objective':
            'Resolver questões de Descontos simples e compostos; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'not_started',
        'node_ids': <Object?>['2c4beb05-4ddf-012c-6483-1db148857738'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s5',
        'position': 5,
        'kind': 'review',
        'title': 'Revisão: etapas 1 a 4',
        'objective': 'Revisar com questões os tópicos das etapas 1 a 4.',
        'state': 'not_started',
        'node_ids': <Object?>[
          '61b9825a-c81c-099b-0b3f-6bd56d0785c5',
          '6d9cf758-23ac-3173-5e31-1576554553bd',
          '22a3c3fe-5f54-cae6-99c7-671fb97c9414',
          '2c4beb05-4ddf-012c-6483-1db148857738',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 10,
        'practice_answered': 0,
        'practice_available': 10,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s6',
        'position': 6,
        'kind': 'mixed',
        'title': 'Taxas equivalentes, nominais e efetivas: teoria e prática',
        'objective':
            'Ler a teoria de Taxas equivalentes, nominais e efetivas e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['e627e51b-81f3-d81a-e301-edef66c414a6'],
        'sheet_slugs': <Object?>[
          'matematica-financeira-taxas-equivalentes-nominais-e-reais',
        ],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s7',
        'position': 7,
        'kind': 'practice',
        'title': 'Séries de pagamentos: prática',
        'objective':
            'Resolver questões de Séries de pagamentos; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'not_started',
        'node_ids': <Object?>['4aaba1a5-a81f-ca11-86dd-ad78bfed5496'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 0,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s8',
        'position': 8,
        'kind': 'practice',
        'title': 'Sistemas de amortização (SAC, Price): prática',
        'objective':
            'Resolver questões de Sistemas de amortização (SAC, Price); a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'locked',
        'node_ids': <Object?>['52d630d0-805e-cd3b-614e-9c7d78ed84d9'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s9',
        'position': 9,
        'kind': 'review',
        'title': 'Revisão: etapas 6 a 8',
        'objective': 'Revisar com questões os tópicos das etapas 6 a 8.',
        'state': 'not_started',
        'node_ids': <Object?>[
          'e627e51b-81f3-d81a-e301-edef66c414a6',
          '4aaba1a5-a81f-ca11-86dd-ad78bfed5496',
          '52d630d0-805e-cd3b-614e-9c7d78ed84d9',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 10,
        'practice_answered': 0,
        'practice_available': 10,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'matematica-financeira-s10',
        'position': 10,
        'kind': 'assessment',
        'title': 'Avaliação final',
        'objective':
            'Verificar o domínio dos tópicos da trilha com questões de todas as etapas.',
        'state': 'not_started',
        'node_ids': <Object?>[
          '61b9825a-c81c-099b-0b3f-6bd56d0785c5',
          '6d9cf758-23ac-3173-5e31-1576554553bd',
          '22a3c3fe-5f54-cae6-99c7-671fb97c9414',
          '2c4beb05-4ddf-012c-6483-1db148857738',
          'e627e51b-81f3-d81a-e301-edef66c414a6',
          '4aaba1a5-a81f-ca11-86dd-ad78bfed5496',
          '52d630d0-805e-cd3b-614e-9c7d78ed84d9',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 20,
        'practice_answered': 0,
        'practice_available': 20,
        'est_minutes': 30,
      },
    ],
    'translations': <String, Object?>{
      'en': <String, Object?>{
        'title': 'Financial mathematics for civil-service exams',
        'description':
            'Percentages, simple and compound interest, discounts, rates, payment series and amortization, in increasing order of difficulty.',
        'objectives': <Object?>[
          'Calculate percentage changes and simple and compound interest',
          'Convert equivalent, nominal and effective rates',
          'Solve problems on discounts, payment series and amortization systems (SAC and Price)',
        ],
        'steps': <String, Object?>{
          '1': <String, Object?>{
            'title': 'Percentage and variation: practice',
            'objective':
                'Solve questions on Percentage and variation; the theory sheet for this topic is not available yet.',
          },
          '2': <String, Object?>{
            'title': 'Simple interest: practice',
            'objective':
                'Solve questions on Simple interest; the theory sheet for this topic is not available yet.',
          },
          '3': <String, Object?>{
            'title': 'Compound interest: theory and practice',
            'objective':
                'Read the theory on Compound interest and solve questions to consolidate it.',
          },
          '4': <String, Object?>{
            'title': 'Simple and compound discounts: practice',
            'objective':
                'Solve questions on Simple and compound discounts; the theory sheet for this topic is not available yet.',
          },
          '5': <String, Object?>{
            'title': 'Review: steps 1 to 4',
            'objective': 'Review the topics of steps 1 to 4 with questions.',
          },
          '6': <String, Object?>{
            'title':
                'Equivalent, nominal and effective rates: theory and practice',
            'objective':
                'Read the theory on Equivalent, nominal and effective rates and solve questions to consolidate it.',
          },
          '7': <String, Object?>{
            'title': 'Payment series (annuities): practice',
            'objective':
                'Solve questions on Payment series (annuities); the theory sheet for this topic is not available yet.',
          },
          '8': <String, Object?>{
            'title': 'Amortization systems (SAC, Price): practice',
            'objective':
                'Solve questions on Amortization systems (SAC, Price); the theory sheet for this topic is not available yet.',
          },
          '9': <String, Object?>{
            'title': 'Review: steps 6 to 8',
            'objective': 'Review the topics of steps 6 to 8 with questions.',
          },
          '10': <String, Object?>{
            'title': 'Final assessment',
            'objective':
                'Check your mastery of the track topics with questions from all steps.',
          },
        },
      },
      'es': <String, Object?>{
        'title': 'Matemática financiera para concursos públicos',
        'description':
            'Porcentaje, interés simple y compuesto, descuentos, tasas, series de pagos y amortización, en orden creciente de dificultad.',
        'objectives': <Object?>[
          'Calcular variaciones porcentuales e interés simple y compuesto',
          'Convertir tasas equivalentes, nominales y efectivas',
          'Resolver problemas de descuento, series de pagos y sistemas de amortización (SAC y Price)',
        ],
        'steps': <String, Object?>{
          '1': <String, Object?>{
            'title': 'Porcentaje y variación: práctica',
            'objective':
                'Resuelve preguntas sobre Porcentaje y variación; la ficha de teoría de este tema aún no está disponible.',
          },
          '2': <String, Object?>{
            'title': 'Interés simple: práctica',
            'objective':
                'Resuelve preguntas sobre Interés simple; la ficha de teoría de este tema aún no está disponible.',
          },
          '3': <String, Object?>{
            'title': 'Interés compuesto: teoría y práctica',
            'objective':
                'Lee la teoría sobre Interés compuesto y resuelve preguntas para afianzarla.',
          },
          '4': <String, Object?>{
            'title': 'Descuentos simples y compuestos: práctica',
            'objective':
                'Resuelve preguntas sobre Descuentos simples y compuestos; la ficha de teoría de este tema aún no está disponible.',
          },
          '5': <String, Object?>{
            'title': 'Repaso: etapas 1 a 4',
            'objective': 'Repasa con preguntas los temas de las etapas 1 a 4.',
          },
          '6': <String, Object?>{
            'title':
                'Tasas equivalentes, nominales y efectivas: teoría y práctica',
            'objective':
                'Lee la teoría sobre Tasas equivalentes, nominales y efectivas y resuelve preguntas para afianzarla.',
          },
          '7': <String, Object?>{
            'title': 'Series de pagos (anualidades): práctica',
            'objective':
                'Resuelve preguntas sobre Series de pagos (anualidades); la ficha de teoría de este tema aún no está disponible.',
          },
          '8': <String, Object?>{
            'title': 'Sistemas de amortización (SAC, Price): práctica',
            'objective':
                'Resuelve preguntas sobre Sistemas de amortización (SAC, Price); la ficha de teoría de este tema aún no está disponible.',
          },
          '9': <String, Object?>{
            'title': 'Repaso: etapas 6 a 8',
            'objective': 'Repasa con preguntas los temas de las etapas 6 a 8.',
          },
          '10': <String, Object?>{
            'title': 'Evaluación final',
            'objective':
                'Comprueba el dominio de los temas de la ruta con preguntas de todas las etapas.',
          },
        },
      },
    },
  },
  <String, Object?>{
    'id': 'trk-direito-constitucional-fundamentos',
    'slug': 'direito-constitucional-fundamentos',
    'title': 'Direito Constitucional: fundamentos para concursos',
    'description':
        'Direitos fundamentais, organização do Estado, Poder Legislativo e controle de constitucionalidade.',
    'subjects': <Object?>['dir_constitucional'],
    'category': 'concurso',
    'est_minutes': 104,
    'objectives': <Object?>[
      'Aplicar o art. 5º da Constituição a casos de prova',
      'Entender a organização político-administrativa e o processo legislativo',
      'Distinguir os tipos de controle de constitucionalidade',
    ],
    'enrolled': true,
    'steps': <Object?>[
      <String, Object?>{
        'id': 'direito-constitucional-fundamentos-s1',
        'position': 1,
        'kind': 'practice',
        'title': 'Direitos e garantias fundamentais (art. 5º): prática',
        'objective':
            'Resolver questões de Direitos e garantias fundamentais (art. 5º); a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'completed',
        'node_ids': <Object?>['2faadc2e-dbd2-0177-f978-4ca69162082b'],
        'sheet_slugs': <Object?>[],
        'theory_done': true,
        'practice_target': 10,
        'practice_answered': 10,
        'practice_available': 10,
        'est_minutes': 15,
      },
      <String, Object?>{
        'id': 'direito-constitucional-fundamentos-s2',
        'position': 2,
        'kind': 'practice',
        'title': 'Organização político-administrativa: prática',
        'objective':
            'Resolver questões de Organização político-administrativa; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'completed',
        'node_ids': <Object?>['32aed1c3-b3ca-2374-414e-d6c848ae1436'],
        'sheet_slugs': <Object?>[],
        'theory_done': true,
        'practice_target': 8,
        'practice_answered': 8,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'direito-constitucional-fundamentos-s3',
        'position': 3,
        'kind': 'practice',
        'title': 'Poder Legislativo e processo legislativo: prática',
        'objective':
            'Resolver questões de Poder Legislativo e processo legislativo; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'completed',
        'node_ids': <Object?>['d76bd3c1-ff2f-4029-4971-5c92d30082dd'],
        'sheet_slugs': <Object?>[],
        'theory_done': true,
        'practice_target': 8,
        'practice_answered': 8,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'direito-constitucional-fundamentos-s4',
        'position': 4,
        'kind': 'mixed',
        'title': 'Controle de constitucionalidade: teoria e prática',
        'objective':
            'Ler a teoria de Controle de constitucionalidade e resolver questões para fixar.',
        'state': 'completed',
        'node_ids': <Object?>['72dcc0ba-271d-30dd-2f39-6dc31c9ff9b2'],
        'sheet_slugs': <Object?>[],
        'theory_done': true,
        'practice_target': 10,
        'practice_answered': 10,
        'practice_available': 10,
        'est_minutes': 23,
      },
      <String, Object?>{
        'id': 'direito-constitucional-fundamentos-s5',
        'position': 5,
        'kind': 'review',
        'title': 'Revisão: etapas 1 a 4',
        'objective': 'Revisar com questões os tópicos das etapas 1 a 4.',
        'state': 'completed',
        'node_ids': <Object?>[
          '2faadc2e-dbd2-0177-f978-4ca69162082b',
          '32aed1c3-b3ca-2374-414e-d6c848ae1436',
          'd76bd3c1-ff2f-4029-4971-5c92d30082dd',
          '72dcc0ba-271d-30dd-2f39-6dc31c9ff9b2',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': true,
        'practice_target': 10,
        'practice_answered': 10,
        'practice_available': 10,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'direito-constitucional-fundamentos-s6',
        'position': 6,
        'kind': 'assessment',
        'title': 'Avaliação final',
        'objective':
            'Verificar o domínio dos tópicos da trilha com questões de todas as etapas.',
        'state': 'completed',
        'node_ids': <Object?>[
          '2faadc2e-dbd2-0177-f978-4ca69162082b',
          '32aed1c3-b3ca-2374-414e-d6c848ae1436',
          'd76bd3c1-ff2f-4029-4971-5c92d30082dd',
          '72dcc0ba-271d-30dd-2f39-6dc31c9ff9b2',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': true,
        'practice_target': 20,
        'practice_answered': 20,
        'practice_available': 20,
        'est_minutes': 30,
      },
    ],
    'translations': <String, Object?>{
      'en': <String, Object?>{
        'title': 'Constitutional Law: fundamentals for civil-service exams',
        'description':
            'Fundamental rights, organization of the State, the Legislative Branch and judicial review of constitutionality.',
        'objectives': <Object?>[
          'Apply article 5 of the Brazilian Constitution to exam cases',
          'Understand the political-administrative organization and the legislative process',
          'Tell the types of constitutionality review apart',
        ],
        'steps': <String, Object?>{
          '1': <String, Object?>{
            'title':
                'Fundamental rights and guarantees (art. 5 of the Constitution): practice',
            'objective':
                'Solve questions on Fundamental rights and guarantees (art. 5 of the Constitution); the theory sheet for this topic is not available yet.',
          },
          '2': <String, Object?>{
            'title':
                'Political-administrative organization of the State: practice',
            'objective':
                'Solve questions on Political-administrative organization of the State; the theory sheet for this topic is not available yet.',
          },
          '3': <String, Object?>{
            'title': 'Legislative Branch and the legislative process: practice',
            'objective':
                'Solve questions on Legislative Branch and the legislative process; the theory sheet for this topic is not available yet.',
          },
          '4': <String, Object?>{
            'title':
                'Judicial review of constitutionality: theory and practice',
            'objective':
                'Read the theory on Judicial review of constitutionality and solve questions to consolidate it.',
          },
          '5': <String, Object?>{
            'title': 'Review: steps 1 to 4',
            'objective': 'Review the topics of steps 1 to 4 with questions.',
          },
          '6': <String, Object?>{
            'title': 'Final assessment',
            'objective':
                'Check your mastery of the track topics with questions from all steps.',
          },
        },
      },
      'es': <String, Object?>{
        'title': 'Derecho Constitucional: fundamentos para concursos públicos',
        'description':
            'Derechos fundamentales, organización del Estado, Poder Legislativo y control de constitucionalidad.',
        'objectives': <Object?>[
          'Aplicar el art. 5 de la Constitución brasileña a casos de examen',
          'Comprender la organización político-administrativa y el proceso legislativo',
          'Distinguir los tipos de control de constitucionalidad',
        ],
        'steps': <String, Object?>{
          '1': <String, Object?>{
            'title':
                'Derechos y garantías fundamentales (art. 5 de la Constitución): práctica',
            'objective':
                'Resuelve preguntas sobre Derechos y garantías fundamentales (art. 5 de la Constitución); la ficha de teoría de este tema aún no está disponible.',
          },
          '2': <String, Object?>{
            'title':
                'Organización político-administrativa del Estado: práctica',
            'objective':
                'Resuelve preguntas sobre Organización político-administrativa del Estado; la ficha de teoría de este tema aún no está disponible.',
          },
          '3': <String, Object?>{
            'title': 'Poder Legislativo y proceso legislativo: práctica',
            'objective':
                'Resuelve preguntas sobre Poder Legislativo y proceso legislativo; la ficha de teoría de este tema aún no está disponible.',
          },
          '4': <String, Object?>{
            'title': 'Control de constitucionalidad: teoría y práctica',
            'objective':
                'Lee la teoría sobre Control de constitucionalidad y resuelve preguntas para afianzarla.',
          },
          '5': <String, Object?>{
            'title': 'Repaso: etapas 1 a 4',
            'objective': 'Repasa con preguntas los temas de las etapas 1 a 4.',
          },
          '6': <String, Object?>{
            'title': 'Evaluación final',
            'objective':
                'Comprueba el dominio de los temas de la ruta con preguntas de todas las etapas.',
          },
        },
      },
    },
  },
  <String, Object?>{
    'id': 'trk-filosofia-enem',
    'slug': 'filosofia-enem',
    'title': 'Filosofia para o ENEM',
    'description':
        'Do mito ao pensamento contemporâneo: Antiguidade, Idade Média, racionalismo, empirismo, Kant, contratualismo, Nietzsche, existencialismo e Escola de Frankfurt.',
    'subjects': <Object?>['filosofia'],
    'category': 'enem',
    'est_minutes': 325,
    'objectives': <Object?>[
      'Situar os principais filósofos e escolas em ordem histórica',
      'Comparar racionalismo e empirismo e as teorias do contrato social',
      'Ler e interpretar questões de Filosofia do ENEM',
    ],
    'enrolled': false,
    'steps': <Object?>[
      <String, Object?>{
        'id': 'filosofia-enem-s1',
        'position': 1,
        'kind': 'mixed',
        'title': 'Mito e logos: teoria e prática',
        'objective':
            'Ler a teoria de Mito e logos e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['79054d8c-aca7-5b49-a8ea-3009d4999c4e'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s2',
        'position': 2,
        'kind': 'practice',
        'title': 'Pré-socráticos: prática',
        'objective':
            'Resolver questões de Pré-socráticos; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'not_started',
        'node_ids': <Object?>['d8fbb194-a741-5d29-a914-55b2e2e148f3'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s3',
        'position': 3,
        'kind': 'practice',
        'title': 'Sócrates e os sofistas: prática',
        'objective':
            'Resolver questões de Sócrates e os sofistas; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'not_started',
        'node_ids': <Object?>['3c286a12-1307-5b19-8d56-2f6843ab6ec0'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s4',
        'position': 4,
        'kind': 'mixed',
        'title': 'Platão: teoria e prática',
        'objective': 'Ler a teoria de Platão e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['e02ad558-a198-5a7b-8d8e-8b565666f666'],
        'sheet_slugs': <Object?>[
          'filosofia-platao-mundo-sensivel-mundo-inteligivel-e-a-alegoria-da-caverna',
          'filosofia-platao-alegoria-da-caverna-e-teoria-das-ideias-passo-a-passo',
        ],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s5',
        'position': 5,
        'kind': 'review',
        'title': 'Revisão: etapas 1 a 4',
        'objective': 'Revisar com questões os tópicos das etapas 1 a 4.',
        'state': 'not_started',
        'node_ids': <Object?>[
          '79054d8c-aca7-5b49-a8ea-3009d4999c4e',
          'd8fbb194-a741-5d29-a914-55b2e2e148f3',
          '3c286a12-1307-5b19-8d56-2f6843ab6ec0',
          'e02ad558-a198-5a7b-8d8e-8b565666f666',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 10,
        'practice_answered': 0,
        'practice_available': 10,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s6',
        'position': 6,
        'kind': 'practice',
        'title': 'Aristóteles: prática',
        'objective':
            'Resolver questões de Aristóteles; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'not_started',
        'node_ids': <Object?>['0add9e0b-d6ef-5a8a-aa14-e1007eb515e6'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s7',
        'position': 7,
        'kind': 'mixed',
        'title': 'Escolas helenísticas: teoria e prática',
        'objective':
            'Ler a teoria de Escolas helenísticas e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['37a4df58-f99a-5218-b2c0-48a9e6371ddd'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s8',
        'position': 8,
        'kind': 'mixed',
        'title': 'Filosofia medieval: teoria e prática',
        'objective':
            'Ler a teoria de Filosofia medieval e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['c0001d9e-55ba-5e33-900d-fe980f5e511e'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s9',
        'position': 9,
        'kind': 'practice',
        'title': 'Racionalismo: prática',
        'objective':
            'Resolver questões de Racionalismo; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'not_started',
        'node_ids': <Object?>['f8bb74a3-4f0f-5018-95ba-24d901e2d0e1'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s10',
        'position': 10,
        'kind': 'review',
        'title': 'Revisão: etapas 6 a 9',
        'objective': 'Revisar com questões os tópicos das etapas 6 a 9.',
        'state': 'not_started',
        'node_ids': <Object?>[
          '0add9e0b-d6ef-5a8a-aa14-e1007eb515e6',
          '37a4df58-f99a-5218-b2c0-48a9e6371ddd',
          'c0001d9e-55ba-5e33-900d-fe980f5e511e',
          'f8bb74a3-4f0f-5018-95ba-24d901e2d0e1',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 10,
        'practice_answered': 0,
        'practice_available': 10,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s11',
        'position': 11,
        'kind': 'practice',
        'title': 'Empirismo: prática',
        'objective':
            'Resolver questões de Empirismo; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'not_started',
        'node_ids': <Object?>['e04660bb-584e-558f-b0ec-45c0c6d1fdd9'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s12',
        'position': 12,
        'kind': 'mixed',
        'title': 'Kant e o Iluminismo: teoria e prática',
        'objective':
            'Ler a teoria de Kant e o Iluminismo e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['0b283daf-de23-528e-ae67-779667037a10'],
        'sheet_slugs': <Object?>[
          'filosofia-kant-o-que-e-esclarecimento-e-a-autonomia-da-razao',
        ],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s13',
        'position': 13,
        'kind': 'mixed',
        'title': 'Contratualistas: teoria e prática',
        'objective':
            'Ler a teoria de Contratualistas e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['140f3cc9-4b63-51f6-8116-fc2d90926190'],
        'sheet_slugs': <Object?>[
          'filosofia-contratualismo-hobbes-locke-e-rousseau',
        ],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s14',
        'position': 14,
        'kind': 'mixed',
        'title': 'Nietzsche: teoria e prática',
        'objective':
            'Ler a teoria de Nietzsche e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['dd3a9919-5d53-5c89-a0a0-e96d66435b09'],
        'sheet_slugs': <Object?>[
          'filosofia-nietzsche-apolineo-dionisiaco-e-transvaloracao-dos-valores',
        ],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s15',
        'position': 15,
        'kind': 'review',
        'title': 'Revisão: etapas 11 a 14',
        'objective': 'Revisar com questões os tópicos das etapas 11 a 14.',
        'state': 'not_started',
        'node_ids': <Object?>[
          'e04660bb-584e-558f-b0ec-45c0c6d1fdd9',
          '0b283daf-de23-528e-ae67-779667037a10',
          '140f3cc9-4b63-51f6-8116-fc2d90926190',
          'dd3a9919-5d53-5c89-a0a0-e96d66435b09',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 10,
        'practice_answered': 0,
        'practice_available': 10,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s16',
        'position': 16,
        'kind': 'mixed',
        'title': 'Existencialismo: teoria e prática',
        'objective':
            'Ler a teoria de Existencialismo e resolver questões para fixar.',
        'state': 'not_started',
        'node_ids': <Object?>['a07e6784-aeb7-594e-81e8-53b90dbe31f1'],
        'sheet_slugs': <Object?>[
          'filosofia-existencialismo-liberdade-angustia-e-responsabilidade',
        ],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 8,
        'est_minutes': 20,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s17',
        'position': 17,
        'kind': 'practice',
        'title': 'Escola de Frankfurt: prática',
        'objective':
            'Resolver questões de Escola de Frankfurt; a ficha de teoria deste tópico ainda não está disponível.',
        'state': 'not_started',
        'node_ids': <Object?>['96f3b16c-0a11-57ea-972f-15e84363cc58'],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 8,
        'practice_answered': 0,
        'practice_available': 0,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s18',
        'position': 18,
        'kind': 'review',
        'title': 'Revisão: etapas 16 a 17',
        'objective': 'Revisar com questões os tópicos das etapas 16 a 17.',
        'state': 'not_started',
        'node_ids': <Object?>[
          'a07e6784-aeb7-594e-81e8-53b90dbe31f1',
          '96f3b16c-0a11-57ea-972f-15e84363cc58',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 10,
        'practice_answered': 0,
        'practice_available': 10,
        'est_minutes': 12,
      },
      <String, Object?>{
        'id': 'filosofia-enem-s19',
        'position': 19,
        'kind': 'assessment',
        'title': 'Avaliação final',
        'objective':
            'Verificar o domínio dos tópicos da trilha com questões de todas as etapas.',
        'state': 'not_started',
        'node_ids': <Object?>[
          '79054d8c-aca7-5b49-a8ea-3009d4999c4e',
          'd8fbb194-a741-5d29-a914-55b2e2e148f3',
          '3c286a12-1307-5b19-8d56-2f6843ab6ec0',
          'e02ad558-a198-5a7b-8d8e-8b565666f666',
          '0add9e0b-d6ef-5a8a-aa14-e1007eb515e6',
          '37a4df58-f99a-5218-b2c0-48a9e6371ddd',
          'c0001d9e-55ba-5e33-900d-fe980f5e511e',
          'f8bb74a3-4f0f-5018-95ba-24d901e2d0e1',
          'e04660bb-584e-558f-b0ec-45c0c6d1fdd9',
          '0b283daf-de23-528e-ae67-779667037a10',
          '140f3cc9-4b63-51f6-8116-fc2d90926190',
          'dd3a9919-5d53-5c89-a0a0-e96d66435b09',
          'a07e6784-aeb7-594e-81e8-53b90dbe31f1',
          '96f3b16c-0a11-57ea-972f-15e84363cc58',
        ],
        'sheet_slugs': <Object?>[],
        'theory_done': false,
        'practice_target': 30,
        'practice_answered': 0,
        'practice_available': 30,
        'est_minutes': 45,
      },
    ],
    'translations': <String, Object?>{
      'en': <String, Object?>{
        'title': 'Philosophy for the ENEM',
        'description':
            'From myth to contemporary thought: antiquity, the Middle Ages, rationalism, empiricism, Kant, social contract theory, Nietzsche, existentialism and the Frankfurt School (ENEM, Brazilian national high-school exam).',
        'objectives': <Object?>[
          'Place the main philosophers and schools in historical order',
          'Compare rationalism and empiricism and the social contract theories',
          'Read and interpret ENEM philosophy questions',
        ],
        'steps': <String, Object?>{
          '1': <String, Object?>{
            'title': 'Myth and logos: theory and practice',
            'objective':
                'Read the theory on Myth and logos and solve questions to consolidate it.',
          },
          '2': <String, Object?>{
            'title': 'Pre-Socratics: practice',
            'objective':
                'Solve questions on Pre-Socratics; the theory sheet for this topic is not available yet.',
          },
          '3': <String, Object?>{
            'title': 'Socrates and the Sophists: practice',
            'objective':
                'Solve questions on Socrates and the Sophists; the theory sheet for this topic is not available yet.',
          },
          '4': <String, Object?>{
            'title': 'Plato: theory and practice',
            'objective':
                'Read the theory on Plato and solve questions to consolidate it.',
          },
          '5': <String, Object?>{
            'title': 'Review: steps 1 to 4',
            'objective': 'Review the topics of steps 1 to 4 with questions.',
          },
          '6': <String, Object?>{
            'title': 'Aristotle: practice',
            'objective':
                'Solve questions on Aristotle; the theory sheet for this topic is not available yet.',
          },
          '7': <String, Object?>{
            'title': 'Hellenistic schools: theory and practice',
            'objective':
                'Read the theory on Hellenistic schools and solve questions to consolidate it.',
          },
          '8': <String, Object?>{
            'title': 'Medieval philosophy: theory and practice',
            'objective':
                'Read the theory on Medieval philosophy and solve questions to consolidate it.',
          },
          '9': <String, Object?>{
            'title': 'Rationalism: practice',
            'objective':
                'Solve questions on Rationalism; the theory sheet for this topic is not available yet.',
          },
          '10': <String, Object?>{
            'title': 'Review: steps 6 to 9',
            'objective': 'Review the topics of steps 6 to 9 with questions.',
          },
          '11': <String, Object?>{
            'title': 'Empiricism: practice',
            'objective':
                'Solve questions on Empiricism; the theory sheet for this topic is not available yet.',
          },
          '12': <String, Object?>{
            'title': 'Kant and the Enlightenment: theory and practice',
            'objective':
                'Read the theory on Kant and the Enlightenment and solve questions to consolidate it.',
          },
          '13': <String, Object?>{
            'title': 'Social contract theorists: theory and practice',
            'objective':
                'Read the theory on Social contract theorists and solve questions to consolidate it.',
          },
          '14': <String, Object?>{
            'title': 'Nietzsche: theory and practice',
            'objective':
                'Read the theory on Nietzsche and solve questions to consolidate it.',
          },
          '15': <String, Object?>{
            'title': 'Review: steps 11 to 14',
            'objective': 'Review the topics of steps 11 to 14 with questions.',
          },
          '16': <String, Object?>{
            'title': 'Existentialism: theory and practice',
            'objective':
                'Read the theory on Existentialism and solve questions to consolidate it.',
          },
          '17': <String, Object?>{
            'title': 'The Frankfurt School: practice',
            'objective':
                'Solve questions on The Frankfurt School; the theory sheet for this topic is not available yet.',
          },
          '18': <String, Object?>{
            'title': 'Review: steps 16 to 17',
            'objective': 'Review the topics of steps 16 to 17 with questions.',
          },
          '19': <String, Object?>{
            'title': 'Final assessment',
            'objective':
                'Check your mastery of the track topics with questions from all steps.',
          },
        },
      },
      'es': <String, Object?>{
        'title': 'Filosofía para el ENEM',
        'description':
            'Del mito al pensamiento contemporáneo: Antigüedad, Edad Media, racionalismo, empirismo, Kant, contractualismo, Nietzsche, existencialismo y Escuela de Fráncfort (ENEM, examen nacional de la enseñanza media de Brasil).',
        'objectives': <Object?>[
          'Ubicar a los principales filósofos y escuelas en orden histórico',
          'Comparar racionalismo y empirismo y las teorías del contrato social',
          'Leer e interpretar preguntas de Filosofía del ENEM',
        ],
        'steps': <String, Object?>{
          '1': <String, Object?>{
            'title': 'Mito y logos: teoría y práctica',
            'objective':
                'Lee la teoría sobre Mito y logos y resuelve preguntas para afianzarla.',
          },
          '2': <String, Object?>{
            'title': 'Presocráticos: práctica',
            'objective':
                'Resuelve preguntas sobre Presocráticos; la ficha de teoría de este tema aún no está disponible.',
          },
          '3': <String, Object?>{
            'title': 'Sócrates y los sofistas: práctica',
            'objective':
                'Resuelve preguntas sobre Sócrates y los sofistas; la ficha de teoría de este tema aún no está disponible.',
          },
          '4': <String, Object?>{
            'title': 'Platón: teoría y práctica',
            'objective':
                'Lee la teoría sobre Platón y resuelve preguntas para afianzarla.',
          },
          '5': <String, Object?>{
            'title': 'Repaso: etapas 1 a 4',
            'objective': 'Repasa con preguntas los temas de las etapas 1 a 4.',
          },
          '6': <String, Object?>{
            'title': 'Aristóteles: práctica',
            'objective':
                'Resuelve preguntas sobre Aristóteles; la ficha de teoría de este tema aún no está disponible.',
          },
          '7': <String, Object?>{
            'title': 'Escuelas helenísticas: teoría y práctica',
            'objective':
                'Lee la teoría sobre Escuelas helenísticas y resuelve preguntas para afianzarla.',
          },
          '8': <String, Object?>{
            'title': 'Filosofía medieval: teoría y práctica',
            'objective':
                'Lee la teoría sobre Filosofía medieval y resuelve preguntas para afianzarla.',
          },
          '9': <String, Object?>{
            'title': 'Racionalismo: práctica',
            'objective':
                'Resuelve preguntas sobre Racionalismo; la ficha de teoría de este tema aún no está disponible.',
          },
          '10': <String, Object?>{
            'title': 'Repaso: etapas 6 a 9',
            'objective': 'Repasa con preguntas los temas de las etapas 6 a 9.',
          },
          '11': <String, Object?>{
            'title': 'Empirismo: práctica',
            'objective':
                'Resuelve preguntas sobre Empirismo; la ficha de teoría de este tema aún no está disponible.',
          },
          '12': <String, Object?>{
            'title': 'Kant y la Ilustración: teoría y práctica',
            'objective':
                'Lee la teoría sobre Kant y la Ilustración y resuelve preguntas para afianzarla.',
          },
          '13': <String, Object?>{
            'title': 'Contractualistas: teoría y práctica',
            'objective':
                'Lee la teoría sobre Contractualistas y resuelve preguntas para afianzarla.',
          },
          '14': <String, Object?>{
            'title': 'Nietzsche: teoría y práctica',
            'objective':
                'Lee la teoría sobre Nietzsche y resuelve preguntas para afianzarla.',
          },
          '15': <String, Object?>{
            'title': 'Repaso: etapas 11 a 14',
            'objective':
                'Repasa con preguntas los temas de las etapas 11 a 14.',
          },
          '16': <String, Object?>{
            'title': 'Existencialismo: teoría y práctica',
            'objective':
                'Lee la teoría sobre Existencialismo y resuelve preguntas para afianzarla.',
          },
          '17': <String, Object?>{
            'title': 'Escuela de Fráncfort: práctica',
            'objective':
                'Resuelve preguntas sobre Escuela de Fráncfort; la ficha de teoría de este tema aún no está disponible.',
          },
          '18': <String, Object?>{
            'title': 'Repaso: etapas 16 a 17',
            'objective':
                'Repasa con preguntas los temas de las etapas 16 a 17.',
          },
          '19': <String, Object?>{
            'title': 'Evaluación final',
            'objective':
                'Comprueba el dominio de los temas de la ruta con preguntas de todas las etapas.',
          },
        },
      },
    },
  },
];
