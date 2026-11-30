# Distribuição dos gabaritos

Gerado por `python tool/content/pipeline/gabaritos.py`. Colunas A–D = % de respostas corretas na **visão exportada** (após `embaralhar.py`); "alertas (bruto)" mostra o estado autorado/gerado antes do embaralhamento. Esperado em amostras grandes: ≈25% cada. Grupos com n<40 só informam (sem alerta). Só questões com 4 alternativas entram nas tabelas; outras quantidades são tratadas por `embaralhar.py`.

Questões analisadas: **10,864** (legado 2,609 + novas 8,255); por nº de alternativas: {4: 10864}.
Questões dependentes de posição (não embaralhadas, sinalizadas): **6**.

### Acervo completo

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| todas | 10864 | 25% | 25% | 24% | 25% | 3.7 | 31% | corrida 29, ciclo ABCD z=16.9, repetição z=-22.6, correta+longa 31% | correta+longa 31% |

### Legado × novas

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| novas | 8255 | 25% | 25% | 24% | 25% | 2.2 | 21% | corrida 29, ciclo ABCD z=19.4, repetição z=-26.1 | - |
| legado | 2609 | 25% | 26% | 24% | 25% | 2.8 | 62% | correta+longa 62% | correta+longa 62% |

### Origem

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| autoral | 7052 | 26% | 25% | 24% | 25% | 3.8 | 20% | corrida 29, ciclo ABCD z=18.3, repetição z=-24.7 | - |
| legado | 2609 | 25% | 26% | 24% | 25% | 2.8 | 62% | correta+longa 62% | correta+longa 62% |
| autoral_baseada_em_referencias | 1203 | 24% | 26% | 25% | 25% | 2.1 | 25% | ciclo ABCD z=6.1, repetição z=-8.6 | - |

### Dificuldade

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| medio | 5881 | 25% | 25% | 25% | 25% | 0.3 | 30% | corrida 19, ciclo ABCD z=4.6, repetição z=-15.1, correta+longa 30% | correta+longa 30% |
| facil | 3507 | 26% | 25% | 23% | 26% | 5.5 | 28% | corrida 15, ciclo ABCD z=12.2, repetição z=-10.1, correta+longa 28% | correta+longa 28% |
| dificil | 1476 | 25% | 27% | 24% | 24% | 3.6 | 44% | repetição z=-4.1, correta+longa 44% | correta+longa 44% |

### Categoria

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| concurso | 6283 | 25% | 25% | 24% | 25% | 1.5 | 21% | corrida 29, ciclo ABCD z=18.9, repetição z=-22.7 | - |
| vestibular | 3236 | 25% | 25% | 25% | 25% | 0.3 | 21% | ciclo ABCD z=8.3, repetição z=-16.8 | - |
| enem | 3063 | 25% | 25% | 25% | 25% | 0.3 | 19% | ciclo ABCD z=10.2, repetição z=-17.0 | - |
| (legado) | 2609 | 25% | 26% | 24% | 25% | 2.8 | 62% | correta+longa 62% | correta+longa 62% |

### Idioma

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| pt-BR | 10756 | 25% | 25% | 24% | 25% | 3.8 | 31% | corrida 29, ciclo ABCD z=17.0, repetição z=-22.6, correta+longa 31% | correta+longa 31% |
| es | 61 | 34% | 20% | 28% | 18% | 4.2 | 46% | correta+longa 46% | correta+longa 46% |
| en | 47 | 21% | 32% | 28% | 19% | 1.9 | 36% | - | - |

