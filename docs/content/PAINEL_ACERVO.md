## Acervo educacional: números reais

Gerado por `tool/content/pipeline/painel.py` (contagem canônica, sem duplicatas, versões antigas, rejeitadas nem traduções). Revisão humana especializada continua exigida onde indicado.

| Indicador | Valor |
|---|---|
| Em produção hoje (acervo legado) | **2,609** |
| Novas questões únicas publicáveis (não publicadas) | **6,555** |
| Publicáveis bloqueadas por qualidade (fora da contagem até corrigir e revalidar) | 569 |
| Novas aguardando revisão humana (jurídico/contábil) | **896** |
| Novas em aberto (no pipeline) | 106 |
| Novas rejeitadas (versão atual) | 1,528 |
| Novas questões únicas registradas | 9,654 |
| **Aptas hoje (produção + novas publicáveis)** | **9,164** |
| **Progresso da meta de 20,000** | **45.8%** |
| Faltam para a meta | 10,836 |
| Com as pendentes de revisão humana aprovadas | 10,060 (50.3%) |

| Frente | Estado |
|---|---|
| Matérias com questões aprovadas | 81 de 82 |
| Tópicos curriculares cobertos (≥ 3 aprovadas) | 577 de 701 |
| Famílias geradoras no código / certificadas válidas | 197 / 196 |
| Teorias (fichas) / aprovadas por IA / exigem revisão humana | 260 / 248 / 97 |
| Especialistas: matérias mapeadas / sem agente | 82 / 0 (82 especialistas + 10 transversais = 92 agentes; 1 por matéria, sem agrupamento) |
| Gabaritos: grupos com alerta de posição / correta+longa (visão exportada) | 1 / 23 (legado 62% com a correta mais longa) |
| Viés de redação das alternativas (grupos com alerta; legado 58% correta+longa) | 50 (ver VIES_ALTERNATIVAS.md) |
| Fontes oficiais no cache local (ok / pendentes de download manual ou falha) | 60 / 2 |
| Matérias normativas com preflight de fontes aprovado / bloqueadas por fonte | 33 / 0 |
| Famílias geradoras com pista de posto numérico (correta sempre no mesmo posto por valor) | 158 de 197 (rodar `geradores/posto_numerico.py --todas --salvar`) |
| Trilhas de aprendizagem | 15 (revisadas por IA; humana pendente) |
| Traduções aprovadas (não contam como novas) | EN 47 · ES 61 (de 8,020 aprovadas) |

## Categoria (aprovadas)

| categoria | n |
|---|---|
| concurso | 6100 |
| vestibular | 3066 |
| enem | 3013 |

## Dificuldade (aprovadas)

| dificuldade | n |
|---|---|
| medio | 4704 |
| facil | 2591 |
| dificil | 725 |

## Idioma (aprovadas)

| idioma | n |
|---|---|
| pt-BR | 7912 |
| es | 61 |
| en | 47 |

## Matéria: aprovadas × meta, tópicos cobertos

