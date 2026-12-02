# Flags remotas e compatibilidade (versão 1.3.0+12)

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA sem limite diário, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

> Data-base: 30/11/2026 (revisado na consolidação de publicação). Objetivo: a versão 1.3.0 vai às lojas **gratuita** (modelo comercial desligado) e permite ativar o modelo depois **sem nova versão no Google Play e na Web**; no **iOS a ativação exige enviar uma versão seguinte** (ex.: 1.3.1, mesmo código, novo build) com o grupo de assinaturas e os produtos anexados, porque a Apple exige que a primeira assinatura auto-renovável seja enviada junto com uma versão do app. A correção de redação por IA pode ser ligada depois sem nova versão. Apps antigos seguem funcionando (`legacy_client_policy`, seção 4). Complementa `PLANO_ATIVACAO_COMERCIAL.md` (ordem das ações) e `PENDENCIAS_EXTERNAS.md`. Nenhum segredo aqui.

## 1. Estado atual de produção (lido em 30/11, somente leitura)

| Item | Valor |
|---|---|
| `commercial_config` | `enforcement_enabled=false`, `emergency_disable=false`, `launch_marker=null`, `legacy_grace_until=null`, `trial_hours=72`, `essay_daily_limit=3`, `offline_ttl_hours_user=168`, `offline_ttl_hours_staff=24`, `email_verification_required=false`, `default_commission_bps=5000`, `legacy_client_policy='allow'` (relido em 30/11/2026; migration `20261226000100` aplicada) |
| `min_version_android/ios/web` | todos `null` (nada orienta atualização, nada bloqueia) |
| `payment_providers_config` | `apple`/`google`/`mercadopago` em `production`: `enabled=false`. Sandbox: só `apple` `enabled=true` (vale apenas para quem está em `payment_test_users`); `google`/`mercadopago` sandbox desligados |
| `payment_catalog` (production, `active=true`, `verified=false`) | Apple `aprovaura_premium_monthly` (1990) / `aprovaura_premium_annual` (18990); Google `aprovaura_premium` com base plans `monthly` (1990) / `annual` (18990); Mercado Pago `aprovaura_premium_monthly`/`_annual` (1990/18990) |
| `essay_ai_providers` | `groq`, `cloudflare`, `google` todos `enabled=false`; Edge Function `evaluate-essay` ATIVA (v38); segredos de provedores existem no projeto |
| Funções de pagamento | `payments-apple`, `payments-google`, `mp-checkout`, `mp-webhook`, `payments-reconcile` ATIVAS |

## 2. Matriz flag -> comportamento

Legenda: "app novo" = 1.3.0+12 (envia o cabeçalho `x-aura-client` em toda chamada REST); "app antigo" = versões já publicadas, até a 1.2.0 (sem o cabeçalho, sem paywall, sem tela de e-mail, sem `/atualizar`).

