# Matriz pedagógica das trilhas iniciais

Gerada por `tool/content/learning/trails/matriz.py` a partir de `out/tracks_seed.json`, `out/cobertura.json` e do inventário de fichas. Banco consultado só com SELECT. **Nenhuma trilha está publicada**: o seed sai com `status=rascunho`, `published=false`; o campo `readiness` (extra, só para triagem) indica a situação.

## Critérios

- Todo tópico é um `catalog_nodes.id` real; questões = `servable_questions` do nó e descendentes; piso de **9 questões** servíveis por etapa de tópico ("~10"; o 9 mantém Economia/Conceitos básicos e Sociologia).
- Etapa `mixed` (teoria+prática) só existe se há ficha **mapeada** ao nó (inventário); sem ficha a etapa é `practice` com `config.only_practice=true`. Nada de teoria inventada.
- Ordem do básico ao avançado; `review` a cada 4 tópicos (5 na trilha geral; uma só revisão nas trilhas de até 5 tópicos); `assessment` final com `config.positions` de todos os tópicos. `prerequisite_positions` sempre vazio (aluno pode antecipar).
- `practice_target`: 15 (≥40 questões), 10 (≥20) ou 8; revisão 10; avaliação 20 (30 na trilha geral e de ≥12 tópicos). Minutos: 8 de leitura + 1,5/questão (revisão 12, avaliação 30/45).
- Prontidão: `candidata` = ≥50% dos tópicos com ficha mapeada **aprovada pela IA sem exigência de revisão humana**; `condicional` = ≥50% mapeadas mas menos disso elegíveis; `incompleta` = o resto (rascunho). A elegibilidade final de publicação das fichas é decidida por outro processo.

## Resumo

| trilha | categoria | etapas | tópicos | com ficha (mapeada / sem revisão humana) | questões (soma) | min. | situação |
|---|---|---|---|---|---|---|---|
| `matematica-fundamentos` | enem | 16 | 12 | 1 / 1 | 361 | 280 | RASCUNHO |
| `matematica-financeira` | concurso | 10 | 7 | 2 / 2 | 215 | 179 | RASCUNHO |
| `direito-administrativo-fundamentos` | concurso | 10 | 7 | 0 / 0 | 87 | 138 | RASCUNHO |
| `direito-constitucional-fundamentos` | concurso | 6 | 4 | 1 / 0 | 71 | 104 | RASCUNHO |
| `ti-seguranca-redes-dados` | concurso | 14 | 10 | 3 / 2 | 475 | 246 | RASCUNHO |
| `educacao-fundamentos-pedagogicos` | concurso | 19 | 14 | 8 / 6 | 630 | 417 | condicional |
| `saude-sus-fundamentos` | concurso | 5 | 3 | 3 / 0 | 106 | 119 | RASCUNHO |
| `administracao-publica-governanca` | concurso | 11 | 8 | 8 / 8 | 231 | 235 | candidata a publicar (após revisão da trilha) |
| `gestao-projetos-e-pessoas` | concurso | 12 | 9 | 9 / 9 | 264 | 257 | candidata a publicar (após revisão da trilha) |
| `economia-fundamentos` | concurso | 10 | 7 | 7 / 6 | 148 | 211 | candidata a publicar (após revisão da trilha) |
| `educacao-financeira-pessoal` | - | 9 | 6 | 6 / 5 | 130 | 191 | candidata a publicar (após revisão da trilha) |
| `filosofia-enem` | enem | 19 | 14 | 8 / 8 | 180 | 325 | candidata a publicar (após revisão da trilha) |
| `sociologia-enem` | enem | 20 | 15 | 7 / 7 | 230 | 338 | RASCUNHO |
| `concursos-administrativos-geral` | concurso | 26 | 21 | 8 / 6 | 813 | 512 | RASCUNHO |

Totais: 14 trilhas, 187 etapas, 5 candidatas, 1 condicionais, 8 rascunhos incompletos.

## Matemática: fundamentos para o ENEM (`matematica-fundamentos`)