| matéria | aprovadas | meta | % meta | tópicos cobertos |
|---|---|---|---|---|
| etica_empresarial | 0 | 300 | 0% | 0/9 |
| redacao_oficial | 2 | 350 | 0% | 0/4 |
| dir_civil | 20 | 700 | 2% | 5/8 |
| licitacoes_contratos | 18 | 600 | 3% | 5/6 |
| dir_constitucional | 30 | 900 | 3% | 6/10 |
| dir_administrativo | 31 | 900 | 3% | 5/10 |
| etica_servico_publico | 13 | 350 | 3% | 3/3 |
| dir_proc_penal | 23 | 600 | 3% | 6/7 |
| dir_tributario | 28 | 650 | 4% | 4/7 |
| contabilidade_publica | 30 | 650 | 4% | 4/5 |
| dir_penal | 40 | 800 | 5% | 3/8 |
| dir_trabalho | 35 | 650 | 5% | 3/7 |
| dir_proc_trabalho | 27 | 450 | 6% | 6/6 |
| arquivologia | 28 | 400 | 7% | 2/4 |
| dir_proc_civil | 46 | 650 | 7% | 6/8 |
| legislacao_educacional | 32 | 450 | 7% | 2/4 |
| dir_empresarial | 32 | 400 | 8% | 5/5 |
| atualidades | 50 | 600 | 8% | 0/0 |
| portugues | 101 | 1200 | 8% | 16/21 |
| ingles | 52 | 600 | 8% | 7/20 |
| dir_previdenciario | 36 | 400 | 9% | 5/5 |
| adm_geral | 64 | 650 | 9% | 6/6 |
| saude_publica_sus | 31 | 300 | 10% | 3/3 |
| direitos_humanos | 47 | 450 | 10% | 4/5 |
| dir_internacional_publico | 23 | 200 | 11% | 3/3 |
| historia | 106 | 900 | 11% | 16/16 |
| legislacao_especifica | 36 | 300 | 12% | 2/3 |
| afo | 81 | 650 | 12% | 7/7 |
| educacao_inclusiva | 32 | 250 | 12% | 2/2 |
| seguranca_informacao | 76 | 550 | 13% | 6/6 |
| marketing | 58 | 400 | 14% | 10/12 |
| psicologia | 51 | 350 | 14% | 10/12 |
| gestao_escolar | 37 | 250 | 14% | 2/2 |
| dir_ambiental | 53 | 350 | 15% | 5/5 |
| espanhol | 63 | 400 | 15% | 10/20 |
| dir_eleitoral | 58 | 350 | 16% | 4/5 |
| literatura | 75 | 450 | 16% | 20/20 |
| pedagogia | 93 | 550 | 16% | 5/5 |
| economia | 157 | 900 | 17% | 8/8 |
| arquitetura_computadores | 54 | 300 | 18% | 3/3 |
| sociologia | 73 | 400 | 18% | 20/20 |
| dir_consumidor | 55 | 300 | 18% | 4/4 |
| dir_financeiro | 92 | 500 | 18% | 19/19 |
| engenharia_software | 92 | 500 | 18% | 5/5 |
| logistica | 56 | 300 | 18% | 3/3 |
| dir_militar | 87 | 450 | 19% | 15/16 |
| governanca_controle | 68 | 350 | 19% | 4/4 |
| geografia | 176 | 900 | 19% | 24/61 |
| computacao_nuvem | 40 | 200 | 20% | 2/2 |
| contabilidade_geral | 161 | 800 | 20% | 6/6 |
| gestao_processos_qualidade | 63 | 300 | 21% | 3/3 |
| conhecimentos_bancarios | 95 | 450 | 21% | 4/4 |
| redes | 110 | 500 | 22% | 5/5 |
| criminologia | 92 | 400 | 23% | 16/16 |
| raciocinio_logico | 104 | 450 | 23% | 8/8 |
| artes | 70 | 300 | 23% | 18/20 |
| gestao_pessoas | 106 | 450 | 23% | 5/5 |
| politica_comparada | 71 | 300 | 23% | 10/10 |
| auditoria | 107 | 450 | 23% | 5/5 |
| adm_publica | 131 | 550 | 23% | 4/4 |
| adm_materiais | 84 | 350 | 24% | 3/3 |
| governanca_ti | 92 | 350 | 26% | 3/3 |
| contabilidade_custos | 111 | 400 | 27% | 4/4 |
| biologia | 239 | 800 | 29% | 17/17 |
| didatica | 124 | 400 | 31% | 3/3 |
| educacao_fisica | 96 | 300 | 32% | 20/20 |
| politicas_publicas | 86 | 250 | 34% | 3/3 |
| quimica | 245 | 700 | 35% | 14/15 |
| filosofia | 141 | 400 | 35% | 20/20 |
| ciencia_dados_ia | 89 | 250 | 35% | 3/3 |
| psicologia_educacao | 89 | 250 | 35% | 2/2 |
| informatica | 172 | 450 | 38% | 7/7 |
| logica_programacao | 239 | 600 | 39% | 5/6 |
| gestao_projetos | 163 | 400 | 40% | 4/4 |
| sistemas_operacionais | 144 | 350 | 41% | 4/4 |
| matematica | 691 | 1500 | 46% | 27/27 |
| fisica | 329 | 700 | 47% | 12/12 |
| matematica_financeira | 223 | 450 | 49% | 8/8 |
| educacao_financeira | 130 | 250 | 52% | 6/6 |
| banco_dados | 293 | 550 | 53% | 5/6 |
| estatistica | 482 | 550 | 87% | 8/8 |
| redacao | 40 | — | —% | 0/0 |

