# Painel editorial - Teoria e Trilhas (dados do inventario de 2026-12-10)

Gerado por `tool/content/learning/expansao/painel.py` a partir dos inventarios (`build_inventory.py`) e dos lotes (`plano_dados.py`). Nao consulta o banco. 'Publicavel' = seed final (revisada por IA + referencias verificadas); nada esta publicado nem aprovado por humano enquanto `aprovada por humano` = 0.

## Indicadores

| indicador | valor | meta |
|---|---|---|
| materias com alguma ficha | 75/82 | 82/82 |
| materias com ficha publicavel | 36/82 | 82/82 |
| topicos estudaveis com alguma ficha | 196/917 (21%) | progressivo (ver ondas) |
| topicos estudaveis com ficha publicavel | 65/917 (7%) | progressivo |
| fichas (total) | 260 | - |
| fichas publicaveis (seed final) | 70 (27%) | - |
| fichas aprovadas por humano | 0 (0%) | 100% das publicadas |
| fichas traduzidas en / es | 0 / 0 (0% / 0%) | 100% das publicadas |
| trilhas definidas | 14 | 82+ (1 por materia) + multidisciplinares |
| materias sem trilha | 53/82 | 0 |
| trilhas publicaveis (criterio minimo) | 0/14 | - |
| trilhas completas (toda etapa de topico com teoria) | 0/14 | todas |

Criterio minimo de trilha: toda etapa `mixed` com ficha publicavel, >= 50% das etapas de topico com teoria e questoes suficientes em todas.

## Fichas por estado

| estado | fichas | % |
|---|---|---|
| publicavel_seed_final | 70 | 27% |
| revisao_humana | 89 | 34% |
| rascunho | 94 | 36% |
| retida_referencias | 6 | 2% |
| retida_ia | 1 | 0% |

## Lotes de recuperacao (andamento)

Lotes de `RECUPERACAO_190.md` (R0 = seed final). 'publicavel' = estado atual no inventario; o lote so fecha com aprovacao humana.

| lote | fichas | publicaveis | % | aprovadas humano | % | perfis de revisao (top 3) |
|---|---|---|---|---|---|---|
| R0 | 70 | 70 | 100% | 0 | 0% | ti 17; administracao/contabilidade/economia 15; humanas 14 |
| R1 | 6 | 0 | 0% | 0 | 0% | juridico 3; ti 2; exatas 1 |
| R2 | 26 | 0 | 0% | 0 | 0% | administracao/contabilidade/economia 12; linguagens 8; juridico 3 |
| R3 | 32 | 0 | 0% | 0 | 0% | administracao/contabilidade/economia 15; linguagens 6; humanas 5 |
| R4 | 87 | 0 | 0% | 0 | 0% | juridico 68; administracao/contabilidade/economia 8; linguagens 6 |
| R5 | 39 | 0 | 0% | 0 | 0% | administracao/contabilidade/economia 18; juridico 7; linguagens 6 |

## Recuperacao executada (resultado por lote)

Lido das colunas `resultado_*` de `lotes/R*.csv`. 'aposentada' = conteudo levado a outra ficha ou descartado; as demais voltam como `revisao_humana_pendente` (nenhuma revisada por humano).

| lote | fichas | acoes executadas | estado resultante | alvos distintos |
|---|---|---|---|---|
| R5 | 39 | descartar 3; fundir 33; mapear 2; reclassificar 1 | aposentada 36; revisao_humana_pendente 3 | 27 |

## Cobertura por materia

Ordenado por score (questoes x % de lacuna). `unid. lacuna/fichas novas` vem de `unidades_editoriais.csv` (fusao de folhas pequenas no pai).

