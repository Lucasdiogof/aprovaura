# Lote T-quimica-02 — teoria de Química

Soluções, Físico-Química (gases e termoquímica; cinética, equilíbrio e pH), Química Inorgânica (ácidos e bases; sais, óxidos, reações e Nox), Química Orgânica (carbono, cadeias, funções, nomenclatura, isomeria, reações, polímeros) e Química Ambiental e Cotidiano. 21 nós, 24 fichas.

- Fichas: 24 (planejadas: 24), locale pt-BR, contrato 1.1.0, quantidade por nó igual à do lote congelado.
- Estado editorial de todas: `review_state = rascunho`, `requires_human_review = true`, `published = false`. Nada foi publicado nem enviado ao Supabase.
- Categorias e `catalog_node_id`: copiados do lote congelado do pacote de 12/12/2026; nenhum nó ou categoria inventado.
- Validação (`contratos/validate_batch.py`, pacote e repositório): 24 registros, 0 erros, 0 avisos. Relatório: `relatorios/T-quimica-02/relatorio_validacao.md`. Validação conjunta: `relatorios/conjunto-quimica/`.
- Commits feitos por script que só envia quando os dois validadores retornam 0 erros e 0 avisos.
- Conferência: Equacoes conferidas por contagem de atomos e de carga em Python; formulas moleculares, massas molares e centros quirais conferidos com RDKit; concentracoes, diluicoes, misturas, titulacao, leis dos gases, entalpias (Hess, formacao), Kc, pH (fortes, fracos, Kw a 25 °C e dependencia da temperatura), Nox, configuracoes eletronicas, massas atomicas medias e energia de transicao do hidrogenio conferidos em Python. O raciocinio e as condicoes de validade foram revistos junto com os numeros. Conferencia automatica nao substitui revisao humana.
- Similaridade (Jaccard 4-gramas): máx. 0.031 entre fichas de Química; 0.004 contra as 250 originais; 0.012 contra Física; 0.003 contra Matemática; 0.02 contra Biologia.
- Referências: 'verificada' = pagina aberta nesta sessao e titulo/subtitulos (ou definicao) conferidos como pertinentes ao tema; as afirmacoes especificas de cada ficha nao foram conferidas linha a linha contra a fonte. Paginas da OpenStax Organic Chemistry sem subtitulos internos tiveram conferido apenas o titulo da secao. 'parcial' = localizada por busca, pagina nao aberta.

## Fichas