### Lote

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| (legado) | 2609 | 25% | 26% | 24% | 25% | 2.8 | 62% | correta+longa 62% | correta+longa 62% |
| lote-0006 | 858 | 27% | 25% | 22% | 26% | 5.2 | 13% | repetição z=-7.6 | - |
| lote-0020 | 843 | 25% | 24% | 26% | 24% | 0.9 | 21% | - | - |
| lote-0008 | 831 | 27% | 24% | 24% | 24% | 1.3 | 18% | repetição z=-12.9 | - |
| lote-0005 | 805 | 24% | 25% | 24% | 26% | 1.3 | 29% | ciclo ABCD z=7.8, repetição z=-7.9 | - |
| lote-0019 | 715 | 26% | 24% | 25% | 25% | 0.9 | 28% | desvio χ²=12.2, corrida 29 | - |
| lote-0002 | 616 | 25% | 25% | 26% | 24% | 1.1 | 24% | repetição z=-4.5 | - |
| lote-0011 | 554 | 27% | 26% | 22% | 25% | 3.9 | 17% | ciclo ABCD z=22.1, repetição z=-10.0 | - |
| lote-0009 | 515 | 25% | 25% | 23% | 27% | 1.2 | 20% | ciclo ABCD z=23.2, repetição z=-9.6 | - |
| lote-0021 | 396 | 24% | 25% | 24% | 27% | 0.8 | 23% | - | - |
| lote-0013 | 310 | 25% | 26% | 24% | 25% | 0.4 | 23% | repetição z=-8.4 | - |
| lote-0001 | 291 | 26% | 25% | 28% | 20% | 3.9 | 20% | ciclo ABCD z=6.0, repetição z=-4.8 | - |
| lote-0015 | 237 | 21% | 31% | 25% | 24% | 5.1 | 24% | repetição z=-5.6 | - |
| lote-0010 | 232 | 23% | 24% | 28% | 25% | 1.3 | 18% | repetição z=-7.1 | - |
| lote-0017 | 212 | 27% | 25% | 25% | 23% | 0.9 | 22% | repetição z=-7.6 | - |
| lote-0018 | 200 | 23% | 29% | 24% | 24% | 1.8 | 20% | ciclo ABCD z=16.7, repetição z=-7.8 | - |
| lote-0012 | 194 | 31% | 23% | 19% | 26% | 6.3 | 18% | ciclo ABCD z=-6.7, repetição z=-6.9 | - |
| lote-0014 | 169 | 16% | 25% | 29% | 30% | 8.4 | 18% | repetição z=-6.1 | - |
| lote-0016 | 124 | 24% | 28% | 24% | 23% | 0.7 | 23% | repetição z=-4.5 | - |
| lote-0007 | 74 | 32% | 20% | 24% | 23% | 2.4 | 16% | repetição z=-4.4 | - |
| lote-0003 | 41 | 27% | 27% | 15% | 32% | 2.6 | 24% | ciclo ABCD z=5.8 | - |
| lote-0004 _(amostra pequena)_ | 38 | 21% | 16% | 24% | 39% | 4.7 | 18% | - | - |

