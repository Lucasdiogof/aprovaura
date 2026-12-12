# Inventario por materia (82)

Gerado por `tool/content/learning/expansao/build_inventory.py`. Colunas completas no CSV. `estudaveis` = folhas + agregadores com >= 10 questoes proprias ou ficha. `pct` = nos estudaveis com ao menos uma ficha (qualquer estado) / estudaveis. Prioridade = questoes x % de lacuna (alta >= P67, media >= P33).

| materia | area | n_topicos_nos | n_estudaveis | questoes_servíveis | fichas_total | f_publicavel_seed_final | f_revisao_humana | f_rascunho | f_retida | topicos_cobertos(qualquer ficha) | pct_cobertura | lacunas(estudavel sem ficha) | trilhas_so_pratica | prioridade |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| fisica | Naturezas | 41 | 37 | 1735 | 1 | 1 | 0 | 0 | 0 | 1 | 3% | 36 | - | alta |
| matematica | Exatas | 41 | 39 | 1274 | 2 | 2 | 0 | 0 | 0 | 2 | 5% | 37 | - | alta |
| biologia | Naturezas | 84 | 75 | 1049 | 1 | 1 | 0 | 0 | 0 | 1 | 1% | 74 | - | alta |
| geografia | Humanas | 130 | 121 | 1023 | 1 | 0 | 0 | 0 | 1 | 1 | 1% | 120 | - | alta |
| quimica | Naturezas | 47 | 44 | 801 | 1 | 1 | 0 | 0 | 0 | 1 | 2% | 43 | - | alta |
| estatistica | Exatas | 8 | 8 | 483 | 3 | 3 | 0 | 0 | 0 | 3 | 38% | 5 | - | alta |
| ingles | Linguagens | 28 | 23 | 311 | 1 | 1 | 0 | 0 | 0 | 1 | 4% | 22 | - | alta |
| historia | Humanas | 29 | 27 | 302 | 1 | 1 | 0 | 0 | 0 | 1 | 4% | 26 | - | alta |
| portugues | Linguagens | 28 | 25 | 303 | 1 | 1 | 0 | 0 | 0 | 1 | 4% | 24 | - | alta |
| banco_dados | TI | 6 | 6 | 293 | 1 | 1 | 0 | 0 | 0 | 1 | 17% | 5 | ti-seguranca-redes-dados | alta |
| sociologia | Humanas | 28 | 22 | 330 | 9 | 5 | 0 | 4 | 0 | 7 | 32% | 15 | - | alta |
| logica_programacao | TI | 6 | 6 | 239 | 1 | 1 | 0 | 0 | 0 | 1 | 17% | 5 | - | alta |
| espanhol | Linguagens | 28 | 20 | 184 | 1 | 1 | 0 | 0 | 0 | 1 | 5% | 19 | - | alta |
| matematica_financeira | Exatas | 8 | 8 | 223 | 2 | 2 | 0 | 0 | 0 | 2 | 25% | 6 | - | alta |
| literatura | Linguagens | 28 | 22 | 246 | 9 | 4 | 0 | 4 | 1 | 8 | 36% | 14 | - | alta |
| educacao_fisica | Linguagens | 28 | 20 | 223 | 9 | 0 | 3 | 6 | 0 | 7 | 35% | 13 | - | alta |
| filosofia | Humanas | 28 | 20 | 260 | 10 | 7 | 0 | 3 | 0 | 9 | 45% | 11 | - | alta |
| contabilidade_geral | Administracao/Contabilidade/Economia | 6 | 6 | 161 | 1 | 1 | 0 | 0 | 0 | 1 | 17% | 5 | - | alta |
| artes | Linguagens | 28 | 20 | 194 | 9 | 0 | 3 | 6 | 0 | 7 | 35% | 13 | - | alta |
| redacao | Linguagens | 10 | 10 | 138 | 3 | 0 | 0 | 3 | 0 | 1 | 10% | 9 | - | alta |
| informatica | TI | 7 | 7 | 172 | 2 | 1 | 0 | 1 | 0 | 2 | 29% | 5 | - | media |
| etica_empresarial | Administracao/Contabilidade/Economia | 9 | 9 | 121 | 0 | 0 | 0 | 0 | 0 | 0 | 0% | 9 | - | media |
| politica_comparada | Humanas | 10 | 10 | 112 | 0 | 0 | 0 | 0 | 0 | 0 | 0% | 10 | - | media |
| criminologia | Direito | 16 | 16 | 101 | 0 | 0 | 0 | 0 | 0 | 0 | 0% | 16 | - | media |
| dir_financeiro | Direito | 19 | 19 | 100 | 0 | 0 | 0 | 0 | 0 | 0 | 0% | 19 | - | media |
| dir_militar | Direito | 15 | 15 | 100 | 0 | 0 | 0 | 0 | 0 | 0 | 0% | 15 | - | media |
| marketing | Administracao/Contabilidade/Economia | 12 | 12 | 100 | 0 | 0 | 0 | 0 | 0 | 0 | 0% | 12 | - | media |
| psicologia | Humanas | 12 | 12 | 100 | 0 | 0 | 0 | 0 | 0 | 0 | 0% | 12 | - | media |
| pedagogia | Educacao | 5 | 5 | 118 | 1 | 1 | 0 | 0 | 0 | 1 | 20% | 4 | - | media |
| atualidades | Humanas | 5 | 5 | 116 | 1 | 1 | 0 | 0 | 0 | 1 | 20% | 4 | - | media |
| dir_administrativo | Direito | 10 | 10 | 102 | 1 | 0 | 1 | 0 | 0 | 1 | 10% | 9 | direito-administrativo-fundamentos; concursos-administrativos-geral | media |
| dir_civil | Direito | 8 | 8 | 100 | 1 | 0 | 1 | 0 | 0 | 1 | 12% | 7 | - | media |
| dir_penal | Direito | 8 | 8 | 100 | 1 | 0 | 1 | 0 | 0 | 1 | 12% | 7 | - | media |
| dir_proc_civil | Direito | 8 | 8 | 100 | 1 | 0 | 1 | 0 | 0 | 1 | 12% | 7 | - | media |
| redes | TI | 5 | 5 | 110 | 1 | 1 | 0 | 0 | 0 | 1 | 20% | 4 | - | media |
| dir_tributario | Direito | 7 | 7 | 101 | 1 | 0 | 1 | 0 | 0 | 1 | 14% | 6 | - | media |
| afo | Administracao/Contabilidade/Economia | 7 | 7 | 100 | 1 | 0 | 1 | 0 | 0 | 1 | 14% | 6 | - | media |
| dir_proc_penal | Direito | 7 | 7 | 100 | 1 | 0 | 1 | 0 | 0 | 1 | 14% | 6 | - | media |
| dir_trabalho | Direito | 7 | 7 | 100 | 1 | 0 | 1 | 0 | 0 | 1 | 14% | 6 | - | media |
| adm_geral | Administracao/Contabilidade/Economia | 6 | 6 | 101 | 1 | 1 | 0 | 0 | 0 | 1 | 17% | 5 | - | media |
| licitacoes_contratos | Direito | 6 | 6 | 101 | 1 | 0 | 1 | 0 | 0 | 1 | 17% | 5 | concursos-administrativos-geral | media |
| contabilidade_publica | Administracao/Contabilidade/Economia | 5 | 5 | 100 | 1 | 0 | 1 | 0 | 0 | 1 | 20% | 4 | - | baixa |
| dir_constitucional | Direito | 10 | 10 | 100 | 2 | 0 | 2 | 0 | 0 | 2 | 20% | 8 | concursos-administrativos-geral | baixa |
| legislacao_educacional | Educacao | 3 | 3 | 111 | 1 | 0 | 1 | 0 | 0 | 1 | 33% | 2 | - | baixa |
| arquivologia | Administracao/Contabilidade/Economia | 3 | 3 | 100 | 1 | 0 | 1 | 0 | 0 | 1 | 33% | 2 | concursos-administrativos-geral | baixa |
| etica_servico_publico | Administracao/Contabilidade/Economia | 3 | 3 | 101 | 1 | 0 | 1 | 0 | 0 | 1 | 33% | 2 | - | baixa |
| seguranca_informacao | TI | 6 | 6 | 100 | 2 | 1 | 1 | 0 | 0 | 2 | 33% | 4 | - | baixa |
| raciocinio_logico | Exatas | 8 | 8 | 104 | 3 | 2 | 0 | 1 | 0 | 3 | 38% | 5 | - | baixa |
| redacao_oficial | Linguagens | 2 | 2 | 106 | 1 | 0 | 1 | 0 | 0 | 1 | 50% | 1 | - | baixa |
| dir_proc_trabalho | Direito | 6 | 6 | 100 | 3 | 0 | 2 | 1 | 0 | 3 | 50% | 3 | - | baixa |
| auditoria | Administracao/Contabilidade/Economia | 5 | 5 | 107 | 3 | 0 | 3 | 0 | 0 | 3 | 60% | 2 | - | baixa |
| legislacao_especifica | Seguranca/Outros | 3 | 3 | 130 | 3 | 0 | 3 | 0 | 0 | 2 | 67% | 1 | - | baixa |
| engenharia_software | TI | 5 | 5 | 102 | 3 | 3 | 0 | 0 | 0 | 3 | 60% | 2 | - | baixa |
| dir_eleitoral | Direito | 5 | 5 | 100 | 3 | 0 | 0 | 3 | 0 | 3 | 60% | 2 | - | baixa |
| dir_empresarial | Direito | 5 | 5 | 100 | 3 | 0 | 3 | 0 | 0 | 3 | 60% | 2 | - | baixa |
| dir_previdenciario | Direito | 5 | 5 | 100 | 3 | 0 | 3 | 0 | 0 | 3 | 60% | 2 | - | baixa |
| sistemas_operacionais | TI | 4 | 4 | 144 | 4 | 3 | 0 | 1 | 0 | 3 | 75% | 1 | - | baixa |
| contabilidade_custos | Administracao/Contabilidade/Economia | 4 | 4 | 109 | 3 | 0 | 0 | 3 | 0 | 3 | 75% | 1 | - | baixa |
| conhecimentos_bancarios | Administracao/Contabilidade/Economia | 4 | 4 | 102 | 3 | 0 | 3 | 0 | 0 | 3 | 75% | 1 | - | baixa |
| adm_materiais | Administracao/Contabilidade/Economia | 3 | 3 | 100 | 3 | 0 | 0 | 3 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
| adm_publica | Administracao/Contabilidade/Economia | 4 | 4 | 131 | 9 | 0 | 4 | 5 | 0 | 4 | 100% | 0 | - | sem questoes/lacuna |
| arquitetura_computadores | TI | 3 | 3 | 100 | 4 | 1 | 0 | 3 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
| ciencia_dados_ia | TI | 3 | 3 | 102 | 3 | 2 | 1 | 0 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
| computacao_nuvem | TI | 2 | 2 | 115 | 4 | 3 | 0 | 1 | 0 | 2 | 100% | 0 | - | sem questoes/lacuna |
| didatica | Educacao | 3 | 3 | 211 | 9 | 0 | 3 | 6 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
| dir_ambiental | Direito | 5 | 5 | 100 | 9 | 0 | 9 | 0 | 0 | 5 | 100% | 0 | - | sem questoes/lacuna |
| dir_consumidor | Direito | 4 | 4 | 100 | 9 | 0 | 3 | 5 | 1 | 4 | 100% | 0 | - | sem questoes/lacuna |
| dir_internacional_publico | Direito | 3 | 3 | 100 | 3 | 0 | 3 | 0 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
| direitos_humanos | Direito | 5 | 5 | 100 | 9 | 0 | 8 | 1 | 0 | 5 | 100% | 0 | - | sem questoes/lacuna |
| economia | Administracao/Contabilidade/Economia | 8 | 8 | 156 | 10 | 2 | 1 | 6 | 1 | 8 | 100% | 0 | - | sem questoes/lacuna |
| educacao_financeira | Administracao/Contabilidade/Economia | 6 | 6 | 130 | 10 | 2 | 1 | 7 | 0 | 6 | 100% | 0 | - | sem questoes/lacuna |
| educacao_inclusiva | Educacao | 2 | 2 | 108 | 3 | 0 | 2 | 1 | 0 | 2 | 100% | 0 | - | sem questoes/lacuna |
| gestao_escolar | Educacao | 2 | 2 | 110 | 3 | 0 | 3 | 0 | 0 | 2 | 100% | 0 | - | sem questoes/lacuna |
| gestao_pessoas | Administracao/Contabilidade/Economia | 5 | 5 | 102 | 9 | 3 | 0 | 6 | 0 | 5 | 100% | 0 | - | sem questoes/lacuna |
| gestao_processos_qualidade | Administracao/Contabilidade/Economia | 3 | 3 | 100 | 3 | 0 | 0 | 3 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
| gestao_projetos | Administracao/Contabilidade/Economia | 4 | 4 | 162 | 10 | 2 | 1 | 6 | 1 | 4 | 100% | 0 | - | sem questoes/lacuna |
| governanca_controle | Administracao/Contabilidade/Economia | 4 | 4 | 100 | 10 | 1 | 4 | 5 | 0 | 4 | 100% | 0 | - | sem questoes/lacuna |
| governanca_ti | TI | 3 | 3 | 100 | 3 | 0 | 3 | 0 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
| logistica | Administracao/Contabilidade/Economia | 3 | 3 | 100 | 3 | 1 | 0 | 0 | 2 | 3 | 100% | 0 | - | sem questoes/lacuna |
| politicas_publicas | Administracao/Contabilidade/Economia | 3 | 3 | 101 | 3 | 3 | 0 | 0 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
| psicologia_educacao | Educacao | 2 | 2 | 100 | 3 | 3 | 0 | 0 | 0 | 2 | 100% | 0 | - | sem questoes/lacuna |
| saude_publica_sus | Saude | 3 | 3 | 106 | 3 | 0 | 3 | 0 | 0 | 3 | 100% | 0 | - | sem questoes/lacuna |
