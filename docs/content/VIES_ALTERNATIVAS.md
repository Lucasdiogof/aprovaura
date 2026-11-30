# Viés de redação das alternativas

Gerado por `python tool/content/pipeline/vies_alternativas.py` (só leitura). O embaralhamento corrige a posição da correta, **não** pistas de redação. Medidas: *correta+longa* = correta é a única mais longa (esperado ≈ 25% × fração de questões com maior única); *correta+técnica* = mais palavras de ≥12 letras; *absolutos* = sempre/nunca/apenas/somente… (taxa por distrator × por correta); hedge, caricatura, enchimento repetido, estrutura e sobreposição com o enunciado. Alerta: n≥40, z>3,3 e efeito ≥ 8 p.p. **Não** se corrige igualando comprimentos nem acrescentando palavras inúteis: corrige-se a causa (template/protocolo).

Questões analisadas (4 alternativas): **10,864**. Acervo: correta+longa 23% (esperado 17%); correta+técnica 8% (esperado 6%); alertas: absolutos só nos distratores: 11% dos distratores × 3% das corretas.

### Legado × novas

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| novas | 8255 | 12% | 16% | 7% | 9%×3% | - |
| legado | 2609 | 58% | 22% | 12% | 16%×2% | correta+longa 58% (esperado 22%); correta+complexa (vírgulas) 20% (esperado 6%); absolutos só nos distratores: 16% dos distratores × 2% das corretas |

### Origem

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| autoral | 7052 | 10% | 15% | 6% | 7%×2% | - |
| legado | 2609 | 58% | 22% | 12% | 16%×2% | correta+longa 58% (esperado 22%); correta+complexa (vírgulas) 20% (esperado 6%); absolutos só nos distratores: 16% dos distratores × 2% das corretas |
| autoral_baseada_em_referencias | 1203 | 23% | 23% | 13% | 24%×10% | correta+complexa (vírgulas) 19% (esperado 10%); absolutos só nos distratores: 24% dos distratores × 10% das corretas |

