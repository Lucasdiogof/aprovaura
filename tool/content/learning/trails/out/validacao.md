# Validacao das trilhas iniciais (tracks_seed.json)

Trilhas: 14 - erros: 0. Banco consultado somente com SELECT.

| trilha | prontidao | etapas | topicos | mixed | so pratica | questoes servaveis (soma) | min/topico | min. estimados |
|---|---|---|---|---|---|---|---|---|
| matematica-fundamentos | incompleta_sem_teoria | 16 | 12 | 1 | 11 | 361 | 11 | 280 |
| matematica-financeira | incompleta_sem_teoria | 10 | 7 | 2 | 5 | 215 | 10 | 179 |
| direito-administrativo-fundamentos | incompleta_sem_teoria | 10 | 7 | 0 | 7 | 87 | 9 | 138 |
| direito-constitucional-fundamentos | incompleta_sem_teoria | 6 | 4 | 1 | 3 | 71 | 10 | 104 |
| ti-seguranca-redes-dados | incompleta_sem_teoria | 14 | 10 | 3 | 7 | 475 | 13 | 246 |
| educacao-fundamentos-pedagogicos | condicional_revisao_humana | 19 | 14 | 8 | 6 | 630 | 15 | 417 |
| saude-sus-fundamentos | condicional_revisao_humana | 5 | 3 | 3 | 0 | 106 | 25 | 119 |
| administracao-publica-governanca | candidata | 11 | 8 | 8 | 0 | 231 | 16 | 235 |
| gestao-projetos-e-pessoas | candidata | 12 | 9 | 9 | 0 | 264 | 15 | 257 |
| economia-fundamentos | candidata | 10 | 7 | 7 | 0 | 148 | 9 | 211 |
| educacao-financeira-pessoal | candidata | 9 | 6 | 6 | 0 | 130 | 9 | 191 |
| filosofia-enem | candidata | 19 | 14 | 8 | 6 | 180 | 11 | 325 |
| sociologia-enem | incompleta_sem_teoria | 20 | 15 | 7 | 8 | 230 | 9 | 338 |
| concursos-administrativos-geral | incompleta_sem_teoria | 26 | 21 | 8 | 13 | 813 | 10 | 512 |

## Verificacoes

- slugs unicos; posicoes 1..N; kind valido; nos existentes em catalog_nodes; fichas existentes no inventario
- sem ciclos e prerequisite_positions vazio; practice_target <= questoes servaveis (descendentes incluidos); topicos >= 9 questoes
- mixed exige ficha mapeada; practice nao tem ficha; revisao e avaliacao apontam so para posicoes anteriores; avaliacao final cobre todos os topicos
- traducoes en/es para titulo, descricao, objetivos e todas as etapas

## Erros

Nenhum.
