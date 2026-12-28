# Agentes por funcionalidade — mapa real e plano (28/12/2026)

Estado (28/12/2026): **E0 a E7 concluídas** (seção 4); 21 agentes ativos, zero `esp-*`. A análise das seções 1 a 3 descreve o ponto de partida (antes da E6); a seção 6 traz o estado final de cada risco. Caminhos marcados `[novo]` na época da escrita já existem, exceto os das etapas pendentes; todos os outros foram conferidos no repositório em 28/12/2026 (HEAD `ac226cb3`).

## 1. Ponto de partida (o que o repo já tem)

- `.claude/agents/` tem **92 arquivos**: 82 `esp-<matéria>` (um por matéria, gerados por `tool/content/agents/gen_agents.py` a partir de `tool/content/agents/especializacoes.py`) e 10 transversais (`coordenador-pedagogico`, `revisor-enem`, `revisor-vestibulares`, `revisor-concursos`, `valida-gabaritos`, `revisor-pedagogico`, `auditor-duplicidades`, `auditor-fontes-licencas`, `auditor-legislacao`, `gestor-acervo`).
- Não há agente para código do app, Edge Functions, portal, release ou web. Não há `CLAUDE.md` na raiz do projeto (só o global do usuário).
- Regra atual, aplicada por teste: "toda matéria tem `esp-<slug>`" (`tool/content/agents/auditoria_agentes.py`, `tool/content/agents/test_agents.py`, texto em `docs/content/agentes/INDICE_AGENTES.md`). Roda hoje e passa (8 testes, 82 de 82), mas só olha o currículo antigo de 82 matérias.
- O catálogo real do servidor tem **120 disciplinas** (`supabase/migrations/20270120000200_f14_catalog_subjects.sql`). **38 não têm agente nem entrada no currículo**: `agronomia`, `arquitetura`, `biblioteconomia`, `biomedicina`, `comercio_exterior`, `comunicacao`, `dir_agrario`, `dir_digital`, `dir_economico`, `dir_notarial_registral`, `enfermagem`, `eng_ambiental`, `eng_civil`, `eng_eletrica`, `eng_florestal`, `eng_mecanica`, `eng_producao`, `eng_quimica`, `eng_seg_trabalho`, `farmacia`, `fisioterapia`, `fonoaudiologia`, `geologia`, `gestao_ambiental`, `legislacao_transito`, `medicina`, `nutricao`, `odontologia`, `pericia_criminal`, `radiologia`, `relacoes_internacionais`, `secretariado`, `seguros`, `servico_social`, `terapia_ocupacional`, `turismo`, `veterinaria`, `zootecnia`.
- Categorias reais: `enem`, `vestibular`, `concurso`, `enade` (`lib/features/content_category/domain/content_category.dart`, check em `supabase/migrations/20270120000100_f14_enade_preserve_option_order.sql`). Servíveis hoje: concurso 48.155 · vestibular 10.266 · ENEM 5.883 · ENADE 2.763 (`docs/OPERACAO_ASAS_50K_ENCERRAMENTO.md`).

Conclusão: manter "um agente por matéria" leva a 120 agentes e a +38 arquivos só para fechar a lacuna. Decisão do dossiê: **não**. Disciplina e categoria passam a ser parâmetros de um agente de conteúdo, não identidade de agente.

## 2. Mapa real das funcionalidades

Linhas = soma dos `.dart` da pasta. "Sem teste" = não existe `test/features/<pasta>`.