## Tópicos sem nenhuma questão aprovada (matérias com ≤ 40 tópicos; prioridade de produção)

- dir_proc_civil · dir_proc_civil.recursos_civeis
- dir_tributario · dir_tributario.processo_tributario
- dir_trabalho · dir_trabalho.estabilidades_seguranca
- dir_eleitoral · dir_eleitoral.propaganda_financiamento
- direitos_humanos · direitos_humanos.sistema_interamericano
- legislacao_especifica · legislacao_especifica.leis_organicas
- dir_militar · dir_militar.jurisprudencia_militar
- arquivologia · arquivologia.preservacao_digital
- legislacao_educacional · legislacao_educacional.pne
- redacao_oficial · redacao_oficial.correspondencia_digital
- redacao_oficial · redacao_oficial.pronomes_fechos
- etica_empresarial · etica_empresarial.cultura_tempo
- etica_empresarial · etica_empresarial.direitos_respeito
- etica_empresarial · etica_empresarial.empregado_deveres
- etica_empresarial · etica_empresarial.empregador_deveres
- etica_empresarial · etica_empresarial.fundamentos_etica
- etica_empresarial · etica_empresarial.profissoes_dilemas
- etica_empresarial · etica_empresarial.sociedade_ambiente_governo
- etica_empresarial · etica_empresarial.stakeholders
- etica_empresarial · etica_empresarial.trabalho_tendencias

## Acervo externo e adaptações (fluxo próprio; NÃO somado à meta)

Itens externos (OpenStax, REAMAT, KS2, LibreTexts, LEIA!, Open Trivia DB) mantêm origem e licença, não são `autoral`, e só entram na contagem canônica após todos os gates e revisão humana.

| Indicador externo | Valor |
|---|---:|
| Coletadas (pacote v1 + v2, antes de deduplicar com o legado) | **11,294** (v1 9,225 + v2 2,069) |
| Candidatas objetivas (v1 4 alt. + v2 objetivas/CE) | 3,118 |
| Curadas em piloto (objetivas v1 340 · discursivas 50 · português v2 45) | 435 |
| Traduzidas (não contam como novas) | 332 |
| Adaptadas (discursiva → objetiva), aguardando validação humana | 38 |
| Aprovadas por IA (piloto; resolução cega concordou) | 287 |
| Retidas para revisão / rejeitadas / não adequadas no piloto | 77 / 9 / 9 |
| Resolução cega independente (itens / divergências com o gabarito) | 272 / 1 (+ retidas por ambiguidade) |
| Aguardando revisão humana | todas (nenhuma aprovação humana) |
| Publicáveis / publicadas | 0 / 0 |

## Produtividade por lote autoral

