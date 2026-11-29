# Viés de redação das alternativas

Gerado por `python tool/content/pipeline/vies_alternativas.py` (só leitura). O embaralhamento corrige a posição da correta, **não** pistas de redação. Medidas: *correta+longa* = correta é a única mais longa (esperado ≈ 25% × fração de questões com maior única); *correta+técnica* = mais palavras de ≥12 letras; *absolutos* = sempre/nunca/apenas/somente… (taxa por distrator × por correta); hedge, caricatura, enchimento repetido, estrutura e sobreposição com o enunciado. Alerta: n≥40, z>3,3 e efeito ≥ 8 p.p. **Não** se corrige igualando comprimentos nem acrescentando palavras inúteis: corrige-se a causa (template/protocolo).

Questões analisadas (4 alternativas): **8,343**. Acervo: correta+longa 25% (esperado 17%); correta+técnica 8% (esperado 6%); alertas: correta+longa 25% (esperado 17%); absolutos só nos distratores: 11% dos distratores × 3% das corretas.

### Legado × novas

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| novas | 5734 | 10% | 14% | 6% | 9%×3% | absolutos só nos distratores: 9% dos distratores × 3% das corretas |
| legado | 2609 | 58% | 22% | 12% | 16%×2% | correta+longa 58% (esperado 22%); correta+complexa (vírgulas) 20% (esperado 6%); absolutos só nos distratores: 16% dos distratores × 2% das corretas |

### Origem

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| autoral | 4911 | 8% | 13% | 4% | 6%×2% | - |
| legado | 2609 | 58% | 22% | 12% | 16%×2% | correta+longa 58% (esperado 22%); correta+complexa (vírgulas) 20% (esperado 6%); absolutos só nos distratores: 16% dos distratores × 2% das corretas |
| autoral_baseada_em_referencias | 823 | 25% | 23% | 14% | 30%×11% | correta+complexa (vírgulas) 19% (esperado 10%); absolutos só nos distratores: 30% dos distratores × 11% das corretas |

