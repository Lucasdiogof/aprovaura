# Dependências trilha → etapa → ficha

> Gerado por `python tool/content/learning/apply_to_db.py --report` (não editar à mão). Fonte do estado: seed (`out/theory_seed_final.json` + inventário `out/theory_seed.json`), sem banco.

Estados: `publicada` (no banco e visível; revisão entre parênteses), `rascunho`/`revisada_ia`/`revisao_humana_pendente`/`aprovada` (presente, não publicada), `retida` (está no inventário `out/theory_seed.json`, mas fora do seed importado e do banco: a etapa fica **sem** essa ficha), `inexistente` (source_id desconhecido). D3 = toda etapa de tópico (`kind = mixed`) com ≥ 1 ficha `aprovada` **e** publicada; só assim a trilha pode ser publicada (o banco recusa com PT409 `track_incomplete`).

- Trilhas: 14; publicáveis pela D3: 1
- Etapas de tópico (mixed): 71; com teoria aprovada e publicada: 0
- Referências etapa→ficha: 111; ausentes: 76; por estado: retida 76, revisada_ia 35

| Trilha | D3 | Etapas mixed sem teoria aprovada publicada | Referências ausentes |
|---|---|---|---|
| `matematica-fundamentos` | incompleta | 14 | 0 |
| `matematica-financeira` | incompleta | 3, 6 | 0 |
| `direito-administrativo-fundamentos` | ok | — | 0 |
| `direito-constitucional-fundamentos` | incompleta | 4 | 1 |
| `ti-seguranca-redes-dados` | incompleta | 4, 7, 8 | 1 |
| `educacao-fundamentos-pedagogicos` | incompleta | 2, 3, 4, 6, 7, 8, 14, 17 | 12 |
| `saude-sus-fundamentos` | incompleta | 1, 2, 3 | 3 |
| `administracao-publica-governanca` | incompleta | 1, 2, 3, 4, 6, 7, 8, 9 | 18 |
| `gestao-projetos-e-pessoas` | incompleta | 1, 2, 3, 4, 6, 7, 8, 9, 11 | 14 |
| `economia-fundamentos` | incompleta | 1, 2, 3, 4, 6, 7, 8 | 7 |
| `educacao-financeira-pessoal` | incompleta | 1, 2, 3, 4, 6, 7 | 8 |
| `filosofia-enem` | incompleta | 1, 4, 7, 8, 12, 13, 14, 16 | 3 |
| `sociologia-enem` | incompleta | 2, 3, 4, 6, 7, 11, 13 | 4 |
| `concursos-administrativos-geral` | incompleta | 2, 4, 8, 9, 15, 16, 22, 23 | 5 |

## `matematica-fundamentos` — Matemática: fundamentos para o ENEM

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Números (naturais, inteiros, racionais, irracionais, reais): prática | practice | ok | — | — |
| 2. Operações básicas e ordem das operações: prática | practice | ok | — | — |
| 3. Frações: prática | practice | ok | — | — |
| 4. Números decimais: prática | practice | ok | — | — |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Potenciação e radiciação: prática | practice | ok | — | — |
| 7. Divisibilidade: prática | practice | ok | — | — |
| 8. Razão, proporção e porcentagem: prática | practice | ok | — | — |
| 9. Expressões algébricas: prática | practice | ok | — | — |
| 10. Revisão: etapas 6 a 9 | review | ok | — | — |
| 11. Produtos notáveis: prática | practice | ok | — | — |
| 12. Equações: prática | practice | ok | — | — |
| 13. Inequações: prática | practice | ok | — | — |
| 14. Funções: teoria e prática | mixed | falta | `L2-exatas_hum_ex-teo-01` | revisada_ia |
| 15. Revisão: etapas 11 a 14 | review | ok | — | — |
| 16. Avaliação final | assessment | ok | — | — |

## `matematica-financeira` — Matemática financeira para concursos

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Porcentagem e variação: prática | practice | ok | — | — |
| 2. Juros simples: prática | practice | ok | — | — |
| 3. Juros compostos: teoria e prática | mixed | falta | `L1-teo-001` | revisada_ia |
| 4. Descontos simples e compostos: prática | practice | ok | — | — |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Taxas equivalentes, nominais e efetivas: teoria e prática | mixed | falta | `L2-exatas_concurso-teo-03` | revisada_ia |
| 7. Séries de pagamentos: prática | practice | ok | — | — |
| 8. Sistemas de amortização (SAC, Price): prática | practice | ok | — | — |
| 9. Revisão: etapas 6 a 8 | review | ok | — | — |
| 10. Avaliação final | assessment | ok | — | — |