### Matéria (todas)

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| matematica | 891 | 6% | 9% | 0% | 1%×1% | - |
| biologia | 568 | 43% | 20% | 12% | 23%×3% | correta+longa 43% (esperado 20%); correta+complexa (vírgulas) 17% (esperado 7%); absolutos só nos distratores: 23% dos distratores × 3% das corretas |
| geografia | 564 | 35% | 20% | 8% | 6%×0% | correta+longa 35% (esperado 20%) |
| fisica | 556 | 24% | 18% | 3% | 9%×2% | absolutos só nos distratores: 9% dos distratores × 2% das corretas |
| quimica | 499 | 32% | 17% | 7% | 11%×2% | correta+longa 32% (esperado 17%); absolutos só nos distratores: 11% dos distratores × 2% das corretas |
| estatistica | 482 | 1% | 10% | 0% | 1%×0% | - |
| filosofia | 299 | 42% | 24% | 14% | 23%×11% | correta+longa 42% (esperado 24%); correta+complexa (vírgulas) 24% (esperado 10%) |
| banco_dados | 293 | 2% | 12% | 1% | 2%×1% | - |
| historia | 283 | 65% | 24% | 15% | 12%×2% | correta+longa 65% (esperado 24%); correta+complexa (vírgulas) 33% (esperado 9%); absolutos só nos distratores: 12% dos distratores × 2% das corretas |
| portugues | 271 | 34% | 20% | 7% | 11%×2% | correta+longa 34% (esperado 20%); absolutos só nos distratores: 11% dos distratores × 2% das corretas |
| logica_programacao | 239 | 1% | 2% | 0% | 1%×0% | - |
| educacao_fisica | 223 | 42% | 20% | 14% | 14%×3% | correta+longa 42% (esperado 20%); correta+complexa (vírgulas) 21% (esperado 7%); absolutos só nos distratores: 14% dos distratores × 3% das corretas |
| matematica_financeira | 223 | 0% | 7% | 0% | 0%×0% | - |
| literatura | 201 | 53% | 24% | 15% | 7%×0% | correta+longa 53% (esperado 24%); correta+complexa (vírgulas) 40% (esperado 11%) |
| sociologia | 199 | 54% | 23% | 21% | 20%×3% | correta+longa 54% (esperado 23%); correta+técnica 21% (esperado 12%); correta+complexa (vírgulas) 30% (esperado 9%); absolutos só nos distratores: 20% dos distratores × 3% das corretas |
| artes | 196 | 58% | 24% | 19% | 22%×1% | correta+longa 58% (esperado 24%); correta+complexa (vírgulas) 28% (esperado 10%); absolutos só nos distratores: 22% dos distratores × 1% das corretas |
| espanhol | 190 | 54% | 23% | 6% | 6%×2% | correta+longa 54% (esperado 23%) |
| ingles | 179 | 47% | 22% | 7% | 6%×1% | correta+longa 47% (esperado 22%) |
| informatica | 172 | 3% | 18% | 2% | 6%×2% | - |
| gestao_projetos | 163 | 7% | 16% | 6% | 7%×2% | - |
| contabilidade_geral | 161 | 1% | 4% | 1% | 0%×0% | - |
| economia | 157 | 6% | 14% | 2% | 7%×4% | - |
| sistemas_operacionais | 144 | 10% | 9% | 5% | 5%×1% | - |
| adm_publica | 131 | 18% | 21% | 19% | 13%×5% | correta+complexa (vírgulas) 27% (esperado 9%) |
| educacao_financeira | 130 | 3% | 10% | 2% | 5%×0% | - |
| didatica | 124 | 22% | 22% | 24% | 21%×3% | absolutos só nos distratores: 21% dos distratores × 3% das corretas |
| contabilidade_custos | 113 | 12% | 12% | 5% | 5%×2% | - |
| redes | 110 | 4% | 5% | 2% | 3%×0% | - |
| auditoria | 107 | 21% | 21% | 15% | 13%×3% | correta+complexa (vírgulas) 25% (esperado 9%); absolutos só nos distratores: 13% dos distratores × 3% das corretas |
| gestao_pessoas | 106 | 15% | 23% | 13% | 18%×2% | absolutos só nos distratores: 18% dos distratores × 2% das corretas; hedge só na correta: 9% das corretas × 3% dos distratores |
| raciocinio_logico | 104 | 3% | 6% | 0% | 3%×1% | - |
| marketing | 100 | 18% | 24% | 15% | 10%×1% | absolutos só nos distratores: 10% dos distratores × 1% das corretas |
| psicologia | 100 | 18% | 23% | 16% | 11%×2% | absolutos só nos distratores: 11% dos distratores × 2% das corretas |
| politica_comparada | 97 | 23% | 22% | 11% | 18%×5% | absolutos só nos distratores: 18% dos distratores × 5% das corretas |
| conhecimentos_bancarios | 95 | 20% | 22% | 14% | 15%×4% | correta+complexa (vírgulas) 20% (esperado 9%); absolutos só nos distratores: 15% dos distratores × 4% das corretas |
| pedagogia | 93 | 22% | 23% | 19% | 13%×5% | - |
| engenharia_software | 92 | 28% | 22% | 11% | 12%×3% | correta+próxima do enunciado 40% (esperado 22%); absolutos só nos distratores: 12% dos distratores × 3% das corretas |
| governanca_ti | 92 | 30% | 20% | 9% | 9%×1% | correta+complexa (vírgulas) 23% (esperado 8%); absolutos só nos distratores: 9% dos distratores × 1% das corretas |
| criminologia | 92 | 20% | 24% | 14% | 11%×8% | correta+complexa (vírgulas) 17% (esperado 6%); hedge só na correta: 11% das corretas × 3% dos distratores |
| dir_financeiro | 92 | 7% | 22% | 9% | 16%×7% | correta+complexa (vírgulas) 23% (esperado 10%); absolutos só nos distratores: 16% dos distratores × 7% das corretas; abertura da correta destoa dos distratores em 14% |
| ciencia_dados_ia | 89 | 28% | 19% | 17% | 13%×2% | absolutos só nos distratores: 13% dos distratores × 2% das corretas |
| psicologia_educacao | 89 | 12% | 22% | 16% | 10%×2% | absolutos só nos distratores: 10% dos distratores × 2% das corretas |
| dir_militar | 87 | 23% | 24% | 13% | 15%×7% | abertura da correta destoa dos distratores em 13% |
| politicas_publicas | 86 | 33% | 22% | 13% | 10%×2% | correta+complexa (vírgulas) 19% (esperado 8%); absolutos só nos distratores: 10% dos distratores × 2% das corretas |
| adm_materiais | 84 | 8% | 13% | 5% | 4%×0% | - |
| afo | 83 | 14% | 17% | 4% | 4%×6% | - |
| seguranca_informacao | 76 | 20% | 21% | 12% | 19%×12% | - |
| contabilidade_publica | 70 | 9% | 19% | 7% | 5%×6% | - |
| governanca_controle | 68 | 7% | 22% | 18% | 22%×9% | absolutos só nos distratores: 22% dos distratores × 9% das corretas |
| adm_geral | 65 | 22% | 23% | 25% | 8%×3% | - |
| gestao_processos_qualidade | 63 | 19% | 13% | 2% | 7%×2% | - |
| dir_eleitoral | 58 | 14% | 12% | 2% | 3%×2% | - |
| logistica | 56 | 18% | 15% | 5% | 14%×4% | absolutos só nos distratores: 14% dos distratores × 4% das corretas |
| dir_consumidor | 55 | 22% | 24% | 24% | 34%×5% | absolutos só nos distratores: 34% dos distratores × 5% das corretas |
| arquitetura_computadores | 54 | 11% | 13% | 2% | 3%×0% | - |
| dir_ambiental | 53 | 13% | 22% | 25% | 40%×13% | absolutos só nos distratores: 40% dos distratores × 13% das corretas; abertura da correta destoa dos distratores em 11% |
| dir_previdenciario | 51 | 10% | 20% | 4% | 24%×14% | - |
| atualidades | 50 | 28% | 24% | 12% | 19%×12% | correta+complexa (vírgulas) 30% (esperado 11%) |
| direitos_humanos | 47 | 13% | 23% | 9% | 28%×21% | - |
| dir_proc_civil | 46 | 20% | 19% | 17% | 31%×13% | absolutos só nos distratores: 31% dos distratores × 13% das corretas; abertura da correta destoa dos distratores em 13% |