| Funcionalidade (`lib/features/…`) | Arquivos | Linhas | Teste em `test/features/…` |
|---|--:|--:|---|
| `portal` | 23 | 17.278 | sim (maior módulo; `presentation/pages/finance_pages.dart` sozinho tem 2.944) |
| `mock_exam` | 27 | 5.072 | sim |
| `learning` (trilhas e teoria) | 29 | 6.365 | sim |
| `auth` | 41 | 6.149 | sim |
| `essay` | 35 | 5.446 | sim |
| `flashcards` | 27 | 5.353 | sim |
| `aurudo_reaction` | 20 | 4.238 | sim |
| `map_quiz` | 20 | 3.891 | sim |
| `profile` | 30 | 3.261 | sim |
| `paywall` | 8 | 3.157 | sim |
| `questions` | 19 | 2.698 | sim |
| `aurudo_lab` | 6 | 2.582 | **sem teste** |
| `aurudo_character` | 7 | 2.049 | sim |
| `practice` | 8 | 1.794 | sim |
| `catalog` | 12 | 1.768 | sim |
| `subjects` | 8 | 1.696 | sim |
| `intro` | 6 | 1.661 | **sem teste** |
| `favorites` | 17 | 1.321 | sim |
| `home` | 14 | 1.210 | sim |
| `payments` | 4 | 1.070 | sim |
| `atualidades` | 13 | 930 | sim |
| `content_category` | 6 | 900 | sim |
| `access` | 6 | 819 | sim |
| `partners` | 8 | 786 | **sem teste** (só cruzado em `test/core/router/gate_redirect_test.dart`) |
| `error_review` | 10 | 753 | sim |
| `streak` | 7 | 407 | sim |
| `progress` | 6 | 388 | sim |
| `legal` | 3 | 350 | sim |
| `onboarding` | 4 | 270 | sim |
| `xp` | 5 | 172 | sim |

Base: `lib/core/` (14 pastas, ~3,4 mil linhas: `attribution`, `auth`, `cache`, `config`, `di`, `error`, `l10n`, `loading`, `network`, `router`, `sync`, `theme`, `tts`, `utils`), `lib/shared/` (`l10n`, `utils`, `widgets`), `lib/app.dart`, `lib/main.dart`, mais 4 entradas de laboratório (`lib/main_aurudo_lab.dart`, `lib/main_aurudo_e_lab.dart`, `lib/main_aurudo_fase9.dart`, `lib/main_aurudo_pilot.dart`).

Backend: `supabase/migrations/` (84 arquivos; última `20270120000400_f14_protect_catalog_nodes.sql`), `supabase/rollbacks/`, `supabase/tests/local/`, `tool/db/`, e 9 Edge Functions em `supabase/functions/`: `admin-provision-partner`, `apple-token-store`, `delete-account`, `evaluate-essay`, `mp-checkout`, `mp-webhook`, `payments-apple`, `payments-google`, `payments-reconcile` (+ `_shared/`). Web/entrega: `web/`, `worker/index.mjs`, `wrangler.toml`, `scripts/`, `.github/workflows/` (`deploy.yml`, `ios-build.yml`, `rollback-web.yml`), `android/`, `ios/`.

Conteúdo: `tool/content/` (pipeline, lotes, currículo, fontes, tradução, revisão por agentes), `docs/content/`, `docs/content/agentes/`.

## 3. Agentes propostos

### 3.1 Funcionais (código) — 9 agentes `aura-*`

Cada um carrega: escopo de pastas, decisões fechadas daquela área, comando de teste direcionado (`ftest.ps1 test/features/<pasta>`) e quais agentes globais acionar. Os agentes globais (`flutter-*`, `supabase-postgres-engineer`, `security-privacy-auditor`, `test-engineer`, `interface-designer`, `infra-cicd-engineer`) continuam sendo chamados por eles; os `aura-*` não duplicam o que já existe lá.