### Matéria

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| matematica | 891 | 23% | 25% | 26% | 26% | 2.9 | 22% | ciclo ABCD z=5.8, repetição z=-9.3 | - |
| biologia | 568 | 25% | 22% | 27% | 26% | 3.3 | 49% | repetição z=-3.9, correta+longa 49% | correta+longa 49% |
| geografia | 564 | 26% | 25% | 24% | 26% | 0.3 | 41% | ciclo ABCD z=3.6, correta+longa 41% | correta+longa 41% |
| fisica | 556 | 24% | 27% | 25% | 23% | 1.8 | 31% | repetição z=-3.3, correta+longa 31% | correta+longa 31% |
| quimica | 499 | 23% | 29% | 23% | 25% | 4.2 | 41% | correta+longa 41% | correta+longa 41% |
| estatistica | 482 | 27% | 24% | 24% | 24% | 1.2 | 15% | ciclo ABCD z=8.2, repetição z=-11.0 | - |
| filosofia | 299 | 24% | 26% | 22% | 28% | 2.8 | 45% | correta+longa 45% | correta+longa 45% |
| banco_dados | 293 | 28% | 25% | 22% | 26% | 2.4 | 15% | ciclo ABCD z=15.3, repetição z=-8.6 | - |
| historia | 283 | 26% | 24% | 26% | 24% | 0.5 | 66% | correta+longa 66% | correta+longa 66% |
| portugues | 271 | 23% | 25% | 22% | 30% | 3.8 | 41% | correta+longa 41% | correta+longa 41% |
| logica_programacao | 239 | 26% | 22% | 25% | 27% | 1.7 | 26% | repetição z=-6.2 | - |
| educacao_fisica | 223 | 26% | 25% | 23% | 26% | 0.6 | 47% | correta+longa 47% | correta+longa 47% |
| matematica_financeira | 223 | 30% | 26% | 19% | 25% | 4.9 | 15% | repetição z=-5.2 | - |
| literatura | 201 | 29% | 27% | 17% | 27% | 7.2 | 54% | correta+longa 54% | correta+longa 54% |
| sociologia | 199 | 30% | 31% | 21% | 19% | 8.7 | 55% | correta+longa 55% | correta+longa 55% |
| artes | 196 | 29% | 30% | 21% | 21% | 5.3 | 59% | corrida 7, ciclo ABCD z=3.5, correta+longa 59% | correta+longa 59% |
| espanhol | 190 | 29% | 23% | 26% | 21% | 3.1 | 56% | correta+longa 56% | correta+longa 56% |
| ingles | 179 | 23% | 23% | 25% | 28% | 1.0 | 51% | correta+longa 51% | correta+longa 51% |
| informatica | 172 | 27% | 22% | 27% | 24% | 1.4 | 11% | ciclo ABCD z=15.8, repetição z=-5.8 | - |
| gestao_projetos | 163 | 21% | 25% | 28% | 26% | 1.5 | 17% | repetição z=-5.7 | - |
| contabilidade_geral | 161 | 29% | 24% | 22% | 25% | 2.0 | 22% | repetição z=-4.2 | - |
| economia | 157 | 26% | 26% | 24% | 24% | 0.3 | 14% | repetição z=-3.9 | - |
| sistemas_operacionais | 144 | 28% | 26% | 19% | 27% | 3.2 | 26% | ciclo ABCD z=5.1, repetição z=-3.8 | corrida 7 |
| adm_publica | 131 | 31% | 20% | 28% | 21% | 4.2 | 18% | - | - |
| educacao_financeira | 130 | 30% | 30% | 21% | 19% | 5.3 | 18% | ciclo ABCD z=7.1, repetição z=-3.7 | - |
| didatica | 124 | 27% | 25% | 21% | 27% | 1.2 | 25% | - | - |
| contabilidade_custos | 113 | 25% | 20% | 27% | 27% | 1.5 | 25% | - | - |
| redes | 110 | 33% | 27% | 18% | 22% | 5.3 | 16% | ciclo ABCD z=-3.8, repetição z=-4.3 | - |
| auditoria | 107 | 23% | 27% | 22% | 27% | 0.8 | 21% | - | - |
| gestao_pessoas | 106 | 29% | 22% | 25% | 24% | 1.3 | 18% | - | - |
| raciocinio_logico | 104 | 29% | 24% | 23% | 24% | 0.8 | 20% | ciclo ABCD z=6.2, repetição z=-3.4 | - |
| marketing | 100 | 22% | 24% | 25% | 29% | 1.0 | 20% | - | - |
| psicologia | 100 | 23% | 32% | 24% | 21% | 2.8 | 19% | - | - |
| politica_comparada | 97 | 32% | 23% | 22% | 24% | 2.6 | 27% | - | - |
| conhecimentos_bancarios | 95 | 23% | 27% | 28% | 21% | 1.4 | 20% | - | - |
| pedagogia | 93 | 22% | 29% | 19% | 30% | 3.2 | 25% | - | - |
| engenharia_software | 92 | 37% | 17% | 22% | 24% | 7.8 | 30% | - | - |
| governanca_ti | 92 | 21% | 35% | 17% | 27% | 6.5 | 34% | - | - |
| criminologia | 92 | 34% | 22% | 25% | 20% | 4.3 | 21% | - | - |
| dir_financeiro | 92 | 24% | 20% | 36% | 21% | 6.2 | 9% | - | - |
| ciencia_dados_ia | 89 | 22% | 21% | 24% | 33% | 2.8 | 35% | - | - |
| psicologia_educacao | 89 | 22% | 26% | 22% | 29% | 1.1 | 16% | - | - |
| dir_militar | 87 | 18% | 28% | 26% | 28% | 2.1 | 25% | - | - |
| politicas_publicas | 86 | 30% | 19% | 24% | 27% | 2.5 | 35% | desvio χ²=51.2, corrida 30, repetição z=5.2 | - |
| adm_materiais | 84 | 32% | 25% | 26% | 17% | 4.1 | 23% | repetição z=-3.7 | - |
| afo | 83 | 28% | 36% | 17% | 19% | 7.7 | 24% | ciclo ABCD z=5.5 | - |
| seguranca_informacao | 76 | 22% | 22% | 34% | 21% | 3.5 | 22% | - | - |
| contabilidade_publica | 70 | 26% | 27% | 19% | 29% | 1.7 | 13% | repetição z=-3.7 | - |
| governanca_controle | 68 | 18% | 25% | 29% | 28% | 2.2 | 10% | - | - |
| adm_geral | 65 | 17% | 22% | 38% | 23% | 6.8 | 23% | ciclo ABCD z=5.5, repetição z=-3.8 | - |
| gestao_processos_qualidade | 63 | 16% | 22% | 33% | 29% | 4.4 | 32% | repetição z=-3.7 | - |
| dir_eleitoral | 58 | 14% | 38% | 22% | 26% | 7.0 | 26% | ciclo ABCD z=9.1, repetição z=-3.7 | - |
| logistica | 56 | 23% | 30% | 23% | 23% | 0.9 | 29% | repetição z=-4.0 | - |
| dir_consumidor | 55 | 16% | 27% | 24% | 33% | 3.1 | 24% | - | - |
| arquitetura_computadores | 54 | 26% | 24% | 22% | 28% | 0.4 | 24% | - | - |
| dir_ambiental | 53 | 25% | 28% | 21% | 26% | 0.7 | 17% | - | - |
| dir_previdenciario | 51 | 24% | 20% | 31% | 25% | 1.5 | 10% | ciclo ABCD z=7.3, repetição z=-3.8 | - |
| atualidades | 50 | 18% | 32% | 28% | 22% | 2.3 | 28% | - | - |
| direitos_humanos | 47 | 21% | 26% | 19% | 34% | 2.4 | 15% | - | - |
| dir_proc_civil | 46 | 20% | 28% | 30% | 22% | 1.5 | 28% | repetição z=-3.5 | - |
| dir_penal | 40 | 28% | 28% | 25% | 20% | 0.6 | 28% | ciclo ABCD z=5.3 | - |
| computacao_nuvem | 40 | 20% | 25% | 28% | 28% | 0.6 | 30% | - | - |
| redacao | 40 | 20% | 18% | 28% | 35% | 3.0 | 32% | - | - |
| gestao_escolar _(amostra pequena)_ | 37 | 27% | 32% | 16% | 24% | 2.0 | 51% | - | - |
| legislacao_especifica _(amostra pequena)_ | 36 | 17% | 28% | 33% | 22% | 2.2 | 42% | - | - |
| dir_trabalho _(amostra pequena)_ | 35 | 14% | 34% | 29% | 23% | 3.1 | 37% | - | - |
| legislacao_educacional _(amostra pequena)_ | 32 | 25% | 31% | 22% | 22% | 0.8 | 38% | - | - |
| dir_empresarial _(amostra pequena)_ | 32 | 28% | 22% | 16% | 34% | 2.5 | 22% | - | - |
| dir_proc_trabalho _(amostra pequena)_ | 32 | 28% | 25% | 19% | 28% | 0.8 | 16% | - | - |
| educacao_inclusiva _(amostra pequena)_ | 32 | 31% | 31% | 22% | 16% | 2.2 | 16% | - | - |
| dir_administrativo _(amostra pequena)_ | 31 | 32% | 13% | 29% | 26% | 2.7 | 16% | - | - |
| saude_publica_sus _(amostra pequena)_ | 31 | 35% | 23% | 16% | 26% | 2.4 | 23% | - | - |
| dir_constitucional _(amostra pequena)_ | 30 | 20% | 37% | 20% | 23% | 2.3 | 23% | - | - |
| dir_tributario _(amostra pequena)_ | 28 | 18% | 21% | 21% | 39% | 3.1 | 32% | - | - |
| arquivologia _(amostra pequena)_ | 28 | 32% | 18% | 25% | 25% | 1.1 | 36% | - | - |
| dir_proc_penal _(amostra pequena)_ | 23 | 17% | 13% | 22% | 48% | 6.7 | 43% | - | - |
| dir_internacional_publico _(amostra pequena)_ | 23 | 22% | 26% | 39% | 13% | 3.3 | 17% | - | - |
| dir_civil _(amostra pequena)_ | 20 | 20% | 50% | 25% | 5% | 8.4 | 35% | - | - |
| licitacoes_contratos _(amostra pequena)_ | 18 | 28% | 33% | 11% | 28% | 2.0 | 17% | - | - |
| etica_servico_publico _(amostra pequena)_ | 13 | 23% | 15% | 54% | 8% | 6.4 | 38% | - | - |
| redacao_oficial _(amostra pequena)_ | 2 | 0% | 0% | 100% | 0% | 6.0 | 0% | - | - |