## `direito-administrativo-fundamentos` — Direito Administrativo: fundamentos para concursos

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Organização administrativa (direta e indireta): prática | practice | ok | — | — |
| 2. Atos administrativos: prática | practice | ok | — | — |
| 3. Serviços públicos e concessões: prática | practice | ok | — | — |
| 4. Agentes públicos e Lei 8.112/90: prática | practice | ok | — | — |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Improbidade administrativa: prática | practice | ok | — | — |
| 7. Processo administrativo federal (Lei 9.784/99): prática | practice | ok | — | — |
| 8. Controle da Administração: prática | practice | ok | — | — |
| 9. Revisão: etapas 6 a 8 | review | ok | — | — |
| 10. Avaliação final | assessment | ok | — | — |

## `direito-constitucional-fundamentos` — Direito Constitucional: fundamentos para concursos

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Direitos e garantias fundamentais (art. 5º): prática | practice | ok | — | — |
| 2. Organização político-administrativa: prática | practice | ok | — | — |
| 3. Poder Legislativo e processo legislativo: prática | practice | ok | — | — |
| 4. Controle de constitucionalidade: teoria e prática | mixed | falta | `L2-dir_publico-teo-02` **AUSENTE** | retida |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Avaliação final | assessment | ok | — | — |

## `ti-seguranca-redes-dados` — TI para concursos: segurança, redes e dados

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Confidencialidade, integridade e disponibilidade: prática | practice | ok | — | — |
| 2. Ameaças, ataques e malware: prática | practice | ok | — | — |
| 3. Controles de acesso e autenticação: prática | practice | ok | — | — |
| 4. Criptografia, hash e certificação digital: teoria e prática | mixed | falta | `L2-ti_basica-teo-02` | revisada_ia |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Gestão de riscos e incidentes: prática | practice | ok | — | — |
| 7. LGPD: teoria e prática | mixed | falta | `L2-ti_basica-teo-03` **AUSENTE** | retida |
| 8. Endereçamento IP e sub-redes: teoria e prática | mixed | falta | `L2-ti_tecnica-teo-02` | revisada_ia |
| 9. Roteamento e comutação: prática | practice | ok | — | — |
| 10. Revisão: etapas 6 a 9 | review | ok | — | — |
| 11. SQL: consultas e junções: prática | practice | ok | — | — |
| 12. Normalização: prática | practice | ok | — | — |
| 13. Revisão: etapas 11 a 12 | review | ok | — | — |
| 14. Avaliação final | assessment | ok | — | — |

