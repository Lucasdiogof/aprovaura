# AprovAura — guia do projeto

App Flutter (Android, iOS, web) de estudo: ENEM, Vestibulares, Concursos e ENADE; 120 disciplinas vindas do servidor (Supabase). Responder em português. Plano completo dos agentes: `docs/AGENTES_POR_FUNCIONALIDADE.md`.

## Roteamento: pasta → agente
Antes de mexer numa pasta, delegue (ou siga as regras) do agente dono. Cada agente fica em `.claude/agents/`.

| Pasta | Agente |
|---|---|
| `lib/core/`, `lib/shared/`, `lib/app.dart`, `lib/main.dart` | `aura-nucleo` |
| `lib/features/auth/`, `profile/`, `onboarding/`, `intro/`, `legal/`, `partners/` | `aura-conta` |
| `lib/features/access/`, `paywall/`, `payments/`; `supabase/functions/payments-*`, `mp-*`, `admin-provision-partner` | `aura-acesso-pagamentos` (somente leitura) |
| `lib/features/questions/`, `practice/`, `mock_exam/`, `map_quiz/`, `error_review/`, `favorites/`, `subjects/`, `catalog/`, `content_category/`, `progress/`, `atualidades/`, `home/` | `aura-estudo` |
| `lib/features/learning/`, `flashcards/` | `aura-aprendizagem` |
| `lib/features/essay/`, `supabase/functions/evaluate-essay/` | `aura-redacao` |
| `lib/features/aurudo_*/`, `streak/`, `xp/`, `lib/main_aurudo_*.dart`, `tool/aurudo2/` | `aura-aurudo` |
| `lib/features/portal/` | `aura-portal` |
| `android/`, `ios/`, `web/`, `worker/`, `scripts/`, `.github/workflows/`, `tool/release/`, `docs/release/` | `aura-release-web` |
| `supabase/migrations/`, `supabase/rollbacks/`, `supabase/tests/`, `tool/db/` | agente global `supabase-postgres-engineer` |
| `tool/content/`, `docs/content/` | `aura-conteudo` + validadores independentes |

Conteúdo: todo pedido traz `disciplina` (código do catálogo, ver `tool/content/curriculum/disciplinas.json`), `categoria` (`enem|vestibular|concurso|enade`) e `tarefa`. Regras por categoria em `docs/content/categorias/`. Contexto vivo: `python tool/content/agents/ctx.py <disciplina> --categoria <categoria>`. Quem escreve não valida: `valida-gabaritos`, `revisor-pedagogico`, `revisor-enem`, `revisor-vestibulares`, `revisor-concursos`, `revisor-enade`, `auditor-duplicidades`, `auditor-fontes-licencas`, `auditor-legislacao`; coordenação por `coordenador-pedagogico`. Os `esp-*` (um por matéria) seguem existindo; a aposentadoria depende de autorização do dono.

Mudança que cruza dois escopos: o dono do contrato (RPC, tabela) decide; o outro só consome.

## Decisões fechadas (não rediscutir)
- Acesso é só "3 dias grátis (tudo) ou pago", pela porta única `AccessCubit.gate`. Termos nunca bloqueiam ninguém.
- Portal administrativo dentro do app, sem WebView.
- Monitoramento do professor sempre ativo, sem opção.
- pt-BR é o idioma canônico; en/es são traduções.
- Identidade visual aprovada não muda sem pedido explícito.
- ENADE é categoria própria e nunca aparece em ENEM, Vestibulares ou Concursos.
- Questões têm 4 ou 5 alternativas; 5 só para app com `x-aura-options-max: 5`; `preserve_option_order` impede embaralhar.
- Correção de redação por IA está desligada (`ESSAY_AI_PROVIDER=disabled`). Pendência do dono: uso de `p_locale` na redação.

## Segurança e operação
- Sem commit, push, deploy, migration, publicação nas lojas ou GitHub Actions sem autorização do dono. Push na `main` já publica a web (Cloudflare Workers Builds).
- Segredos só pelo cofre; nunca imprimir, logar nem commitar. Sem `service_role` no cliente; sem token em URL.
- Migrations: `tool/db/apply_migration.py dry|apply` (nunca `supabase db push`), com rollback em `supabase/rollbacks/`.

## Testes e build
- Testes Flutter: `ftest.ps1` (coordenador global) com alvo direcionado, ex. `test/features/essay`; suíte completa só em segundo plano.
- Build: `gbuild.ps1` em segundo plano; AAB de release sem `--no-pub`.
- Agentes de conteúdo: `python -m unittest discover -s tool/content/agents`.
- Versão atual: 1.9.0+29; o próximo build das lojas precisa de versionCode 30 ou maior.