- **Público:** Estudantes de ensino médio e candidatos ao ENEM que precisam consolidar a base de Matemática.
- **Situação:** RASCUNHO: teoria insuficiente (menos de 50% das etapas de tópico com ficha elegível)
- **Matérias:** matematica
- **Objetivos:** Operar com números, frações, decimais e potências sem erros de cálculo; Resolver problemas de razão, proporção e porcentagem; Manipular expressões algébricas, equações e inequações; Reconhecer e interpretar funções
- **Cobertura:** 12 tópicos / 16 etapas; 361 questões servíveis (mínimo por tópico 11); teoria mapeada em 1 de 12 tópicos, sem exigência de revisão humana em 1.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | practice | Números (naturais, inteiros, racionais, irracionais, reais) | 12 | 0 | 0 |
| 2 | practice | Operações básicas e ordem das operações | 11 | 0 | 0 |
| 3 | practice | Frações | 11 | 0 | 0 |
| 4 | practice | Números decimais | 13 | 0 | 0 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | practice | Potenciação e radiciação | 13 | 0 | 0 |
| 7 | practice | Divisibilidade | 51 | 0 | 0 |
| 8 | practice | Razão, proporção e porcentagem | 67 | 0 | 0 |
| 9 | practice | Expressões algébricas | 12 | 0 | 0 |
| 10 | review | Revisão: etapas 6 a 9 | - | - | - |
| 11 | practice | Produtos notáveis | 11 | 0 | 0 |
| 12 | practice | Equações | 47 | 0 | 0 |
| 13 | practice | Inequações | 33 | 0 | 0 |
| 14 | mixed | Funções | 80 | 1 | 1 |
| 15 | review | Revisão: etapas 11 a 14 | - | - | - |
| 16 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Números (naturais, inteiros, racionais, irracionais, reais); Operações básicas e ordem das operações; Frações; Números decimais; Potenciação e radiciação; Divisibilidade; Razão, proporção e porcentagem; Expressões algébricas; Produtos notáveis; Equações; Inequações.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: nenhum.
- **Para publicar:** Autoria e revisão de fichas dos tópicos 'só prática' (lista abaixo) até chegar a pelo menos metade das etapas com ficha elegível; depois revisão da trilha.

## Matemática financeira para concursos (`matematica-financeira`)

- **Público:** Candidatos a concursos (bancário, fiscal, administrativo) com prova de Matemática Financeira.
- **Situação:** RASCUNHO: teoria insuficiente (menos de 50% das etapas de tópico com ficha elegível)
- **Matérias:** matematica_financeira
- **Objetivos:** Calcular variações percentuais e juros simples e compostos; Converter taxas equivalentes, nominais e efetivas; Resolver problemas de desconto, séries de pagamento e sistemas de amortização (SAC e Price)
- **Cobertura:** 7 tópicos / 10 etapas; 215 questões servíveis (mínimo por tópico 10); teoria mapeada em 2 de 7 tópicos, sem exigência de revisão humana em 2.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | practice | Porcentagem e variação | 44 | 0 | 0 |
| 2 | practice | Juros simples | 28 | 0 | 0 |
| 3 | mixed | Juros compostos | 84 | 1 | 1 |
| 4 | practice | Descontos simples e compostos | 18 | 0 | 0 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | mixed | Taxas equivalentes, nominais e efetivas | 18 | 1 | 1 |
| 7 | practice | Séries de pagamentos | 13 | 0 | 0 |
| 8 | practice | Sistemas de amortização (SAC, Price) | 10 | 0 | 0 |
| 9 | review | Revisão: etapas 6 a 8 | - | - | - |
| 10 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Porcentagem e variação; Juros simples; Descontos simples e compostos; Séries de pagamentos; Sistemas de amortização (SAC, Price).
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: nenhum.
- **Para publicar:** Autoria e revisão de fichas dos tópicos 'só prática' (lista abaixo) até chegar a pelo menos metade das etapas com ficha elegível; depois revisão da trilha.

## Direito Administrativo: fundamentos para concursos (`direito-administrativo-fundamentos`)

- **Público:** Candidatos a concursos públicos com prova de Direito Administrativo.
- **Situação:** RASCUNHO: teoria insuficiente (menos de 50% das etapas de tópico com ficha elegível)
- **Matérias:** dir_administrativo
- **Objetivos:** Distinguir administração direta e indireta; Identificar elementos e atributos dos atos administrativos; Aplicar as regras sobre agentes públicos, improbidade e processo administrativo federal
- **Cobertura:** 7 tópicos / 10 etapas; 87 questões servíveis (mínimo por tópico 9); teoria mapeada em 0 de 7 tópicos, sem exigência de revisão humana em 0.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | practice | Organização administrativa (direta e indireta) | 10 | 0 | 0 |
| 2 | practice | Atos administrativos | 14 | 0 | 0 |
| 3 | practice | Serviços públicos e concessões | 11 | 0 | 0 |
| 4 | practice | Agentes públicos e Lei 8.112/90 | 17 | 0 | 0 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | practice | Improbidade administrativa | 12 | 0 | 0 |
| 7 | practice | Processo administrativo federal (Lei 9.784/99) | 14 | 0 | 0 |
| 8 | practice | Controle da Administração | 9 | 0 | 0 |
| 9 | review | Revisão: etapas 6 a 8 | - | - | - |
| 10 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Organização administrativa (direta e indireta); Atos administrativos; Serviços públicos e concessões; Agentes públicos e Lei 8.112/90; Improbidade administrativa; Processo administrativo federal (Lei 9.784/99); Controle da Administração.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: nenhum.
- **Para publicar:** Autoria e revisão de fichas dos tópicos 'só prática' (lista abaixo) até chegar a pelo menos metade das etapas com ficha elegível; depois revisão da trilha.

