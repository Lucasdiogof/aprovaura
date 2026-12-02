# 03 — Assinaturas e planos (Google Play)

> Versão 1.3.0 (versionCode 12). Fontes: `supabase/migrations/20261129000100_payment_integrations.sql` (catálogo semeado), `supabase/functions/_shared/google.ts` e `payments-google/index.ts`, `docs/release/INFO_ASSINATURAS.md`, `docs/release/PENDENCIAS_EXTERNAS.md` §4, e leitura da Google Play Developer API em 01/12/2026 (só leitura, service account do cofre, nenhum segredo impresso). O coordenador confirmou no navegador que a assinatura JÁ EXISTE no console (última atualização 25/11/2026): o trabalho é **conferir/ajustar**, não criar.

## 1. Estado real no Play Console (API, 01/12/2026)
| Item | Valor encontrado | Esperado pelo código | Ação |
|---|---|---|---|
| Produto de assinatura | `aprovaura_premium` ("Aprovaura Premium"), listagens pt-BR, en-US, es-419 | `external_product_id = aprovaura_premium` (Google) | Conferir; nome ok |
| Base plan mensal | `monthly`, ACTIVE, P1M renovação automática, **R$ 19,90 só na região BR**, carência **P7D**, resubscribe ativo, `legacyCompatible=true` | `monthly`, 1990 centavos | Preço ok. Ver §4 (carência) |
| Base plan anual | `annual`, ACTIVE, P1Y, **R$ 189,90 só na BR** (leitura da API em 01/12 após a alteração do dono; antes era R$ 190,00), carência **P14D** | `annual`, 19000 centavos em `payment_catalog` (migrations) | **DIVERGÊNCIA a decidir**: ver `docs/release/PENDENCIAS_DO_DONO.md` (preço definitivo Google/Web informado: R$ 190,00) |
| Ofertas (offers) | Nenhuma nos dois base plans | Sem oferta de teste da loja (decisão: teste de 72 h é do servidor) | Manter sem ofertas |
| Benefícios cadastrados | 1 item por idioma ("Acesso Premium em Android, iOS e Web") | — | Substituir pelos textos do §6 [CONFIRMAR limite de itens/caracteres no console] |
| Imposto/EEE | `WITHDRAWAL_RIGHT_SERVICE` | — | Irrelevante para BR; [CONFIRMAR] se distribuir fora do Brasil |
| Disponibilidade | só região BR (`regionalConfigs` = 1) | Mercado inicial: Brasil | Se o app for distribuído fora do BR, quem estiver fora não terá oferta: decidir [CONFIRMAR] |
| `payment_catalog.verified` | não verificado por mim | `verified=true` só após conferência | Após §5 passo 6, o agente marca `verified=true` |

## 2. IDs reais usados no código
- Produto: `aprovaura_premium`. Base plans: `monthly` e `annual`. Package: `com.lucasdiogof.aprovaura` (`GOOGLE_PACKAGE_NAME`).
- (Apple, só para referência: `aprovaura_premium_monthly`, `aprovaura_premium_annual`; fora do escopo deste pacote.)
- Catálogo no banco (`payment_catalog`): mensal 1990, anual 18990 (BRL, centavos), períodos de 30 e 365 dias para Pix na web.
- O app lê preço e produtos do servidor/loja; o preço exibido é o da loja.

## 3. Planos e preço (sugestão = o que já está no console e no código)
| Plano | Base plan | Preço BR | Renovação |
|---|---|---|---|
| Mensal | `monthly` | R$ 19,90 | Automática, mensal |
| Anual | `annual` | R$ 189,90 (≈ 20% menos que 12 × 19,90 = 238,80) | Automática, anual |
Preço e plano anual mostrados também como total (R$ 189,90/ano) no paywall. Preços em outras regiões: não definidos (ver §1).

## 4. Teste, ofertas, carência, retenção
- **Teste de 72 h**: do próprio servidor (`maybe_grant_trial`, `commercial_config.trial_hours = 72`), a partir da confirmação do e-mail, sem cobrança. **Não criar oferta de teste no Play** e **não usar nome "Free Trial"** em SKU/oferta. Usuários criados antes do `launch_marker` não recebem teste.
- **Período de carência (grace period)**: o servidor trata `SUBSCRIPTION_STATE_IN_GRACE_PERIOD` como acesso ativo (`grace`); `ON_HOLD` e `PAUSED` viram expirado. Console atual: mensal 7 dias, anual 14 dias (padrões razoáveis; mantenha). Recomendação: **desativar "pausar assinatura"** (se estiver ligado) para evitar estado `PAUSED` [CONFIRMAR no console]. Conta em espera (account hold): manter padrão do Play (até 30 dias) [CONFIRMAR].
- **Resubscribe**: ativo (ok).
- **Upgrade/downgrade (proration)**: `CHARGE_ON_NEXT_BILLING_DATE` já definido; como os dois planos estão no mesmo produto, troca mensal↔anual é suportada pelo Play [CONFIRMAR o comportamento no teste do §9 da lista de testes].

