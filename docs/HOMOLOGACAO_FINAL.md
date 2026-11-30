# Homologação final (técnica) — AprovaAura, 30/11/2026

Versão do app: `1.2.0+11` (pubspec). Nada foi gravado em produção; nenhum AAB/IPA foi gerado; nenhuma cobrança feita. Legenda: [x] verificado nesta rodada, [ ] pendente nosso, [DONO] depende do dono (dispositivo, conta ou decisão).

## 1. Resultado das suítes automáticas

| Suíte | Comando | Resultado |
|---|---|---|
| Flutter (unit/widget/golden) | `flutter test` | 1.225 passaram, 0 falhas |
| Análise estática | `dart analyze` | 0 erros, 0 warnings; 41 infos (`curly_braces_in_flow_control_structures` em `portal/` e 2 testes, só estilo) |
| Edge Functions (Deno) | `deno test --allow-all supabase/functions` | 69/69 |
| SQL local (migrations `…` até `20261223`, cadeia completa) | `PGTEST_CONTAINER=pgtest_hom python supabase/tests/local/run_all_tests.py` | 10 arquivos, 0 falhas (cat. RPCs 20, cat. user features 33, subject activity 8, social login 43, social signup 22, partner payout 35, quarentena 10, quality flags 9, validity 33, study sharing 46) |
| SQL comercial (Docker `aura-hom`, `empty_db_check.sh`) | `tool/db/sql_tests.py` / `partner_program_tests.py` / `email_activation_tests.py` / `google_reconcile_tests.py` / `concurrency_tests.py` | 84 / 95 / 13 / 23 / 22, todos 0 falhas |
| Pipeline de conteúdo | `python -m unittest discover -p "test*.py"` em `tool/content/{pipeline,agents,api,fontes,geradores,importadores,revisao_agentes}` | 86 / 8 / 37 / 5 / 3 / 2 / 12, 0 falhas |
| Produção, somente leitura | `tool/qa/edge_smoke.py`, `tool/db/rest_negative_tests.py` (chave publicável) | 19/19 e 35/35 |

Não há testes unitários em `tool/content/qualidade` nem `integracao` (são scripts); a cobertura dos detectores está em `pipeline/test_qualidade_conteudo.py`.

### Correções feitas nesta rodada
- `tool/content/agents/auditoria_agentes.py`: o parser procurava `enum Subject {`; o enum agora é `enum Subject implements SubjectLike {`. Regex aceita `implements`. O limite de tamanho por agente subiu de 6.500 para 7.500 bytes (protocolo R1/R2/R3 em 79aa48f levou os `esp-*.md` a ~6,9–7,4 KB; o limite continua barrando crescimento).
- `supabase/tests/local/run_migrations.py`: container configurável (`PGTEST_CONTAINER` ou `AURA_PG_CONTAINER`, padrão `pgtest`).
- `supabase/tests/local/run_all_tests.py` (novo): os testes SQL reusam IDs fixos e não se limpam. Ordem documentada: banco novo por grupo; grupo 1 encadeado `test_category_rpcs -> test_category_user_features -> test_subject_activity`; grupo 2 `test_social_login -> test_social_signup` (usa `t_assert` criado no login); os demais, cada um em banco novo. O erro `get_quick_practice_questions(integer) is not unique` não ocorre mais (migration 20261218 aplicada).
- `tool/db/empty_db_check.sh`: nome do container via `EMPTY_DB_NAME`; lista de tabelas-base completada (faltavam i18n, dossiês, username, profile_stats), sem a qual a migration 20261214 falhava.
- `tool/db/concurrency_tests.py`: porta via `DBPORT` (antes fixa em 55432, colidia com outro container).
- `tool/db/email_activation_tests.py`: o caso "legado digita o código" simula o GoTrue real (envia `confirmation_sent_at` antes de confirmar), conforme a migration 20261211 §0; 12/13 virou 13/13. A regra de produção não mudou.