## Direito Constitucional: fundamentos para concursos (`direito-constitucional-fundamentos`)

- **Público:** Candidatos a concursos públicos com prova de Direito Constitucional.
- **Situação:** RASCUNHO: teoria insuficiente (menos de 50% das etapas de tópico com ficha elegível)
- **Matérias:** dir_constitucional
- **Objetivos:** Aplicar o art. 5º da Constituição a casos de prova; Entender a organização político-administrativa e o processo legislativo; Distinguir os tipos de controle de constitucionalidade
- **Cobertura:** 4 tópicos / 6 etapas; 71 questões servíveis (mínimo por tópico 10); teoria mapeada em 1 de 4 tópicos, sem exigência de revisão humana em 0.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | practice | Direitos e garantias fundamentais (art. 5º) | 23 | 0 | 0 |
| 2 | practice | Organização político-administrativa | 10 | 0 | 0 |
| 3 | practice | Poder Legislativo e processo legislativo | 15 | 0 | 0 |
| 4 | mixed | Controle de constitucionalidade | 23 | 1 | 0 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Direitos e garantias fundamentais (art. 5º); Organização político-administrativa; Poder Legislativo e processo legislativo.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: Controle de constitucionalidade.
- **Para publicar:** Autoria e revisão de fichas dos tópicos 'só prática' (lista abaixo) até chegar a pelo menos metade das etapas com ficha elegível; depois revisão da trilha.

## TI para concursos: segurança, redes e dados (`ti-seguranca-redes-dados`)

- **Público:** Candidatos a concursos com prova de Tecnologia da Informação (segurança, redes e banco de dados).
- **Situação:** RASCUNHO: teoria insuficiente (menos de 50% das etapas de tópico com ficha elegível)
- **Matérias:** seguranca_informacao, redes, banco_dados
- **Objetivos:** Explicar confidencialidade, integridade e disponibilidade e as principais ameaças; Aplicar criptografia, autenticação e a LGPD em situações de prova; Calcular endereçamento IP e entender o roteamento; Escrever consultas SQL e normalizar tabelas
- **Cobertura:** 10 tópicos / 14 etapas; 475 questões servíveis (mínimo por tópico 13); teoria mapeada em 3 de 10 tópicos, sem exigência de revisão humana em 2.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | practice | Confidencialidade, integridade e disponibilidade | 13 | 0 | 0 |
| 2 | practice | Ameaças, ataques e malware | 16 | 0 | 0 |
| 3 | practice | Controles de acesso e autenticação | 19 | 0 | 0 |
| 4 | mixed | Criptografia, hash e certificação digital | 20 | 1 | 1 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | practice | Gestão de riscos e incidentes | 16 | 0 | 0 |
| 7 | mixed | LGPD | 16 | 1 | 0 |
| 8 | mixed | Endereçamento IP e sub-redes | 17 | 1 | 1 |
| 9 | practice | Roteamento e comutação | 82 | 0 | 0 |
| 10 | review | Revisão: etapas 6 a 9 | - | - | - |
| 11 | practice | SQL: consultas e junções | 195 | 0 | 0 |
| 12 | practice | Normalização | 81 | 0 | 0 |
| 13 | review | Revisão: etapas 11 a 12 | - | - | - |
| 14 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Confidencialidade, integridade e disponibilidade; Ameaças, ataques e malware; Controles de acesso e autenticação; Gestão de riscos e incidentes; Roteamento e comutação; SQL: consultas e junções; Normalização.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: LGPD.
- **Para publicar:** Autoria e revisão de fichas dos tópicos 'só prática' (lista abaixo) até chegar a pelo menos metade das etapas com ficha elegível; depois revisão da trilha.

## Educação: fundamentos para concursos de professor (`educacao-fundamentos-pedagogicos`)