| Lote | Registradas | Publicáveis | Humana pendente | Em revisão | Rejeitadas | Aproveitamento (publ.+humana / registradas) | Tokens (mil) | Tokens por publicável (mil) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| lote-0001 | 340 | 196 | 95 | 0 | 49 | 86% | — | — |
| lote-0002 | 858 | 455 | 161 | 0 | 242 | 72% | — | — |
| lote-0003 | 50 | 41 | 0 | 0 | 9 | 82% | — | — |
| lote-0004 | 50 | 38 | 0 | 0 | 12 | 76% | — | — |
| lote-0005 | 1475 | 575 | 230 | 0 | 670 | 55% | — | — |
| lote-0006 | 1525 | 713 | 145 | 0 | 667 | 56% | — | — |
| lote-0007 | 386 | 74 | 0 | 0 | 128 | 19% | — | — |
| lote-0008 | 2048 | 831 | 0 | 0 | 1176 | 41% | — | — |
| lote-0009 | 2574 | 515 | 0 | 0 | 2025 | 20% | — | — |
| lote-0010 | 1248 | 232 | 0 | 0 | 715 | 19% | — | — |
| lote-0011 | 1321 | 554 | 0 | 0 | 767 | 42% | — | — |
| lote-0012 | 633 | 194 | 0 | 0 | 416 | 31% | — | — |
| lote-0013 | 1120 | 310 | 0 | 0 | 773 | 28% | — | — |
| lote-0014 | 1120 | 169 | 0 | 0 | 791 | 15% | — | — |
| lote-0015 | 480 | 72 | 118 | 47 | 243 | 40% | — | — |
| lote-0016 | 447 | 124 | 0 | 0 | 323 | 28% | — | — |
| lote-0017 | 690 | 212 | 0 | 0 | 478 | 31% | — | — |
| lote-0018 | 440 | 38 | 147 | 0 | 240 | 42% | — | — |
| lote-0019 | 900 | 712 | 0 | 3 | 185 | 79% | — | — |
| lote-0020 | 1000 | 822 | 0 | 21 | 157 | 82% | 4951 | 6.0 |
| lote-0021 | 400 | 248 | 0 | 20 | 132 | 62% | — | — |

Tokens: soma reportada por subagente (entrada+saída) quando medida; '—' = não medido. Lote em consolidação: 'em revisão' ainda não passou pelos gates finais.

Custo medido do fluxo externo (mil tokens): piloto objetivas pt es 48 134; piloto discursivas 50 155; cega externa 75 136; piloto v2 pt 45 157; lote01 obj processar 97 (mil) 166; lote01 cega 71 (mil) 98

## Qualidade do acervo (painel próprio; amostras, não o acervo inteiro)

Auditorias amostrais independentes (IA como avaliador único, com gabarito conferido): **328** questões. Rubrica: naturalidade, relevância, distratores, dificuldade real, raciocínio, pistas, repetição, explicação, referências e nível de prova brasileira. **Não extrapolar** as taxas ao acervo; onde há padrão sistemático a auditoria é ampliada no grupo.

| Indicador | Valor |
|---|---:|
| Questões auditadas (amostras) | 328 |
| Aprovadas na auditoria (boa + aceitável) | 211 (64%) |
| Com problema (superficial/óbvia/artificial/ridícula/erro) | 117 (35%) |
| Erro factual confirmado | 0 |
| Bloqueadas por qualidade (saíram dos publicáveis; produção intocada) | 569 |
| Corrigidas e revalidadas (versões reparadas hoje publicáveis) | 700 |
| Rejeitadas/descartadas (versão atual, todos os lotes) | 10081 |
| Recomendação da auditoria: manter / corrigir / descartar | 170 / 79 / 19 |

### Classes na amostra

| Classe | n |
|---|---:|
| aceitavel | 128 |
| boa | 83 |
| superficial | 56 |
| obvia | 51 |
| artificial | 9 |
| ridicula | 1 |

### Problemas por origem (amostra)

| Origem | n | boa+aceitável | com problema | % problema |
|---|---:|---:|---:|---:|
| autoral IA | 164 | 127 | 37 | 22% |
| legado (produção) | 100 | 37 | 63 | 63% |
| gerador de código | 64 | 47 | 17 | 26% |

### Problemas por matéria (15 com mais problemas; n por matéria é 1–6: indicativo)

| Matéria | auditadas | problemas |
|---|---:|---:|
| matematica | 35 | 9 |
| educacao_fisica | 11 | 8 |
| sociologia | 10 | 8 |
| espanhol | 9 | 8 |
| quimica | 20 | 6 |
| biologia | 15 | 6 |
| filosofia | 13 | 6 |
| artes | 9 | 6 |
| portugues | 9 | 5 |
| ingles | 7 | 5 |
| historia | 7 | 4 |
| contabilidade_custos | 7 | 4 |
| literatura | 6 | 4 |
| etica_empresarial | 4 | 4 |
| fisica | 16 | 3 |

### Problemas por lote (amostra)