### Lote

| Grupo | n | correta+longa | esperado | corr.+técnica | absolutos (dist×corr) | alertas |
|---|--:|--:|--:|--:|--:|---|
| (legado) | 2609 | 58% | 22% | 12% | 16%×2% | correta+longa 58% (esperado 22%); correta+complexa (vírgulas) 20% (esperado 6%); absolutos só nos distratores: 16% dos distratores × 2% das corretas |
| lote-0006 | 858 | 11% | 22% | 15% | 20%×7% | correta+complexa (vírgulas) 19% (esperado 9%); absolutos só nos distratores: 20% dos distratores × 7% das corretas |
| lote-0020 | 843 | 16% | 20% | 9% | 9%×4% | correta+complexa (vírgulas) 15% (esperado 7%) |
| lote-0008 | 831 | 2% | 8% | 0% | 0%×0% | - |
| lote-0005 | 805 | 25% | 21% | 11% | 19%×6% | correta+complexa (vírgulas) 19% (esperado 9%); absolutos só nos distratores: 19% dos distratores × 6% das corretas |
| lote-0019 | 715 | 25% | 21% | 17% | 9%×3% | - |
| lote-0002 | 616 | 20% | 20% | 9% | 23%×8% | absolutos só nos distratores: 23% dos distratores × 8% das corretas |
| lote-0011 | 554 | 9% | 17% | 2% | 1%×0% | - |
| lote-0009 | 515 | 3% | 7% | 0% | 0%×0% | - |
| lote-0021 | 396 | 20% | 23% | 14% | 16%×4% | correta+próxima do enunciado 29% (esperado 21%); absolutos só nos distratores: 16% dos distratores × 4% das corretas |
| lote-0013 | 310 | 2% | 4% | 0% | 0%×0% | - |
| lote-0001 | 291 | 13% | 18% | 9% | 19%×4% | absolutos só nos distratores: 19% dos distratores × 4% das corretas |
| lote-0015 | 237 | 23% | 23% | 11% | 11%×9% | correta+complexa (vírgulas) 21% (esperado 9%) |
| lote-0010 | 232 | 0% | 6% | 0% | 0%×0% | - |
| lote-0017 | 212 | 3% | 6% | 0% | 0%×0% | - |
| lote-0018 | 200 | 2% | 8% | 0% | 0%×0% | - |
| lote-0012 | 194 | 0% | 5% | 0% | 0%×0% | - |
| lote-0014 | 169 | 1% | 5% | 0% | 0%×0% | - |
| lote-0016 | 124 | 1% | 6% | 0% | 0%×0% | - |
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
| medio | 5881 | 22% | 17% | 9% | 12%×3% | absolutos só nos distratores: 12% dos distratores × 3% das corretas |
| facil | 3507 | 21% | 18% | 7% | 9%×2% | absolutos só nos distratores: 9% dos distratores × 2% das corretas |
| dificil | 1476 | 35% | 17% | 8% | 12%×3% | correta+longa 35% (esperado 17%); correta+complexa (vírgulas) 14% (esperado 5%); absolutos só nos distratores: 12% dos distratores × 3% das corretas |