### Família geradora

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| :sql_filtro_agregacao | 120 | 31% | 22% | 18% | 28% | 4.6 | 4% | ciclo ABCD z=18.9, repetição z=-6.3 | - |
| :tabela_frequencia | 116 | 21% | 24% | 28% | 28% | 1.5 | 22% | repetição z=-6.0 | - |
| :somase_planilha | 106 | 26% | 24% | 25% | 25% | 0.2 | 8% | ciclo ABCD z=14.8, repetição z=-5.9 | - |
| :regressao_reta | 81 | 30% | 23% | 22% | 25% | 1.0 | 5% | ciclo ABCD z=10.3, repetição z=-4.1 | - |
| :amplitude_interquartil | 80 | 34% | 28% | 20% | 19% | 4.7 | 21% | repetição z=-5.1 | - |
| :fecho_atributos | 79 | 24% | 27% | 28% | 22% | 0.7 | 25% | repetição z=-5.1 | - |
| :menor_caminho | 74 | 34% | 24% | 19% | 23% | 3.5 | 18% | ciclo ABCD z=-4.9, repetição z=-4.9 | - |
| :paginacao | 70 | 29% | 23% | 19% | 30% | 2.3 | 20% | ciclo ABCD z=8.0, repetição z=-3.7 | - |
| :dist_ponto_reta | 63 | 11% | 24% | 33% | 32% | 7.8 | 33% | repetição z=-4.3 | - |
| :pilha_fila | 62 | 21% | 31% | 21% | 27% | 1.7 | 26% | ciclo ABCD z=-3.9, repetição z=-4.5 | - |
| :crescimento_populacional | 60 | 27% | 28% | 22% | 23% | 0.7 | 22% | repetição z=-4.4 | - |
| :sql_agregacao | 55 | 31% | 25% | 20% | 24% | 1.4 | 16% | ciclo ABCD z=6.8, repetição z=-4.2 | - |
| :mediana | 55 | 31% | 22% | 16% | 31% | 3.4 | 25% | ciclo ABCD z=6.8, repetição z=-4.2 | - |
| :juros_taxa_implicita | 55 | 29% | 22% | 27% | 22% | 0.9 | 16% | repetição z=-3.6 | - |
| :pert_tres_pontos | 52 | 21% | 21% | 31% | 27% | 1.4 | 21% | repetição z=-4.1 | - |
| :vetores | 50 | 34% | 18% | 24% | 24% | 2.6 | 30% | ciclo ABCD z=4.9, repetição z=-4.0 | - |
| :matriz | 50 | 24% | 18% | 26% | 32% | 2.0 | 30% | ciclo ABCD z=4.9, repetição z=-4.0 | - |
| :geometria_analitica | 49 | 29% | 22% | 35% | 14% | 4.5 | 12% | ciclo ABCD z=6.0, repetição z=-4.0 | - |
| :polinomio | 48 | 19% | 31% | 19% | 31% | 3.0 | 21% | ciclo ABCD z=4.5, repetição z=-4.0 | - |
| :conjuntos | 45 | 22% | 18% | 38% | 22% | 4.2 | 36% | repetição z=-3.8 | - |
| :lei_cossenos | 40 | 18% | 22% | 40% | 20% | 5.0 | 0% | - | - |