| Agente | Escopo (pastas) | Backend / testes ligados | Regras próprias |
|---|---|---|---|
| `aura-nucleo` [novo] | `lib/core/`, `lib/shared/`, `lib/app.dart`, `lib/main.dart`, `test/core/`, `test/shared/` | `lib/core/router/app_router.dart`, `lib/core/di/injection_container.dart` | Identidade visual (`lib/core/theme/`) só muda com pedido explícito; i18n: pt-BR é o canônico |
| `aura-conta` [novo] | `lib/features/auth/`, `profile/`, `onboarding/`, `intro/`, `legal/`, `partners/` | `supabase/functions/delete-account/`, `apple-token-store/`, `_shared/apple_signin.ts`; `supabase/tests/local/test_social_login.sql`, `test_legal_acceptance.sql`, `test_partner_monitoring.sql`, `test_study_sharing.sql` | Monitoramento do professor sempre ativo, sem opção; termos nunca bloqueiam acesso; sem credencial em log |
| `aura-acesso-pagamentos` [novo] | `lib/features/access/`, `paywall/`, `payments/` | `supabase/functions/payments-apple/`, `payments-google/`, `payments-reconcile/`, `mp-checkout/`, `mp-webhook/`, `admin-provision-partner/`, `_shared/{apple,google,mp,keys,common}.ts`; migrations `20261124000300_entitlements_trial_offline.sql`, `20261124000400_finance.sql`, `20261129000100_payment_integrations.sql`, `20261231000100_payouts_hardening.sql`, `20261231000400_annual_price_18990.sql`, `20261230000102_content_gate.sql`; `test_financeiro_*.sql`, `test_flags_commercial.sql`, `test_legacy_gate.sql`, `test_partner_payout.sql` | **Somente leitura por construção**: sem `Edit`/`Write` em `tools`. Acesso é só "3 dias grátis (tudo) ou pago", via `AccessCubit.gate`. Qualquer mudança vem da sessão principal com autorização do dono |
| `aura-estudo` [novo] | `questions/`, `practice/`, `mock_exam/`, `map_quiz/`, `error_review/`, `favorites/`, `subjects/`, `catalog/`, `content_category/`, `progress/`, `atualidades/`, `home/` | migrations `20261209000100_content_classification.sql`, `20261214000100_category_aware_rpcs.sql`, `20270107000100_five_options_support.sql`, `20270111000200_practice_navigation_rpcs.sql`, as 4 `20270120000*_f14_*`; `test_category_rpcs.sql`, `test_five_options.sql`, `test_question_validity.sql` | ENADE nunca aparece fora da categoria ENADE; questão com `preserve_option_order` não embaralha; 5 alternativas só para app com `x-aura-options-max: 5` |
| `aura-aprendizagem` [novo] | `lib/features/learning/`, `flashcards/` | `20270110000100_learning_theory_tracks.sql`, `20270112000300_flashcards_srs.sql`, `20270114000100_flashcards_sem_cota_diaria.sql`, `20270115000100_assessment_pass_pct.sql`; `test_flashcards_*.sql`, `test_learning_*.sql`; `tool/content/learning/`, `docs/learning/` | Flashcards sem cota diária; filtros por tipo nas trilhas |
| `aura-redacao` [novo] | `lib/features/essay/` | `supabase/functions/evaluate-essay/`, `_shared/essay_ai/`, `_shared/essay_provider.ts`; `20261207000100_essay_ai_providers.sql`, `20270102000100_essay_ai_minors_gate_and_reports.sql`, `20270104000100_essay_no_daily_limit.sql`; `tool/db/essay_ai_sql_tests.sql`; `docs/qa/IA_CORRECAO_MULTIPROVEDOR.md` | IA de correção desligada (`ESSAY_AI_PROVIDER=disabled`); ver risco 5 sobre `p_locale` |
| `aura-aurudo` [novo] | `aurudo_character/`, `aurudo_lab/`, `aurudo_reaction/`, `streak/`, `xp/`, as 4 `lib/main_aurudo_*.dart` | `tool/aurudo2/`, `docs/aurudo-2/` | Sem teste em `aurudo_lab`; selo de sequência já removido do simulado |
| `aura-portal` [novo] | `lib/features/portal/` | `20261126000100_admin_portal.sql`, `20261127000100_partner_portal.sql`, `20261231000600_portal_profile.sql`; `test_portal_profile.sql`; `tool/qa/ui_portais_lib.py` | **Sem WebView** (portal dentro do app, decisão do dono); autorização administrativa validada no servidor |
| `aura-release-web` [novo] | `android/`, `ios/`, `web/`, `worker/`, `wrangler.toml`, `scripts/`, `.github/workflows/`, `tool/release/`, `docs/release/`, `docs/store-listings/`, `CHANGELOG.md` | `scripts/smoke-test.sh`, `scripts/check-bundle-secrets.sh` | Nada de loja, deploy ou Actions sem autorização; push na `main` já publica a web (Cloudflare Workers Builds); próximo build ≥ 30 (1.9.0+29 é o atual) |