| materia | area | questoes | estudaveis | lacunas | fichas | publ. | rev.hum. | rasc. | retida | % cob. | % cob. publ. | % humano | % en+es | trilhas | trilha proposta | unid. lacuna/fichas novas | prioridade |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| fisica | Naturezas | 1735 | 37 | 36 | 1 | 1 | 0 | 0 | 0 | 3% | 3% | 0% | 0% | - | fisica-enem | 17/31 | alta |
| matematica | Exatas | 1274 | 39 | 37 | 2 | 2 | 0 | 0 | 0 | 5% | 5% | 0% | 0% | matematica-fundamentos(12 etapas) | - | 28/38 | alta |
| biologia | Naturezas | 1049 | 75 | 74 | 1 | 1 | 0 | 0 | 0 | 1% | 1% | 0% | 0% | - | biologia-enem | 20/27 | alta |
| geografia | Humanas | 1023 | 121 | 120 | 1 | 0 | 0 | 0 | 1 | 1% | 0% | 0% | 0% | - | geografia-enem | 28/34 | alta |
| quimica | Naturezas | 801 | 44 | 43 | 1 | 1 | 0 | 0 | 0 | 2% | 2% | 0% | 0% | - | quimica-enem | 15/22 | alta |
| estatistica | Exatas | 483 | 8 | 5 | 3 | 3 | 0 | 0 | 0 | 38% | 38% | 0% | 0% | - | estatistica-fundamentos | 5/9 | alta |
| ingles | Linguagens | 311 | 23 | 22 | 1 | 1 | 0 | 0 | 0 | 4% | 4% | 0% | 0% | - | ingles-enem | 16/17 | alta |
| historia | Humanas | 302 | 27 | 26 | 1 | 1 | 0 | 0 | 0 | 4% | 4% | 0% | 0% | - | historia-enem | 17/17 | alta |
| portugues | Linguagens | 303 | 25 | 24 | 1 | 1 | 0 | 0 | 0 | 4% | 4% | 0% | 0% | concursos-administrativos-geral(3 etapas) | - | 18/18 | alta |
| banco_dados | TI | 293 | 6 | 5 | 1 | 1 | 0 | 0 | 0 | 17% | 17% | 0% | 0% | ti-seguranca-redes-dados(2 etapas) | - | 5/8 | alta |
| sociologia | Humanas | 330 | 22 | 15 | 9 | 5 | 0 | 4 | 0 | 32% | 14% | 0% | 0% | sociologia-enem(15 etapas) | - | 15/19 | alta |
| logica_programacao | TI | 239 | 6 | 5 | 1 | 1 | 0 | 0 | 0 | 17% | 17% | 0% | 0% | - | logica-programacao-fundamentos | 5/6 | alta |
| espanhol | Linguagens | 184 | 20 | 19 | 1 | 1 | 0 | 0 | 0 | 5% | 5% | 0% | 0% | - | espanhol-enem | 17/17 | alta |
| matematica_financeira | Exatas | 223 | 8 | 6 | 2 | 2 | 0 | 0 | 0 | 25% | 25% | 0% | 0% | matematica-financeira(7 etapas), concursos-administrativos-geral(2 etapas) | - | 6/7 | alta |
| literatura | Linguagens | 246 | 22 | 14 | 9 | 4 | 0 | 4 | 1 | 36% | 18% | 0% | 0% | - | literatura-enem | 14/19 | alta |
| educacao_fisica | Linguagens | 223 | 20 | 13 | 9 | 0 | 3 | 6 | 0 | 35% | 0% | 0% | 0% | - | educacao-fisica-enem | 13/17 | alta |
| filosofia | Humanas | 260 | 20 | 11 | 10 | 7 | 0 | 3 | 0 | 45% | 30% | 0% | 0% | filosofia-enem(14 etapas) | - | 11/16 | alta |
| contabilidade_geral | Administracao/Contabilidade/Economia | 161 | 6 | 5 | 1 | 1 | 0 | 0 | 0 | 17% | 17% | 0% | 0% | - | contabilidade-geral-fundamentos | 5/5 | alta |
| artes | Linguagens | 194 | 20 | 13 | 9 | 0 | 3 | 6 | 0 | 35% | 0% | 0% | 0% | - | artes-enem | 13/17 | alta |
| redacao | Linguagens | 138 | 10 | 9 | 3 | 0 | 0 | 3 | 0 | 10% | 0% | 0% | 0% | - | redacao-enem | 7/7 | alta |
| informatica | TI | 172 | 7 | 5 | 2 | 1 | 0 | 1 | 0 | 29% | 14% | 0% | 0% | concursos-administrativos-geral(1 etapas) | - | 5/6 | media |
| etica_empresarial | Administracao/Contabilidade/Economia | 121 | 9 | 9 | 0 | 0 | 0 | 0 | 0 | 0% | 0% | - | - | - | etica-empresarial-fundamentos | 9/9 | media |
| politica_comparada | Humanas | 112 | 10 | 10 | 0 | 0 | 0 | 0 | 0 | 0% | 0% | - | - | - | politica-comparada-fundamentos | 10/10 | media |
| criminologia | Direito | 101 | 16 | 16 | 0 | 0 | 0 | 0 | 0 | 0% | 0% | - | - | - | criminologia-fundamentos | 16/16 | media |
| dir_financeiro | Direito | 100 | 19 | 19 | 0 | 0 | 0 | 0 | 0 | 0% | 0% | - | - | - | dir-financeiro-fundamentos | 19/19 | media |
| dir_militar | Direito | 100 | 15 | 15 | 0 | 0 | 0 | 0 | 0 | 0% | 0% | - | - | - | dir-militar-fundamentos | 15/15 | media |
| marketing | Administracao/Contabilidade/Economia | 100 | 12 | 12 | 0 | 0 | 0 | 0 | 0 | 0% | 0% | - | - | - | marketing-fundamentos | 12/12 | media |
| psicologia | Humanas | 100 | 12 | 12 | 0 | 0 | 0 | 0 | 0 | 0% | 0% | - | - | - | psicologia-fundamentos | 12/12 | media |
| pedagogia | Educacao | 118 | 5 | 4 | 1 | 1 | 0 | 0 | 0 | 20% | 20% | 0% | 0% | educacao-fundamentos-pedagogicos(5 etapas) | - | 4/4 | media |
| atualidades | Humanas | 116 | 5 | 4 | 1 | 1 | 0 | 0 | 0 | 20% | 20% | 0% | 0% | - | atualidades-enem | 4/4 | media |
| dir_administrativo | Direito | 102 | 10 | 9 | 1 | 0 | 1 | 0 | 0 | 10% | 0% | 0% | 0% | direito-administrativo-fundamentos(7 etapas), concursos-administrativos-geral(3 etapas) | - | 9/9 | media |
| dir_civil | Direito | 100 | 8 | 7 | 1 | 0 | 1 | 0 | 0 | 12% | 0% | 0% | 0% | - | dir-civil-fundamentos | 7/7 | media |
| dir_penal | Direito | 100 | 8 | 7 | 1 | 0 | 1 | 0 | 0 | 12% | 0% | 0% | 0% | - | dir-penal-fundamentos | 7/7 | media |
| dir_proc_civil | Direito | 100 | 8 | 7 | 1 | 0 | 1 | 0 | 0 | 12% | 0% | 0% | 0% | - | dir-proc-civil-fundamentos | 7/7 | media |
| redes | TI | 110 | 5 | 4 | 1 | 1 | 0 | 0 | 0 | 20% | 20% | 0% | 0% | ti-seguranca-redes-dados(2 etapas) | - | 4/5 | media |
| dir_tributario | Direito | 101 | 7 | 6 | 1 | 0 | 1 | 0 | 0 | 14% | 0% | 0% | 0% | - | dir-tributario-fundamentos | 6/6 | media |
| afo | Administracao/Contabilidade/Economia | 100 | 7 | 6 | 1 | 0 | 1 | 0 | 0 | 14% | 0% | 0% | 0% | concursos-administrativos-geral(2 etapas) | - | 6/6 | media |
| dir_proc_penal | Direito | 100 | 7 | 6 | 1 | 0 | 1 | 0 | 0 | 14% | 0% | 0% | 0% | - | dir-proc-penal-fundamentos | 6/6 | media |
| dir_trabalho | Direito | 100 | 7 | 6 | 1 | 0 | 1 | 0 | 0 | 14% | 0% | 0% | 0% | - | dir-trabalho-fundamentos | 6/6 | media |
| adm_geral | Administracao/Contabilidade/Economia | 101 | 6 | 5 | 1 | 1 | 0 | 0 | 0 | 17% | 17% | 0% | 0% | concursos-administrativos-geral(1 etapas) | - | 5/5 | media |
| licitacoes_contratos | Direito | 101 | 6 | 5 | 1 | 0 | 1 | 0 | 0 | 17% | 0% | 0% | 0% | concursos-administrativos-geral(3 etapas) | - | 5/5 | media |
| contabilidade_publica | Administracao/Contabilidade/Economia | 100 | 5 | 4 | 1 | 0 | 1 | 0 | 0 | 20% | 0% | 0% | 0% | - | contabilidade-publica-fundamentos | 4/4 | baixa |
| dir_constitucional | Direito | 100 | 10 | 8 | 2 | 0 | 2 | 0 | 0 | 20% | 0% | 0% | 0% | direito-constitucional-fundamentos(4 etapas), concursos-administrativos-geral(1 etapas) | - | 8/8 | baixa |
| legislacao_educacional | Educacao | 111 | 3 | 2 | 1 | 0 | 1 | 0 | 0 | 33% | 0% | 0% | 0% | educacao-fundamentos-pedagogicos(3 etapas) | - | 2/3 | baixa |
| arquivologia | Administracao/Contabilidade/Economia | 100 | 3 | 2 | 1 | 0 | 1 | 0 | 0 | 33% | 0% | 0% | 0% | concursos-administrativos-geral(1 etapas) | - | 2/2 | baixa |
| etica_servico_publico | Administracao/Contabilidade/Economia | 101 | 3 | 2 | 1 | 0 | 1 | 0 | 0 | 33% | 0% | 0% | 0% | concursos-administrativos-geral(1 etapas) | - | 2/2 | baixa |
| seguranca_informacao | TI | 100 | 6 | 4 | 2 | 1 | 1 | 0 | 0 | 33% | 17% | 0% | 0% | ti-seguranca-redes-dados(6 etapas) | - | 4/4 | baixa |
| raciocinio_logico | Exatas | 104 | 8 | 5 | 3 | 2 | 0 | 1 | 0 | 38% | 25% | 0% | 0% | concursos-administrativos-geral(2 etapas) | - | 5/5 | baixa |
| redacao_oficial | Linguagens | 106 | 2 | 1 | 1 | 0 | 1 | 0 | 0 | 50% | 0% | 0% | 0% | - | redacao-oficial-fundamentos | 1/2 | baixa |
| dir_proc_trabalho | Direito | 100 | 6 | 3 | 3 | 0 | 2 | 1 | 0 | 50% | 0% | 0% | 0% | - | dir-proc-trabalho-fundamentos | 3/3 | baixa |
| auditoria | Administracao/Contabilidade/Economia | 107 | 5 | 2 | 3 | 0 | 3 | 0 | 0 | 60% | 0% | 0% | 0% | - | auditoria-fundamentos | 2/2 | baixa |
| legislacao_especifica | Seguranca/Outros | 130 | 3 | 1 | 3 | 0 | 3 | 0 | 0 | 67% | 0% | 0% | 0% | - | legislacao-especifica-fundamentos | 1/2 | baixa |
| engenharia_software | TI | 102 | 5 | 2 | 3 | 3 | 0 | 0 | 0 | 60% | 60% | 0% | 0% | - | engenharia-software-fundamentos | 2/2 | baixa |
| dir_eleitoral | Direito | 100 | 5 | 2 | 3 | 0 | 0 | 3 | 0 | 60% | 0% | 0% | 0% | - | dir-eleitoral-fundamentos | 2/2 | baixa |
| dir_empresarial | Direito | 100 | 5 | 2 | 3 | 0 | 3 | 0 | 0 | 60% | 0% | 0% | 0% | - | dir-empresarial-fundamentos | 2/2 | baixa |
| dir_previdenciario | Direito | 100 | 5 | 2 | 3 | 0 | 3 | 0 | 0 | 60% | 0% | 0% | 0% | - | dir-previdenciario-fundamentos | 2/2 | baixa |
| sistemas_operacionais | TI | 144 | 4 | 1 | 4 | 3 | 0 | 1 | 0 | 75% | 75% | 0% | 0% | - | sistemas-operacionais-fundamentos | 1/1 | baixa |
| contabilidade_custos | Administracao/Contabilidade/Economia | 109 | 4 | 1 | 3 | 0 | 0 | 3 | 0 | 75% | 0% | 0% | 0% | - | contabilidade-custos-fundamentos | 1/1 | baixa |
| conhecimentos_bancarios | Administracao/Contabilidade/Economia | 102 | 4 | 1 | 3 | 0 | 3 | 0 | 0 | 75% | 0% | 0% | 0% | - | conhecimentos-bancarios-fundamentos | 1/1 | baixa |
| adm_materiais | Administracao/Contabilidade/Economia | 100 | 3 | 0 | 3 | 0 | 0 | 3 | 0 | 100% | 0% | 0% | 0% | - | adm-materiais-fundamentos | 0/0 | sem questoes/lacuna |
| adm_publica | Administracao/Contabilidade/Economia | 131 | 4 | 0 | 9 | 0 | 4 | 5 | 0 | 100% | 0% | 0% | 0% | administracao-publica-governanca(4 etapas), concursos-administrativos-geral(1 etapas) | - | 0/1 | sem questoes/lacuna |
| arquitetura_computadores | TI | 100 | 3 | 0 | 4 | 1 | 0 | 3 | 0 | 100% | 33% | 0% | 0% | - | arquitetura-computadores-fundamentos | 0/0 | sem questoes/lacuna |
| ciencia_dados_ia | TI | 102 | 3 | 0 | 3 | 2 | 1 | 0 | 0 | 100% | 67% | 0% | 0% | - | ciencia-dados-ia-fundamentos | 0/0 | sem questoes/lacuna |
| computacao_nuvem | TI | 115 | 2 | 0 | 4 | 3 | 0 | 1 | 0 | 100% | 100% | 0% | 0% | - | computacao-nuvem-fundamentos | 0/0 | sem questoes/lacuna |
| didatica | Educacao | 211 | 3 | 0 | 9 | 0 | 3 | 6 | 0 | 100% | 0% | 0% | 0% | educacao-fundamentos-pedagogicos(3 etapas) | - | 0/1 | sem questoes/lacuna |
| dir_ambiental | Direito | 100 | 5 | 0 | 9 | 0 | 9 | 0 | 0 | 100% | 0% | 0% | 0% | - | dir-ambiental-fundamentos | 0/2 | sem questoes/lacuna |
| dir_consumidor | Direito | 100 | 4 | 0 | 9 | 0 | 3 | 5 | 1 | 100% | 0% | 0% | 0% | - | dir-consumidor-fundamentos | 0/1 | sem questoes/lacuna |
| dir_internacional_publico | Direito | 100 | 3 | 0 | 3 | 0 | 3 | 0 | 0 | 100% | 0% | 0% | 0% | - | dir-internacional-publico-fundamentos | 0/0 | sem questoes/lacuna |
| direitos_humanos | Direito | 100 | 5 | 0 | 9 | 0 | 8 | 1 | 0 | 100% | 0% | 0% | 0% | - | direitos-humanos-fundamentos | 0/2 | sem questoes/lacuna |
| economia | Administracao/Contabilidade/Economia | 156 | 8 | 0 | 10 | 2 | 1 | 6 | 1 | 100% | 25% | 0% | 0% | economia-fundamentos(7 etapas) | - | 0/5 | sem questoes/lacuna |
| educacao_financeira | Administracao/Contabilidade/Economia | 130 | 6 | 0 | 10 | 2 | 1 | 7 | 0 | 100% | 33% | 0% | 0% | educacao-financeira-pessoal(6 etapas) | - | 0/3 | sem questoes/lacuna |
| educacao_inclusiva | Educacao | 108 | 2 | 0 | 3 | 0 | 2 | 1 | 0 | 100% | 0% | 0% | 0% | - | educacao-inclusiva-fundamentos | 0/0 | sem questoes/lacuna |
| gestao_escolar | Educacao | 110 | 2 | 0 | 3 | 0 | 3 | 0 | 0 | 100% | 0% | 0% | 0% | educacao-fundamentos-pedagogicos(1 etapas) | - | 0/0 | sem questoes/lacuna |
| gestao_pessoas | Administracao/Contabilidade/Economia | 102 | 5 | 0 | 9 | 3 | 0 | 6 | 0 | 100% | 60% | 0% | 0% | gestao-projetos-e-pessoas(5 etapas) | - | 0/2 | sem questoes/lacuna |
| gestao_processos_qualidade | Administracao/Contabilidade/Economia | 100 | 3 | 0 | 3 | 0 | 0 | 3 | 0 | 100% | 0% | 0% | 0% | - | gestao-processos-qualidade-fundamentos | 0/0 | sem questoes/lacuna |
| gestao_projetos | Administracao/Contabilidade/Economia | 162 | 4 | 0 | 10 | 2 | 1 | 6 | 1 | 100% | 50% | 0% | 0% | gestao-projetos-e-pessoas(4 etapas) | - | 0/2 | sem questoes/lacuna |
| governanca_controle | Administracao/Contabilidade/Economia | 100 | 4 | 0 | 10 | 1 | 4 | 5 | 0 | 100% | 25% | 0% | 0% | administracao-publica-governanca(4 etapas) | - | 0/1 | sem questoes/lacuna |
| governanca_ti | TI | 100 | 3 | 0 | 3 | 0 | 3 | 0 | 0 | 100% | 0% | 0% | 0% | - | governanca-ti-fundamentos | 0/0 | sem questoes/lacuna |
| logistica | Administracao/Contabilidade/Economia | 100 | 3 | 0 | 3 | 1 | 0 | 0 | 2 | 100% | 33% | 0% | 0% | - | logistica-fundamentos | 0/0 | sem questoes/lacuna |
| politicas_publicas | Administracao/Contabilidade/Economia | 101 | 3 | 0 | 3 | 3 | 0 | 0 | 0 | 100% | 100% | 0% | 0% | - | politicas-publicas-fundamentos | 0/0 | sem questoes/lacuna |
| psicologia_educacao | Educacao | 100 | 2 | 0 | 3 | 3 | 0 | 0 | 0 | 100% | 100% | 0% | 0% | educacao-fundamentos-pedagogicos(2 etapas) | - | 0/0 | sem questoes/lacuna |
| saude_publica_sus | Saude | 106 | 3 | 0 | 3 | 0 | 3 | 0 | 0 | 100% | 0% | 0% | 0% | saude-sus-fundamentos(3 etapas) | - | 0/0 | sem questoes/lacuna |