## `educacao-fundamentos-pedagogicos` — Educação: fundamentos para concursos de professor

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Fundamentos históricos e filosóficos da educação: prática | practice | ok | — | — |
| 2. Teorias da aprendizagem: teoria e prática | mixed | falta | `L2-educ_redoficial-teo-01` | revisada_ia |
| 3. Desenvolvimento humano: teoria e prática | mixed | falta | `L5-0005-psicologia_educacao-teoria-T01` | revisada_ia |
|  |  |  | `L5-0005-psicologia_educacao-teoria-T02` | revisada_ia |
| 4. Aprendizagem e motivação: teoria e prática | mixed | falta | `L5-0005-psicologia_educacao-teoria-T03` | revisada_ia |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Planejamento de ensino: teoria e prática | mixed | falta | `L6-0006-didatica-teoria-T01` **AUSENTE** | retida |
|  |  |  | `L6-T-didatica-compl-01` **AUSENTE** | retida |
|  |  |  | `L6-T-didatica-compl-03` **AUSENTE** | retida |
| 7. Métodos e estratégias: teoria e prática | mixed | falta | `L6-0006-didatica-teoria-T02` **AUSENTE** | retida |
|  |  |  | `L6-T-didatica-compl-02` **AUSENTE** | retida |
|  |  |  | `L6-T-didatica-compl-05` **AUSENTE** | retida |
| 8. Mediação e relação professor-aluno: teoria e prática | mixed | falta | `L6-0006-didatica-teoria-T03` **AUSENTE** | retida |
|  |  |  | `L6-T-didatica-compl-04` **AUSENTE** | retida |
|  |  |  | `L6-T-didatica-compl-06` **AUSENTE** | retida |
| 9. Avaliação da aprendizagem: prática | practice | ok | — | — |
| 10. Revisão: etapas 6 a 9 | review | ok | — | — |
| 11. Currículo e BNCC: prática | practice | ok | — | — |
| 12. Projeto político-pedagógico: prática | practice | ok | — | — |
| 13. LDB: organização da educação nacional: prática | practice | ok | — | — |
| 14. Educação na Constituição: teoria e prática | mixed | falta | `L2-educ_redoficial-teo-02` **AUSENTE** | retida |
| 15. Revisão: etapas 11 a 14 | review | ok | — | — |
| 16. ECA e direito à educação: prática | practice | ok | — | — |
| 17. Gestão democrática: teoria e prática | mixed | falta | `L5-0005-gestao_escolar-teoria-T01` **AUSENTE** | retida |
|  |  |  | `L5-0005-gestao_escolar-teoria-T02` **AUSENTE** | retida |
| 18. Revisão: etapas 16 a 17 | review | ok | — | — |
| 19. Avaliação final | assessment | ok | — | — |

## `saude-sus-fundamentos` — Saúde pública: fundamentos do SUS

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Princípios e organização do SUS: teoria e prática | mixed | falta | `L5-0005-saude_publica_sus-teoria-T01` **AUSENTE** | retida |
| 2. Atenção básica e vigilância em saúde: teoria e prática | mixed | falta | `L5-0005-saude_publica_sus-teoria-T02` **AUSENTE** | retida |
| 3. Financiamento e controle social: teoria e prática | mixed | falta | `L5-0005-saude_publica_sus-teoria-T03` **AUSENTE** | retida |
| 4. Revisão: etapas 1 a 3 | review | ok | — | — |
| 5. Avaliação final | assessment | ok | — | — |

## `administracao-publica-governanca` — Administração pública e governança

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Modelos: patrimonialista, burocrático, gerencial: teoria e prática | mixed | falta | `L6-0006-adm_publica-teoria-T01` **AUSENTE** | retida |
|  |  |  | `L6-T-adm_publica-compl-01` **AUSENTE** | retida |
|  |  |  | `L6-T-adm_publica-compl-05` **AUSENTE** | retida |
| 2. Reforma gerencial e agências: teoria e prática | mixed | falta | `L6-0006-adm_publica-teoria-T02` **AUSENTE** | retida |
|  |  |  | `L6-T-adm_publica-compl-03` **AUSENTE** | retida |
|  |  |  | `L6-T-adm_publica-compl-06` **AUSENTE** | retida |
| 3. Governo digital e transparência: teoria e prática | mixed | falta | `L6-T-adm_publica-compl-04` **AUSENTE** | retida |
| 4. Accountability e controle social: teoria e prática | mixed | falta | `L6-0006-adm_publica-teoria-T03` **AUSENTE** | retida |
|  |  |  | `L6-T-adm_publica-compl-02` **AUSENTE** | retida |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Governança pública: teoria e prática | mixed | falta | `L6-T-governanca_controle-compl-03` **AUSENTE** | retida |
|  |  |  | `L6-T-governanca_controle-compl-06` **AUSENTE** | retida |
| 7. Gestão de riscos: teoria e prática | mixed | falta | `L2-gestao_lic-teo-02` **AUSENTE** | retida |
|  |  |  | `L6-0006-governanca_controle-teoria-T02` **AUSENTE** | retida |
|  |  |  | `L6-T-governanca_controle-compl-01` **AUSENTE** | retida |
| 8. Controle interno e externo: teoria e prática | mixed | falta | `L6-0006-governanca_controle-teoria-T01` **AUSENTE** | retida |
|  |  |  | `L6-T-governanca_controle-compl-02` | revisada_ia |
|  |  |  | `L6-T-governanca_controle-compl-04` **AUSENTE** | retida |
| 9. Integridade e compliance: teoria e prática | mixed | falta | `L6-0006-governanca_controle-teoria-T03` **AUSENTE** | retida |
|  |  |  | `L6-T-governanca_controle-compl-05` **AUSENTE** | retida |
| 10. Revisão: etapas 6 a 9 | review | ok | — | — |
| 11. Avaliação final | assessment | ok | — | — |