| Flag / fonte | Valor | Servidor | App novo | App antigo |
|---|---|---|---|---|
| `enforcement_enabled` | `false` (hoje) | `get_my_access` -> `enforced=false, allowed=true`; `app_pre_request` retorna sem checar; nenhum trial criado | `AccessGate.open` sempre; "Minha assinatura" oculta no Perfil (só aparece com `BILLING_TEST_ENTRY`, que builds de loja nunca definem); `min_version` ignorado | Sem mudança |
| `enforcement_enabled` | `true` (+ marco fixado por `admin_set_commercial_enforcement(true)`) | Sem Premium/trial/cortesia/papel -> HTTP 402 `PT402` em tudo, exceto lista branca (`get_my_access`, `get_purchase_config`, `get_my_subscription`, `get_purchase_account_token`, legal, perfil, `admin_*`, `partner_*`...) | Paywall (`/assinatura`) com motivo (`trial_expired`, `subscription_expired`, `existing_user`); o 402 dispara refresh imediato do acesso | Depende de `legacy_client_policy`: com `'allow'` (padrão) continua com acesso (o servidor não devolve 402 a chamadas sem `x-aura-client`); com `'block'` recebe 402 em cada chamada, telas de erro genéricas, sem paywall (ver 6) |
| `legacy_client_policy` | `'allow'` (hoje, padrão) / `'block'` | Só tem efeito com o modelo ligado. Em `app_pre_request`, chamada autenticada sem Premium E sem `x-aura-client`: `'allow'` deixa passar; `'block'` devolve 402 como para o app novo. Ajuste: `admin_update_commercial_config({"legacy_client_policy":"block"})` (valores fora de allow/block são recusados) | Sempre envia o cabeçalho: nunca é afetado pela política (recebe paywall normal) | `'allow'`: acesso mantido durante a transição; `'block'`: 402 |
| `emergency_disable` | `true` | `commercial_enforced()=false` (vence `enforcement_enabled`) | Paywall some no próximo refresh (volta do segundo plano, 60 s, reconexão, 402) | Reabre |
| `launch_marker` | fixado na 1a ativação | Usuário com `created_at < marker` = existente: sem trial | Paywall "novo modelo, histórico preservado, sem teste" | - |
| `legacy_grace_until` | data futura | Existentes entram como fonte `transition` até a data | Acesso normal até a data | Acesso normal |
| `trial_hours` | 72 | Trial = confirmação do e-mail (`email_verifications`: otp/google/apple/owner_attested) + N horas, 1 por e-mail normalizado | Banner/cartão com tempo restante | Sem UI; vale no servidor |
| `min_version_*` | `null` (hoje) | Devolvido em `get_my_access` e `get_public_app_config` | `/atualizar` só quando `enforced=true` E versão < mínimo da plataforma. Com enforcement desligado NUNCA bloqueia | Não entende; a proteção real é o 402 |
| `email_verification_required` | `false` (hoje) | `true` -> contas criadas após `email_verification_since` sem prova real de e-mail recebem 403 `email_unverified` (independe de `enforcement_enabled`) | Tela de código `/confirmar-email` | NÃO tem a tela: usuário novo ficaria preso. Só ligar quando o app novo estiver disponível nas lojas |
| `payment_providers_config.enabled` (production) | `false` (hoje) | `get_purchase_config.enabled[provider]=false` | Paywall mostra "indisponível", nunca preço/botão de compra; Mercado Pago só na Web | Sem UI |
| `payment_catalog` | linhas `active` | `get_purchase_config.catalog` com `product_id`, `base_plan_id`, `reference_price_cents` | IDs de produto vêm do BACKEND (não há constantes no app). Preço exibido é o da LOJA (`ProductDetails.price`); só Mercado Pago usa `reference_price_cents` (o servidor cobra exatamente isso) | - |
| `essay_min_interval_seconds` | 20 | `start_essay_evaluation` recusa com P0009 (`too_frequent`) | Mensagem "aguarde" | Apps antigos: erro genérico. Sem limite diário (`essay_daily_limit` legado, ignorado) |
| `essay_ai_providers.enabled` + segredos + `ESSAY_AI_PROVIDER` | tudo desligado | `essay_ai_plan()` vazio -> `evaluate-essay` responde 503 `not_configured` ANTES de debitar cota | `EssayEvaluationFailure.notConfigured` -> mensagem neutra "correção automática não habilitada no momento; redação salva no histórico" (sem culpar o usuário, sem debitar cota) | Mostra erro genérico de indisponibilidade |
| Documento legal `requires_reaccept` | `false` (hoje, vigente: `privacy` 2026-09-28) | `get_legal_status` | Só mostra `/aceite-legal` quando o servidor confirma `requires_reaccept=true` e não aceito (nunca por falha de rede) | Ignora |
| Cadastro social pendente | por conta | `get_social_signup.pending` | `/completar-cadastro` (independe de enforcement) | Sem tela: 403 `signup_incomplete` para contas Google/Apple pendentes |

Ordem de decisão do app (`AccessCubit.gate`): resolving -> updateRequired (só com enforcement) -> connectionRequired (só se o modelo já foi visto ligado e não há autorização offline válida) -> signupRequired -> legalRequired -> paywall (`enforced && !allowed`) -> open.

## 3. Como ativar o modelo comercial DEPOIS

O que exige nova versão: **só o iOS**. A 1.3.0 vai à Apple SEM assinaturas anexadas; para vender no iOS é preciso enviar uma versão seguinte (ex.: 1.3.1, mesmo código, build novo) com o grupo de assinaturas e os produtos `aprovaura_premium_monthly`/`aprovaura_premium_annual` anexados, conta de revisão com acesso ao paywall e Paid Apps Agreement assinado. No Google Play os produtos podem ser criados depois, sem nova versão (a 1.3.0 já tem Play Billing). Na Web nada de loja.

Pré-condição: a versão 1.3.0 (ou posterior) aprovada E disponível na Play; no iOS, a versão com assinaturas aprovada; e as ações do dono (seção 7). Detalhe dos 20 passos: `PLANO_ATIVACAO_COMERCIAL.md`. Resumo operacional, tudo por RPC admin (portal `/partners` ou `admin_*`):