### Matéria (todas)

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| matematica | 809 | 6% | 9% | 0% | 1%×0% | - |
| estatistica | 482 | 1% | 10% | 0% | 1%×0% | - |
| fisica | 463 | 26% | 19% | 3% | 10%×2% | absolutos só nos distratores: 10% dos distratores × 2% das corretas |
| biologia | 453 | 50% | 20% | 13% | 28%×3% | correta+longa 50% (esperado 20%); correta+complexa (vírgulas) 17% (esperado 7%); absolutos só nos distratores: 28% dos distratores × 3% das corretas |
| geografia | 422 | 46% | 21% | 8% | 7%×0% | correta+longa 46% (esperado 21%) |
| quimica | 381 | 37% | 18% | 7% | 14%×2% | correta+longa 37% (esperado 18%); correta+complexa (vírgulas) 15% (esperado 6%); absolutos só nos distratores: 14% dos distratores × 2% das corretas |
| banco_dados | 293 | 2% | 12% | 1% | 2%×1% | - |
| logica_programacao | 239 | 1% | 2% | 0% | 1%×0% | - |
| matematica_financeira | 223 | 0% | 7% | 0% | 0%×0% | - |
| portugues | 215 | 37% | 20% | 7% | 10%×1% | correta+longa 37% (esperado 20%); absolutos só nos distratores: 10% dos distratores × 1% das corretas |
| historia | 202 | 83% | 24% | 16% | 9%×1% | correta+longa 83% (esperado 24%); correta+complexa (vírgulas) 37% (esperado 10%); absolutos só nos distratores: 9% dos distratores × 1% das corretas |
| literatura | 201 | 53% | 24% | 15% | 7%×0% | correta+longa 53% (esperado 24%); correta+complexa (vírgulas) 40% (esperado 11%) |
| filosofia | 200 | 52% | 24% | 14% | 22%×13% | correta+longa 52% (esperado 24%); correta+complexa (vírgulas) 23% (esperado 9%) |
| sociologia | 199 | 54% | 23% | 21% | 20%×3% | correta+longa 54% (esperado 23%); correta+técnica 21% (esperado 12%); correta+complexa (vírgulas) 30% (esperado 9%); absolutos só nos distratores: 20% dos distratores × 3% das corretas |
| educacao_fisica | 197 | 47% | 23% | 16% | 15%×4% | correta+longa 47% (esperado 23%); correta+complexa (vírgulas) 23% (esperado 8%); absolutos só nos distratores: 15% dos distratores × 4% das corretas |
| artes | 196 | 58% | 24% | 19% | 22%×1% | correta+longa 58% (esperado 24%); correta+complexa (vírgulas) 28% (esperado 10%); absolutos só nos distratores: 22% dos distratores × 1% das corretas |
| espanhol | 190 | 54% | 23% | 6% | 6%×2% | correta+longa 54% (esperado 23%) |
| ingles | 179 | 47% | 22% | 7% | 6%×1% | correta+longa 47% (esperado 22%) |
| informatica | 172 | 3% | 18% | 2% | 6%×2% | - |
| gestao_projetos | 163 | 7% | 16% | 6% | 7%×2% | - |
| contabilidade_geral | 161 | 1% | 4% | 1% | 0%×0% | - |
| economia | 157 | 6% | 14% | 2% | 7%×4% | - |
| sistemas_operacionais | 144 | 10% | 9% | 5% | 5%×1% | - |
| educacao_financeira | 130 | 3% | 10% | 2% | 5%×0% | - |
| redes | 110 | 4% | 5% | 2% | 3%×0% | - |
| raciocinio_logico | 104 | 3% | 6% | 0% | 3%×1% | - |
| adm_publica | 76 | 13% | 21% | 14% | 18%×4% | correta+complexa (vírgulas) 32% (esperado 11%); absolutos só nos distratores: 18% dos distratores × 4% das corretas |
| gestao_pessoas | 70 | 9% | 23% | 9% | 21%×3% | absolutos só nos distratores: 21% dos distratores × 3% das corretas; hedge só na correta: 14% das corretas × 5% dos distratores |
| didatica | 69 | 16% | 22% | 25% | 22%×6% | absolutos só nos distratores: 22% dos distratores × 6% das corretas |
| governanca_controle | 68 | 7% | 22% | 18% | 22%×9% | absolutos só nos distratores: 22% dos distratores × 9% das corretas |
| contabilidade_custos | 60 | 2% | 9% | 0% | 5%×0% | - |
| dir_consumidor | 55 | 22% | 24% | 24% | 34%×5% | absolutos só nos distratores: 34% dos distratores × 5% das corretas |
| arquitetura_computadores | 54 | 11% | 13% | 2% | 3%×0% | - |
| dir_ambiental | 53 | 13% | 22% | 25% | 40%×13% | absolutos só nos distratores: 40% dos distratores × 13% das corretas; abertura da correta destoa dos distratores em 11% |
| direitos_humanos | 47 | 13% | 23% | 9% | 28%×21% | - |
| pedagogia | 46 | 22% | 23% | 26% | 20%×4% | absolutos só nos distratores: 20% dos distratores × 4% das corretas; hedge só na correta: 9% das corretas × 1% dos distratores |
| auditoria | 40 | 15% | 22% | 18% | 18%×2% | correta+complexa (vírgulas) 45% (esperado 14%); absolutos só nos distratores: 18% dos distratores × 2% das corretas |
| computacao_nuvem | 40 | 30% | 24% | 15% | 29%×18% | - |
| engenharia_software | 40 | 35% | 23% | 10% | 16%×5% | absolutos só nos distratores: 16% dos distratores × 5% das corretas |
| psicologia_educacao | 40 | 15% | 22% | 10% | 15%×0% | absolutos só nos distratores: 15% dos distratores × 0% das corretas |
| redacao | 40 | 32% | 24% | 15% | 13%×5% | absolutos só nos distratores: 13% dos distratores × 5% das corretas |
| dir_proc_civil _(n<40)_ | 39 | 23% | 22% | 21% | 37%×15% | - |
| adm_materiais _(n<40)_ | 38 | 8% | 16% | 11% | 9%×0% | - |
| ciencia_dados_ia _(n<40)_ | 38 | 21% | 19% | 16% | 18%×5% | - |
| conhecimentos_bancarios _(n<40)_ | 38 | 21% | 22% | 16% | 17%×5% | - |
| logistica _(n<40)_ | 38 | 26% | 20% | 8% | 20%×5% | - |
| politicas_publicas _(n<40)_ | 38 | 39% | 20% | 3% | 13%×3% | - |
| gestao_escolar _(n<40)_ | 37 | 51% | 22% | 22% | 39%×14% | - |
| governanca_ti _(n<40)_ | 37 | 38% | 22% | 8% | 14%×0% | - |
| dir_previdenciario _(n<40)_ | 36 | 11% | 24% | 6% | 34%×19% | - |
| legislacao_especifica _(n<40)_ | 36 | 39% | 22% | 19% | 11%×6% | - |
| gestao_processos_qualidade _(n<40)_ | 34 | 35% | 24% | 3% | 14%×3% | - |
| dir_empresarial _(n<40)_ | 32 | 22% | 24% | 9% | 49%×22% | - |
| educacao_inclusiva _(n<40)_ | 32 | 16% | 23% | 16% | 32%×9% | - |
| dir_administrativo _(n<40)_ | 31 | 16% | 25% | 3% | 39%×6% | - |
| saude_publica_sus _(n<40)_ | 31 | 19% | 22% | 10% | 22%×6% | - |
| dir_constitucional _(n<40)_ | 30 | 23% | 24% | 17% | 31%×17% | - |
| seguranca_informacao _(n<40)_ | 27 | 4% | 21% | 11% | 33%×15% | - |
| legislacao_educacional _(n<40)_ | 24 | 29% | 21% | 12% | 21%×0% | - |
| dir_eleitoral _(n<40)_ | 24 | 33% | 23% | 4% | 8%×4% | - |