## `gestao-projetos-e-pessoas` — Gestão de projetos e de pessoas

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Ciclo de vida e partes interessadas: teoria e prática | mixed | falta | `L6-0006-gestao_projetos-teoria-T01` | revisada_ia |
|  |  |  | `L6-T-gestao_projetos-compl-05` **AUSENTE** | retida |
| 2. Escopo, prazo e custo (EAP, cronograma, EVM): teoria e prática | mixed | falta | `L2-gestao_lic-teo-03` **AUSENTE** | retida |
|  |  |  | `L6-0006-gestao_projetos-teoria-T02` | revisada_ia |
|  |  |  | `L6-T-gestao_projetos-compl-01` **AUSENTE** | retida |
|  |  |  | `L6-T-gestao_projetos-compl-02` **AUSENTE** | retida |
|  |  |  | `L6-T-gestao_projetos-compl-06` **AUSENTE** | retida |
| 3. Riscos e qualidade: teoria e prática | mixed | falta | `L6-T-gestao_projetos-compl-04` **AUSENTE** | retida |
| 4. Métodos ágeis e híbridos: teoria e prática | mixed | falta | `L6-0006-gestao_projetos-teoria-T03` **AUSENTE** | retida |
|  |  |  | `L6-T-gestao_projetos-compl-03` **AUSENTE** | retida |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Gestão estratégica de pessoas: teoria e prática | mixed | falta | `L6-T-gestao_pessoas-compl-05` **AUSENTE** | retida |
| 7. Recrutamento e seleção: teoria e prática | mixed | falta | `L6-T-gestao_pessoas-compl-02` **AUSENTE** | retida |
| 8. Treinamento e desenvolvimento: teoria e prática | mixed | falta | `L6-0006-gestao_pessoas-teoria-T02` | revisada_ia |
|  |  |  | `L6-T-gestao_pessoas-compl-03` **AUSENTE** | retida |
| 9. Avaliação de desempenho: teoria e prática | mixed | falta | `L6-0006-gestao_pessoas-teoria-T01` | revisada_ia |
|  |  |  | `L6-T-gestao_pessoas-compl-01` **AUSENTE** | retida |
|  |  |  | `L6-T-gestao_pessoas-compl-06` **AUSENTE** | retida |
| 10. Revisão: etapas 6 a 9 | review | ok | — | — |
| 11. Comportamento organizacional e clima: teoria e prática | mixed | falta | `L6-0006-gestao_pessoas-teoria-T03` | revisada_ia |
|  |  |  | `L6-T-gestao_pessoas-compl-04` **AUSENTE** | retida |
| 12. Avaliação final | assessment | ok | — | — |

## `economia-fundamentos` — Economia: fundamentos

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Conceitos básicos, escassez e fluxo circular: teoria e prática | mixed | falta | `L6-T-economia-compl-01` **AUSENTE** | retida |
|  |  |  | `L6-T-economia-compl-06` **AUSENTE** | retida |
| 2. Oferta, demanda e elasticidade: teoria e prática | mixed | falta | `L2-estat_econ-teo-03` **AUSENTE** | retida |
|  |  |  | `L6-0006-economia-teoria-T01` | revisada_ia |
| 3. Teoria do consumidor e da firma: teoria e prática | mixed | falta | `L6-T-economia-compl-05` **AUSENTE** | retida |
| 4. Estruturas e falhas de mercado: teoria e prática | mixed | falta | `L6-T-economia-compl-04` **AUSENTE** | retida |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Contas nacionais, PIB e inflação: teoria e prática | mixed | falta | `L6-0006-economia-teoria-T02` | revisada_ia |
| 7. Política monetária e fiscal: teoria e prática | mixed | falta | `L6-0006-economia-teoria-T03` **AUSENTE** | retida |
| 8. Setor externo e câmbio: teoria e prática | mixed | falta | `L6-T-economia-compl-02` **AUSENTE** | retida |
| 9. Revisão: etapas 6 a 8 | review | ok | — | — |
| 10. Avaliação final | assessment | ok | — | — |