1. Produtos criados nas lojas com os MESMOS ids do catálogo (tabela acima); `payment_catalog.verified=true` só após conferência na loja.
2. Compras de teste (sandbox/license tester) fim a fim; conciliação validada.
3. `payment_providers_config` `enabled=true` por provedor em `production` (e só então). Reversível a qualquer momento.
4. (Opcional, depois do app novo estar espalhado) `admin_update_commercial_config({"email_verification_required": true})` + `apply_auth_email_config.ps1 -Activate`.
5. `admin_set_commercial_enforcement(true)`: fixa `launch_marker` e liga o gate. Opcional antes: `legacy_grace_until` para dar carência a existentes.
6. Depois de estável: `min_version_*` (só orienta apps novos; ver riscos).
7. Quando a base ativa tiver migrado para 1.3.0+ (acompanhar por plataforma em `user_activity`/lojas): `admin_update_commercial_config({"legacy_client_policy":"block"})`. Antes disso, manter `'allow'` (apps antigos sem paywall seguem abertos). Reverter: `{"legacy_client_policy":"allow"}`.
8. Rollback imediato: `admin_update_commercial_config({"emergency_disable": true})` (reabre tudo em segundos, sem deploy).

Redação por IA (independente do modelo comercial): `admin_essay_ai_set(provider, {"enabled": true})` (portal, aba IA de redação) e `ESSAY_AI_PROVIDER=multi` (ou ausente). Nada de nova versão: o app já trata `not_configured`/`provider_unavailable`/`daily_limit_reached`, e a função já está publicada. Desligar: `enabled=false` por provedor, ou `ESSAY_AI_PROVIDER=disabled` (interruptor global, antes de debitar cota).

## 4. Compatibilidade retroativa

- **RPCs com assinatura alterada** (migrations 20261214/17/18: `p_category default null`): as assinaturas antigas foram substituídas por versões com parâmetro opcional; chamadas antigas por parâmetros nomeados continuam resolvendo (testado em `test_category_rpcs.sql`: chamadas sem categoria devolvem todas as questões). Respostas só ganharam colunas/campos; o app antigo lê apenas campos que já conhecia.
- **App novo contra backend sem a migration**: `categoryRpc` repete a chamada sem `p_category` quando recebe `PGRST202`/`42883` (teste novo em `test/core/remote_flags_compat_test.dart`); `PendingSyncQueue` e o progresso têm o mesmo fallback.
- **Campos novos nas respostas**: `AccessStatus.fromJson` e `PurchaseConfig.fromJson` ignoram campos, provedores e planos desconhecidos (testado).
- **`min_version_*` e force update**: valores atuais todos `null`. Existe como flag remota, mas só tem efeito no app NOVO e só com `enforced=true` (`AccessCubit.updateRequired`); apps antigos não têm `/atualizar`. Não há "force update" independente do modelo comercial; criar um exigiria nova funcionalidade (fora do escopo). Recomendação: manter `null`.
- **Dados locais antigos** (SharedPreferences): chaves de cache `offline.v0.*`, valores corrompidos, objetivo salvo inválido, autorização de acesso e obrigações legais corrompidas -> o app novo abre sem erro (tratados como "miss"; testes em `test/core/remote_flags_compat_test.dart`; o teste de migração do candidato de release fica em `test/core/migration/`). Chaves de funcionalidades removidas (ex.: matérias em foco) ficam órfãs e inofensivas.
- **Apps antigos x modelo ligado (`legacy_client_policy`)**: migration `20261226000100_legacy_client_policy.sql` (aplicada em produção). O app 1.3.0+ envia `x-aura-client` (`lib/main.dart`, `auraClientHeader`) em toda chamada REST; o servidor só usa a ausência do cabeçalho para decidir, com o modelo ligado, se um app antigo sem Premium passa (`'allow'`, padrão) ou recebe 402 (`'block'`). Asserções em `supabase/tests/local/test_flags_commercial.sql`.
- **Cache de acesso offline**: chaves por conta (`access.v1.*`); autorização RS256 emitida pelo servidor (24 h com o modelo desligado; 168 h usuário / 24 h staff com ele ligado). 5xx ou falta de rede nunca estendem acesso vencido; sem autorização válida e com o modelo já visto ligado, exige conexão.

## 5. Traduções via backend

O app NÃO embute traduções de questões: `get_catalog_questions`, `get_quick_practice_questions`, simulados e revisão fazem `left join question_translations` por `p_locale` no servidor (migrations 20261214/17/18). Atualizar tradução no banco aparece na próxima consulta online, sem nova versão.