### Lote

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| (legado) | 2609 | 58% | 22% | 12% | 16%×2% | correta+longa 58% (esperado 22%); correta+complexa (vírgulas) 20% (esperado 6%); absolutos só nos distratores: 16% dos distratores × 2% das corretas |
| lote-0006 | 858 | 11% | 22% | 15% | 20%×7% | correta+complexa (vírgulas) 19% (esperado 9%); absolutos só nos distratores: 20% dos distratores × 7% das corretas |
| lote-0008 | 831 | 2% | 8% | 0% | 0%×0% | - |
| lote-0005 | 805 | 25% | 21% | 11% | 19%×6% | correta+complexa (vírgulas) 19% (esperado 9%); absolutos só nos distratores: 19% dos distratores × 6% das corretas |
| lote-0002 | 616 | 20% | 20% | 9% | 23%×8% | absolutos só nos distratores: 23% dos distratores × 8% das corretas |
| lote-0011 | 554 | 9% | 17% | 2% | 1%×0% | - |
| lote-0009 | 515 | 3% | 7% | 0% | 0%×0% | - |
| lote-0013 | 310 | 2% | 4% | 0% | 0%×0% | - |
| lote-0001 | 291 | 13% | 18% | 9% | 19%×4% | absolutos só nos distratores: 19% dos distratores × 4% das corretas |
| lote-0010 | 232 | 0% | 6% | 0% | 0%×0% | - |
| lote-0012 | 194 | 0% | 5% | 0% | 0%×0% | - |
| lote-0014 | 169 | 1% | 5% | 0% | 0%×0% | - |
| lote-0016 | 124 | 1% | 6% | 0% | 0%×0% | - |
| lote-0015 | 82 | 33% | 23% | 17% | 16%×7% | correta+complexa (vírgulas) 21% (esperado 10%) |
| lote-0007 | 74 | 0% | 5% | 0% | 0%×0% | - |
| lote-0003 | 41 | 7% | 10% | 0% | 0%×0% | - |
| lote-0004 _(n<40)_ | 38 | 3% | 12% | 0% | 0%×0% | - |

### Família geradora (só com alerta)

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| :juros_taxa_implicita | 55 | 0% | 7% | 0% | 0%×0% | correta+próxima do enunciado 45% (esperado 11%) |

### Dificuldade

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| medio | 4199 | 24% | 16% | 8% | 12%×3% | absolutos só nos distratores: 12% dos distratores × 3% das corretas |
| facil | 2950 | 22% | 17% | 7% | 9%×2% | absolutos só nos distratores: 9% dos distratores × 2% das corretas |
| dificil | 1194 | 41% | 17% | 9% | 14%×3% | correta+longa 41% (esperado 17%); correta+complexa (vírgulas) 16% (esperado 6%); absolutos só nos distratores: 14% dos distratores × 3% das corretas |

### Enchimento repetido (sufixo de 5 palavras em ≥8 alternativas de questões diferentes; apenas questões novas)

| Sufixo | nos distratores | na correta |
|---|--:|--:|
| (nenhum) | - | - |

**Grupos com alerta: 38**. Causas e correções: ver `PROTOCOLO_ESPECIALISTA.md` (seção Alternativas naturais) e `pipeline/qc.py` (aviso `pista_comprimento` no ingest).