Banco (migrations, RLS, `tool/db/`): continua com o agente global `supabase-postgres-engineer` + skill `migration-rls-check`, com as regras do projeto no `CLAUDE.md`: `tool/db/apply_migration.py dry|apply`, nunca `supabase db push`, produção só com autorização.

### 3.2 Conteúdo — 1 agente de autoria + validadores independentes

- **`aura-conteudo` [novo]** substitui os 82 `esp-*`. Recebe sempre três parâmetros no pedido: `disciplina` (código do catálogo), `categoria` (`enem|vestibular|concurso|enade`) e `tarefa` (`autoria|revisão|teoria|trilha|cobertura|lacunas`). Primeiro passo obrigatório: `python tool/content/agents/ctx.py <disciplina> --categoria <categoria>` (a opção `--categoria` é nova, ver E3).
- **Conhecimento por disciplina vira dado, não agente**: `tool/content/curriculum/disciplinas.json` [novo], uma entrada por código do catálogo (120): `area`, `categorias` (inclui `enade`), `modulo_validacao` (um dos 5 que já existem em `MOD` de `tool/content/agents/especializacoes.py`: `calculo`, `normativo`, `texto`, `factual`, `conceitual_tecnico`), `cuidados` (o texto atual de `ESPEC`, migrado), `fontes`. As 82 entradas já existem em `especializacoes.py` e migram sem reescrever; as 38 novas seguem o perfil da área abaixo.
- **Categoria vira regra, não agente**: `docs/content/categorias/enem.md`, `vestibular.md`, `concurso.md`, `enade.md` [novos]; o `aura-conteudo` lê só a da categoria pedida.
- **Independência preservada** (regra dura do protocolo: autor ≠ validador): ficam como estão `valida-gabaritos`, `revisor-pedagogico`, `auditor-duplicidades`, `auditor-fontes-licencas`, `auditor-legislacao`, `gestor-acervo`, `coordenador-pedagogico`, `revisor-enem`, `revisor-vestibulares`, `revisor-concursos`; entra `revisor-enade` [novo] (hoje as 3 outras categorias têm revisor e ENADE não).

Perfil das 12 áreas do catálogo (as 38 disciplinas novas herdam o da área, com ajuste pontual):

| Área | Disciplinas | Já têm agente | Novas | Módulo padrão | Revisão extra |
|---|--:|--:|--:|---|---|
| direito | 27 | 21 | 6 (`dir_agrario`, `dir_digital`, `dir_economico`, `dir_notarial_registral`, `legislacao_transito`, `pericia_criminal`) | `normativo` | `auditor-legislacao` obrigatório; aprovação final humana |
| adm_gestao | 13 | 13 | 0 | `factual` / `calculo` / `normativo` (por disciplina) | — |
| saude | 13 | 2 | 11 | `factual` + `normativo` (CFM, Anvisa, conselhos) | sem conduta clínica individual; revisão humana por conselho profissional |
| gerais | 11 | 11 | 0 | por disciplina (já definido) | — |
| tecnologia | 11 | 11 | 0 | `conceitual_tecnico` | — |
| contabilidade_financas | 9 | 8 | 1 (`seguros`) | `calculo` / `normativo` | — |
| engenharias | 9 | 0 | 9 | `calculo` | unidades e normas ABNT/NR citadas com número e data |
| educacao | 7 | 7 | 0 | `normativo` / `factual` | — |
| sociais_aplicadas | 7 | 0 | 7 | `factual` (`comercio_exterior`: `normativo`) | — |
| portugues_idiomas | 5 | 5 | 0 | `texto` | não traduzir o conteúdo avaliado |
| matematica_raciocinio | 4 | 4 | 0 | `calculo` | `verificacao` por código |
| agrarias_ambientais | 4 | 0 | 4 | `factual` (`zootecnia`: `calculo`) | legislação ambiental com data |
| **Total** | **120** | **82** | **38** | | |

