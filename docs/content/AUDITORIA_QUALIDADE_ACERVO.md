# Auditoria de qualidade de CONTEÚDO do acervo (30/11/2026)

Frente do dono: defeitos de **conteúdo** (não de formatação) nas 9.259 questões de produção e nas do staging. Leitura apenas em produção; `questions` **não foi alterada**.
Custo externo: **zero** (detectores determinísticos locais + resolução cega por agentes da própria sessão). Detectores: `tool/content/pipeline/qualidade_conteudo.py` (versão qc-conteudo-1).

## 1. Flags por tipo e severidade (produção)

| tipo | alta | média | baixa | total |
|---|---:|---:|---:|---:|
| explicacao_superficial | 0 | 234 | 1373 | 1607 |
| pista_de_formato | 0 | 0 | 119 | 119 |
| ambiguidade_possivel | 0 | 2 | 31 | 33 |
| alternativas_quase_repetidas | 0 | 0 | 29 | 29 |
| gabarito_suspeito | 0 | 0 | 17 | 17 |
| dependente_de_texto | 0 | 4 | 0 | 4 |
| desatualizada | 0 | 1 | 2 | 3 |
| enunciado_truncado | 0 | 3 | 0 | 3 |

Total: **1815** flags em **1741** questões (de 9.259). Estado inicial: `aberta`; `quarentena` apenas para alternativas idênticas (5).

## 2. Flags por matéria (média+alta; baixa entre parênteses)

| matéria | alta | média | baixa |
|---|---:|---:|---:|
| matematica | 0 | 98 | 71 |
| geografia | 0 | 49 | 270 |
| espanhol | 0 | 33 | 68 |
| fisica | 0 | 29 | 123 |
| ingles | 0 | 26 | 80 |
| portugues | 0 | 4 | 89 |
| contabilidade_geral | 0 | 1 | 2 |
| dir_financeiro | 0 | 1 | 0 |
| educacao_fisica | 0 | 1 | 36 |
| artes | 0 | 1 | 118 |
| literatura | 0 | 1 | 103 |
| auditoria | 0 | 0 | 2 |
| computacao_nuvem | 0 | 0 | 1 |
| filosofia | 0 | 0 | 90 |
| gestao_processos_qualidade | 0 | 0 | 2 |
| pedagogia | 0 | 0 | 2 |
| quimica | 0 | 0 | 124 |
| adm_geral | 0 | 0 | 1 |
| adm_publica | 0 | 0 | 2 |
| biologia | 0 | 0 | 231 |
| ciencia_dados_ia | 0 | 0 | 2 |
| contabilidade_custos | 0 | 0 | 1 |
| criminologia | 0 | 0 | 1 |
| dir_militar | 0 | 0 | 2 |
| economia | 0 | 0 | 2 |
| engenharia_software | 0 | 0 | 1 |
| governanca_controle | 0 | 0 | 3 |
| governanca_ti | 0 | 0 | 2 |
| psicologia | 0 | 0 | 2 |
| raciocinio_logico | 0 | 0 | 5 |
| redacao | 0 | 0 | 4 |
| banco_dados | 0 | 0 | 1 |
| logica_programacao | 0 | 0 | 1 |
| seguranca_informacao | 0 | 0 | 2 |
| sociologia | 0 | 0 | 92 |
| historia | 0 | 0 | 32 |
| arquitetura_computadores | 0 | 0 | 1 |
| didatica | 0 | 0 | 1 |
| politicas_publicas | 0 | 0 | 1 |

## 3. Resolução cega (amostra aleatória estratificada, ~10% por matéria, mínimo 8)

Amostra: **986** questões; discordância gabarito x resolução cega: **0** (0.0%, IC95% 0.0–0.4%). Duas-corretas/nenhuma-correta: 1; desatualizada/incompleta/erro factual: 1.
Discordância não é erro comprovado: é a fila para decisão humana. Resolutor e autor são da mesma família de modelo (erros correlacionados: a taxa é limite INFERIOR do erro real).