## `educacao-financeira-pessoal` — Educação financeira pessoal

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Orçamento e planejamento: teoria e prática | mixed | falta | `L6-0006-educacao_financeira-teoria-T01` | revisada_ia |
| 2. Inflação e poder de compra: teoria e prática | mixed | falta | `L6-0006-educacao_financeira-teoria-T03` | revisada_ia |
| 3. Consumo consciente e fraudes: teoria e prática | mixed | falta | `L6-T-educacao_financeira-compl-04` **AUSENTE** | retida |
|  |  |  | `L6-T-educacao_financeira-compl-06` **AUSENTE** | retida |
| 4. Crédito, juros e endividamento: teoria e prática | mixed | falta | `L1-teo-006` **AUSENTE** | retida |
|  |  |  | `L6-0006-educacao_financeira-teoria-T02` **AUSENTE** | retida |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Poupança e investimentos: teoria e prática | mixed | falta | `L6-T-educacao_financeira-compl-01` **AUSENTE** | retida |
|  |  |  | `L6-T-educacao_financeira-compl-05` **AUSENTE** | retida |
| 7. Previdência e seguros: teoria e prática | mixed | falta | `L6-T-educacao_financeira-compl-02` **AUSENTE** | retida |
|  |  |  | `L6-T-educacao_financeira-compl-03` **AUSENTE** | retida |
| 8. Revisão: etapas 6 a 7 | review | ok | — | — |
| 9. Avaliação final | assessment | ok | — | — |

## `filosofia-enem` — Filosofia para o ENEM

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Mito e logos: teoria e prática | mixed | falta | `L6-T-filosofia-compl-06` **AUSENTE** | retida |
| 2. Pré-socráticos: prática | practice | ok | — | — |
| 3. Sócrates e os sofistas: prática | practice | ok | — | — |
| 4. Platão: teoria e prática | mixed | falta | `L6-0006-filosofia-teoria-T01` | revisada_ia |
|  |  |  | `L6-T-filosofia-compl-01` | revisada_ia |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Aristóteles: prática | practice | ok | — | — |
| 7. Escolas helenísticas: teoria e prática | mixed | falta | `L6-T-filosofia-compl-03` **AUSENTE** | retida |
| 8. Filosofia medieval: teoria e prática | mixed | falta | `L6-T-filosofia-compl-05` **AUSENTE** | retida |
| 9. Racionalismo: prática | practice | ok | — | — |
| 10. Revisão: etapas 6 a 9 | review | ok | — | — |
| 11. Empirismo: prática | practice | ok | — | — |
| 12. Kant e o Iluminismo: teoria e prática | mixed | falta | `L6-0006-filosofia-teoria-T02` | revisada_ia |
| 13. Contratualistas: teoria e prática | mixed | falta | `L6-0006-filosofia-teoria-T03` | revisada_ia |
| 14. Nietzsche: teoria e prática | mixed | falta | `L6-T-filosofia-compl-02` | revisada_ia |
| 15. Revisão: etapas 11 a 14 | review | ok | — | — |
| 16. Existencialismo: teoria e prática | mixed | falta | `L6-T-filosofia-compl-04` | revisada_ia |
| 17. Escola de Frankfurt: prática | practice | ok | — | — |
| 18. Revisão: etapas 16 a 17 | review | ok | — | — |
| 19. Avaliação final | assessment | ok | — | — |