- **Público:** Candidatos a concursos para professor e pedagogo da educação básica.
- **Situação:** condicional: teoria depende de revisão humana das fichas
- **Matérias:** pedagogia, psicologia_educacao, didatica, legislacao_educacional, gestao_escolar
- **Objetivos:** Relacionar as principais teorias da aprendizagem e do desenvolvimento; Planejar, conduzir e avaliar o ensino com base na didática; Conhecer a LDB, o ECA, a BNCC e os princípios da gestão democrática
- **Cobertura:** 14 tópicos / 19 etapas; 630 questões servíveis (mínimo por tópico 15); teoria mapeada em 8 de 14 tópicos, sem exigência de revisão humana em 6.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | practice | Fundamentos históricos e filosóficos da educação | 24 | 0 | 0 |
| 2 | mixed | Teorias da aprendizagem | 23 | 1 | 1 |
| 3 | mixed | Desenvolvimento humano | 44 | 2 | 2 |
| 4 | mixed | Aprendizagem e motivação | 56 | 1 | 1 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | mixed | Planejamento de ensino | 42 | 3 | 2 |
| 7 | mixed | Métodos e estratégias | 118 | 3 | 2 |
| 8 | mixed | Mediação e relação professor-aluno | 51 | 3 | 2 |
| 9 | practice | Avaliação da aprendizagem | 30 | 0 | 0 |
| 10 | review | Revisão: etapas 6 a 9 | - | - | - |
| 11 | practice | Currículo e BNCC | 23 | 0 | 0 |
| 12 | practice | Projeto político-pedagógico | 18 | 0 | 0 |
| 13 | practice | LDB: organização da educação nacional | 74 | 0 | 0 |
| 14 | mixed | Educação na Constituição | 15 | 1 | 0 |
| 15 | review | Revisão: etapas 11 a 14 | - | - | - |
| 16 | practice | ECA e direito à educação | 22 | 0 | 0 |
| 17 | mixed | Gestão democrática | 90 | 2 | 0 |
| 18 | review | Revisão: etapas 16 a 17 | - | - | - |
| 19 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Fundamentos históricos e filosóficos da educação; Avaliação da aprendizagem; Currículo e BNCC; Projeto político-pedagógico; LDB: organização da educação nacional; ECA e direito à educação.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: Educação na Constituição; Gestão democrática.
- Tópicos com parte das fichas ainda não elegível: Planejamento de ensino; Métodos e estratégias; Mediação e relação professor-aluno.
- **Para publicar:** Revisão humana das fichas marcadas (normativas/ajustar) e depois revisão da trilha; sem isso as etapas de teoria ficariam sem ficha publicada.

## Saúde pública: fundamentos do SUS (`saude-sus-fundamentos`)

- **Público:** Candidatos a concursos da área da saúde e da gestão pública em saúde.
- **Situação:** RASCUNHO: menos de 6 etapas
- **Matérias:** saude_publica_sus
- **Objetivos:** Descrever os princípios e a organização do SUS; Diferenciar atenção básica e vigilância em saúde; Entender o financiamento e o controle social do SUS
- **Cobertura:** 3 tópicos / 5 etapas; 106 questões servíveis (mínimo por tópico 25); teoria mapeada em 3 de 3 tópicos, sem exigência de revisão humana em 0.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | mixed | Princípios e organização do SUS | 47 | 1 | 0 |
| 2 | mixed | Atenção básica e vigilância em saúde | 34 | 1 | 0 |
| 3 | mixed | Financiamento e controle social | 25 | 1 | 0 |
| 4 | review | Revisão: etapas 1 a 3 | - | - | - |
| 5 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): nenhum.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: Princípios e organização do SUS; Atenção básica e vigilância em saúde; Financiamento e controle social.
- **Para publicar:** Mais tópicos com questões suficientes (hoje a matéria tem só 3 nós) e revisão humana das fichas do SUS.

## Administração pública e governança (`administracao-publica-governanca`)

