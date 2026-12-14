# Lote T-quimica-01 — teoria de Química

Fundamentos da Química, estrutura atômica (prótons, nêutrons, elétrons, íons, isótopos), modelos atômicos (Dalton, Thomson, Rutherford, Bohr), tabela periódica (períodos, famílias, classificação, gases nobres, alcalinos, halogênios, propriedades periódicas) e Ligações e Estrutura. 21 nós, 22 fichas.

- Fichas: 22 (planejadas: 22), locale pt-BR, contrato 1.1.0, quantidade por nó igual à do lote congelado.
- Estado editorial de todas: `review_state = rascunho`, `requires_human_review = true`, `published = false`. Nada foi publicado nem enviado ao Supabase.
- Categorias e `catalog_node_id`: copiados do lote congelado do pacote de 12/12/2026; nenhum nó ou categoria inventado.
- Validação (`contratos/validate_batch.py`, pacote e repositório): 22 registros, 0 erros, 0 avisos. Relatório: `relatorios/T-quimica-01/relatorio_validacao.md`. Validação conjunta: `relatorios/conjunto-quimica/`.
- Commits feitos por script que só envia quando os dois validadores retornam 0 erros e 0 avisos.
- Conferência: Equacoes conferidas por contagem de atomos e de carga em Python; formulas moleculares, massas molares e centros quirais conferidos com RDKit; concentracoes, diluicoes, misturas, titulacao, leis dos gases, entalpias (Hess, formacao), Kc, pH (fortes, fracos, Kw a 25 °C e dependencia da temperatura), Nox, configuracoes eletronicas, massas atomicas medias e energia de transicao do hidrogenio conferidos em Python. O raciocinio e as condicoes de validade foram revistos junto com os numeros. Conferencia automatica nao substitui revisao humana.
- Similaridade (Jaccard 4-gramas): máx. 0.031 entre fichas de Química; 0.004 contra as 250 originais; 0.012 contra Física; 0.003 contra Matemática; 0.02 contra Biologia.
- Referências: 'verificada' = pagina aberta nesta sessao e titulo/subtitulos (ou definicao) conferidos como pertinentes ao tema; as afirmacoes especificas de cada ficha nao foram conferidas linha a linha contra a fonte. Paginas da OpenStax Organic Chemistry sem subtitulos internos tiveram conferido apenas o titulo da secao. 'parcial' = localizada por busca, pagina nao aberta.

## Fichas

| id | nó | título | palavras | refs |
|---|---|---|---|---|
| TQ01-quimica-0001 | Fundamentos da Química | Fundamentos da Química: matéria, substâncias, misturas e transformações | 842 | 2 |
| TQ01-quimica-0002 | Fundamentos da Química > Estrutura atômica | Estrutura atômica: partículas, número atômico e número de massa | 762 | 1 |
| TQ01-quimica-0003 | Fundamentos da Química > Estrutura atômica > Prótons | Prótons: número atômico e identidade do elemento | 770 | 2 |
| TQ01-quimica-0004 | Fundamentos da Química > Estrutura atômica > Nêutrons | Nêutrons: número de massa e estabilidade do núcleo | 737 | 2 |
| TQ01-quimica-0005 | Fundamentos da Química > Estrutura atômica > Elétrons | Elétrons: níveis, subníveis, orbitais e distribuição eletrônica | 896 | 2 |
| TQ01-quimica-0006 | Fundamentos da Química > Estrutura atômica > Íons (cátion e ânion) | Íons: formação de cátions e ânions | 775 | 2 |
| TQ01-quimica-0007 | Fundamentos da Química > Estrutura atômica > Isótopos | Isótopos, isóbaros, isótonos e massa atômica | 778 | 2 |
| TQ01-quimica-0008 | Fundamentos da Química > Modelos atômicos | Modelos atômicos: como e por que os modelos mudaram | 850 | 2 |
| TQ01-quimica-0009 | Fundamentos da Química > Modelos atômicos > Dalton | Modelo de Dalton e as leis ponderais | 764 | 1 |
| TQ01-quimica-0010 | Fundamentos da Química > Modelos atômicos > Thomson | Modelo de Thomson e a descoberta do elétron | 723 | 1 |
| TQ01-quimica-0011 | Fundamentos da Química > Modelos atômicos > Rutherford | Modelo de Rutherford e o núcleo atômico | 731 | 1 |
| TQ01-quimica-0012 | Fundamentos da Química > Modelos atômicos > Bohr | Modelo de Bohr: níveis de energia, espectros e limitações | 828 | 2 |
| TQ01-quimica-0013 | Fundamentos da Química > Tabela periódica | Tabela periódica: organização e relação com a distribuição eletrônica | 809 | 3 |
| TQ01-quimica-0014 | Fundamentos da Química > Tabela periódica > Períodos | Períodos da tabela periódica | 755 | 2 |
| TQ01-quimica-0015 | Fundamentos da Química > Tabela periódica > Famílias | Famílias (grupos) da tabela periódica | 766 | 2 |
| TQ01-quimica-0016 | Fundamentos da Química > Tabela periódica > Metais, ametais e semimetais | Metais, ametais e semimetais | 766 | 2 |
| TQ01-quimica-0017 | Fundamentos da Química > Tabela periódica > Gases nobres | Gases nobres | 794 | 2 |
| TQ01-quimica-0018 | Fundamentos da Química > Tabela periódica > Metais alcalinos | Metais alcalinos | 741 | 2 |
| TQ01-quimica-0019 | Fundamentos da Química > Tabela periódica > Halogênios | Halogênios | 790 | 1 |
| TQ01-quimica-0020 | Fundamentos da Química > Tabela periódica > Propriedades periódicas | Propriedades periódicas: raio, energia de ionização, afinidade eletrônica e eletronegatividade | 1050 | 2 |
| TQ01-quimica-0021 | Ligações e Estrutura | Ligações químicas: iônica, covalente e metálica | 1069 | 4 |
| TQ01-quimica-0022 | Ligações e Estrutura | Geometria molecular, polaridade e forças intermoleculares | 1028 | 2 |

## Decisões de mapeamento

- Fundamentos da Quimica (no raiz): materia, estados, substancias e misturas, fenomenos e separacao de misturas.
- Estrutura atomica (no-pai): particulas, Z, A, notacao e semelhancas atomicas; distribuicao eletronica ficou em Eletrons e isotopos/massa atomica em Isotopos.
- Modelos atomicos (no-pai): linha do tempo e limitacoes; filhos aprofundam cada modelo. Bohr apresentado como etapa historica, com o modelo quantico atual.
- Tabela periodica (no-pai): organizacao e blocos; filhos tratam periodos, familias, classificacao, gases nobres, alcalinos, halogenios e propriedades periodicas.
- Ligacoes e Estrutura (2 fichas): tipos de ligacao (ionica, covalente, metalica); geometria, polaridade e forcas intermoleculares.

## Pendências

- Revisao humana de conteudo de todas as fichas (nenhuma revisao por IA equivale a aprovacao).
- Confirmar a convencao sobre semimetais (com ou sem a classe) e a convencao de sinal da afinidade eletronica.
- Conferir valores numericos de propriedades fisicas (pontos de fusao e ebulicao, densidades) contra tabela de referencia adotada pela curadoria.