### 3.3 Regras de acionamento (roteamento por pasta)

O Claude Code delega pelo texto de `description`; não existe roteamento automático por pasta. O roteamento fica em três camadas, todas pequenas:

1. **`CLAUDE.md` na raiz** [novo], com a tabela pasta → agente da seção 3.1 e as decisões fechadas (curto, carregado em toda sessão).
2. **`description` de cada agente** começa por `Escopo: <pastas>.`, para a delegação automática acertar.
3. **Pedido de conteúdo** sempre com os três parâmetros (`disciplina`, `categoria`, `tarefa`); `coordenador-pedagogico` monta o plano e chama `aura-conteudo` + validadores, poucos por vez.

Pasta tocada → agente: `lib/features/<x>/` conforme a seção 2 e a tabela 3.1; `lib/core|shared/` → `aura-nucleo`; `supabase/functions/<x>/` → o agente da função (tabela 3.1); `supabase/migrations|rollbacks|tests`, `tool/db/` → `supabase-postgres-engineer`; `tool/content/**`, `docs/content/**` → `aura-conteudo` e validadores; `android|ios|web|worker|scripts|.github` → `aura-release-web`. Mudança que cruza dois escopos: o agente do escopo dono do contrato (RPC/tabela) decide, o outro só consome.

Contagem final: 92 → **21** arquivos de agente (82 `esp-*` saem; entram 9 `aura-*`, `aura-conteudo` e `revisor-enade`; 10 transversais ficam).

## 4. Plano em etapas independentes (numeração vigente)

