# Inventario do pacote de conteudo

Gerado por `tool/content/learning/pacote/build_pacote.py` a partir dos arquivos existentes (sem banco/rede). Data de geracao em `_meta.json`.

## Catalogo e topicos

- Materias: **82**; nos: **998** (894 folhas); questoes servíveis: **16577**.
- Topicos estudaveis (regra: PLANO 3.1: folha com >=1 questao fora de 'Questoes complementares'; nao-folha com >=10 proprias; ou com ficha; mais o pai de cada 'Questoes complementares' (dobradas nele)): **893**; sem nenhuma ficha: **669** (11106 questoes).
- Materias sem nenhuma ficha (0): -.

## Fichas

- Fonte canonica: `out/theory_seed_recuperado.json` + 27 fichas novas de `recuperacao/R*` (R6); aposentadas por fusao: 37 (ainda no canonico: 0).
- Total: **250**; publicadas: 0; aprovadas por humano: 0; aguardando revisao humana: 187.
- Elegiveis para publicacao (review_state in (revisada_ia, aprovada) e requires_human_review=false e sem verificar_fonte e >=1 referencia(s) com url/isbn): **47** (nao altera estados).
- Sem referencias: 0; refs sem URL: 25; < 2 refs: 52; verificar_fonte aberto: 44; texto-meta: 0; com pendencia editorial (qualquer): 187.
- Sem catalog_node_id: 0; com no inexistente: 0.
- Duplicadas: 9 pares (mesmo no+tipo), 0 pares (titulo >= 0.85); lista em `inventario.json`.
- source_id presente em varios arquivos R* (conflito de lote, o ultimo vence no build): 24.

Por estado: rascunho: 25, revisada_ia: 112, revisao_humana_pendente: 113.
Por tipo: erros_comuns: 10, exemplo_resolvido: 20, ficha: 208, resumo: 12.

### Por materia

| materia | fichas | estudaveis | sem teoria |
|---|---|---|---|
| matematica | 2 | 39 | 37 |
| matematica_financeira | 2 | 8 | 6 |
| estatistica | 3 | 8 | 5 |
| raciocinio_logico | 3 | 8 | 5 |
| fisica | 1 | 37 | 36 |
| quimica | 1 | 43 | 42 |
| biologia | 1 | 75 | 74 |
| historia | 1 | 27 | 26 |
| geografia | 1 | 98 | 97 |
| filosofia | 10 | 20 | 11 |
| sociologia | 9 | 22 | 15 |
| atualidades | 1 | 5 | 4 |
| politica_comparada | 1 | 10 | 9 |
| psicologia | 11 | 12 | 2 |
| portugues | 1 | 25 | 24 |
| literatura | 8 | 22 | 14 |
| redacao | 3 | 10 | 7 |
| redacao_oficial | 1 | 2 | 1 |
| ingles | 1 | 23 | 22 |
| espanhol | 1 | 20 | 19 |
| artes | 7 | 20 | 13 |
| educacao_fisica | 8 | 20 | 13 |
| dir_administrativo | 1 | 10 | 9 |
| dir_ambiental | 9 | 5 | 0 |
| dir_civil | 1 | 8 | 7 |
| dir_constitucional | 2 | 10 | 8 |
| dir_consumidor | 4 | 4 | 0 |
| dir_eleitoral | 3 | 5 | 2 |
| dir_empresarial | 3 | 5 | 2 |
| dir_financeiro | 1 | 19 | 18 |
| dir_internacional_publico | 3 | 3 | 0 |
| dir_militar | 1 | 15 | 14 |
| dir_penal | 1 | 8 | 7 |
| dir_previdenciario | 3 | 5 | 2 |
| dir_proc_civil | 1 | 8 | 7 |
| dir_proc_penal | 1 | 7 | 6 |
| dir_proc_trabalho | 3 | 6 | 3 |
| dir_trabalho | 1 | 7 | 6 |
| dir_tributario | 1 | 7 | 6 |
| direitos_humanos | 9 | 5 | 0 |
| criminologia | 1 | 16 | 15 |
| licitacoes_contratos | 1 | 6 | 5 |
| adm_geral | 1 | 6 | 5 |
| adm_materiais | 3 | 3 | 0 |
| adm_publica | 4 | 4 | 0 |
| afo | 1 | 7 | 6 |
| arquivologia | 1 | 3 | 2 |
| auditoria | 3 | 5 | 2 |
| conhecimentos_bancarios | 3 | 4 | 1 |
| contabilidade_custos | 3 | 4 | 1 |
| contabilidade_geral | 1 | 6 | 5 |
| contabilidade_publica | 1 | 5 | 4 |
| economia | 10 | 8 | 0 |
| educacao_financeira | 9 | 6 | 0 |
| etica_empresarial | 1 | 9 | 8 |
| etica_servico_publico | 1 | 3 | 2 |
| gestao_pessoas | 5 | 5 | 0 |
| gestao_processos_qualidade | 3 | 3 | 0 |
| gestao_projetos | 4 | 4 | 0 |
| governanca_controle | 5 | 4 | 0 |
| logistica | 3 | 3 | 0 |
| marketing | 11 | 12 | 1 |
| politicas_publicas | 3 | 3 | 0 |
| arquitetura_computadores | 3 | 3 | 0 |
| banco_dados | 1 | 6 | 5 |
| ciencia_dados_ia | 3 | 3 | 0 |
| computacao_nuvem | 4 | 2 | 0 |
| engenharia_software | 3 | 5 | 2 |
| governanca_ti | 3 | 3 | 0 |
| informatica | 2 | 7 | 5 |
| logica_programacao | 1 | 6 | 5 |
| redes | 1 | 5 | 4 |
| seguranca_informacao | 2 | 6 | 4 |
| sistemas_operacionais | 4 | 4 | 1 |
| didatica | 3 | 3 | 0 |
| pedagogia | 1 | 5 | 4 |
| psicologia_educacao | 3 | 2 | 0 |
| gestao_escolar | 3 | 2 | 0 |
| legislacao_educacional | 1 | 3 | 2 |
| educacao_inclusiva | 3 | 2 | 0 |
| saude_publica_sus | 3 | 3 | 0 |
| legislacao_especifica | 3 | 3 | 1 |