- **Público:** Candidatos a concursos de gestão pública, controle e administração.
- **Situação:** candidata a publicar (após revisão da trilha)
- **Matérias:** adm_publica, governanca_controle
- **Objetivos:** Distinguir os modelos patrimonialista, burocrático e gerencial; Explicar transparência, accountability e governo digital; Aplicar governança, gestão de riscos, controle e integridade no setor público
- **Cobertura:** 8 tópicos / 11 etapas; 231 questões servíveis (mínimo por tópico 16); teoria mapeada em 8 de 8 tópicos, sem exigência de revisão humana em 8.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | mixed | Modelos: patrimonialista, burocrático, gerencial | 32 | 3 | 2 |
| 2 | mixed | Reforma gerencial e agências | 34 | 3 | 1 |
| 3 | mixed | Governo digital e transparência | 31 | 1 | 1 |
| 4 | mixed | Accountability e controle social | 34 | 2 | 1 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | mixed | Governança pública | 37 | 2 | 2 |
| 7 | mixed | Gestão de riscos | 27 | 3 | 1 |
| 8 | mixed | Controle interno e externo | 20 | 3 | 2 |
| 9 | mixed | Integridade e compliance | 16 | 2 | 1 |
| 10 | review | Revisão: etapas 6 a 9 | - | - | - |
| 11 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): nenhum.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: nenhum.
- Tópicos com parte das fichas ainda não elegível: Modelos: patrimonialista, burocrático, gerencial; Reforma gerencial e agências; Accountability e controle social; Gestão de riscos; Controle interno e externo; Integridade e compliance.
- **Para publicar:** Revisão (IA e humana) do desenho da trilha; confirmar elegibilidade final das fichas; importar o seed depois da migration.

## Gestão de projetos e de pessoas (`gestao-projetos-e-pessoas`)

- **Público:** Candidatos a concursos e profissionais de gestão que precisam de projetos e gestão de pessoas.
- **Situação:** candidata a publicar (após revisão da trilha)
- **Matérias:** gestao_projetos, gestao_pessoas
- **Objetivos:** Planejar projetos: escopo, cronograma, custo, riscos e qualidade; Distinguir métodos preditivos, ágeis e híbridos; Aplicar os processos de gestão de pessoas, do recrutamento à avaliação de desempenho
- **Cobertura:** 9 tópicos / 12 etapas; 264 questões servíveis (mínimo por tópico 15); teoria mapeada em 9 de 9 tópicos, sem exigência de revisão humana em 9.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | mixed | Ciclo de vida e partes interessadas | 15 | 2 | 2 |
| 2 | mixed | Escopo, prazo e custo (EAP, cronograma, EVM) | 89 | 5 | 5 |
| 3 | mixed | Riscos e qualidade | 34 | 1 | 1 |
| 4 | mixed | Métodos ágeis e híbridos | 24 | 2 | 2 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | mixed | Gestão estratégica de pessoas | 17 | 1 | 1 |
| 7 | mixed | Recrutamento e seleção | 24 | 1 | 1 |
| 8 | mixed | Treinamento e desenvolvimento | 23 | 2 | 2 |
| 9 | mixed | Avaliação de desempenho | 19 | 3 | 3 |
| 10 | review | Revisão: etapas 6 a 9 | - | - | - |
| 11 | mixed | Comportamento organizacional e clima | 19 | 2 | 2 |
| 12 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): nenhum.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: nenhum.
- **Para publicar:** Revisão (IA e humana) do desenho da trilha; confirmar elegibilidade final das fichas; importar o seed depois da migration.

## Economia: fundamentos (`economia-fundamentos`)

- **Público:** Candidatos a concursos e estudantes que precisam de base em Economia.
- **Situação:** candidata a publicar (após revisão da trilha)
- **Matérias:** economia
- **Objetivos:** Analisar a formação de preços por oferta, demanda e elasticidade; Classificar estruturas de mercado e falhas de mercado; Interpretar PIB, inflação, política monetária, fiscal e câmbio
- **Cobertura:** 7 tópicos / 10 etapas; 148 questões servíveis (mínimo por tópico 9); teoria mapeada em 7 de 7 tópicos, sem exigência de revisão humana em 6.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | mixed | Conceitos básicos, escassez e fluxo circular | 9 | 2 | 2 |
| 2 | mixed | Oferta, demanda e elasticidade | 50 | 2 | 2 |
| 3 | mixed | Teoria do consumidor e da firma | 27 | 1 | 1 |
| 4 | mixed | Estruturas e falhas de mercado | 11 | 1 | 1 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | mixed | Contas nacionais, PIB e inflação | 21 | 1 | 1 |
| 7 | mixed | Política monetária e fiscal | 15 | 1 | 0 |
| 8 | mixed | Setor externo e câmbio | 15 | 1 | 1 |
| 9 | review | Revisão: etapas 6 a 8 | - | - | - |
| 10 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): nenhum.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: Política monetária e fiscal.
- **Para publicar:** Revisão (IA e humana) do desenho da trilha; confirmar elegibilidade final das fichas; importar o seed depois da migration.

## Educação financeira pessoal (`educacao-financeira-pessoal`)