Cache offline (`OfflineCache`): é "rede primeiro"; toda resposta online com linhas sobrescreve a entrada (chave inclui idioma, nó, dificuldade e categoria). A cópia salva só é usada quando a falha é de conexão. Portanto não há invalidação por versão a implementar: a cópia nunca se sobrepõe a um servidor acessível. Limites conhecidos: (a) offline, o usuário vê a última versão baixada; (b) se o servidor passar a devolver lista VAZIA para um nó, a entrada antiga não é apagada e continua valendo offline até outra consulta com linhas. `OfflineCache.version` permite descartar tudo numa troca de formato. Nenhum código de `lib/` foi alterado.

## 6. Riscos

1. **Apps antigos ao ligar o modelo**: com `legacy_client_policy='allow'` (padrão, já em produção) continuam com acesso, sem 402; o custo é que quem usa versão antiga não paga até atualizar. Com `'block'` recebem 402 sem paywall (sem tela de assinatura e sem `/atualizar`): só passar para `'block'` quando a base ativa estiver majoritariamente na 1.3.0+. `legacy_grace_until` e `emergency_disable` continuam disponíveis.
1a. **Cabeçalho declarativo**: `x-aura-client` não é uma prova; quem omitir o cabeçalho de propósito (cliente modificado, chamada direta à API) cai na política `'allow'` durante a transição e passa sem Premium. Enviá-lo nunca dá acesso. O limite acaba ao passar para `'block'`.
1b. **Build sem o cabeçalho**: a cópia do AAB 1.3.0 gerada às 18:39 de 30/11 não envia `x-aura-client` (RELEASE_CANDIDATO §2); publicar uma build assim faria a 1.3.0 ser tratada como antiga.
2. **`email_verification_required`**: apps antigos não têm a tela de código; contas novas ficam presas. Ligar só com o app novo disponível.
3. **Apple**: a primeira assinatura precisa ser enviada JUNTO com uma nova versão do app (Plano, princípio 4): a 1.3.0 vai sem assinaturas, então a ativação no iOS depende de uma versão seguinte aprovada (ex.: 1.3.1); ids e preços criados na loja devem coincidir com o catálogo. `price_cents` é só referência (Apple anual 18990 no catálogo x 19000 nos demais: ajustar para o valor real da loja; a UI mostra o preço da loja).
4. **Google**: produto `aprovaura_premium` + base plans `monthly`/`annual` precisam existir com Billing >= 8; sem eles o paywall cai em "indisponível".
5. **`min_version_*`**: se preenchido com o modelo ligado, apps novos abaixo do mínimo vão para `/atualizar`; um valor errado (ex. maior que a versão publicada) bloqueia todos. Não preencher sem necessidade.
6. **Cache offline**: ver seção 5 (b).
7. Contas sociais com cadastro pendente e reaceite legal bloqueiam independentemente do modelo comercial (por design); reaceite está desligado por padrão.

## 7. O que depende de lojas / do dono

- iOS: preparar a versão seguinte (ex.: 1.3.1) com o grupo e os produtos Apple (`aprovaura_premium_monthly`, `aprovaura_premium_annual`) anexados, conta de revisão com acesso ao paywall e Paid Apps Agreement. Google: criar `aprovaura_premium` + base plans (sem nova versão), contratos/bancário/fiscal, Paid Apps, chaves de API, Pub/Sub e Notifications V2; conferir e marcar `payment_catalog.verified`.
- Compras sandbox/license tester e conta de revisão (senha só com o dono); textos de revisão descrevendo o trial de 72 h.
- Aprovação e disponibilidade das versões nas lojas ANTES de qualquer ativação.
- Decisões: carência de usuários existentes, `email_verification_required`, preço final, titularidade do Mercado Pago, quais provedores de IA de redação ligar e o orçamento diário.
- Ativação comercial e das redações é decisão do dono (nada foi ligado nem alterado em produção neste trabalho).

## 8. Testes que cobrem este documento

- SQL local (container `pgtest_flags`, migrations aplicadas em banco novo): `supabase/tests/local/test_flags_commercial.sql` (46 asserções): desligado não bloqueia nem cria trial; catálogo remoto com ids esperados; ligado -> trial de 72 h, 402, existente sem teste, compra/cancelamento/carência/expiração/restauração, `legacy_grace_until`, `emergency_disable`, `min_version` apenas informativo, e-mail obrigatório, limite de redação remoto e ativação de provedor de IA no banco. Roda também por `run_all_tests.py`.
- Flutter: `test/features/access/*` (gate, modelo desligado, versão, 5xx/offline), `test/core/router/gate_redirect_test.dart`, `test/core/billing_test_entry_default_test.dart`, `test/core/remote_flags_compat_test.dart` (formatos de resposta, catálogo, motivos de redação, migração de dados locais, fallback `PGRST202`).
- Não coberto aqui: compras reais nas lojas (Apple/Google/Pix) e e-mails reais; exigem consoles/credenciais do dono.
