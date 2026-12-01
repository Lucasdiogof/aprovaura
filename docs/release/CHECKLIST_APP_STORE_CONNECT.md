# Checklist — App Store Connect (AprovaAura 1.3.0, build 12)

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA 3/dia, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

> Data-base: 30/11/2026. Rascunho de preenchimento; **nada foi enviado**. Marcadores: **[DONO]**, **[VERIFICAR]**, **Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil**. Sem senhas neste arquivo (credenciais da conta demo vão no campo seguro "Sign-in required" do App Review Information). Textos: TEXTOS_DAS_LOJAS.md. Dados: INFORMACOES_PRIVACIDADE.md. Revisor: INSTRUCOES_REVISORES.md. Telas do console mudam; confirmar ao preencher.
> Fatos: Bundle ID `com.lucasdiogof.aprovaura`; Services ID de login web/Android `com.lucasdiogof.aprovaura.signin`; App Store ID `6817047910` (URL `apps.apple.com/br/app/aprovaura/id6817047910` no código); `CFBundleDisplayName` "Aprovaura"; versão `1.3.0` build `12` (pubspec 1.3.0+12; versão/build atual na App Store NÃO confirmados, sem chave do App Store Connect no cofre; se o build for recusado, aumentar o `+N`); iOS deployment target 15.0; dispositivos iPhone e iPad (`TARGETED_DEVICE_FAMILY 1,2`); SDK/Xcode exigido pela Apple (Xcode 26/iOS 26 SDK desde 28/04/2026 segundo FATOS_ETAPA09) [VERIFICAR a máquina de build]. IPA não gerado nesta tarefa.

## 0. Estratégia comercial da 1.3.0 (decidida em 30/11/2026)
- A 1.3.0 vai **gratuita** e **sem assinaturas anexadas** (`enforcement_enabled=false`; provedor `apple` de produção `enabled=false`). Nenhum paywall nem botão de compra aparece.
- A documentação da Apple exige que a **primeira** assinatura auto-renovável seja enviada **junto com uma nova versão do app**. Logo, ligar a cobrança no iOS **não** é possível depois sem nova submissão: será preciso enviar uma versão seguinte (ex.: **1.3.1**, mesmo código, novo build) com o grupo e os produtos `aprovaura_premium_monthly`/`aprovaura_premium_annual` anexados, conta de revisão com acesso ao paywall e Paid Apps Agreement assinado (§6).
- Usar build que envia `x-aura-client` (código a partir do commit `98079ca`).

## 1. Conta e acordos [DONO]
- [ ] Apple Developer ativo. **Paid Apps Agreement**, dados bancários e fiscais: não são necessários para a 1.3.0 gratuita; são **obrigatórios** antes de enviar a versão com assinaturas (1.3.1).
- [ ] **Small Business Program** (comissão reduzida): solicitar/confirmar inscrição antes da 1ª venda [DONO].
- [ ] Backup do arquivo `.p8` (chave de Sign in with Apple) e anotar a data de geração do **client secret JWT** do provedor Apple no Supabase (expira em ≤180 dias; renovar com `apple-client-secret.ps1`, senão login Apple em Android/Web quebra).

## 2. Informações do app
- [ ] Nome: AprovaAura (≤30). Subtítulo (≤30), texto promocional (≤170), descrição (≤4000), palavras-chave (≤100 bytes), novidades: TEXTOS_DAS_LOJAS.md (pt-BR principal; en-US e es como localizações).
- [ ] Categoria primária: **Educação**; secundária opcional [VERIFICAR].
- [ ] URLs: Suporte https://lucksrei.com/projects/aura/support/ · Marketing https://lucksrei.com/projects/aura/ · **Privacidade (obrigatória) https://lucksrei.com/projects/aura/privacy/**. Termos/EULA: ver §9.
- [ ] Direitos autorais: © 2026 Lucas Diogo Franca (Lucksrei) [VERIFICAR texto].
- [ ] Endereço do desenvolvedor no cadastro: Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil [VERIFICAR obrigatoriedade; a Apple exibe endereço de comerciante em alguns territórios].
- [ ] Disponibilidade: Brasil (e outros países se desejado); preços em BRL [DONO].