- **Público:** Qualquer pessoa que queira organizar as finanças pessoais.
- **Situação:** candidata a publicar (após revisão da trilha)
- **Matérias:** educacao_financeira
- **Objetivos:** Montar e acompanhar um orçamento pessoal; Entender inflação, juros e endividamento para decidir melhor; Reconhecer fraudes e escolher entre poupar, investir e se proteger
- **Cobertura:** 6 tópicos / 9 etapas; 130 questões servíveis (mínimo por tópico 9); teoria mapeada em 6 de 6 tópicos, sem exigência de revisão humana em 5.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | mixed | Orçamento e planejamento | 33 | 1 | 1 |
| 2 | mixed | Inflação e poder de compra | 14 | 1 | 1 |
| 3 | mixed | Consumo consciente e fraudes | 10 | 2 | 2 |
| 4 | mixed | Crédito, juros e endividamento | 23 | 2 | 0 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | mixed | Poupança e investimentos | 41 | 2 | 2 |
| 7 | mixed | Previdência e seguros | 9 | 2 | 2 |
| 8 | review | Revisão: etapas 6 a 7 | - | - | - |
| 9 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): nenhum.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: Crédito, juros e endividamento.
- **Para publicar:** Revisão (IA e humana) do desenho da trilha; confirmar elegibilidade final das fichas; importar o seed depois da migration.

## Filosofia para o ENEM (`filosofia-enem`)

- **Público:** Estudantes de ensino médio e candidatos ao ENEM e a vestibulares.
- **Situação:** candidata a publicar (após revisão da trilha)
- **Matérias:** filosofia
- **Objetivos:** Situar os principais filósofos e escolas em ordem histórica; Comparar racionalismo e empirismo e as teorias do contrato social; Ler e interpretar questões de Filosofia do ENEM
- **Cobertura:** 14 tópicos / 19 etapas; 180 questões servíveis (mínimo por tópico 11); teoria mapeada em 8 de 14 tópicos, sem exigência de revisão humana em 8.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | mixed | Mito e logos | 13 | 1 | 1 |
| 2 | practice | Pré-socráticos | 14 | 0 | 0 |
| 3 | practice | Sócrates e os sofistas | 13 | 0 | 0 |
| 4 | mixed | Platão | 13 | 2 | 2 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | practice | Aristóteles | 16 | 0 | 0 |
| 7 | mixed | Escolas helenísticas | 12 | 1 | 1 |
| 8 | mixed | Filosofia medieval | 13 | 1 | 1 |
| 9 | practice | Racionalismo | 12 | 0 | 0 |
| 10 | review | Revisão: etapas 6 a 9 | - | - | - |
| 11 | practice | Empirismo | 12 | 0 | 0 |
| 12 | mixed | Kant e o Iluminismo | 11 | 1 | 1 |
| 13 | mixed | Contratualistas | 12 | 1 | 1 |
| 14 | mixed | Nietzsche | 14 | 1 | 1 |
| 15 | review | Revisão: etapas 11 a 14 | - | - | - |
| 16 | mixed | Existencialismo | 13 | 1 | 1 |
| 17 | practice | Escola de Frankfurt | 12 | 0 | 0 |
| 18 | review | Revisão: etapas 16 a 17 | - | - | - |
| 19 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Pré-socráticos; Sócrates e os sofistas; Aristóteles; Racionalismo; Empirismo; Escola de Frankfurt.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: nenhum.
- **Para publicar:** Revisão (IA e humana) do desenho da trilha; confirmar elegibilidade final das fichas; importar o seed depois da migration.

## Sociologia para o ENEM (`sociologia-enem`)