## 5. Regras de cancelamento e reembolso
- Cancelar: Play Store > Perfil > Pagamentos e assinaturas > Assinaturas. Mantém acesso até o fim do período pago; sem reembolso proporcional automático.
- Reembolso/chargeback: tratado pelo Google; chega por **voided purchase** (RTDN) e o servidor revoga só a fonte Google (`applyGoogleVoided`).
- Restaurar compras: botão em paywall e Minha assinatura.
- Conta única: se houver assinatura vigente em outro provedor, o app não oferece segunda.
- Exclusão de conta não cancela assinatura do Play (texto presente em Termos/Política/app).
- Arrependimento (CDC art. 49) em compras via Google: política da loja [INCERTO].

## 6. Textos de benefícios do produto (copiar)
Fonte: lista do paywall do app (`paywall_page.dart`). Se o console limitar caracteres por item, usar as versões curtas [CONFIRMAR limite].
**pt-BR**
- Banco completo de questões e simulados
- Redação com correção por IA (sem limite diário)
- Revisão dos seus erros e favoritos
- Estatísticas, metas diárias e sequência
- Uma conta no Android, iOS e Web
**en-US**
- Full question bank and mock exams
- AI essay feedback (no daily limit)
- Review of your mistakes and favorites
- Stats, daily goals and study streak
- One account on Android, iOS and Web
**es-419**
- Banco completo de preguntas y simulacros
- Corrección de redacción por IA (sin límite diario)
- Repaso de tus errores y favoritos
- Estadísticas, metas diarias y racha
- Una cuenta en Android, iOS y Web
Descrição do produto (≤80): pt "Acesso completo ao AprovAura, com renovação automática." (56) · en "Full access to AprovAura, with automatic renewal." (50) · es "Acceso completo a AprovAura, con renovación automática." (56).

## 7. RTDN / Pub/Sub / service account (não existem ainda; ver PENDENCIAS_EXTERNAS §4)
1. Google Cloud (projeto do app): ativar **Google Play Android Developer API** e **Cloud Pub/Sub API**.
2. Pub/Sub: criar **tópico** (ex.: `aprovaura-play-rtdn`); conceder `publish` a `google-play-developer-notifications@system.gserviceaccount.com`.
3. Criar **assinatura push** com autenticação OIDC (conta de serviço própria, `GOOGLE_PUBSUB_SA_EMAIL`) apontando para `https://<ref>.supabase.co/functions/v1/payments-google`; audience = `GOOGLE_PUBSUB_AUDIENCE` (mesma string configurada no secret).
4. Play Console > Monetizar > **Configuração de monetização** > Notificações em tempo real: informar o tópico, tipo "assinaturas e produtos únicos" (inclui voided purchases), **Enviar notificação de teste** (resposta `ignored: type` é esperada).
5. **Service account** (a do cofre `googleplay.aprovaura.production.*` já consulta a API de publicação; ela precisa também de permissões financeiras: ver pedidos/assinaturas e gerenciar pedidos/assinaturas) em Play Console > Usuários e permissões; conferido por mim: a API de edições/assinaturas responde 200 com ela. Para a Edge Function: secret `GOOGLE_SA_JSON` (conteúdo; nunca impresso) e `GOOGLE_PACKAGE_NAME`. [CONFIRMAR se a SA do cofre é a mesma que será usada na função e se tem escopo financeiro.]
6. Todo estado é relido em `purchases.subscriptionsv2`; a mensagem só avisa. Ack da compra feito pela função (`acknowledge`) depois de gravar; compra não confirmada em 3 dias é reembolsada pelo Google, por isso a função **deve estar publicada antes** de abrir a venda.
7. Conciliação periódica `payments-reconcile` (cron 6–12 h) cobre RTDN perdida.

## 8. License testers e testes
- Play Console > Configurações > **Testes de licença**: adicionar e-mails Google do dono/testadores; resposta de licença "RESPOND_NORMALLY".
- Os mesmos e-mails na faixa de teste interno (ou opt-in) para comprar. Compras de teste vêm com `testPurchase` e o servidor grava ref `sandbox:` (sem receita/comissão).
- Casos: compra mensal, compra anual, cancelar, renovação acelerada (teste renova a cada ~5 min), carência (cartão de teste que falha), restaurar compras em outro aparelho, reembolso (voided), conta já com assinatura em outro provedor.
- Cartões de teste do Play: usar as opções "Cartão de teste, sempre aprova/recusa" mostradas no diálogo de compra [CONFIRMAR rótulos].