| Etapa | O que cria/altera | Estado | Commit |
|---|---|---|---|
| E0 | Este documento commitado | feito | `5e5eb8c3` |
| E1 | `tool/content/curriculum/disciplinas.json` (120, com ENADE), `categorias_snapshot.json`, `gen_disciplinas.py`; `ctx.py` lê as 120 e aceita `--categoria` | feito | `fd4a7987` |
| E2 | Testes do catálogo e do `ctx.py`; gerador convive com `aura-*` sem apagar `esp-*` | feito | `36f7869e` |
| E3 | `aura-conteudo`, `revisor-enade`, `docs/content/categorias/{enem,vestibular,concurso,enade}.md`; revisores aceitam 4 ou 5 alternativas | feito | `463342d0` |
| E4 | `CLAUDE.md` (pasta → agente + decisões fechadas), 9 agentes `aura-*` (acesso/pagamentos sem `Edit`/`Write`), teste de roteamento e de caminhos | feito | `36a55630` |
| E5 | Piloto comparativo em `dir_penal`, `fisica` e `medicina` (relatório em `docs/content/agentes/PILOTO_E5.md`); teste da tabela do `CLAUDE.md` | feito (comparação de dados; sem produção de questões) | commit "piloto E5" |
| E5b | `orquestrador.py`, `assinatura.py`, `estimativa_grupos.py` aceitam `aura-conteudo` (disciplina, categoria, tarefa) sem quebrar `esp-*` nem a fila; dry-run `medicina`/ENADE em `docs/content/agentes/PILOTO_E5B.md` | feito (orquestração; sem lote real) | commit "E5b" |
| E5c | `qc.py` aceita as 120 disciplinas, `enade`, 4 ou 5 alternativas e `preserve_option_order`; `SCHEMA.md` alinhado; `revisao_enade` no orquestrador; relatório em `docs/content/agentes/PILOTO_E5C.md` | feito (sem lote real) | commit "E5c" |
| E5d | métricas/viés/qualidade/controles com 4 ou 5 alternativas e auditoria do impacto das 38 disciplinas nos conjuntos NORMATIVAS/ESPECIALISTA/MUTAVEIS; relatório em `docs/content/agentes/PILOTO_E5D.md` | feito (sem lote real) | commit "E5d" |
| E5e | `traduzir.py` e `vies.py` com 4 ou 5 alternativas e `preserve_option_order`; relatório em `docs/content/agentes/PILOTO_E5E.md` | feito | commit "E5e" |
| E5f | verificador de prontidão do lote (`prontidao_lote.py`), foto local de tópicos das 38 novas e veredito em `docs/content/agentes/PILOTO_E5F.md` | feito (lote real NÃO executado: faltam tópicos de medicina e o OK do dono) | commit "E5f" |
| E5g | leitura única e autorizada dos tópicos de medicina (8 nós), ligada a `qc`, `ctx` e `prontidao_lote`; relatório em `docs/content/agentes/PILOTO_E5G.md` | feito (lote real NÃO executado: falta só o OK de gasto; achado: nós de medicina sem vínculo com `enade`) | commit "E5g" |
| E5h | piloto isolado de 5 questões medicina/ENADE (`lote-9010`, modo assinatura, US$ 0 de API) e migration + rollback + checkup do vínculo ENADE dos nós de medicina (não aplicada); relatório em `docs/content/agentes/PILOTO_E5H.md` | feito (3 aprovadas aguardam revisão humana; 2 a reescrever) | commit "E5h" |
| E5i | pacote de revisão humana do lote de medicina, `PLANO_E6.md` (arquivos exatos e ordem), `migrar_fila_e6.py` (plano reversível da fila, só leitura); relatório em `docs/content/agentes/PILOTO_E5I.md` | feito no que não depende de gente (revisão humana, reescrita de 001/003 e migration ENADE seguem pendentes) | commit "E5i" |
| E6 | **Aposentar os 82 `esp-*`**: orquestrador, `preparar_*`, auditoria, testes e `coordenador-pedagogico` migrados; fila com 309 tarefas em `aura-conteudo` (`agente_legado` guarda o original); 82 arquivos removidos por `git rm`; docs regerados. Rollback: `git revert` do commit dos 82, `migrar_fila_e6.reverter` e tag local `e6-antes` | feito (3 commits locais, sem push; migration do vínculo ENADE continua **não aplicada**) | commits "E6" |
| E7 | Fechamento: contagem final conferida (21 arquivos em `.claude/agents/`, 21 versionados, 0 `esp-*`; fila com 0 `esp-*` e 309 `agente_legado`; 120 disciplinas; auditoria 83/83 sem lacuna) e `docs/content/agentes/FECHAMENTO_E7.md` | feito | commit "E7" |

Contagem de agentes: antes da E6, 92 + `aura-conteudo`, `revisor-enade` e 9 `aura-*` = 103 (convivência). **Depois da E6 (conferido na E7): 21** = 10 transversais + 9 `aura-*` funcionais + `aura-conteudo` + `revisor-enade`.

Desde a E6, `auditoria_agentes.py` exige que toda matéria esteja no catálogo de 120 e atendida pelo `aura-conteudo`; os 82 `esp-*` não existem mais.

## 5. Decisões do dossiê respeitadas neste documento

Sem 120+ agentes por matéria; sem WebView no portal; termos nunca bloqueiam; monitoramento do professor sempre ativo; i18n pt-BR canônico; sem credenciais; acesso/paywall congelado (agente somente leitura); nada de push, deploy, migration ou cobrança.