- **Público:** Estudantes de ensino médio e candidatos ao ENEM e a vestibulares.
- **Situação:** RASCUNHO: teoria insuficiente (menos de 50% das etapas de tópico com ficha elegível)
- **Matérias:** sociologia
- **Objetivos:** Distinguir as abordagens de Durkheim, Weber e Marx; Analisar cultura, trabalho e desigualdades sociais; Interpretar questões de Sociologia do ENEM sobre cidadania e movimentos sociais
- **Cobertura:** 15 tópicos / 20 etapas; 230 questões servíveis (mínimo por tópico 9); teoria mapeada em 7 de 15 tópicos, sem exigência de revisão humana em 7.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | practice | Senso comum e imaginação sociológica | 10 | 0 | 0 |
| 2 | mixed | Surgimento da sociologia | 9 | 1 | 1 |
| 3 | mixed | Émile Durkheim | 13 | 1 | 1 |
| 4 | mixed | Max Weber | 11 | 2 | 2 |
| 5 | review | Revisão: etapas 1 a 4 | - | - | - |
| 6 | mixed | Karl Marx | 10 | 2 | 2 |
| 7 | mixed | Socialização e instituições | 27 | 1 | 1 |
| 8 | practice | Cultura e etnocentrismo | 23 | 0 | 0 |
| 9 | practice | Trabalho e modos de produção | 14 | 0 | 0 |
| 10 | review | Revisão: etapas 6 a 9 | - | - | - |
| 11 | mixed | Taylorismo, fordismo e toyotismo | 9 | 1 | 1 |
| 12 | practice | Classes e estratificação | 20 | 0 | 0 |
| 13 | mixed | Gênero e desigualdade | 14 | 1 | 1 |
| 14 | practice | Desigualdade racial | 19 | 0 | 0 |
| 15 | review | Revisão: etapas 11 a 14 | - | - | - |
| 16 | practice | Cidadania e direitos | 18 | 0 | 0 |
| 17 | practice | Movimentos sociais | 16 | 0 | 0 |
| 18 | practice | Globalização | 17 | 0 | 0 |
| 19 | review | Revisão: etapas 16 a 18 | - | - | - |
| 20 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Senso comum e imaginação sociológica; Cultura e etnocentrismo; Trabalho e modos de produção; Classes e estratificação; Desigualdade racial; Cidadania e direitos; Movimentos sociais; Globalização.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: nenhum.
- **Para publicar:** Autoria e revisão de fichas dos tópicos 'só prática' (lista abaixo) até chegar a pelo menos metade das etapas com ficha elegível; depois revisão da trilha.

## Preparação geral para concursos administrativos (`concursos-administrativos-geral`)

- **Público:** Candidatos a concursos administrativos de nível médio e superior (órgãos públicos em geral).
- **Situação:** RASCUNHO: teoria insuficiente (menos de 50% das etapas de tópico com ficha elegível)
- **Matérias:** portugues, raciocinio_logico, matematica_financeira, informatica, dir_constitucional, dir_administrativo, adm_geral, adm_publica, licitacoes_contratos, afo, etica_servico_publico, arquivologia
- **Objetivos:** Cobrir as matérias comuns dos concursos administrativos em uma única sequência; Alternar teoria e prática com revisões espaçadas por bloco; Chegar à avaliação final com visão geral do edital típico
- **Cobertura:** 21 tópicos / 26 etapas; 813 questões servíveis (mínimo por tópico 10); teoria mapeada em 8 de 21 tópicos, sem exigência de revisão humana em 6.

| pos | tipo | etapa | questões | fichas mapeadas | elegíveis (IA, sem rev. humana) |
|---|---|---|---|---|---|
| 1 | practice | Interpretação de texto | 113 | 0 | 0 |
| 2 | mixed | Concordância verbal | 11 | 1 | 1 |
| 3 | practice | Crase | 29 | 0 | 0 |
| 4 | mixed | Tabelas-verdade e equivalências | 10 | 1 | 1 |
| 5 | practice | Sequências e padrões | 55 | 0 | 0 |
| 6 | review | Revisão: etapas 1 a 5 | - | - | - |
| 7 | practice | Porcentagem e variação | 44 | 0 | 0 |
| 8 | mixed | Juros compostos | 84 | 1 | 1 |
| 9 | mixed | Planilhas eletrônicas e fórmulas | 142 | 1 | 1 |
| 10 | practice | Direitos e garantias fundamentais (art. 5º) | 23 | 0 | 0 |
| 11 | practice | Organização administrativa (direta e indireta) | 10 | 0 | 0 |
| 12 | review | Revisão: etapas 7 a 11 | - | - | - |
| 13 | practice | Atos administrativos | 14 | 0 | 0 |
| 14 | practice | Agentes públicos e Lei 8.112/90 | 17 | 0 | 0 |
| 15 | mixed | Teorias da administração | 19 | 1 | 1 |
| 16 | mixed | Modelos: patrimonialista, burocrático, gerencial | 32 | 3 | 2 |
| 17 | practice | Modalidades e critérios de julgamento | 18 | 0 | 0 |
| 18 | review | Revisão: etapas 13 a 17 | - | - | - |
| 19 | practice | Fases do processo licitatório | 27 | 0 | 0 |
| 20 | practice | Contratos administrativos | 25 | 0 | 0 |
| 21 | practice | PPA, LDO e LOA | 10 | 0 | 0 |
| 22 | mixed | Créditos adicionais | 47 | 1 | 0 |
| 23 | mixed | Código de Ética (Decreto 1.171/94) | 40 | 1 | 0 |
| 24 | review | Revisão: etapas 19 a 23 | - | - | - |
| 25 | practice | Conceitos e princípios arquivísticos | 43 | 0 | 0 |
| 26 | assessment | Avaliação final | - | - | - |

