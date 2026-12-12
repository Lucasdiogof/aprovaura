# Resumo do inventario editorial (Teoria e Trilhas) - 2026-12-10

Gerado por `tool/content/learning/expansao/build_inventory.py` (`--offline` reaproveita `questoes_por_no.json`). Nada foi alterado no banco ou no app.

## Numeros-chave

- Materias: **82**; nos: **998** (894 folhas, 104 nao-folhas); nos estudaveis: **917** (agrupadores: 81); estudaveis sem ficha (lacunas): **721**; cobertura de estudaveis por qualquer ficha: 196/917 = 21%.
- Questoes servíveis: **16577** (total na tabela `questions`: 16652; ocultas = 75; sem no: 0).
- Fichas: **260** = 70 publicaveis (seed final, aprovadas por IA, nenhuma por humano) + 89 revisao humana + 94 rascunho + 7 retidas (6 por referencias, 1 por revisao IA). Tipos: {'ficha': 170, 'exemplo_resolvido': 30, 'erros_comuns': 30, 'resumo': 30}.
- Materias com alguma ficha: 75; sem nenhuma ficha (7): etica_empresarial, politica_comparada, criminologia, dir_financeiro, dir_militar, marketing, psicologia.
- Materias sem ficha do seed final (46): geografia, educacao_fisica, artes, redacao, etica_empresarial, politica_comparada, criminologia, dir_financeiro, dir_militar, marketing, psicologia, dir_administrativo, dir_civil, dir_penal, dir_proc_civil, dir_tributario, afo, dir_proc_penal, dir_trabalho, licitacoes_contratos, contabilidade_publica, dir_constitucional, legislacao_educacional, arquivologia, etica_servico_publico, redacao_oficial, dir_proc_trabalho, auditoria, legislacao_especifica, dir_eleitoral, dir_empresarial, dir_previdenciario, contabilidade_custos, conhecimentos_bancarios, adm_materiais, adm_publica, didatica, dir_ambiental, dir_consumidor, dir_internacional_publico, direitos_humanos, educacao_inclusiva, gestao_escolar, gestao_processos_qualidade, governanca_ti, saude_publica_sus.
- Materias sem trilha (53 de 82): fisica, biologia, geografia, quimica, estatistica, ingles, historia, logica_programacao, espanhol, literatura, educacao_fisica, contabilidade_geral, artes, redacao, etica_empresarial, politica_comparada, criminologia, dir_financeiro, dir_militar, marketing, psicologia, atualidades, dir_civil, dir_penal, dir_proc_civil, dir_tributario, dir_proc_penal, dir_trabalho, contabilidade_publica, redacao_oficial, dir_proc_trabalho, auditoria, legislacao_especifica, engenharia_software, dir_eleitoral, dir_empresarial, dir_previdenciario, sistemas_operacionais, contabilidade_custos, conhecimentos_bancarios, adm_materiais, arquitetura_computadores, ciencia_dados_ia, computacao_nuvem, dir_ambiental, dir_consumidor, dir_internacional_publico, direitos_humanos, educacao_inclusiva, gestao_processos_qualidade, governanca_ti, logistica, politicas_publicas.
- Trilhas: 14, 187 etapas (Counter({'mixed': 71, 'practice': 66, 'review': 36, 'assessment': 14})). Etapas de topico com teoria publicavel: 31/137.
- Lotes de recuperacao sugeridos (fichas): R0 revisao humana do seed final: 70, R1 ajustes IA: 5, R2 completar referencias: 71, R3 expandir fichas curtas: 15, R4 revisao humana (fontes a verificar): 86, R5 estrutura: no/merge/duplicidade: 13.

## Topo de lacunas por questoes (score = questoes x % lacuna)

| materia | area | questoes | estudaveis | lacunas | fichas | score |
|---|---|---|---|---|---|---|
| fisica | Naturezas | 1735 | 37 | 36 | 1 | 1688 |
| matematica | Exatas | 1274 | 39 | 37 | 2 | 1209 |
| biologia | Naturezas | 1049 | 75 | 74 | 1 | 1035 |
| geografia | Humanas | 1023 | 121 | 120 | 1 | 1015 |
| quimica | Naturezas | 801 | 44 | 43 | 1 | 783 |
| estatistica | Exatas | 483 | 8 | 5 | 3 | 302 |
| ingles | Linguagens | 311 | 23 | 22 | 1 | 297 |
| historia | Humanas | 302 | 27 | 26 | 1 | 291 |
| portugues | Linguagens | 303 | 25 | 24 | 1 | 291 |
| banco_dados | TI | 293 | 6 | 5 | 1 | 244 |
| sociologia | Humanas | 330 | 22 | 15 | 9 | 225 |
| logica_programacao | TI | 239 | 6 | 5 | 1 | 199 |
| espanhol | Linguagens | 184 | 20 | 19 | 1 | 175 |
| matematica_financeira | Exatas | 223 | 8 | 6 | 2 | 167 |
| literatura | Linguagens | 246 | 22 | 14 | 9 | 157 |