| Lote | auditadas | problemas |
|---|---:|---:|
| 0001 | 2 | 0 |
| 0005 | 2 | 2 |
| 0010 | 2 | 0 |
| 0013 | 3 | 1 |
| 0014 | 2 | 1 |
| 0015 | 2 | 1 |
| 0016 | 2 | 0 |
| 0017 | 6 | 2 |
| 0018 | 4 | 0 |
| 0019 | 5 | 0 |
| 0020 | 8 | 3 |
| 0021 | 22 | 9 |
| legado_producao | 100 | 63 |
| lote-0001 | 8 | 1 |
| lote-0002 | 8 | 0 |
| lote-0003 | 8 | 0 |
| lote-0004 | 8 | 0 |
| lote-0005 | 8 | 2 |
| lote-0006 | 8 | 0 |
| lote-0007 | 8 | 0 |
| lote-0008 | 8 | 6 |
| lote-0009 | 8 | 5 |
| lote-0010 | 8 | 2 |
| lote-0011 | 8 | 4 |
| lote-0012 | 8 | 2 |
| lote-0013 | 8 | 0 |
| lote-0014 | 8 | 2 |
| lote-0015 | 8 | 1 |
| lote-0016 | 8 | 1 |
| lote-0017 | 8 | 2 |
| lote-0018 | 8 | 0 |
| lote-0019 | 8 | 4 |
| lote-0020 | 8 | 2 |
| lote-0021 | 8 | 1 |

### Situação dos publicáveis por lote (após bloqueios)

| Lote | publicável | bloqueada | rejeitada | em revisão |
|---|---:|---:|---:|---:|
| lote-0001 | 196 | 0 | 49 | 0 |
| lote-0002 | 358 | 97 | 231 | 0 |
| lote-0003 | 41 | 0 | 9 | 0 |
| lote-0004 | 38 | 0 | 12 | 0 |
| lote-0005 | 375 | 200 | 654 | 0 |
| lote-0006 | 702 | 11 | 577 | 0 |
| lote-0007 | 74 | 0 | 128 | 0 |
| lote-0008 | 831 | 0 | 1176 | 0 |
| lote-0009 | 513 | 2 | 2025 | 0 |
| lote-0010 | 232 | 0 | 715 | 0 |
| lote-0011 | 436 | 118 | 767 | 0 |
| lote-0012 | 193 | 1 | 416 | 0 |
| lote-0013 | 310 | 0 | 773 | 0 |
| lote-0014 | 166 | 3 | 791 | 0 |
| lote-0015 | 71 | 1 | 243 | 47 |
| lote-0016 | 124 | 0 | 323 | 0 |
| lote-0017 | 212 | 0 | 478 | 0 |
| lote-0018 | 38 | 0 | 240 | 0 |
| lote-0019 | 712 | 0 | 185 | 3 |
| lote-0020 | 788 | 34 | 157 | 21 |
| lote-0021 | 146 | 102 | 132 | 20 |

### Bloqueios por motivo

| Motivo | n |
|---|---:|
| referencia_obrigatoria_nao_verificada (fonte_verificada=false na revisao independente) | 562 |
| resolucao_cega_invalida (justificativa preenchida automaticamente); reabrir validacao | 0 |
| auditoria_pedagogica: item com erro/artificial/ridiculo ou recomendacao de descarte (amostras 30/11) | 7 |

### Acervo externo efetivamente integrado (fila local; nenhuma aprovação humana; nenhuma publicada)

Processadas (traduzidas/curadas): **435** · aprovadas por IA: 287 · retidas: 77 · descartadas por relevância: 53 · rejeitadas/não adequadas: 18. KS2: 26 transcrições corrigidas contra o PDF oficial, prontas para revisão humana.

### Pendências e cobertura

- Revisão humana obrigatória pendente: normativas/jurídicas aguardando especialista (ver contagem canônica) + todas as externas + todas as bloqueadas por referência.
- Cobertura curricular real (tópicos com ≥3 aprovadas): **577 de 701** (conta questões aprovadas por IA; bloqueadas por qualidade ainda não descontadas da cobertura).