## 6. Riscos e divergências encontrados

> **Estado final (E7, 28/12/2026):** 1 resolvido na E0/E6 (regra do `esp-<slug>` trocada pelo catálogo de 120); 2 e 3 resolvidos (E5c/E6: auditoria e `ctx.py` leem as 120 e o ENADE); 4 corrigido na E3; 6 resolvido (de ~5,3 mil tokens de descrições para 21 agentes). **Seguem abertos:** 5 (`p_locale`, decisão do dono), 7, 8, 9, 10, 11 e, vindos do piloto de medicina, a revisão humana de saúde e a decisão sobre a migration `20270121000100_e5h_medicina_nodes_enade.sql` (não aplicada). Detalhe em `docs/content/agentes/FECHAMENTO_E7.md`.

1. **Regra antiga × dossiê.** "Um `esp-<slug>` por matéria" é regra permanente testada (`AGRUPAMENTOS_AUTORIZADOS` só aceita agrupamento com autorização expressa do dono). O dossiê é essa autorização, mas convém registrar em E0; E6 não roda sem ela.
2. **A auditoria atual não enxerga a lacuna.** `auditoria_agentes.py` cruza o currículo de 82 matérias, não `catalog_subjects`: passa verde com 38 de 120 disciplinas sem agente. Se alguém ampliar o currículo para 120, o teste passa a exigir +38 agentes.
3. **`ctx.py` falha nas 38 novas** (`matéria desconhecida: medicina`), e `curriculum.json` não tem a categoria ENADE (só `C`, `E`, `V`). Os agentes atuais não conseguem trabalhar ENADE com o contexto vivo.
4. **(Corrigido na E3)** Texto desatualizado nos revisores. `revisor-enem` e `revisor-concursos` mandam manter 4 alternativas ("o app usa 4"); a produção tem 37.340 de 58.517 questões com 5 alternativas e o ENADE usa 4 ou 5.
5. **`p_locale` na redação.** O dossiê fecha "redação sem `p_locale`", mas o repo usa: `lib/features/essay/data/essay_repository_impl.dart` (linhas 53, 75, 223), RPCs em `supabase/i18n_essay_rpcs.sql` e `locale` no corpo da `evaluate-essay` (`supabase/functions/evaluate-essay/index.ts:66`). Não alterei nada; preciso saber se a decisão vale só para a correção por IA ou se o código ainda precisa mudar.
6. **Custo de contexto.** As 82 descrições `esp-*` somam ~21 mil caracteres (~5,3 mil tokens) em toda sessão; 120 agentes seriam ~7,7 mil.
7. **Sem rede de segurança de teste** em `partners`, `intro` e `aurudo_lab` (sem pasta em `test/features/`); os agentes dessas áreas não têm teste direcionado para rodar.
8. **Arquivo gigante no portal**: `lib/features/portal/presentation/pages/finance_pages.dart` (2.944 linhas) concentra o financeiro; mudanças ali pedem teste do portal inteiro.
9. **i18n do catálogo novo.** `catalog_subject_translations` guarda o nome pt-BR na tabela de traduções (`check (locale in ('pt-BR','en','es'))`), diferente do padrão documentado em `docs/learning/_inv_supabase.md` (pt-BR na coluna base, traduções só `en`/`es`). Funciona; só é uma exceção à regra "pt-BR canônico na tabela principal".
10. **O que o roteamento por pasta não resolve:** o Claude Code não força o agente certo; se a sessão principal ignorar o `CLAUDE.md`, o roteamento falha. A única trava real é a ausência de `Edit`/`Write` no agente de acesso/pagamentos.
11. **Não verificado:** se esta versão do Claude Code aceita regras por caminho em `.claude/rules/` (o que daria um 4º nível de roteamento). Confirmar na documentação antes de ampliar o roteamento.