**Lacunas**

- Tópicos só prática (sem ficha mapeada): Interpretação de texto; Crase; Sequências e padrões; Porcentagem e variação; Direitos e garantias fundamentais (art. 5º); Organização administrativa (direta e indireta); Atos administrativos; Agentes públicos e Lei 8.112/90; Modalidades e critérios de julgamento; Fases do processo licitatório; Contratos administrativos; PPA, LDO e LOA; Conceitos e princípios arquivísticos.
- Tópicos cuja(s) ficha(s) mapeada(s) exigem revisão humana ou ajuste: Créditos adicionais; Código de Ética (Decreto 1.171/94).
- Tópicos com parte das fichas ainda não elegível: Modelos: patrimonialista, burocrático, gerencial.
- **Para publicar:** Autoria e revisão de fichas dos tópicos 'só prática' (lista abaixo) até chegar a pelo menos metade das etapas com ficha elegível; depois revisão da trilha.

## Inventário das 15 trilhas antigas (`curriculum/trilhas/*.json`)

Formato próprio, status `revisada_ia_pendente_humana`. Todas as etapas foram resolvidas para um `catalog_nodes.id` real (zero tópicos inexistentes): por título/slug, por vínculo da ficha no inventário (`topico`→nó) ou por aproximação (nenhuma precisou). Humanas (artes, educação física, filosofia, literatura, sociologia) usam o título do nó como tópico.

| matéria | etapas | resolvidas | questões (soma dos nós) | menor nº de questões | etapas com ficha mapeada | com ficha elegível | usada em trilha nova |
|---|---|---|---|---|---|---|---|
| adm_publica | 4 | 4 | 131 | 31 | 4 | 4 | 4 de 4 |
| artes | 20 | 20 | 194 | 9 | 7 | 6 | 0 de 20 |
| didatica | 3 | 3 | 211 | 42 | 3 | 3 | 3 de 3 |
| dir_ambiental | 5 | 5 | 100 | 15 | 5 | 0 | 0 de 5 |
| dir_consumidor | 4 | 4 | 100 | 19 | 4 | 4 | 0 de 4 |
| direitos_humanos | 5 | 5 | 100 | 4 | 5 | 0 | 0 de 5 |
| economia | 8 | 8 | 156 | 8 | 8 | 7 | 7 de 8 |
| educacao_financeira | 6 | 6 | 130 | 9 | 6 | 5 | 6 de 6 |
| educacao_fisica | 20 | 20 | 223 | 9 | 7 | 4 | 0 de 20 |
| filosofia | 20 | 20 | 258 | 10 | 9 | 9 | 14 de 20 |
| gestao_pessoas | 5 | 5 | 102 | 17 | 5 | 5 | 5 de 5 |
| gestao_projetos | 4 | 4 | 162 | 15 | 4 | 4 | 4 de 4 |
| governanca_controle | 4 | 4 | 100 | 16 | 4 | 4 | 4 de 4 |
| literatura | 20 | 20 | 206 | 9 | 8 | 8 | 0 de 20 |
| sociologia | 20 | 20 | 287 | 9 | 7 | 7 | 15 de 20 |

Observações:

- Nós das humanas pais/filhos: a contagem de questões inclui descendentes; vários nós de Filosofia/Sociologia/Literatura/Artes/Educação Física têm 9–14 questões.
- Não viraram trilha nova nesta rodada: Direito Ambiental e Direitos Humanos (nenhuma ficha elegível sem revisão humana; `teoria_geral_dh` tem só 4 questões); Direito do Consumidor (4 de 4 tópicos com ficha elegível: pronta para virar trilha curta, mas só 4 tópicos, abaixo do mínimo de 6 etapas sem ampliar); Artes, Educação Física e Literatura (20 etapas cada, apenas 35–45% com ficha mapeada e vários tópicos com 9–10 questões: viram trilhas depois de ampliar fichas); Didática foi incorporada à trilha de Educação.
- Tópicos de matérias usadas que ficaram de fora por ter menos de 9 questões: Direito Constitucional (Princípios fundamentais 2, Direitos sociais 8, Poder Executivo 7, Judiciário 6, Ordem econômica 4, Sistema tributário 2); Direito Administrativo (Princípios 4, Poderes 5, Responsabilidade civil 6); Economia brasileira (8); Matemática Financeira (VPL/TIR 8); Raciocínio Lógico (proposições 5, negação 5, argumentos 4, diagramas 4).

