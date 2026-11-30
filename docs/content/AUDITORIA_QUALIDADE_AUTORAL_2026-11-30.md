# Auditoria pedagógica comparativa da produção autoral (30/11/2026)

Escopo: leitura crítica independente de 60 questões autorais e comparação com os itens de referência do staging externo. Nenhum estado do pipeline, produção/QA ou banco foi alterado; sem API, sem push. Registros por questão: `tool/content/state/auditoria_pedagogica_amostra.jsonl`.

## 1. Resumo

- Amostra n=60 (seed 20261130). Classes: boa 17 (28%), aceitável 24 (40%), superficial 6 (10%), óbvia 10 (17%), artificial 2 (3%), ridícula 1 (2%), erro 0.
- Aprovável (boa + aceitável): 41/60 = 68% (IC 95% de Wilson aproximado 56-79%). Problemática (superficial + óbvia + artificial + ridícula): 19/60 = 32% (IC aprox. 21-44%).
- O problema é concentrado, não difuso. No lote-0021 autoral (humanas/normativas novas, n=22): boa 23%, aceitável 36%, superficial 5%, óbvia 32%, ridícula 5%. Ou seja, 9 de 22 (41%, IC aprox. 23-61%) são fáceis de acertar sem saber a matéria. Nos lotes de gerador (0013/0014/0016/0017/0018, n=17) não houve itens óbvios; o defeito ali é outro (repetição estrutural e artefatos de modelo).
- Zero erros factuais/normativos encontrados em 60 itens verificados (CLT 71 §4º, CTN 161, Lei 4.320 art. 43, CF 143, Lei 14.133, Lei 13.675, War Powers Resolution, cálculos refeitos à mão). Pela regra dos três, a taxa real de erro está abaixo de ~5% com 95% de confiança; não prova ausência de erros.
- Dado mais forte e mensurável na população inteira (não só amostra): em 600 itens do lote-0021, palavras absolutas (sempre, nunca, apenas, qualquer, todo, nenhum...) aparecem em 0,41 distratores por item contra 0,02 na alternativa correta (cerca de 20x). Isso é pista involuntária sistemática.
- Rótulo de dificuldade inflado: dos 9 itens rotulados "difícil" na amostra, 7 são de nível real médio ou fácil (2 de 9 sustentam o rótulo). No lote-0021, 118 de 600 itens (20%) estão rotulados difícil, e dos 3 desse rótulo na amostra (#2, #7, #13), nenhum exigia mais de dois passos (#2 e #13 exigiam um).

## 2. Método e limites

1. Seleção: `random.seed(20261130)`. Lote-0021: 22 itens (marketing 5, psicologia 5, ética empresarial 4, política comparada 4, filosofia 2, sociologia 2) de `batches/lote-0021/autoria/*.jsonl`. Demais lotes: 1 item por matéria/lote escolhida em `estado/questoes.jsonl`: 0020 (8 matérias), 0019 (5), 0018 (4), 0017 (6), 0013 (3), 0014 (2), 0016 (2), 0015 (2), e 2 itens aleatórios de 0010, 0005 e 0001. Ids na tabela da seção 3.
2. Avaliação item a item contra: naturalidade do enunciado, plausibilidade dos distratores (erro real vs caricatura), complexidade do raciocínio, dificuldade real vs rotulada, relevância curricular, pistas (comprimento, especificidade, absolutos, termos repetidos), explicação, fidelidade ao nível de provas brasileiras e correção factual/normativa. Cálculos numéricos refeitos manualmente.
3. Classes: boa (exige raciocínio, distratores competem); aceitável (correta e utilizável, com fragilidade menor); superficial (recordação de rótulo ou conta trivial, sem discriminação); artificial (enunciado ou números com marca de gerador/modelo que a prova real evitaria); óbvia (resposta sai por senso comum ou por pistas); ridícula (distratores sem relação com o tema); erro (factual, normativo ou gabarito).
4. Estatística populacional (script de leitura, sem API): posição do gabarito, correta mais longa, absolutos, aberturas e estruturas repetidas em todos os itens dos lotes citados.
5. Limites honestos: n=60 de ~7.000 itens; 1 avaliador (eu, um modelo), sem dupla leitura humana e sem calibração com especialistas; as classes "aceitável" e "boa" têm fronteira subjetiva (provável deslocamento de ±5-8 pontos percentuais). Por matéria o n é 1-5, então taxas por matéria são só indicativas. Estratos foram escolhidos, não proporcionais: não extrapolar os percentuais globais para o acervo.
6. Referência real: não existem no repositório itens reais de ENEM/concurso utilizáveis (busca em state/ e docs/ não achou). Os arquivos `objetivas_piloto_processado.jsonl` (48 itens OpenStax, em inglês) e `v2_portugues_piloto_processado.jsonl` (45 itens: sociologia OpenStax/LibreTexts em português e "LEIA!") são recursos abertos de livros didáticos, não bancas brasileiras. Servem para comparar estilo, não nível de prova. Inspecionei 20 itens (10 de cada) por amostragem com a mesma semente; não reproduzo texto.

## 3. Amostra e classificação

| # | id | matéria | lote | dif. rotulada | classe | justificativa |
|---|----|---------|------|---------------|--------|---------------|
| 0 | L21-0021-marketing-prod-098 | marketing | 0021 | medio | aceitavel | Caso natural e distratores legítimos do campo; o enunciado já descreve a definição, restando só nomear. |
| 1 | L21-0021-marketing-prod-018 | marketing | 0021 | facil | aceitavel | Etapas do processo de compra bem usadas; "abre três modelos" pode ser lido como busca, ambiguidade pequena. |
| 2 | L21-0021-marketing-prod-075 | marketing | 0021 | dificil | aceitavel | Conta de um passo rotulada difícil; as alternativas trazem o raciocínio ("resultado de..."), denunciando o erro de cada uma. |
| 3 | L21-0021-marketing-prod-008 | marketing | 0021 | medio | aceitavel | Contraste transacional x relacionamento bem montado, mas dois distratores (produção, societal) não competem. |
| 4 | L21-0021-marketing-prod-043 | marketing | 0021 | medio | boa | Caso concreto com a característica certa (perecibilidade) e resposta em dois níveis; distratores são características reais de serviços. |
| 5 | L21-0021-psicologia-prod-045 | psicologia | 0021 | medio | superficial | Erikson com a pista identitária no próprio enunciado; teste de rótulo, sem raciocínio. |
| 6 | L21-0021-psicologia-prod-039 | psicologia | 0021 | medio | boa | Experimento-cenário e previsão pela teoria; bom nível de aplicação, distratores plausíveis. |
| 7 | L21-0021-psicologia-prod-012 | psicologia | 0021 | dificil | boa | Dois passos (identificar doença e prever efeito); distratores B e C são caricatos mas o item exige raciocínio. |
| 8 | L21-0021-psicologia-prod-093 | psicologia | 0021 | medio | obvia | O enunciado dá o nome da resposta; "efeito de Taylor" não existe como conceito. |
| 9 | L21-0021-psicologia-prod-085 | psicologia | 0021 | medio | aceitavel | Cenário claro, técnica clássica; fácil de identificar pela descrição, distratores mistos. |
| 10 | L21-0021-etica_empresarial-prod-095 | etica_empresarial | 0021 | medio | obvia | Três distratores se desqualificam sozinhos ("ausência de efeito", "melhor indicador"); a correta é a única hedgeada ("pode prejudicar"). |
| 11 | L21-0021-etica_empresarial-prod-085 | etica_empresarial | 0021 | medio | obvia | Qualquer leitor acerta pelo senso comum; A, C e D descrevem condutas inócuas. |
| 12 | L21-0021-etica_empresarial-prod-082 | etica_empresarial | 0021 | facil | obvia | Promessa de cura sem prova: não há competição entre alternativas; teste de senso comum, não de ética em marketing. |
| 13 | L21-0021-etica_empresarial-prod-087 | etica_empresarial | 0021 | dificil | obvia | Dilema sem tensão real: três alternativas são antiéticas por evidência; rótulo "difícil" injustificado. |
| 14 | L21-0021-politica_comparada-prod-022 | politica_comparada | 0021 | facil | aceitavel | Fato básico e correto, bem contextualizado com números; um distrator absurdo, os demais plausíveis. |
| 15 | L21-0021-politica_comparada-prod-040 | politica_comparada | 0021 | medio | aceitavel | Fato correto de nível adequado; a especificidade da correta denuncia o gabarito. |
| 16 | L21-0021-politica_comparada-prod-001 | politica_comparada | 0021 | facil | aceitavel | Definição weberiana canônica; adequado ao nível fácil, sem raciocínio. |
| 17 | L21-0021-politica_comparada-prod-085 | politica_comparada | 0021 | medio | boa | Lógica da ação coletiva bem explorada; C é distrator sutil e realista; A e D mais fracos. |
| 18 | L21-0021-filosofia-prod-027 | filosofia | 0021 | medio | boa | Cada alternativa remete a uma escola pré-socrática; bom item de vestibular. |
| 19 | L21-0021-filosofia-prod-013 | filosofia | 0021 | medio | obvia | Pistas de comprimento e de absolutos tornam a correta identificável sem conhecer Maquiavel. |
| 20 | L21-0021-sociologia-prod-096 | sociologia | 0021 | medio | obvia | O enunciado entrega as três propriedades; A, C e D contradizem o próprio enunciado. |
| 21 | L21-0021-sociologia-prod-084 | sociologia | 0021 | medio | ridicula | Três alternativas são exemplos de método empírico sem relação com ideologia; acerta-se por exclusão trivial. |
| 22 | L20-0020-matematica-prod-031 | matematica | 0020 | medio | aceitavel | Média ponderada correta; mostrar a média como fração é pouco natural em prova; distratores razoáveis (moda). |
| 23 | L20-0020-fisica-prod-044 | fisica | 0020 | facil | boa | Conversão de unidades e fórmula, com erros típicos como distratores (omitir 1/2, não converter km/h). |
| 24 | L20-0020-historia-prod-081 | historia | 0020 | dificil | obvia | Resposta sai do senso comum sobre o New Deal; rótulo difícil não se sustenta. |
| 25 | L20-0020-portugues-prod-049 | portugues | 0020 | medio | superficial | Testa o rótulo do conectivo, não leitura; o enunciado já pede "consequência". |
| 26 | L20-0020-quimica-prod-034 | quimica | 0020 | facil | aceitavel | Nox de oxiânion de cloro correto e distratores plausíveis; fácil, com informação suficiente no enunciado. |
| 27 | L20-0020-dir_militar-prod-010 | dir_militar | 0020 | medio | boa | Texto constitucional (art. 143, §2º) fiel, com distrator do §1º plausível; nível de concurso. |
| 28 | L20-0020-criminologia-prod-075 | criminologia | 0020 | medio | superficial | Pergunta a "lógica central" do SUSP; dois distratores plausíveis, mas a correta é a única com vocabulário de gestão. |
| 29 | L20-0020-geografia-prod-066 | geografia | 0020 | dificil | boa | Contextualização boa e distrator D (subducção) plausível; correto e adequado ao vestibular. |
| 30 | L19-0019-engenharia_software-prod-037 | engenharia_software | 0019 | facil | aceitavel | Distratores são categorias reais de teste; fácil e correto. |
| 31 | L19-0019-psicologia_educacao-prod-040 | psicologia_educacao | 0019 | dificil | aceitavel | Boa ideia (material bom, aluno sem disposição), mas A e B têm marcas absolutas. |
| 32 | L19-0019-contabilidade_custos-prod-002 | contabilidade_custos | 0019 | medio | boa | Distinção investimento x custo x despesa bem aplicada a caso; distrator A é o erro real do aluno. |
| 33 | L19-0019-pedagogia-prod-005 | pedagogia | 0019 | medio | boa | Citação de Durkheim e correntes pedagógicas plausíveis como distratores; nível adequado. |
| 34 | L19-0019-politicas_publicas-prod-013 | politicas_publicas | 0019 | medio | boa | Quatro conceitos reais de políticas públicas, alternativas equilibradas; bom. |
| 35 | lote-0018-gerador_a-051 | dir_trabalho | 0018 | medio | aceitavel | Cálculo CLT correto, distratores nascem de erros reais; enunciado robótico e instanciado de gerador. |
| 36 | lote-0018-gerador_a-421 | geografia | 0018 | medio | aceitavel | Cálculo correto de crescimento vegetativo, com migração como armadilha legítima. |
| 37 | lote-0018-gerador_a-093 | dir_tributario | 0018 | facil | aceitavel | Cálculo correto pelo art. 161 §1º CTN; distratores nascem de erros reais; contexto artificial. |
| 38 | lote-0018-gerador_a-332 | afo | 0018 | dificil | boa | Aplicação correta do art. 43 §§3-4 da Lei 4.320; tarefa típica de concurso. |
| 39 | lote-0017-gerador_a-273 | fisica | 0017 | medio | aceitavel | Conservação de momento correta e distratores plausíveis; item escolar padrão. |
| 40 | lote-0017-gerador_a-265 | biologia | 0017 | medio | boa | Hardy-Weinberg com 2pq correto; distratores de erros reais; sufixo "(s)" artefato de gerador. |
| 41 | lote-0017-gerador_a-127 | dir_penal | 0017 | facil | superficial | Concurso material resume-se a somar 54+18; o raciocínio jurídico é mínimo. |
| 42 | lote-0017-gerador_a-373 | adm_materiais | 0017 | medio | aceitavel | Curva ABC correta, mas ordenação de 12 itens é mais tarefa de planilha que de raciocínio. |
| 43 | lote-0017-gerador_a-042 | saude_publica_sus | 0017 | medio | aceitavel | Prevalência correta, com armadilha legítima (casos novos); unidade pouco usual para hanseníase. |
| 44 | lote-0017-gerador_a-476 | educacao_fisica | 0017 | medio | superficial | Karvonen aplicado com duas subtrações; sem interpretação fisiológica. |
| 45 | lote-0013-v11-812 | raciocinio_logico | 0013 | medio | artificial | Quebra-cabeça válido, mas cenário clonado entre lotes e com artefatos de modelo. |
| 46 | lote-0013-v11-1033 | estatistica | 0013 | medio | aceitavel | Quartis corretos com método dado; conjunto numérico sem contexto. |
| 47 | lote-0013-v11-956 | matematica_financeira | 0013 | dificil | boa | Payback descontado corretamente verificável; distrator de payback simples é erro real. |
| 48 | lote-0014-v10-400 | fisica | 0014 | medio | aceitavel | Cálculo correto de harmônico; frase quebrada. |
| 49 | lote-0014-v10-071 | matematica | 0014 | medio | artificial | Distância ponto-reta correta (33/17); uma prova real escolheria números que dão resposta limpa. |
| 50 | lote-0016-gerador_a-220 | quimica | 0016 | medio | aceitavel | Estequiometria correta; enunciado excessivamente guiado. |
| 51 | lote-0016-gerador_a-009 | raciocinio_logico | 0016 | medio | aceitavel | Lógica de verdade/mentira correta, mas cenário clonado em lotes diferentes. |
| 52 | L15-0015-redacao_oficial-prod-005 | redacao_oficial | 0015 | medio | aceitavel | Concisão com polidez bem testada; C plausível, A e D caricatos. |
| 53 | L15-0015-atualidades-prod-040 | atualidades | 0015 | facil | obvia | Pix: três distratores são absurdos; fácil e correto. |
| 54 | L10-gerador_a-312 | matematica_financeira | 0010 | medio | boa | Taxa real (Fisher) correta com erros clássicos como distratores. |
| 55 | L10-gerador_a-670 | logica_programacao | 0010 | facil | aceitavel | Trace de laço com distratores de erros comuns; adequado. |
| 56 | L5-rc0005-engenharia_software_rec1-002 | engenharia_software | 0005 | facil | superficial | Definição reconhecível; A e D descrevem a mesma coisa. |
| 57 | L5-0005-governanca_ti-prod-020 | governanca_ti | 0005 | medio | obvia | Definição de SLA com distratores fora do assunto; explicação não explica. |
| 58 | L1-dirII-027 | dir_trabalho | 0001 | dificil | boa | Aplicação correta da CLT art. 71 §4º pós-reforma com cálculo; distratores representam interpretações reais. |
| 59 | L1-gest-025 | licitacoes_contratos | 0001 | medio | boa | Distratores são outros princípios da mesma lei; correto e de nível de concurso. |

## 4. Taxas

Por origem:

| Estrato | n | boa | aceitável | superficial | artificial | óbvia | ridícula | erro |
|---|---|---|---|---|---|---|---|---|
| lote-0021 autoral (humanas/normativas novas) | 22 | 5 | 8 | 1 | 0 | 7 | 1 | 0 |
| lotes 0019-0020 autorais | 13 | 6 | 4 | 2 | 0 | 1 | 0 | 0 |
| geradores 0013-0018 (numéricos) | 17 | 3 | 10 | 2 | 2 | 0 | 0 | 0 |
| legados 0001/0005/0010/0015 | 8 | 3 | 2 | 1 | 0 | 2 | 0 | 0 |
| total | 60 | 17 | 24 | 6 | 2 | 10 | 1 | 0 |

Por matéria nova do lote-0021 (n muito pequeno, indicativo):

| Matéria | n | boa | aceitável | superficial/óbvia/ridícula |
|---|---|---|---|---|
| marketing | 5 | 1 | 4 | 0 |
| psicologia | 5 | 2 | 1 | 2 |
| ética empresarial | 4 | 0 | 0 | 4 |
| política comparada | 4 | 1 | 3 | 0 |
| filosofia | 2 | 1 | 0 | 1 |
| sociologia | 2 | 0 | 0 | 2 |

Leitura: marketing e política comparada estão em bom nível; ética empresarial (4/4 óbvias) e sociologia (2/2) são o ponto crítico. Filosofia e psicologia são heterogêneas.

Sinais quantitativos da população (todos os itens):

| Lote | n | correta é a mais longa (acaso ~25%) | gabarito A/B/C/D (%) | stems distintos / n | observação |
|---|---|---|---|---|---|
| 0021 autoral | 600 | 28,8% | 26/25/25/25 | 1,00 | absolutos 0,41 por item nos distratores, 0,02 na correta |
| 0019 | 900 | 27,3% | 31/22/24/24 | 0,99 | A sobre-representada (31%) |
| 0020 | 1000 | 16,2% | 25/25/25/25 | 0,98 | 26 itens abrem com "Assinale a frase" |
| 0015 | 480 | 23,1% | 25/25/25/25 | n/d | |
| 0005 | 1459 | 27,7% | 25/25/26/25 | n/d | |
| 0001 | 340 | 14,4% | 25/25/26/25 | n/d | |
| 0013 | 1120 | 2,9% | 25/25/25/25 | 0,03 | 38 estruturas de enunciado |
| 0014 | 1120 | 2,1% | 25/25/25/25 | 0,03 | 35 estruturas |
| 0016 | 447 | 2,0% | 25/25/25/25 | 0,05 | 22 estruturas |
| 0017 | 690 | 3,3% | 25/25/25/25 | 0,14 | 95 estruturas |
| 0018 | 440 | 2,0% | 25/25/25/25 | 0,09 | 39 estruturas |
| 0010 | 1248 | 0,1% | 25/25/25/25 | n/d | 150 itens por abertura |

"stems distintos" = aberturas de 7 palavras com números normalizados. Nos geradores os valores confirmam uma produção por modelos com muitas instâncias: 1.120 itens em 38 estruturas, e as 1.120 explicações trazem a mesma frase "erros comuns de raciocínio". Isso é pedagogicamente aceitável para treino de cálculo (a variação numérica produz prática real), mas não pode ser contado como diversidade de itens nem alimentar métricas de cobertura de "tipos de questão".

O lote-0021 e 0019 mostram a correta mais longa em 27-29% (levemente acima do acaso; o desvio é pequeno, mas combinado com hedge e especificidade já permite acerto por técnica de prova). Nos lotes 0001/0020 o viés é inverso (a correta raramente é a mais longa), o que sugere que o protocolo antigo já equalizava comprimento e o recente deixou de fazê-lo.

## 5. Comparação com a referência (OpenStax/LibreTexts/LEIA)

- Naturalidade: os itens de referência são curtos, de formulação direta ("Qual é...", lacuna) e com alternativas de uma a poucas palavras. Os autorais têm enunciados mais ricos e mais "de prova", com cenário; isso é ponto a favor deles quando funciona (marketing, política comparada, direito).
- Distratores: nas referências os distratores são termos paralelos do mesmo campo (monogenéticos x tremátodes x cestódeos). Nos autorais do lote-0021 os distratores costumam ser frases longas com justificativa embutida ("X, pois Y"), em que o erro está na justificativa; isso torna cada distrator uma afirmação falsa, mais fácil de eliminar do que um termo vizinho plausível. A referência é mais simples, mas seus distratores competem; vários autorais de humanas não competem.
- Raciocínio: as referências são em maioria de recordação de um passo (nível de verificação de leitura). Os autorais de exatas e direito (CLT, CTN, AFO, payback) são claramente mais exigentes que a referência e próximos de concurso; os de humanas do lote-0021 têm nível de referência ou abaixo, em itens como #11, #12, #21.
- Explicação: as referências não trazem explicação de distratores (a do projeto é autoral, separada). As explicações do lote-0021 são boas (analisam cada alternativa); as dos geradores são corretas porém mecânicas; houve 1 de 60 (#57) com conselho genérico de estudo no lugar de explicação.
- Conclusão sobre nível: nada na amostra permite afirmar fidelidade ao nível ENEM (que exige texto-base, interdisciplinaridade e leitura) ou ao de concursos de alto nível; os autorais de humanas ficam próximos de verificações de livro-texto. Os de exatas/normativas com cálculo aproximam-se de concursos de nível médio/superior.

## 6. Padrões sistêmicos

1. Distratores caricatos em ética, sociologia e parte de psicologia/história: a opção errada é a negação absurda do enunciado ("ausência de efeito prático", "medir altura da turma"). Fator comum: o redator constrói a correta primeiro e depois "fabrica" três erros por oposição, em vez de partir de equívocos reais de aluno.
2. Absolutos e hedge assimétricos: distratores com "sempre/nunca/qualquer/todo/apenas/sem limite" (0,41 por item) e a correta com ressalvas ("pode", "principalmente"). Pista de técnica de prova.
3. Enunciado que define o conceito e depois pergunta pelo conceito (Durkheim, Marx, Hawthorne, caixa-preta, conectivo "de consequência"): a resposta sai por casamento de palavras.
4. Rótulo "difícil" sem dificuldade (7 de 9 na amostra; 20% do lote-0021 está como difícil). Isso distorce qualquer adaptação por nível no app.
5. Estrutura repetida nos geradores (0,03-0,14 estruturas por item) e cenários clonados entre lotes ("janela do laboratório" em 0013 e 0016). Artefatos visíveis: "indivíduo(s)", "declaração(ões)", "o valor correto é X", concordância ("duas ... é").
6. Alternativas numéricas e métodos entregues: itens como #2 com alternativas "resultado de 12.000 dividido por..." entregam o raciocínio de cada erro.
7. Desalinhamento de matéria: SUSP em "criminologia" (#28), sociologia misturada à filosofia no mesmo lote de humanas. Relevância curricular depende de mapeamento correto de matéria/tópico.
8. Qualidade alta onde o item parte de um caso com decisão de dois passos e de erros de aluno reais: marketing (perecibilidade), política comparada (Olson), direito aplicado (CLT 71 §4º, Lei 14.133), AFO, payback descontado. Esse é o padrão a replicar.

## 7. Recomendações de protocolo

Parar de:
- redigir distratores por negação do enunciado; parar de aceitar distrator que o revisor descartaria sem ler o enunciado;
- usar absolutos em distratores sem usá-los também na correta; e de hedgear apenas a correta;
- repetir no enunciado a definição do conceito pedido; e de nomear no enunciado o termo que é a resposta;
- rotular "difícil" por assunto; e de aprovar rótulo sem teste de passos;
- contar instâncias de gerador como itens independentes em cobertura e diversidade.

Começar a:
- exigir, por item, uma justificativa de distrator do tipo "erro real de aluno que escolhe isso" (equivalente à explicação que já existe, mas escrita antes das alternativas);
- aplicar um teste cego curto: um segundo especialista (ou modelo diferente) responde o item sem ver o gabarito e sem o enunciado completo; itens acertados só pelas alternativas (resposta sem o enunciado) são devolvidos;
- usar rubrica de dificuldade objetiva: fácil = 1 passo/recordação; médio = 2 passos ou aplicação a caso; difícil = 3 passos ou integração de dois conceitos, com limite (por exemplo, no máximo 10% difícil por matéria) e auditoria por amostra;
- equalizar comprimento e estrutura das alternativas (mesmo formato, sem "X, pois Y" em apenas algumas), e checar mecanicamente: correta mais longa acima de 30% por matéria, absolutos nos distratores acima de 0,15 por item, gabarito fora de 22-28% por posição;
- exigir texto-base ou dados em itens que pretendam nível ENEM, e marcar a categoria (ENEM/vestibular/concurso) só quando o formato corresponder;
- em geradores, limitar o número de instâncias por família (por exemplo, 10-15), randomizar o contexto (substantivos, ordem de dados, tipo de pergunta) e remover os artefatos "(s)", "(ões)" e a frase fixa de explicação; revisar manualmente 3 instâncias por família;
- reescrever ou descartar, como lote de correção, os itens de ética empresarial e sociologia do lote-0021 na faixa óbvia/ridícula antes de qualquer promoção; refazer o mapeamento de matéria dos itens normativos como #28;
- registrar uma baseline de referência de bancas reais (ENEM/FGV/CESPE/FCC em uso permitido) em recurso próprio para calibrar nível: hoje a comparação só existe com livros didáticos.

Prioridade sugerida: (1) reescrita do lote-0021 humanas óbvio/ridículo e checagem mecânica de absolutos/comprimento; (2) rubrica e auditoria de dificuldade; (3) teto de instâncias por família nos geradores; (4) baseline real de bancas.

## 8. Incerteza

- Os percentuais são estimativas de uma amostra pequena e estratificada, com 1 avaliador; os intervalos são aproximados.
- Itens verificados à mão: ~20 numéricos e ~10 normativos; os demais por conhecimento de área, sem consulta externa nesta rodada (sem rede/API), então citações exatas de lei devem passar por conferência humana antes de publicar.
- A conclusão de "nível ENEM/concurso" é qualitativa; falta baseline real. Nada foi promovido, descartado ou alterado nos estados.
