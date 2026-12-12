# Lote T-biologia-01 — teoria de Biologia

Citologia (tipos celulares, composição química), membrana plasmática e transportes, organelas, genética molecular, biotecnologia e conceitos fundamentais de genética. 24 nós, 26 fichas.

- Fichas: 26 (planejadas: 26), locale pt-BR, contrato 1.1.0, quantidade por nó igual à do lote congelado.
- Estado editorial de todas: `review_state = rascunho`, `requires_human_review = true`, `published = false`. Nada foi publicado nem enviado ao Supabase.
- Categorias e `catalog_node_id`: copiados do lote congelado do pacote de 12/12/2026; nenhum nó ou categoria inventado.
- Validação (`contratos/validate_batch.py`, pacote e repositório): 26 registros, 0 erros, 0 avisos. Relatório: `relatorios/T-biologia-01/relatorio_validacao.md`. Validação conjunta dos três lotes: `relatorios/conjunto-biologia/`.
- Cálculos genéticos, probabilísticos e numéricos conferidos em Python.
- Similaridade (Jaccard 4-gramas): máx. 0.023 entre fichas de Biologia; 0.006 contra as 250 existentes; 0.003 contra os lotes novos de Física e Matemática.
- Referências: 'verificada' = pagina aberta nesta sessao e titulo/subtitulos da secao conferidos como pertinentes ao tema; as afirmacoes especificas de cada ficha nao foram conferidas linha a linha contra a fonte. 'parcial' = localizada por busca, pagina nao aberta.

## Fichas

| id | nó | título | palavras | refs |
|---|---|---|---|---|
| TB01-biologia-0001 | Citologia | Citologia: teoria celular, células procarióticas e eucarióticas, animal e vegetal | 816 | 2 |
| TB01-biologia-0002 | Citologia | Composição química da célula: água, sais, carboidratos, lipídios, proteínas e enzimas | 882 | 2 |
| TB01-biologia-0003 | Citologia > Membrana plasmática | Membrana plasmática: modelo do mosaico fluido e visão geral do transporte | 754 | 2 |
| TB01-biologia-0004 | Citologia > Membrana plasmática > Difusão | Difusão simples e facilitada | 768 | 1 |
| TB01-biologia-0005 | Citologia > Membrana plasmática > Osmose | Osmose e tonicidade em células animais e vegetais | 744 | 2 |
| TB01-biologia-0006 | Citologia > Membrana plasmática > Transporte ativo | Transporte ativo primário e secundário: bomba de sódio e potássio | 806 | 1 |
| TB01-biologia-0007 | Citologia > Membrana plasmática > Endocitose | Endocitose: fagocitose, pinocitose e endocitose mediada por receptor | 666 | 1 |
| TB01-biologia-0008 | Citologia > Membrana plasmática > Exocitose | Exocitose: secreção e renovação da membrana | 624 | 2 |
| TB01-biologia-0009 | Citologia > Organelas | Organelas: visão integrada do citoplasma e do sistema de endomembranas | 770 | 3 |
| TB01-biologia-0010 | Citologia > Organelas > Núcleo | Núcleo: envoltório nuclear, cromatina, cromossomos e nucléolo | 718 | 2 |
| TB01-biologia-0011 | Citologia > Organelas > Ribossomos | Ribossomos: estrutura e síntese de proteínas | 633 | 2 |
| TB01-biologia-0012 | Citologia > Organelas > Retículo endoplasmático | Retículo endoplasmático rugoso e não granuloso | 625 | 1 |
| TB01-biologia-0013 | Citologia > Organelas > Complexo golgiense | Complexo golgiense: processamento, endereçamento e secreção | 651 | 1 |
| TB01-biologia-0014 | Citologia > Organelas > Lisossomos | Lisossomos: digestão intracelular e autofagia | 616 | 2 |
| TB01-biologia-0015 | Citologia > Organelas > Mitocôndrias | Mitocôndrias e respiração celular | 728 | 2 |
| TB01-biologia-0016 | Citologia > Organelas > Cloroplastos | Cloroplastos e fotossíntese | 725 | 2 |
| TB01-biologia-0017 | Citologia > Organelas > Centríolos | Centríolos, centrossomo, cílios e flagelos | 654 | 2 |
| TB01-biologia-0018 | Genética e Biotecnologia | Genética molecular: DNA, RNA, replicação, transcrição, tradução e mutação | 846 | 4 |
| TB01-biologia-0019 | Genética e Biotecnologia | Biotecnologia: DNA recombinante, PCR, transgênicos, clonagem e edição gênica | 899 | 1 |
| TB01-biologia-0020 | Genética e Biotecnologia > Conceitos fundamentais | Conceitos fundamentais de genética: visão integrada | 809 | 2 |
| TB01-biologia-0021 | Genética e Biotecnologia > Conceitos fundamentais > Gene | Gene: definição, estrutura e expressão | 720 | 2 |
| TB01-biologia-0022 | Genética e Biotecnologia > Conceitos fundamentais > Alelo | Alelos: origem, dominância e alelos múltiplos | 742 | 1 |
| TB01-biologia-0023 | Genética e Biotecnologia > Conceitos fundamentais > Genótipo | Genótipo: notação, determinação e cruzamento-teste | 646 | 2 |
| TB01-biologia-0024 | Genética e Biotecnologia > Conceitos fundamentais > Fenótipo | Fenótipo: interação entre genótipo e ambiente | 672 | 1 |
| TB01-biologia-0025 | Genética e Biotecnologia > Conceitos fundamentais > Homozigoto | Homozigoto: linhagens puras e gametas | 608 | 2 |
| TB01-biologia-0026 | Genética e Biotecnologia > Conceitos fundamentais > Heterozigoto | Heterozigoto: portadores, gametas e vantagem do heterozigoto | 761 | 2 |

## Decisões de mapeamento

- Citologia (2 fichas): tipos celulares (procarioticas/eucarioticas, animal/vegetal) e composicao quimica da celula, que nao tem no proprio.
- Membrana plasmatica e Organelas (nos-pai): visao integrada; nos filhos aprofundam cada transporte e cada organela.
- Mitocondrias e Cloroplastos incluem respiracao celular e fotossintese, que nao tem nos proprios.
- Genetica e Biotecnologia (2 fichas): genetica molecular (DNA, RNA, replicacao, transcricao, traducao, mutacao) e biotecnologia.
- Conceitos fundamentais (no-pai): mapa integrado dos termos; nos filhos aprofundam cada conceito.

## Pendências

- Revisao humana de conteudo de todas as fichas (nenhuma revisao por IA equivale a aprovacao).
- Conferir numeros sujeitos a atualizacao (rendimento de ATP, estimativas de genes humanos) e a mencao a orgao federal de biosseguranca.