## 2. Web
- [x] `bash scripts/build-web.sh` (release) concluído; `check-bundle-secrets.sh` OK (sem chave privilegiada no bundle).
- [x] Rotas no `app_router.dart` (login, cadastro, confirmar-email, conectar, completar-cadastro, aceite-legal, onboarding, home, assinatura, partners/*); `/login-callback` redireciona para `/login`.
- [ ] Smoke pós-deploy: `bash scripts/smoke-test.sh <url> /praticar` (raiz, manifest, rota profunda, headers de `web/_headers`).
- [ ] Tema claro/escuro e breakpoints 320/390/768/1024/1440: `tool/qa/run_matrix.py` / `batch.sh` (matriz anterior em `docs/qa/RESULTADOS.md`); revalidar após a identidade visual das 82 matérias (8bec681).
- [ ] Rota profunda recarregada (F5) em `/praticar`, `/home` e `/partners` sem 404.
- [ ] OAuth Google na Web: fluxo `signInWithOAuth` com `redirectTo`; PKCE é o padrão do supabase_flutter. Conferir que a URL do Worker e `aprovaura.lucksrei.com` (quando o DNS for liberado) constam em Auth > Redirect URLs. [DONO: DNS e Redirect URLs do domínio final]
- [ ] Recuperação de senha por código de 6 dígitos (sem link, sem `redirectTo`): sem mudança; precisa de caixa de e-mail de QA. [DONO: conta de QA]
- [DONO] Login real com Google na Web em navegador do dono (digitar credenciais fica com o dono).

## 3. Android
- [x] `flutter build apk --debug` OK.
- [x] `flutter build apk --release` OK (73,1 MB, assinado com o keystore de `android/key.properties`, lido pelo Gradle sem imprimir segredo; a build barra release sem keystore). `applicationId`/`namespace` `com.lucasdiogof.aprovaura`.
- [x] Versão: `1.2.0+11` (versionName/versionCode vêm do pubspec). Conferir se `+11` ainda não foi usado no Play Console antes do envio. [DONO]
- NÃO gerado: AAB (regra do projeto; só sob pedido).
- [DONO] Teste em dispositivo físico: login Google nativo (Credential Manager exige client ID Web e SHA-1 da chave de assinatura cadastrada no Google Cloud), compra de teste com 2ª conta, push/offline, tema escuro, teclado/segurança.
- [ ] Emulador: instalar o `app-release.apk`, abrir, login por e-mail e navegação básica (fluxo registrado em `docs/qa/GOOGLE_PLAY_HOMOLOGACAO.md`).
- [DONO] Play Console: Data Safety, classificação, screenshots, base plans, autorização de envio.

## 4. iOS (sem Mac)
- [x] Revisão estática: bundle `com.lucasdiogof.aprovaura`; entitlement Sign in with Apple presente; `PrivacyInfo.xcprivacy` presente; Info.plist com esquemas de URL.
- [x] Lógica de login Apple (nonce + `signInWithIdToken`), eventos Apple e `apple-token-store`: coberta por Deno (apple_signin_test, apple_events_test) e SQL (test_social_login).
- Não dá para validar sem Mac: compilação do Runner, assinatura/provisioning, StoreKit real, Sign in with Apple em dispositivo, TestFlight. Não foi gerado IPA.
- [DONO] Mac/CI com Xcode: `flutter build ios --release` (sem enviar), perfil de provisioning com o entitlement Apple, nova versão com assinaturas em revisão, backup do `.p8`, Private Email Relay configurado (docs/AUTH_SOCIAL_HOMOLOGACAO.md §6), conta de revisão e App Privacy.

## 5. Backend e conteúdo
- [x] Migrations até 20261223 aplicam em Postgres 17 limpo (cadeia completa) e a 20261224 (quarentena, de outro agente) tem teste próprio (`test_quarentena.sql`, 10 ok).
- [ ] Nunca reaplicar os `.sql` de conteúdo em massa (regra do projeto); conferir em produção só por leitura.
- [ ] `tool/qa/e2e_parceria.py` e `rest_auth_tests.py` exigem a pilha local `aura-qa` com portas publicadas e Supabase CLI; não executados (ver docs/PRONTIDAO_LANCAMENTO.md).
- [DONO] Decisão de ativação comercial, endereço do controlador, contas/produtos nas lojas (docs/qa/PENDENCIAS_DO_DONO.md).

## 6. Riscos
1. `run_migrations.py` foi editado em paralelo por outro agente (variável `AURA_PG_CONTAINER`); unifiquei as duas, mas confira se não há uma terceira versão.
2. O limite de tamanho dos agentes foi relaxado (6.500 -> 7.500 bytes) por conteúdo legítimo novo; se o objetivo é economia de tokens, vale enxugar o protocolo nos `esp-*.md` e voltar o limite.
3. Web/Android/iOS reais (login social, compras, dispositivos) seguem sem homologação humana; sem isso o veredito comercial continua NO-GO (docs/PRONTIDAO_LANCAMENTO.md).