### Tópico (só n ≥ 40)

| Grupo | n (4 alt.) | A | B | C | D | χ² | correta+longa | alertas (bruto) | alertas (exportada) |
|---|--:|--:|--:|--:|--:|--:|--:|---|---|
| banco_dados.sql_basico | 195 | 30% | 24% | 18% | 28% | 6.7 | 10% | ciclo ABCD z=18.7, repetição z=-7.5 | - |
| informatica.planilhas | 142 | 26% | 25% | 25% | 24% | 0.1 | 12% | ciclo ABCD z=17.1, repetição z=-6.5 | - |
| estatistica.leitura_graficos | 141 | 21% | 25% | 28% | 26% | 1.8 | 19% | repetição z=-6.2 | - |
| estatistica.dispersao | 133 | 33% | 22% | 23% | 23% | 4.7 | 17% | repetição z=-5.6 | - |
| matematica.Geometria analítica | 126 | 22% | 22% | 32% | 24% | 3.1 | 24% | repetição z=-5.2 | - |
| logica_programacao.estruturas_dados | 116 | 27% | 24% | 22% | 27% | 0.6 | 28% | repetição z=-6.0 | - |
| sistemas_operacionais.escalonamento_memoria | 113 | 26% | 23% | 20% | 31% | 2.8 | 20% | ciclo ABCD z=7.2, repetição z=-3.7 | - |
| gestao_projetos.escopo_prazo_custo | 89 | 17% | 22% | 31% | 29% | 4.7 | 16% | repetição z=-4.7 | - |
| estatistica.correlacao_regressao | 86 | 31% | 22% | 22% | 24% | 2.0 | 5% | ciclo ABCD z=10.2, repetição z=-3.8 | - |
| matematica_financeira.juros_compostos | 84 | 31% | 23% | 24% | 23% | 1.6 | 17% | repetição z=-3.5 | - |
| estatistica.media_mediana_moda | 82 | 28% | 26% | 21% | 26% | 0.9 | 20% | ciclo ABCD z=6.6, repetição z=-4.7 | - |
| redes.roteamento_comutacao | 82 | 34% | 24% | 20% | 22% | 4.0 | 17% | ciclo ABCD z=-4.9, repetição z=-4.4 | - |
| banco_dados.normalizacao | 81 | 23% | 27% | 27% | 22% | 0.6 | 25% | repetição z=-5.2 | - |
| fisica.Eletricidade | 77 | 18% | 34% | 25% | 23% | 3.9 | 14% | - | - |
| quimica.Físico-Química | 74 | 19% | 22% | 23% | 36% | 5.5 | 23% | - | - |
| matematica.Trigonometria | 68 | 24% | 21% | 37% | 19% | 5.3 | 1% | repetição z=-3.3 | - |
| quimica.Estequiometria | 68 | 31% | 32% | 15% | 22% | 5.5 | 28% | - | - |
| biologia.Relações ecológicas | 65 | 26% | 28% | 20% | 26% | 0.9 | 22% | repetição z=-4.3 | - |
| matematica.Polinômios | 62 | 18% | 29% | 21% | 32% | 3.4 | 19% | ciclo ABCD z=4.4 | - |
| matematica.Conteúdos avançados | 62 | 24% | 21% | 26% | 29% | 0.8 | 31% | ciclo ABCD z=4.1, repetição z=-3.9 | - |
| fisica.Ondulatória | 59 | 22% | 27% | 27% | 24% | 0.5 | 27% | - | - |
| matematica.Conjuntos | 59 | 29% | 19% | 31% | 22% | 2.2 | 37% | ciclo ABCD z=3.5 | - |
| contabilidade_geral.depreciacao_ativos | 58 | 24% | 29% | 19% | 28% | 1.4 | 24% | - | - |
| raciocinio_logico.sequencias_padroes | 55 | 25% | 24% | 24% | 27% | 0.2 | 18% | ciclo ABCD z=6.8, repetição z=-3.6 | - |
| fisica.Cinemática | 51 | 37% | 22% | 20% | 22% | 4.1 | 20% | - | - |
| didatica.relacao_professor_aluno | 51 | 25% | 24% | 31% | 20% | 1.5 | 20% | - | - |
| matematica.Análise combinatória | 50 | 22% | 32% | 24% | 22% | 1.4 | 14% | - | - |
| economia.oferta_demanda | 50 | 20% | 26% | 34% | 20% | 2.6 | 14% | - | - |
| quimica.Soluções | 49 | 18% | 29% | 24% | 29% | 1.4 | 22% | - | - |
| afo.creditos_adicionais | 46 | 39% | 28% | 15% | 17% | 6.7 | 11% | ciclo ABCD z=8.5 | - |
| psicologia_educacao.aprendizagem_motivacao | 45 | 24% | 33% | 20% | 22% | 1.8 | 20% | - | - |
| matematica_financeira.porcentagem_variacao | 44 | 32% | 27% | 23% | 18% | 1.8 | 18% | - | - |
| psicologia_educacao.desenvolvimento_humano | 44 | 20% | 18% | 25% | 36% | 3.5 | 11% | - | - |
| geografia.Geografia humana | 43 | 19% | 28% | 33% | 21% | 2.1 | 19% | ciclo ABCD z=9.4, repetição z=-3.7 | - |
| contabilidade_custos.custeio_absorcao_variavel | 42 | 24% | 21% | 38% | 17% | 4.3 | 19% | - | - |
| educacao_financeira.poupanca_investimentos | 41 | 27% | 29% | 27% | 17% | 1.4 | 32% | ciclo ABCD z=8.0, repetição z=-3.7 | - |
| logica_programacao.funcoes_recursao | 41 | 22% | 27% | 17% | 34% | 2.6 | 34% | - | - |
| logica_programacao.estruturas_controle | 40 | 22% | 12% | 32% | 32% | 4.4 | 12% | - | - |
| gestao_processos_qualidade.indicadores_melhoria | 40 | 20% | 22% | 38% | 20% | 3.4 | 30% | - | - |

**Grupos com alerta de posição (χ², corrida, ciclo, repetição) na visão exportada: 1. Grupos em que a correta tende a ser a mais longa: 23** (vieses herdados do legado/autoria; tratados por `tool/content/vies.py`, não por embaralhamento). Com muitos grupos (matéria, tópico, família) algum χ² alto pode ser acaso; os limiares são p<0,01 (grandes recortes) e p<0,001 (matéria/tópico/família). Investigar só se persistir.