## 3. Classificação etária (novo questionário)
Responder com honestidade; **não usar Kids Category**.
| Pergunta | Resposta proposta |
|---|---|
| Conteúdo violento, sexual, nudez, linguagem, drogas, álcool/tabaco, medo, jogos de azar, simulação de apostas | Nenhum [VERIFICAR amostra de questões de História/Literatura/Biologia e marcar "ocasional/leve" se aplicável] |
| Acesso irrestrito à web | **Não** (abre só páginas próprias; sem navegador embutido) [VERIFICAR; as notas antigas diziam "web irrestrita → 16+", o que não procede se não há navegador] |
| Conteúdo gerado por usuário compartilhado / chat | **Não** (sem chat nem feed; rascunhos de redação são privados) |
| Compras no app | Na 1.3.0 **não há** compras anexadas nem vendáveis (o código StoreKit está no binário, inerte). Se o questionário perguntar, responder conforme a versão enviada; revisar na 1.3.1 |
| Controles parentais / verificação de idade no app | Não |
Resultado esperado: baixa (ex.: 4+ ou 9+); a sugestão antiga era 16+ por prudência (PRONTIDAO §5). **[DONO decide]**; é possível manter classificação mais alta voluntariamente [VERIFICAR opção de sobrescrever no console]. Países com regras próprias (ex.: Brasil/ClassInd via questionário) [VERIFICAR].

## 4. Privacidade do app
- [ ] URL da Política (acima) e opcional "URL de opções de privacidade do usuário": https://lucksrei.com/projects/aura/data-deletion/ [VERIFICAR campo].
- [ ] **Rastreamento: NÃO** (sem ATT, sem SDK de anúncios/atribuição, `NSPrivacyTracking=false`). Nenhuma `NSUserTrackingUsageDescription`.
- [ ] `PrivacyInfo.xcprivacy` do app já declara os tipos abaixo (todos vinculados ao usuário, sem rastreamento, finalidade "Funcionalidade do app"); a API de acesso obrigatório declarada é UserDefaults (CA92.1). **[VERIFICAR]** no **Privacy Report** do Xcode (Product › Archive › Generate Privacy Report) que os manifestos dos plugins (Google Sign-In, Supabase, secure storage, in_app_purchase, share_plus, url_launcher) não acrescentam outros tipos/APIs.

## 5. App Privacy (nutrition labels) — campo a campo
"Você ou parceiros terceiros coletam dados deste app?" → **Sim**. Para cada item: "Vinculado à identidade do usuário?" → **Sim**; "Usado para rastreamento?" → **Não**; finalidades: marcar **App Functionality** (inclui autenticar, evitar fraude); **Product Personalization** onde indicado.

| Categoria Apple › Tipo | Coleta? | Vinculado | Rastreio | Finalidades | Origem no app |
|---|---|---|---|---|---|
| Contact Info › **Email Address** | Sim | Sim | Não | App Functionality | Conta, login, recuperação, e-mails de segurança |
| Contact Info › **Name** | Sim | Sim | Não | App Functionality, Product Personalization | Nome do cadastro / provedor |
| Identifiers › **User ID** | Sim | Sim | Não | App Functionality | Id da conta; id do provedor (Google/Apple); hash antifraude do teste |
| Purchases › **Purchase History** | Sim (recomendado manter: o `PrivacyInfo.xcprivacy` do binário já declara; a mesma conta pode ter compra feita no Android/Web) | Sim | Não | App Functionality | Plano/transações (nada vendável no iOS 1.3.0) |
| User Content › **Other User Content** | Sim | Sim | Não | App Functionality | Redações e rascunhos (ficam no servidor; correção por IA desligada, nada vai a terceiros); respostas |
| Usage Data › **Product Interaction** | Sim | Sim | Não | App Functionality, Product Personalization | Progresso, acertos, favoritos, simulados, sequência |
| Diagnostics › **Other Diagnostic Data** | Sim (coerente com o `PrivacyInfo.xcprivacy` do binário) | Sim | Não | App Functionality | `user_activity`: último acesso e plataforma, gravado por `touch_activity` (no máximo a cada 10 min). Não há crash log nem métrica de desempenho |
| Other Data › **Other Data Types** | Sim | Sim | Não | App Functionality | Objetivo/ano do exame, vínculo com professor, consentimentos e aceites |
**Não coletado:** Health & Fitness, Financial Info (cartão/banco), Location, Sensitive Info, Contacts, Browsing History, Search History, Identifiers › Device ID, Usage Data › Advertising Data, Diagnostics › Crash/Performance Data (não há SDK de crash/analytics no `pubspec.yaml`; conferido em 30/11), Photos/Videos, Audio, Customer Support (a menos que o suporte por e-mail seja contado; opcional).
- Dados enviados a provedores (Supabase etc.) como **processadores** não geram "compartilhamento" próprio; não declarar terceiros para publicidade.
- Correção de redação por IA: **desligada** na 1.3.0 (provedores `enabled=false`; nenhum texto sai do servidor). Ao ligar: o texto da redação passa a ir a provedores de IA (Groq/Cloudflare Workers AI); revisar User Content (terceiros), a Política e as notas de revisão.