## Por area

| area | materias | questoes | fichas | fichas seed final | lacunas |
|---|---|---|---|---|---|
| Administracao/Contabilidade/Economia | 21 | 2384 | 85 | 16 | 49 |
| Direito | 20 | 2005 | 52 | 0 | 120 |
| Educacao | 6 | 758 | 20 | 4 | 6 |
| Exatas | 4 | 2084 | 10 | 9 | 53 |
| Humanas | 7 | 2243 | 22 | 14 | 198 |
| Linguagens | 8 | 1705 | 34 | 7 | 115 |
| Naturezas | 3 | 3585 | 3 | 3 | 153 |
| Saude | 1 | 106 | 3 | 0 | 0 |
| Seguranca/Outros | 1 | 130 | 3 | 0 | 1 |
| TI | 11 | 1577 | 28 | 17 | 26 |

## Inconsistencias e achados nos dados de entrada

- pareceres IA (77) vs verificacao de referencias (76): sem refs_out: ['L6-T-dir_consumidor-compl-01']
- 2 fichas sem catalog_node_id: ['L5-0005-redacao-prod-T01', 'L5-0005-redacao-prod-T02']
- Fichas usadas em trilhas por estado: {'publicavel_seed_final': 35, 'revisao_humana': 25, 'rascunho': 49, 'retida_referencias': 2}; fichas mapeadas em etapas que nao estao no seed final: 73 (L1-teo-006, L2-adm_arq-teo-03, L2-contab_afo-teo-03, L2-dir_publico-teo-02, L2-educ_redoficial-teo-02, L2-estat_econ-teo-03, L2-gestao_lic-teo-02, L2-gestao_lic-teo-03, L2-ti_basica-teo-03, L5-0005-gestao_escolar-teoria-T01, L5-0005-gestao_escolar-teoria-T02, L5-0005-saude_publica_sus-teoria-T01...).
- `COBERTURA.md`/`TRILHAS_MATRIZ.md` contam 77 fichas 'elegiveis'; o seed final tem 70 (7 retidas depois). As trilhas mapeiam fichas de todos os estados ({'publicavel_seed_final': 35, 'revisao_humana': 25, 'rascunho': 49, 'retida_referencias': 2} ocorrencias em etapas), inclusive 2 retidas por referencias; a completude daqui conta so as 70 do seed final, mais severa que a prontidao da matriz.
- `FICHAS_RETENCAO.md` e as contagens de `theory_seed.json` conferem (190 nao-finais), mas `published=false` em todas as 260 (nada publicado).

## Hipoteses e limitacoes

- Estudavel: folha, ou agregador com >= 10 questoes servíveis proprias ou ficha mapeada; agrupador = nao-folha sem essas condicoes. Heuristica; nao ha campo no banco.
- Categoria (ENEM/Vestibulares/Concursos) vem de `catalog_node_categories` (cobre apenas parte dos nos; materia sem nos categorizados = n/d).
- Area (Exatas, Naturezas etc.) e uma tabela fixa do script; psicologia -> Humanas, licitacoes -> Direito, politicas_publicas/etica_servico_publico -> Administracao.
- Questoes por no = `servable_questions`; ocultas = `questions` - servíveis (inclui aposentadas, em revisao, quarentena, expiradas e 5 alternativas para clientes antigos); aposentadas = `question_provenance.review_state='aposentada'`. Sem dados de usuarios.
- Caminho de recuperacao e uma regra por razao registrada (sem_referencia -> completar referencias; curta -> expandir; parecer_ia_ajustar -> ajustes IA; sem no -> mapear; mesmo no+tipo -> merge/descartar). Duplicidade e deteccao automatica por no+tipo e similaridade de titulo (>=85% = descartar); validar manualmente antes de agir.
- Fichas de tipo diferente no mesmo no (ficha, resumo, erros comuns, exemplo) sao complementares, nao duplicadas.
- `questoes servíveis` de etapa = subarvore do no (como na matriz); trilhas ainda nao existem no banco (status rascunho).
- Prioridade e relativa (tercis de score), nao leva em conta demanda de usuarios.