### Posto numérico da correta (famílias geradoras; menor→maior; χ² gl=3, p<0,001 = 16,3)

| Família | n | menor | 2º | 3º | maior | χ² |
|---|--:|--:|--:|--:|--:|--:|
| :regressao_reta | 81 | 0% | 0% | 100% | 0% | 243 |
| :amplitude_interquartil | 80 | 0% | 100% | 0% | 0% | 240 |
| :fecho_atributos | 79 | 0% | 0% | 100% | 0% | 237 |
| :menor_caminho | 74 | 100% | 0% | 0% | 0% | 222 |
| :dist_ponto_reta | 63 | 0% | 0% | 100% | 0% | 189 |
| :juros_taxa_implicita | 55 | 0% | 100% | 0% | 0% | 165 |
| :polinomio | 48 | 0% | 0% | 0% | 100% | 144 |
| :tabela_frequencia | 116 | 14% | 71% | 16% | 0% | 136 |
| :paginacao | 70 | 0% | 23% | 77% | 0% | 111 |
| :matriz | 50 | 0% | 78% | 22% | 0% | 81 |
| :geometria_analitica | 49 | 4% | 80% | 16% | 0% | 81 |
| :sql_filtro_agregacao | 120 | 23% | 54% | 22% | 0% | 71 |
| :vetores | 50 | 0% | 44% | 56% | 0% | 51 |
| :somase_planilha | 106 | 26% | 49% | 25% | 0% | 51 |
| :conjuntos | 45 | 0% | 58% | 42% | 0% | 47 |
| :crescimento_populacional | 60 | 20% | 22% | 58% | 0% | 43 |
| :lei_cossenos | 40 | 50% | 0% | 50% | 0% | 40 |
| :sql_agregacao | 55 | 29% | 16% | 55% | 0% | 35 |
| :pert_tres_pontos | 52 | 48% | 21% | 31% | 0% | 25 |

19 de 21 famílias com posto numérico previsível (o embaralhamento corrige a letra, não o posto: corrigir no `distratores` da família).

### Enchimento repetido (sufixo de 5 palavras em ≥8 alternativas de questões diferentes; apenas questões novas)

| Sufixo | nos distratores | na correta |
|---|--:|--:|
| (nenhum) | - | - |

**Grupos com alerta: 51**. Causas e correções: ver `PROTOCOLO_ESPECIALISTA.md` (seção Alternativas naturais) e `pipeline/qc.py` (aviso `pista_comprimento` no ingest).