## 6. Assinaturas — NÃO anexar na 1.3.0; anexar na versão seguinte (ex.: 1.3.1) que ativar a cobrança
Os produtos podem ser criados e deixados em "Ready to Submit" antes, mas a primeira assinatura só vai à revisão junto com uma versão do app. Checklist dessa versão:
- [ ] **Grupo** "AprovaAura Premium" (nome de referência); localização do grupo e imagem/captura de revisão [DONO].
- [ ] Produtos (IDs **idênticos** aos do catálogo do servidor):
  - `aprovaura_premium_monthly`: 1 mês, **R$ 19,90**. Nome "AprovaAura Premium Mensal" (≤30); descrição ≤45 [ver docs/store-listings/apple/*.md].
  - `aprovaura_premium_annual`: 1 ano, **R$ 189,90** (a App Store não tem ponto de R$ 190,00; decisão aceita em 25/11). Web/Google: R$ 190,00 definitivo informado (Google lido em 01/12: R$ 189,90; ver PENDENCIAS_DO_DONO.md). O app sempre exibe o preço da loja.
  - **Sem oferta introdutória/teste gratuito da Apple**: o teste de 72 h é do app (servidor, após confirmar e-mail, sem cartão, sem cobrança).
- [ ] Captura de tela de revisão do paywall em cada produto (diretriz 3.1.2): precisa mostrar preços e termos; **não existe no acervo** [PENDENTE].
- [ ] A **primeira assinatura vai junto com uma nova versão do app** (1.3.1 ou seguinte; selecionar grupo/produtos na versão enviada). A 1.3.0 vai sem eles.
- [ ] Conta de revisão da 1.3.1 com acesso ao paywall (cortesia ou sandbox) e, no servidor, a ativação coordenada (PLANO_ATIVACAO_COMERCIAL).
- [ ] Texto obrigatório no paywall e na descrição: valor, duração, renovação automática, como cancelar (Ajustes › seu nome › Assinaturas), links de Termos e Privacidade, botão **Restaurar compras** (V: paywall e Minha assinatura).
- [ ] Sandbox: criar testadores sandbox [DONO]; ver INSTRUCOES_REVISORES §5. Notificações do servidor V2: URL da função `payments-apple` configurada no App Store Connect [VERIFICAR; função no ar, não exercida com Apple real em produção].
- [ ] Preços de outros territórios: revisar equalização automática ou limitar a Brasil.
- [ ] Declarar impostos/Small Business conforme §1.

## 7. Sign in with Apple
- [ ] Como o app oferece **Google**, a Apple exige uma opção equivalente: **Sign in with Apple está implementado** (capability em `Runner.entitlements`, `sign_in_with_apple`). 
- [ ] Config. no servidor: provedor Apple ativo no Supabase; Client IDs `com.lucasdiogof.aprovaura.signin` e `com.lucasdiogof.aprovaura`; segredos das funções `apple-token-store` e `delete-account` presentes (PRONTIDAO §6). **Nunca testado com Apple real**: executar o roteiro de PRONTIDAO §6 antes de enviar [DONO].
- [ ] Private Email Relay: cadastrado pelo dono (e-mails de confirmação/recuperação precisam sair de remetente registrado) [VERIFICAR entrega].
- [ ] Exclusão de conta com revogação do token Apple (diretriz 5.1.1(v)): in-app **Perfil → Excluir minha conta**; função no ar, não exercida com Apple real [DONO testa].
- [ ] Dados mínimos: o app não exige dados além do necessário (nome/usuário pedidos no "Complete seu cadastro").

## 8. App Review Information
- [ ] **Conta demo**: e-mail e senha no campo seguro; conta **sem admin**, e-mail confirmado, sem vínculo de parceiro, ativa durante a revisão [DONO cria]. Em texto de notas: "credenciais enviadas no campo seguro".
- [ ] Contato de revisão (nome, telefone, e-mail) [DONO].
- [ ] Notas de revisão: usar INSTRUCOES_REVISORES.md §6 (versão colável em inglês).
- [ ] Anexos: nenhum necessário na 1.3.0 (sem compras). Na 1.3.1: captura de revisão do paywall por produto e, se útil, vídeo da compra sandbox.

## 9. Termos de Uso / EULA
- [ ] Hoje a URL de Termos responde **404** e os Termos não estão em `legal_documents`. Até publicar: usar o **EULA padrão da Apple (Licensed Application EULA)** e linkar apenas a Política. Depois de publicar (`python tool/legal/publish_site.py --address "<endereço>" --push` + `publish_legal_version`), decidir EULA próprio ou padrão [DONO] e acrescentar o link na descrição.

## 10. Exportação de criptografia (Export Compliance)
- `Info.plist` tem `ITSAppUsesNonExemptEncryption = false`: só criptografia padrão do sistema/HTTPS (TLS), Keychain e hash SHA-256 de verificação, tudo isento. Na pergunta do App Store Connect: "usa criptografia?" → **Sim, apenas isenta (padrão/HTTPS)**; sem documentação adicional [VERIFICAR com o texto atual do formulário; França e outros territórios podem exigir confirmação, normalmente cobertos pela isenção].
- A cifra AES do token Apple é **no servidor** (Edge Function), não no binário.

## 11. Screenshots (resumo; detalhes em ROTEIRO_SCREENSHOTS.md)
- iPhone **6,9"**: 1320×2868 (ou 1290×2796 / 1260×2736), 1–10 por idioma — obrigatório. 6,5" opcional se 6,9" existir.
- iPad **13"**: 2064×2752 (ou 2048×2732), 1–10 — obrigatório porque o app roda em iPad.
- JPEG/PNG sem alfa. Idiomas: pt-BR, en-US, es. Mostrar a nova identidade; **sem telas de correção por IA**.

## 12. TestFlight
- [ ] Upload do build (Xcode/Transporter) → processamento → conformidade de exportação.
- [ ] **Teste interno** (até 100 membros do time) sem revisão; **teste externo** exige App Review beta (descrição do beta, e-mail, conta demo).
- [ ] Testar em aparelho real: login e-mail, Google (fluxo OAuth no navegador, retorno `com.lucasdiogof.aprovaura://login-callback`), Apple, recuperação, exclusão (inclui revogação), idioma/tema, iPad.
- [ ] Compra em sandbox (apenas com a ativação/entrada de teste; ver INSTRUCOES_REVISORES §4–5).
- [ ] Incrementar build a cada upload (1.3.0 = build 12; 1.3.1 precisará de build maior).

## 13. Envio para revisão
- [ ] Versão 1.3.0: associar build 12, "O que há de novo" (NOTAS_DA_VERSAO.md), App Privacy publicado, classificação etária, URLs, conta demo (`[SENHA FORNECIDA PELO DONO NO CONSOLE]` só no campo seguro), notas. **Sem** assinaturas anexadas.
- [ ] Liberação: manual ou automática após aprovação [DONO]; avaliar liberação em fases.
- [ ] Coordenar com a ativação comercial (`enforcement_enabled`, Termos publicados, versões aprovadas nas duas lojas); **não ligar a cobrança antes** (PLANO_ATIVACAO_COMERCIAL.md).

## 14. Lacunas desta revisão
- Capturas na nova identidade e do paywall não existem; acervo de 08/10 mostra correção por IA, **não reutilizar**.
- Paywall: fora da 1.3.0 por decisão; só volta na versão com assinaturas (INSTRUCOES_REVISORES §4).
- Termos 404; endereço pendente; classificação etária e menores dependem do dono/advogado.
- Login Apple/Google não homologados com contas reais; `PrivacyInfo`/Privacy Report a conferir no binário final.