| id | nó | título | palavras | refs |
|---|---|---|---|---|
| TQ02-quimica-0001 | Soluções | Soluções: solubilidade, saturação e unidades de concentração | 1058 | 3 |
| TQ02-quimica-0002 | Soluções | Soluções: diluição e mistura de soluções | 927 | 1 |
| TQ02-quimica-0003 | Físico-Química | Físico-Química: estudo dos gases e termoquímica | 1006 | 2 |
| TQ02-quimica-0004 | Físico-Química | Físico-Química: cinética, equilíbrio químico e pH | 1199 | 4 |
| TQ02-quimica-0005 | Química Inorgânica | Química inorgânica: ácidos e bases (definições, força e nomenclatura) | 972 | 3 |
| TQ02-quimica-0006 | Química Inorgânica | Química inorgânica: sais, óxidos, reações e número de oxidação | 934 | 2 |
| TQ02-quimica-0007 | Química Orgânica | Química orgânica: o carbono, representações e propriedades gerais | 831 | 2 |
| TQ02-quimica-0008 | Química Orgânica > Cadeias carbônicas | Cadeias carbônicas: classificação dos carbonos e das cadeias | 718 | 2 |
| TQ02-quimica-0009 | Química Orgânica > Funções orgânicas | Funções orgânicas: como identificar os grupos funcionais | 801 | 1 |
| TQ02-quimica-0010 | Química Orgânica > Funções orgânicas > Hidrocarbonetos | Hidrocarbonetos: alcanos, alcenos, alcinos, ciclos e aromáticos | 830 | 1 |
| TQ02-quimica-0011 | Química Orgânica > Funções orgânicas > Álcool | Álcoois: classificação, propriedades e usos | 761 | 1 |
| TQ02-quimica-0012 | Química Orgânica > Funções orgânicas > Fenol | Fenóis: estrutura, acidez e usos | 660 | 1 |
| TQ02-quimica-0013 | Química Orgânica > Funções orgânicas > Éter | Éteres: estrutura, propriedades e nomenclatura | 657 | 1 |
| TQ02-quimica-0014 | Química Orgânica > Funções orgânicas > Aldeído | Aldeídos: grupo formila, propriedades e exemplos | 694 | 1 |
| TQ02-quimica-0015 | Química Orgânica > Funções orgânicas > Cetona | Cetonas: carbonila entre carbonos | 649 | 1 |
| TQ02-quimica-0016 | Química Orgânica > Funções orgânicas > Ácido carboxílico | Ácidos carboxílicos: grupo carboxila, acidez e exemplos | 720 | 1 |
| TQ02-quimica-0017 | Química Orgânica > Funções orgânicas > Éster | Ésteres: esterificação, hidrólise, aromas e gorduras | 723 | 1 |
| TQ02-quimica-0018 | Química Orgânica > Funções orgânicas > Amina | Aminas: derivados da amônia e basicidade | 673 | 1 |
| TQ02-quimica-0019 | Química Orgânica > Funções orgânicas > Amida | Amidas: grupo amida, ligação peptídica e ureia | 688 | 1 |
| TQ02-quimica-0020 | Química Orgânica > Nomenclatura | Nomenclatura orgânica IUPAC: prefixo, infixo, sufixo e ramificações | 872 | 2 |
| TQ02-quimica-0021 | Química Orgânica > Isomeria | Isomeria constitucional e espacial | 860 | 2 |
| TQ02-quimica-0022 | Química Orgânica > Reações orgânicas | Reações orgânicas: substituição, adição, eliminação, oxidação e combustão | 859 | 2 |
| TQ02-quimica-0023 | Química Orgânica > Polímeros | Polímeros: adição, condensação, propriedades e reciclagem | 824 | 2 |
| TQ02-quimica-0024 | Química Ambiental e Cotidiano | Química ambiental e cotidiano: ar, água, solo e clima | 982 | 3 |

## Decisões de mapeamento

- Fisico-Quimica (2 fichas): divisao decidida a partir das familias de questoes do no no repositorio local (docs/content/GERADORES_FAMILIAS.md e tool/content/batches): gases 36, pH 16, termoquimica 16, equilibrio Kc 12, alem de questoes de cinetica. Ficha 1: estudo dos gases e termoquimica. Ficha 2: cinetica, equilibrio quimico e pH. Eletroquimica, propriedades coligativas e radioatividade nao foram encaixadas e estao em LACUNAS_CURRICULARES_QUIMICA.md.
- Solucoes (2 fichas): solubilidade, saturacao e unidades de concentracao; diluicao e mistura de solucoes (com titulacao), com a hipotese de volumes aditivos explicitada.
- Quimica Inorganica (2 fichas): acidos e bases (tres modelos, forca x concentracao, nomenclatura); sais, oxidos, reacoes e Nox (com introducao a oxirreducao).
- Quimica Organica e Funcoes organicas (nos-pai): visao integrada (carbono, representacoes e propriedades gerais; mapa de grupos funcionais); nos filhos aprofundam cada tema.
- Calculo de pH detalhado na Fisico-Quimica; a ficha de acidos e bases trata o pH de forma qualitativa e remete a ela.

## Pendências

- Revisao humana de conteudo de todas as fichas (nenhuma revisao por IA equivale a aprovacao).
- Referencia parcial: IPCC AR6 (declaracoes principais), na ficha de quimica ambiental; pagina nao aberta.
- Conferir informacoes sujeitas a mudanca: teores de etanol na gasolina, restricoes a gorduras trans e ao formaldeido, CNTP adotada pela curadoria (0 °C e 1 atm versus 1 bar).
- Confirmar a convencao de nomenclatura (but-1-eno x 1-buteno) e a regra de cadeia principal preferida pela curadoria.
