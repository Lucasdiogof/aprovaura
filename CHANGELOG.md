# Changelog

All notable changes to this project are documented in this file.

## [Unreleased]

## [1.9.0+29] - 2026-12-27 (Android em produção na Google Play; iOS enviado pelo responsável)

### Added
- ENADE como categoria própria: aba e filtros próprios, questões de 4 e 5 alternativas, sem aparecer em ENEM, Vestibulares ou Concursos.
- 120 disciplinas dinâmicas vindas do servidor (`catalog_subjects`/`list_catalog_subjects`), com nomes em português, inglês e espanhol; 28 disciplinas novas e 197 tópicos novos.
- Questões marcadas com ordem fixa (`preserve_option_order`) não são embaralhadas na prática nem no simulado.

### Changed
- Explicações das questões existentes reescritas para não depender da letra ou da posição das alternativas (o app embaralha), aplicadas no banco.
- Banco de questões ampliado para 58.517 servíveis (inclui 42 questões do pacote Web F15); questões de 5 alternativas só chegam a apps que enviam `x-aura-options-max: 5`.

### Database (aplicado em produção em 27/12/2026, antes do app)
- `20270120000100_f14_enade_preserve_option_order`, `20270120000200_f14_catalog_subjects`, `20270120000300_f14_catalog_nodes`, `20270120000400_f14_protect_catalog_nodes` (rollbacks em `supabase/rollbacks`).

## [1.5.1+18] - 2026-12-09

### Changed (question screen)
- More compact question screen: smaller title, prompt, options and explanation fonts; tighter option cards with the text starting beside the letter; no check/cross icon on options during practice (colour only; mock exam and review keep it); report/favourite icons closer together and further right; less space around the progress block; back arrow further left. Version bump only (no database change).

## [1.5.0+17] - 2026-12-09

### Changed (Praticar: matérias em seções, performance)
- Practice lists subjects in sections by area (the same classification as the filters). Filter chips are pinned at the top and scroll to their section; scrolling by hand highlights the section in view, which reuses the profile level-card glow (it rests while scrolling). The screen always opens on "Todas"; the last used filter comes right after it.
- Subject catalog kept in memory per account (2 min / 10 min TTL, shared in-flight requests): reopening Practice makes no request. Question-deck cache capped at 40 decks and 3,000,000 characters, which also trims decks saved by earlier versions on the next write. Catalog refresh asks only for progress. Hidden shell tabs no longer run animations.
- Admin overview: fixed overflows on narrow windows and large text; the page scrolls by itself under a bounded height.
- Home: when the daily-goal count fails (offline, server error) the goal card is hidden instead of showing "0 answered today"; it comes back on the next successful refresh. Hotfix: a Home refresh during a running load now fetches fresh numbers.
- Database: `catalog_node_progress_by_category` rewritten set-based (migration `20270109000100`, rollback in `supabase/rollbacks`): subject/topic progress no longer times out for ENEM, Vestibulares and Concursos (8-10 s error -> ~0.15 s). Same rule, signature, permissions and RLS; verified equivalent on 38 comparisons. Premium access unchanged.
- Performance harnesses under `integration_test/perf` and a real-server test under `integration_test/real` (dev only) and `docs/PERFORMANCE.md`. No price, paywall or question-bank change.

### Docs
- `docs/release/HOMOLOGACAO_FINAL_2026-11-27.md` and `docs/legal/EXIGENCIAS_E_DECISOES.md`: final homologation results and organised legal requirements.
- New local-only test suites: `tool/db/partner_program_tests.py`, `google_reconcile_tests.py`, `email_activation_tests.py`; `empty_db_check.sh` stub fixed.
- `docs/release/AUDITORIA_LANCAMENTO_COMERCIAL.md`: consolidated launch audit with per-area classification and the exact list of owner-side blockers.

### Changed
- Essay score note now states the official ENEM requires an essay in Portuguese (PT/EN/ES).

### Added (essay feedback: multi-provider, inactive)
- Essay correction can use two independent free-tier AI providers (Groq primary, Cloudflare Workers AI secondary; Gemini kept, disabled) with silent automatic fallback, circuit breaker, Retry-After handling, per-provider free-allowance caps and admin RPCs to reorder or disable providers without a release. Failed corrections no longer consume the daily limit. Technically homologated with real calls and synthetic essays (ENEM 2026 Cartilha rules: total off-topic = 0, tangential caps C2/C3/C5 at 40) and admin screen (Portal → AI feedback) added; deployed but still switched off (`ESSAY_AI_PROVIDER=disabled`, providers disabled). See `docs/qa/IA_CORRECAO_MULTIPROVEDOR.md`.

### Added (Etapas 08–09: commercial preparation, inactive in production)
- Mandatory paywall flow, access gate and "My subscription" (Etapa 08).
- Versioned legal documents (effective date, languages, acceptance history, `publish_legal_version`), declared age range and safe-by-default teacher stat sharing (all ages, subject to the applicable authorizations), "Privacy and terms" screen in Profile.
- Admin reconciliation import for Google Play, Mercado Pago and Apple (aggregate check) reports: import only checks, applying is audited.
- Release docs: legal drafts, store listings, activation plan and external-pendencies inventory under `docs/`.

### Added
- Quick practice: a deck of never-answered questions, one per subject per
  round, with a bottom sheet offering another round at the end.
- Password recovery: "Esqueci minha senha" opens a bottom sheet that takes
  an email, sends a Supabase recovery link, and confirms it with the option
  to send again.
- New brand identity: the horizontal logo (symbol + wordmark) on the login
  and sign-up screens, and the monogram-on-navy app icon on Android, iOS and
  the web/PWA.
- Dark-surface version of the horizontal logo, so the wordmark stays legible
  on the dark theme.

### Changed
- Home and the Practice tab swapped contents: Home now opens with the
  streak and the three shortcuts (quick practice, review mistakes,
  favorites), and the subject grid lives under Practice.
- Home shows the full subject grid again. Filtering it by the subjects
  picked during onboarding hid most of the catalog behind a setting, and
  the grid visibly collapsed once the profile loaded.
- Launcher icons regenerated from a full-bleed navy master; the Android
  adaptive icon now uses the monogram alone as its foreground.
- Native launch screen now shows the monogram on the brand navy instead of
  the old logo on white.
- Login screen opens directly instead of showing a timed splash screen first.
- Login screen is now a single centred column: the top illustration is gone.
- Login and sign-up refined: a soft brand-gradient background, the form on
  its own card with inset fields, a supporting line under the header, and
  reworked spacing. Sign-up leads with the monogram and a page title instead
  of the full wordmark.

### Removed
- Previous logo assets (`lib/assets/logo.png`, `lib/assets/login_logo.png`).
- Login screen illustration (`lib/assets/login_illustration.png`) and its
  widget.
- Marketing tagline ("Learn. Practice. Evolve.") from the login screen.