## Traducoes

- Fichas com en: 0; com es: 0 (de 250). Elegiveis sem en: 47; sem es: 47.
- Trilhas com traducao: {'en': 14, 'es': 14}; nos do catalogo com i18n: {'en': 998, 'es': 998}.

## Trilhas

- Trilhas: **14**; etapas: **187** ({'assessment': 14, 'mixed': 71, 'practice': 66, 'review': 36}); incompletas pela D3: **13**; vacuamente completas: ['direito-administrativo-fundamentos'].
- Etapas mixed sem ficha aprovada+publicada: 71; etapas so pratica: 66.
- Materias sem trilha (53): estatistica, fisica, quimica, biologia, historia, geografia, atualidades, politica_comparada, psicologia, literatura, redacao, redacao_oficial, ingles, espanhol, artes, educacao_fisica, dir_ambiental, dir_civil, dir_consumidor, dir_eleitoral, dir_empresarial, dir_financeiro, dir_internacional_publico, dir_militar, dir_penal, dir_previdenciario, dir_proc_civil, dir_proc_penal, dir_proc_trabalho, dir_trabalho, dir_tributario, direitos_humanos, criminologia, adm_materiais, auditoria, conhecimentos_bancarios, contabilidade_custos, contabilidade_geral, contabilidade_publica, etica_empresarial, gestao_processos_qualidade, logistica, marketing, politicas_publicas, arquitetura_computadores, ciencia_dados_ia, computacao_nuvem, engenharia_software, governanca_ti, logica_programacao, sistemas_operacionais, educacao_inclusiva, legislacao_especifica.

## Flashcards

- Estrutura **inexistente** (busca em lib/ e supabase/: 0 arquivo(s)); existentes: 0. Alvo de deck para 893 topicos com questoes; regra `clamp(round(questoes/8), 5, 40)` = 4884 cards (parametro, nao medicao).

## Lotes

- teoria: 44 lotes, flashcards: 45 lotes. Ver `work/lotes/INDICE_LOTES.json`.

## RECONCILIACAO com documentos antigos

| documento | afirmacao | documentado | medido | explicacao provavel |
|---|---|---|---|---|
| learning/COBERTURA.md | fichas (seed recuperado) | 223 | 250 | inclui R6 (+27 novas) ao canonico; o doc cobre so o recuperado |
| learning/COBERTURA.md | materias com ficha | 75 | 82 | as fichas novas R6 cobrem as materias que antes ficavam sem ficha |
| learning/COBERTURA.md | nos com ficha | 198 | 224 | R6 adiciona nos; doc anterior a R6 |
| learning/expansao/PAINEL.md | fichas no seed recuperado | 223 | 250 | idem: canonico = recuperado + R6 |
| learning/expansao/PAINEL.md | fichas revisada_ia | 112 | 112 | confere |
| learning/expansao/RESUMO.md | fichas (seed original) | 260 | 250 | RESUMO e anterior a recuperacao: 260 originais; 37 aposentadas por fusao; +27 R6 |
| learning/expansao/RESUMO.md | nos estudaveis | 917 | 893 | RESUMO conta toda folha (917); PLANO 3.1 chega a 895 contando os 23 depositos 'Questoes complementares' como topicos; aqui eles sao dobrados no pai (ver regra_estudavel) |
| learning/expansao/RESUMO.md | questoes servíveis | 16577 | 16577 | confere |
| learning/expansao/RESUMO.md | materias sem trilha | 53 | 53 | confere |
| learning/TRILHAS_STATUS.md | trilhas definidas | 14 | 14 | confere |
| learning/TRILHAS_STATUS.md | etapas | 187 | 187 | confere |
| learning/TRILHAS_STATUS.md | etapas de teoria (mixed) | 71 | 71 | confere |
| learning/DEPENDENCIAS_TRILHAS.md | trilhas publicaveis pela D3 | 1 | 1 | confere |
| learning/PENDENCIAS.md | materias sem nenhuma ficha | 7 | 0 | doc anterior a R6: as 27 fichas novas cobrem as 7 materias que estavam sem ficha |
| learning/PENDENCIAS.md | topicos-folha | 894 | 894 | confere |
| learning/expansao/PLANO_EXPANSAO.md | estudaveis efetivos | 895 | 893 | o PLANO conta os 23 depositos 'Questoes complementares' como topicos; aqui sao dobrados no pai e os nos com ficha mudaram (recuperacao + R6) |
| content/TEORIA_STATUS.md | fichas (pipeline antigo) | 260 | 250 | pipeline paralelo antigo em docs/content (260, 15 trilhas); nao e a fonte canonica atual |
| content/TEORIA_STATUS.md | trilhas (pipeline antigo) | 15 | 14 | idem: 15 trilhas la, 14 em tracks_seed.json |

Regra de reconciliacao: o seed original (260) e o seed final (70) sao historicos; vale o recuperado (260 - 37 aposentadas = 223) mais as fichas novas R6; os docs gerados antes de R6 ou antes da recuperacao divergem por isso.