| matéria | n | discordâncias | taxa | IC95% | ambíguas | outros defeitos |
|---|---:|---:|---:|---|---:|---:|
| adm_geral | 8 | 0 | 0% | 0–32% | 0 | 0 |
| adm_materiais | 9 | 0 | 0% | 0–30% | 0 | 0 |
| adm_publica | 13 | 0 | 0% | 0–23% | 0 | 0 |
| arquitetura_computadores | 8 | 0 | 0% | 0–32% | 0 | 0 |
| arquivologia | 8 | 0 | 0% | 0–32% | 0 | 0 |
| artes | 19 | 0 | 0% | 0–17% | 0 | 0 |
| atualidades | 8 | 0 | 0% | 0–32% | 0 | 0 |
| auditoria | 11 | 0 | 0% | 0–26% | 0 | 0 |
| banco_dados | 30 | 0 | 0% | 0–11% | 0 | 0 |
| biologia | 56 | 0 | 0% | 0–6% | 0 | 0 |
| ciencia_dados_ia | 8 | 0 | 0% | 0–32% | 0 | 0 |
| computacao_nuvem | 8 | 0 | 0% | 0–32% | 0 | 0 |
| conhecimentos_bancarios | 8 | 0 | 0% | 0–32% | 0 | 0 |
| contabilidade_custos | 9 | 0 | 0% | 0–30% | 0 | 0 |
| contabilidade_geral | 15 | 0 | 0% | 0–20% | 0 | 0 |
| criminologia | 9 | 0 | 0% | 0–30% | 0 | 0 |
| didatica | 12 | 0 | 0% | 0–24% | 0 | 0 |
| dir_financeiro | 10 | 0 | 0% | 0–28% | 0 | 0 |
| dir_militar | 9 | 0 | 0% | 0–30% | 0 | 0 |
| economia | 16 | 0 | 0% | 0–19% | 0 | 0 |
| educacao_financeira | 13 | 0 | 0% | 0–23% | 0 | 0 |
| educacao_fisica | 22 | 0 | 0% | 0–15% | 1 | 0 |
| engenharia_software | 9 | 0 | 0% | 0–30% | 0 | 0 |
| espanhol | 15 | 0 | 0% | 0–20% | 0 | 1 |
| estatistica | 49 | 0 | 0% | 0–7% | 0 | 0 |
| filosofia | 21 | 0 | 0% | 0–15% | 0 | 0 |
| fisica | 56 | 0 | 0% | 0–6% | 0 | 0 |
| geografia | 56 | 0 | 0% | 0–6% | 0 | 0 |
| gestao_pessoas | 10 | 0 | 0% | 0–28% | 0 | 0 |
| gestao_processos_qualidade | 8 | 0 | 0% | 0–32% | 0 | 0 |
| gestao_projetos | 16 | 0 | 0% | 0–19% | 0 | 0 |
| governanca_controle | 8 | 0 | 0% | 0–32% | 0 | 0 |
| governanca_ti | 9 | 0 | 0% | 0–30% | 0 | 0 |
| historia | 28 | 0 | 0% | 0–12% | 0 | 0 |
| informatica | 17 | 0 | 0% | 0–18% | 0 | 0 |
| ingles | 18 | 0 | 0% | 0–18% | 0 | 0 |
| literatura | 20 | 0 | 0% | 0–16% | 0 | 0 |
| logica_programacao | 24 | 0 | 0% | 0–14% | 0 | 0 |
| logistica | 8 | 0 | 0% | 0–32% | 0 | 0 |
| marketing | 8 | 0 | 0% | 0–32% | 0 | 0 |
| matematica | 89 | 0 | 0% | 0–4% | 0 | 0 |
| matematica_financeira | 23 | 0 | 0% | 0–14% | 0 | 0 |
| pedagogia | 9 | 0 | 0% | 0–30% | 0 | 0 |
| politica_comparada | 8 | 0 | 0% | 0–32% | 0 | 0 |
| politicas_publicas | 8 | 0 | 0% | 0–32% | 0 | 0 |
| portugues | 25 | 0 | 0% | 0–13% | 0 | 0 |
| psicologia | 8 | 0 | 0% | 0–32% | 0 | 0 |
| psicologia_educacao | 8 | 0 | 0% | 0–32% | 0 | 0 |
| quimica | 48 | 0 | 0% | 0–7% | 0 | 0 |
| raciocinio_logico | 11 | 0 | 0% | 0–26% | 0 | 0 |
| redacao | 8 | 0 | 0% | 0–32% | 0 | 0 |
| redes | 11 | 0 | 0% | 0–26% | 0 | 0 |
| seguranca_informacao | 8 | 0 | 0% | 0–32% | 0 | 0 |
| sistemas_operacionais | 13 | 0 | 0% | 0–23% | 0 | 0 |
| sociologia | 20 | 0 | 0% | 0–16% | 0 | 0 |