## Trilhas existentes

| trilha | etapas | etapas de topico | com teoria publicavel | % | questoes insuf. | publicavel (minimo) | completa |
|---|---|---|---|---|---|---|---|
| matematica-fundamentos | 16 | 12 | 1 | 8% | 0 | nao | nao |
| matematica-financeira | 10 | 7 | 2 | 29% | 0 | nao | nao |
| direito-administrativo-fundamentos | 10 | 7 | 0 | 0% | 0 | nao | nao |
| direito-constitucional-fundamentos | 6 | 4 | 0 | 0% | 0 | nao | nao |
| ti-seguranca-redes-dados | 14 | 10 | 2 | 20% | 0 | nao | nao |
| educacao-fundamentos-pedagogicos | 19 | 14 | 3 | 21% | 0 | nao | nao |
| saude-sus-fundamentos | 5 | 3 | 0 | 0% | 0 | nao | nao |
| administracao-publica-governanca | 11 | 8 | 1 | 12% | 0 | nao | nao |
| gestao-projetos-e-pessoas | 12 | 9 | 5 | 56% | 0 | nao | nao |
| economia-fundamentos | 10 | 7 | 2 | 29% | 0 | nao | nao |
| educacao-financeira-pessoal | 9 | 6 | 2 | 33% | 0 | nao | nao |
| filosofia-enem | 19 | 14 | 5 | 36% | 0 | nao | nao |
| sociologia-enem | 20 | 15 | 3 | 20% | 0 | nao | nao |
| concursos-administrativos-geral | 26 | 21 | 5 | 24% | 0 | nao | nao |

