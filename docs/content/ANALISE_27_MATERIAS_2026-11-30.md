# Análise das 27 matérias "sem questões" (30/11/2026)

Gerada por leitura do pipeline local (`canonica.carregar`, mesma seleção canônica de `cobertura_curricular.py`). Nada foi autorado, promovido ou alterado em banco/lib/migrations/legal.

## Conclusão
A premissa "27 matérias sem questões" não bate com o pipeline: **26 das 27 já têm 13 a 81 questões aprovadas pela validação automatizada** (todas em `revisao_especializada_pendente`, isto é, aguardando revisão humana jurídica/normativa); só **etica_empresarial** tem 0 (lote 0021 retido: ~41% das questões auditadas eram óbvias/ridículas). Nenhuma está `publicavel` ainda, por isso nenhuma conta como "apta" nem foi promovida; o gargalo é a revisão humana das 896 pendentes (ver `PENDENCIAS_REVISAO_HUMANA.md`). A decisão de 30/11 (`CAMINHO_10MIL.md`, roadmap "Encerramento da etapa") também suspendeu novas questões/lotes até nova definição.

## Estado por matéria (questões únicas, última versão)
| matéria | humana (aprovada IA) | em aberto | rejeitada |
|---|---:|---:|---:|
| dir_constitucional | 30 | 0 | 1 |
| dir_administrativo | 31 | 0 | 0 |
| dir_penal | 40 | 0 | 53 |
| dir_proc_penal | 23 | 0 | 36 |
| dir_civil | 20 | 0 | 1 |
| dir_proc_civil | 46 | 0 | 84 |
| dir_tributario | 28 | 0 | 62 |
| dir_previdenciario | 36 | 15 | 59 |
| dir_trabalho | 35 | 0 | 125 |
| dir_proc_trabalho | 27 | 5 | 48 |
| dir_eleitoral | 58 | 0 | 52 |
| dir_ambiental | 53 | 0 | 10 |
| dir_empresarial | 32 | 0 | 8 |
| dir_consumidor | 55 | 0 | 9 |
| dir_internacional_publico | 23 | 0 | 57 |
| legislacao_especifica | 36 | 0 | 4 |
| direitos_humanos | 47 | 0 | 16 |
| afo | 81 | 2 | 157 |
| contabilidade_publica | 30 | 40 | 138 |
| licitacoes_contratos | 18 | 0 | 0 |
| etica_servico_publico | 13 | 0 | 41 |
| redacao_oficial | 2 | 0 | 52 |
| saude_publica_sus | 31 | 0 | 39 |
| legislacao_educacional | 32 | 0 | 92 |
| educacao_inclusiva | 32 | 0 | 8 |
| gestao_escolar | 37 | 0 | 3 |
| etica_empresarial | 0 | 0 | 0 |

## Tópicos ainda sem nenhuma questão aprovada (desta lista)
dir_proc_civil.recursos_civeis; dir_tributario.processo_tributario; dir_trabalho.estabilidades_seguranca; dir_eleitoral.propaganda_financiamento; direitos_humanos.sistema_interamericano; legislacao_especifica.leis_organicas; legislacao_educacional.pne; redacao_oficial.correspondencia_digital e pronomes_fechos; todos os 9 de etica_empresarial. Também com poucos aprovados: redacao_oficial (2), licitacoes_contratos (18), dir_civil (20), etica_servico_publico (13).

## Proposta (aguarda decisão do dono)
1. Revisão humana das pendentes destas matérias (maior ganho imediato; já têm fonte e citação).
2. Se quiser nova autoria: lote pequeno só para os tópicos vazios acima, pelos agentes `dir_*`/`afo`/`redacao_oficial`, com fonte em `curriculum/fontes_normativas.json`, cega + dedupe + staging, sem promoção. Estimativa ~60–100 itens; custo externo zero (Claude Max, ≤3 agentes). Não iniciado: contraria a pausa vigente sem confirmação.
3. etica_empresarial: reescrever do zero com dilemas reais (não promover o lote retido).