## 4. Distribuição das letras do gabarito (produção)

| grupo | n | A | B | C | D | χ² (gl=3) | alerta |
|---|---:|---:|---:|---:|---:|---:|---|
| **acervo** | 9259 | 2352 | 2277 | 2323 | 2307 | 1.27 |  |
| lote: f096635d-4f37-4985-8b08-3df7738da6c4 | 250 | 43 | 71 | 76 | 60 | 10.26 |  |
| lote: 3488e560-0061-4a12-94e5-7438a0c9592e | 500 | 132 | 130 | 96 | 142 | 9.63 |  |
| lote: 225d726f-a42c-4bba-93cb-16707e1392c4 | 250 | 74 | 51 | 66 | 59 | 4.62 |  |
| lote: 915df292-087c-49cc-89de-5debb291b06d | 250 | 55 | 56 | 76 | 63 | 4.5 |  |
| lote: 2a6f9103-171d-490c-be73-9b6d4585ddf3 | 500 | 145 | 115 | 120 | 120 | 4.4 |  |
| lote: 06e7d93b-2011-4019-a211-df6d9bb866ec | 41 | 6 | 15 | 11 | 9 | 4.17 |  |
| materia: governanca_ti | 83 | 15 | 30 | 14 | 24 | 8.42 |  |
| materia: criminologia | 84 | 30 | 17 | 23 | 14 | 7.14 |  |
| materia: biologia | 559 | 123 | 132 | 165 | 139 | 7.0 |  |
| materia: engenharia_software | 87 | 31 | 15 | 20 | 21 | 6.2 |  |
| materia: dir_financeiro | 92 | 22 | 18 | 33 | 19 | 6.17 |  |
| materia: educacao_financeira | 129 | 39 | 39 | 26 | 25 | 5.67 |  |

Limiares: χ²>11,34 (p<0,01) e >16,27 (p<0,001), só com n≥40. Em ~60 matérias e ~22 lotes, 1–2 alertas p<0,01 são esperados por acaso; o que importa é o acervo todo e os desvios p<0,001.

### Conformidade com o embaralhamento determinístico (staging)

Os UUIDs de produção não preservam o id-raiz do pipeline, então a conformidade só é verificável no staging: % de questões cuja letra exportada coincide com a posição do `embaralhar.permutacao`.

| lote | n | conforme | % |
|---|---:|---:|---:|
| lote-0001 | 291 | 291 | 100.0 |
| lote-0002 | 614 | 614 | 100.0 |
| lote-0003 | 41 | 41 | 100.0 |
| lote-0004 | 38 | 38 | 100.0 |
| lote-0005 | 803 | 803 | 100.0 |
| lote-0006 | 858 | 858 | 100.0 |
| lote-0007 | 74 | 74 | 100.0 |
| lote-0008 | 831 | 831 | 100.0 |
| lote-0009 | 515 | 515 | 100.0 |
| lote-0010 | 232 | 232 | 100.0 |
| lote-0011 | 554 | 554 | 100.0 |
| lote-0012 | 194 | 194 | 100.0 |
| lote-0013 | 310 | 310 | 100.0 |
| lote-0014 | 169 | 169 | 100.0 |
| lote-0015 | 236 | 236 | 100.0 |
| lote-0016 | 124 | 124 | 100.0 |
| lote-0017 | 212 | 212 | 100.0 |
| lote-0018 | 200 | 200 | 100.0 |
| lote-0019 | 719 | 719 | 100.0 |
| lote-0020 | 847 | 847 | 100.0 |
| lote-0021 | 269 | 269 | 100.0 |

## 5. Staging (novas questões)

8136 questões não rejeitadas/desatualizadas verificadas; flags média+alta: enunciado_truncado|media=3, desatualizada|media=2.

## 6. Fila e carga

- Fila priorizada (média+alta e todos os `gabarito_suspeito`/`ambiguidade_possivel`): `tool/content/qualidade/fila_prioritaria.jsonl`.
- Carga em produção: tabela `question_quality_flags` (RLS fechada a anon/authenticated; só service_role/admin). Migration `20261219000100_question_quality_flags.sql`.
- Decisão humana por item: `estado` = aberta → em_analise → confirmada/descartada/corrigida; correção de gabarito/texto NÃO é feita por esta frente.
- Os detectores agora rodam na geração (`qc.conteudo`), e as instruções dos agentes especialistas os citam (`tool/content/agents/gen_agents.py`).