## Trilhas propostas (esboco)

82 trilhas em `trilhas_propostas.csv`; total de etapas 873.

| trilha | categoria | etapas | fichas alvo | minutos |
|---|---|---|---|---|
| adm-geral-fundamentos | concurso | 9 | 6 | 177 |
| adm-materiais-fundamentos | concurso | 5 | 3 | 124 |
| afo-fundamentos | concurso | 7 | 7 | 172 |
| arquitetura-computadores-fundamentos | concurso | 5 | 3 | 111 |
| arquivologia-fundamentos | concurso | 5 | 3 | 124 |
| artes-enem | enem | 19 | 14 | 373 |
| atualidades-enem | enem | 7 | 5 | 148 |
| auditoria-fundamentos | concurso | 7 | 5 | 148 |
| banco-dados-fundamentos | concurso | 5 | 9 | 172 |
| biologia-enem | enem | 19 | 21 | 551 |
| ciencia-dados-ia-fundamentos | concurso | 5 | 3 | 119 |
| computacao-nuvem-fundamentos | concurso | 4 | 3 | 112 |
| concurso-bancario | concurso | 19 | 24 | 521 |
| concurso-educacao-professor | concurso | 15 | 14 | 407 |
| concurso-fiscal-controle | concurso | 20 | 21 | 501 |
| concurso-militar-carreiras | concurso | 14 | 15 | 321 |
| concurso-policial | concurso | 21 | 24 | 534 |
| concurso-saude-sus | concurso | 10 | 9 | 255 |
| concurso-ti | concurso | 19 | 25 | 542 |
| concurso-tribunais-tecnico | concurso | 20 | 19 | 471 |
| conhecimentos-bancarios-fundamentos | concurso | 6 | 4 | 134 |
| contabilidade-custos-fundamentos | concurso | 6 | 4 | 142 |
| contabilidade-geral-fundamentos | concurso | 7 | 6 | 173 |
| contabilidade-publica-fundamentos | concurso | 6 | 5 | 144 |
| criminologia-fundamentos | concurso | 11 | 16 | 278 |
| dir-ambiental-fundamentos | concurso | 7 | 5 | 148 |
| dir-civil-fundamentos | concurso | 10 | 8 | 205 |
| dir-consumidor-fundamentos | concurso | 6 | 4 | 131 |
| dir-eleitoral-fundamentos | concurso | 7 | 5 | 153 |
| dir-empresarial-fundamentos | concurso | 7 | 5 | 151 |
| dir-financeiro-fundamentos | concurso | 12 | 19 | 314 |
| dir-internacional-publico-fundamentos | concurso | 4 | 3 | 104 |
| dir-militar-fundamentos | concurso | 11 | 15 | 270 |
| dir-penal-fundamentos | concurso | 9 | 8 | 193 |
| dir-previdenciario-fundamentos | concurso | 7 | 5 | 145 |
| dir-proc-civil-fundamentos | concurso | 9 | 8 | 196 |
| dir-proc-penal-fundamentos | concurso | 9 | 7 | 188 |
| dir-proc-trabalho-fundamentos | concurso | 9 | 6 | 180 |
| dir-trabalho-fundamentos | concurso | 9 | 7 | 185 |
| dir-tributario-fundamentos | concurso | 9 | 7 | 188 |
| direito-constitucional-fundamentos | concurso | 9 | 10 | 212 |
| direitos-humanos-fundamentos | concurso | 6 | 5 | 147 |
| educacao-fisica-enem | enem | 19 | 14 | 376 |
| educacao-inclusiva-fundamentos | concurso | 4 | 2 | 104 |
| enem-ciencias-humanas | enem | 16 | 17 | 428 |
| enem-ciencias-natureza | enem | 16 | 29 | 589 |
| enem-linguagens | enem | 16 | 14 | 366 |
| enem-matematica | enem | 16 | 24 | 549 |
| enem-redacao | enem | 12 | 13 | 286 |
| engenharia-software-fundamentos | concurso | 7 | 5 | 154 |
| espanhol-enem | enem | 19 | 16 | 389 |
| estatistica-fundamentos | concurso | 10 | 12 | 278 |
| etica-empresarial-fundamentos | concurso | 9 | 9 | 212 |
| etica-servico-publico-fundamentos | concurso | 5 | 3 | 127 |
| fisica-enem | enem | 19 | 28 | 631 |
| geografia-enem | enem | 19 | 20 | 527 |
| gestao-escolar-fundamentos | concurso | 4 | 3 | 104 |
| gestao-processos-qualidade-fundamentos | concurso | 5 | 3 | 119 |
| governanca-ti-fundamentos | concurso | 5 | 3 | 111 |
| historia-enem | enem | 19 | 14 | 390 |
| informatica-fundamentos | concurso | 5 | 8 | 153 |
| ingles-enem | enem | 19 | 17 | 414 |
| legislacao-especifica-fundamentos | concurso | 5 | 4 | 132 |
| licitacoes-contratos-fundamentos | concurso | 7 | 6 | 156 |
| literatura-enem | enem | 19 | 14 | 373 |
| logica-programacao-fundamentos | concurso | 6 | 7 | 190 |
| logistica-fundamentos | concurso | 5 | 3 | 111 |
| marketing-fundamentos | concurso | 10 | 12 | 237 |
| matematica-enem | enem | 19 | 24 | 607 |
| politica-comparada-fundamentos | concurso | 11 | 10 | 236 |
| politicas-publicas-fundamentos | concurso | 5 | 3 | 111 |
| portugues-enem | enem | 19 | 15 | 396 |
| psicologia-fundamentos | concurso | 11 | 12 | 249 |
| quimica-enem | enem | 19 | 21 | 529 |
| raciocinio-logico-fundamentos | concurso | 7 | 8 | 177 |
| redacao-enem | enem | 10 | 10 | 232 |
| redacao-oficial-fundamentos | concurso | 4 | 3 | 104 |
| redes-fundamentos | concurso | 5 | 6 | 137 |
| sistemas-operacionais-fundamentos | concurso | 6 | 5 | 141 |
| vestibular-federal-seriado | vestibular | 17 | 29 | 604 |
| vestibular-tradicional-exatas | vestibular | 16 | 29 | 589 |
| vestibular-tradicional-humanas | vestibular | 17 | 18 | 437 |