## `sociologia-enem` — Sociologia para o ENEM

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Senso comum e imaginação sociológica: prática | practice | ok | — | — |
| 2. Surgimento da sociologia: teoria e prática | mixed | falta | `L6-T-sociologia-compl-04` **AUSENTE** | retida |
| 3. Émile Durkheim: teoria e prática | mixed | falta | `L6-0006-sociologia-teoria-T01` | revisada_ia |
| 4. Max Weber: teoria e prática | mixed | falta | `L6-0006-sociologia-teoria-T02` | revisada_ia |
|  |  |  | `L6-T-sociologia-compl-01` | revisada_ia |
| 5. Revisão: etapas 1 a 4 | review | ok | — | — |
| 6. Karl Marx: teoria e prática | mixed | falta | `L6-0006-sociologia-teoria-T03` | revisada_ia |
|  |  |  | `L6-T-sociologia-compl-03` | revisada_ia |
| 7. Socialização e instituições: teoria e prática | mixed | falta | `L6-T-sociologia-compl-05` **AUSENTE** | retida |
| 8. Cultura e etnocentrismo: prática | practice | ok | — | — |
| 9. Trabalho e modos de produção: prática | practice | ok | — | — |
| 10. Revisão: etapas 6 a 9 | review | ok | — | — |
| 11. Taylorismo, fordismo e toyotismo: teoria e prática | mixed | falta | `L6-T-sociologia-compl-02` **AUSENTE** | retida |
| 12. Classes e estratificação: prática | practice | ok | — | — |
| 13. Gênero e desigualdade: teoria e prática | mixed | falta | `L6-T-sociologia-compl-06` **AUSENTE** | retida |
| 14. Desigualdade racial: prática | practice | ok | — | — |
| 15. Revisão: etapas 11 a 14 | review | ok | — | — |
| 16. Cidadania e direitos: prática | practice | ok | — | — |
| 17. Movimentos sociais: prática | practice | ok | — | — |
| 18. Globalização: prática | practice | ok | — | — |
| 19. Revisão: etapas 16 a 18 | review | ok | — | — |
| 20. Avaliação final | assessment | ok | — | — |

## `concursos-administrativos-geral` — Preparação geral para concursos administrativos

| Etapa | Tipo | D3 | Ficha (source_id) | Estado |
|---|---|---|---|---|
| 1. Interpretação de texto: prática | practice | ok | — | — |
| 2. Concordância verbal: teoria e prática | mixed | falta | `L2-linguagens_ex-teo-01` | revisada_ia |
| 3. Crase: prática | practice | ok | — | — |
| 4. Tabelas-verdade e equivalências: teoria e prática | mixed | falta | `L2-exatas_concurso-teo-01` | revisada_ia |
| 5. Sequências e padrões: prática | practice | ok | — | — |
| 6. Revisão: etapas 1 a 5 | review | ok | — | — |
| 7. Porcentagem e variação: prática | practice | ok | — | — |
| 8. Juros compostos: teoria e prática | mixed | falta | `L1-teo-001` | revisada_ia |
| 9. Planilhas eletrônicas e fórmulas: teoria e prática | mixed | falta | `L2-ti_basica-teo-01` | revisada_ia |
| 10. Direitos e garantias fundamentais (art. 5º): prática | practice | ok | — | — |
| 11. Organização administrativa (direta e indireta): prática | practice | ok | — | — |
| 12. Revisão: etapas 7 a 11 | review | ok | — | — |
| 13. Atos administrativos: prática | practice | ok | — | — |
| 14. Agentes públicos e Lei 8.112/90: prática | practice | ok | — | — |
| 15. Teorias da administração: teoria e prática | mixed | falta | `L2-adm_arq-teo-01` | revisada_ia |
| 16. Modelos: patrimonialista, burocrático, gerencial: teoria e prática | mixed | falta | `L6-0006-adm_publica-teoria-T01` **AUSENTE** | retida |
|  |  |  | `L6-T-adm_publica-compl-01` **AUSENTE** | retida |
|  |  |  | `L6-T-adm_publica-compl-05` **AUSENTE** | retida |
| 17. Modalidades e critérios de julgamento: prática | practice | ok | — | — |
| 18. Revisão: etapas 13 a 17 | review | ok | — | — |
| 19. Fases do processo licitatório: prática | practice | ok | — | — |
| 20. Contratos administrativos: prática | practice | ok | — | — |
| 21. PPA, LDO e LOA: prática | practice | ok | — | — |
| 22. Créditos adicionais: teoria e prática | mixed | falta | `L2-contab_afo-teo-03` **AUSENTE** | retida |
| 23. Código de Ética (Decreto 1.171/94): teoria e prática | mixed | falta | `L2-adm_arq-teo-03` **AUSENTE** | retida |
| 24. Revisão: etapas 19 a 23 | review | ok | — | — |
| 25. Conceitos e princípios arquivísticos: prática | practice | ok | — | — |
| 26. Avaliação final | assessment | ok | — | — |
