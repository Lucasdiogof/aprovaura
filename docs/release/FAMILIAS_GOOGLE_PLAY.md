# Política para Famílias do Google Play x AprovaAura (todas as idades)

> **Atualização 01/12/2026 (1.3.1):** o plano das seções 5 e 6 foi em boa parte executado de outro modo: em vez de faixa (`set_my_age_band`) a 1.3.1 pede **data de nascimento neutra** e usa **autorização do responsável por e-mail** (`ADEQUACAO_MENORES_1_3_1.md`). A recomendação sobre faixas do Play passa a ser **13–15, 16–17 e 18+, sem faixas até 12 e sem 18+ exclusivo** (ver `GOOGLE_PLAY_DECLARACOES.md` §1); "todas as idades" é regra de uso, não de declaração. A produção do Play está **somente no Brasil**. Referências a "faixa etária", "13+" ou "3 dias" nas seções abaixo refletem o estado de planejamento e podem estar superadas.

> Pesquisa de 01/12/2026. Fontes oficiais lidas nesta sessão; trechos parafraseados. **Não é aconselhamento jurídico.** Nada foi alterado no Play Console, no código ou em migrations. `[NÃO CONFIRMADO]` = não encontrado em fonte oficial nesta sessão.
> Decisão do dono (definitiva): app para todas as idades, sem restringir a 13+ só para evitar requisitos, sem CAPTCHA, sem serviço pago, faixas do Play intactas até comprovar conformidade. Hoje o Play tem 13-15, 16-17 e 18+.

## Fontes oficiais
| Sigla | URL |
|---|---|
| F1 | Política para Famílias: https://support.google.com/googleplay/android-developer/answer/9893335 |
| F2 | Público-alvo e conteúdo: https://support.google.com/googleplay/android-developer/answer/9867159 |
| F3 | Famílias (resumo, mesma política): https://support.google.com/googleplay/android-developer/answer/17122218 |
| F4 | Programa de SDKs de anúncios autocertificados: https://support.google.com/googleplay/android-developer/answer/9900633 e https://support.google.com/googleplay/android-developer/answer/12918983 |
| F5 | Segurança dos dados: https://support.google.com/googleplay/android-developer/answer/10787469 |
| F6 | Política de dados de usuário das APIs do Google (seção "child-directed"): https://developers.google.com/terms/api-services-user-data-policy |
| F7 | Conteúdo gerado por IA: https://support.google.com/googleplay/android-developer/answer/14094294 |
| F8 | Play Age Signals API: https://developer.android.com/google/play/age-signals/use-age-signals-api |

## 1. Quando a Política para Famílias é acionada
- **Gatilho** (F1, F2): qualquer app cujo público-alvo declarado inclua crianças. Marcar "5 ou menos", "6-8" ou "9-12" aciona a política, mesmo sem anúncios e mesmo sendo educacional. Para público até 21 anos, o Google manda verificar se são "crianças" pela lei local (F2). O app **não** precisa participar de programa algum; "Designed for Families" foi incorporado à Política para Famílias (F3 e buscas).
- **Não existe isenção para "app educacional sem anúncios".** Só fica fora quem declara exclusivamente 13+ (e ainda assim a ficha/visual infantil pode levar o Google a reclassificar: F2 diz que a ficha com visual juvenil sem ser app infantil pode ser rejeitada).
- **Distinção que a política faz** (F1): "apenas crianças" (SDKs devem ser todos aprovados para serviços infantis; sem AAID; sem localização precisa) x "crianças e públicos mais velhos" (**público misto**). Para o misto, F1/F2 exigem **tela neutra de idade** (ex.: campo de data de nascimento de preenchimento livre, **sem** idade pré-selecionada nem dica de idade mínima); recursos/SDKs não aprovados para crianças só podem ficar **atrás** dessa tela ou sem coletar dados de crianças; dados de "idade desconhecida" recebem o tratamento de criança.
- **Enquadramento do AprovaAura:** público misto (todas as idades). Marcar só "9-12 em diante" ou "todas" não muda a classe: é misto, com a obrigação da tela neutra se houver SDK/serviço não aprovado para crianças.
- **Credibilidade da declaração** (F1/F2): marque só faixas para as quais o app foi realmente projetado; declaração inexata é causa de remoção. "5 ou menos" para um app de ENEM/concursos é a faixa mais difícil de defender (e a que mais atrai revisão manual). A decisão do dono de manter acesso a todas as idades vale para o produto; a **declaração de público-alvo** é do Play e deve descrever o público real. Ver §6.
- **"Restringir acesso de menores"** só existe com "somente 18+" (F2): descartado pela decisão do dono.

## 2. Requisitos exatos (o que a política diz) e aplicação
| Tema | Regra oficial (resumo) | Situação do app |
|---|---|---|
| Anúncios (F1, F4) | Para crianças/idade desconhecida só SDKs autocertificados; sem anúncios por interesse/remarketing. Programa de autocertificação fechado a novos SDKs (F4), então a lista é curta | Sem anúncios, sem SDK de anúncios, sem `AD_ID` (manifesto mesclado de debug: 0 ocorrências; permissões: INTERNET, BILLING, USE_BIOMETRIC/FINGERPRINT, ACCESS_NETWORK_STATE). Atendido. Reconferir no AAB de release |
| Identificadores (F1) | App só-crianças: nada de AAID/IMEI/MAC; misto: mesma regra para criança/idade desconhecida | Sem coleta; ok |
| Permissões (F1) | Sem telefone via TelephonyManager; sem localização (só-crianças) | Nenhuma; ok |
| Dados pessoais (F1, F2) | Divulgar tudo que for coletado de crianças, inclusive por SDKs/APIs, e "dados de autenticação" são citados como sensíveis; coletar com consentimento parental "quando exigido" | Data Safety já declara nome, e-mail, IDs, objetivo, compras, redações. Falta o texto/gate de menores (§5) |
| Declarações (F1) | Público-alvo, Data safety e IARC devem ser coerentes | Ver §6 |
| Data Safety (F5) | Pode adotar selo "Committed to follow the Play Families Policy". Exclusão: sem método único, mas fácil de achar (in-app ou link/e-mail); prestador que processa por conta do app não conta como "compartilhamento" | Exclusão no app + URL; Supabase/Cloudflare/Resend agem em nome do app. Só marcar o selo após §5 |
| SDKs/APIs (F1) | "Não aprovados para serviços infantis" proibidos; exemplo oficial: serviço OAuth cujos termos dizem que não é para crianças. Misto: permitido atrás da tela neutra ou sem coletar dados de criança | Aplica-se a Google Sign-In e possivelmente Apple; ver §3 |
| Login/autenticação | A política **não proíbe** login social nem OAuth; exige que o serviço seja aprovado para crianças **segundo os próprios termos dele**. F6 (termos do Google): app dirigido principalmente a crianças não deve usar Google Sign-In; app de público misto **não deve exigir** login Google, e pode oferecê-lo **como recurso opcional** | Login por e-mail/senha dá acesso a tudo: Google/Apple já são opcionais. Atende F6 hoje; a tela neutra reforça (§5) |
| Pagamentos (F1/F3) | Nenhuma regra proíbe Play Billing ou assinatura. Vedado: tática chocante/manipuladora, falta de distinção moeda virtual x dinheiro real; avisar usuários ao introduzir compras | Compra via Play Billing (conta Google do titular). Sem moeda virtual. Texto de "compra com autorização do responsável" é recomendação, não exigência |
| IA generativa (F7) | Política de IA do Play pede reporte/denúncia dentro do app para conteúdo ofensivo gerado e proibe conteúdo que facilite abuso infantil; não vi regra etária específica nem enquadramento certo de "correção de redação" (escopo oficial: chatbot, texto/imagem/voz/vídeo gerado) | Hoje denúncia só por e-mail. `[NÃO CONFIRMADO]` se a correção de nota/comentários entra no escopo; tratar como entra |
| Recursos sociais (F1) | Informar no IARC, lembretes, adultos controlam, "ação adulta" antes de menor trocar dados; sem chat anônimo/estranhos (F1/F3; a restrição a chat anônimo vigora desde 26/08/2026 segundo F3/busca) | Sem chat, feed ou conteúdo visível entre usuários; não aplicável. Acompanhamento por professor não é rede social |
| Legal (F1) | COPPA, GDPR e leis locais, inclusive nas APIs/SDKs | Ver §4 |
| Age Signals (F8) | Opcional. Devolve faixas 0-12, 13-15, 16-17, 18+ e, para o Brasil (desde 17/03/2026), declarações; uso restrito a experiências adequadas e à lei, **proibido** para publicidade, perfilamento e análise. Expansão global até fim de 2026 (reportagem, não oficial) | Não usado. Útil como sinal gratuito (`implementation 'com.google.android.play:age-signals:0.0.6'` nativo; plugin Flutter `[NÃO CONFIRMADO]`, exigiria canal nativo). Brasil só devolve DECLARED/UNKNOWN |

## 3. Matriz SDK/serviço x exigência x situação x ação
Plugins reais do `pubspec.lock`: google_sign_in 7.2.0 (android 7.2.19), sign_in_with_apple 8.2.0, in_app_purchase 3.3.1 (android 0.5.5, storekit 0.4.17), supabase_flutter 2.18.3 (gotrue 2.27.3), flutter_secure_storage 11.2.0, share_plus 13.3.1, url_launcher 6.3.3, shared_preferences. Sem Firebase, analytics, crash SDK ou anúncios (pubspec e Gradle sem ocorrências).

| Item | Exigência oficial aplicável | Situação | Ação necessária |
|---|---|---|---|
| google_sign_in (Credential Manager; Google OAuth na Web via Supabase) | F1: aprovado para crianças pelos termos do provedor; F6: misto não pode exigir, só opcional | Opcional; e-mail/senha existe. Tela neutra não existe | Tela neutra de idade; para menor de 13 (e idade desconhecida) esconder o botão Google e oferecer e-mail/senha. Texto "opcional". Gratuito, esforço M |
| sign_in_with_apple | F1 (mesma regra). Termos da Apple sobre menores de 13: `[NÃO CONFIRMADO]`. Exigência da Apple de oferecer Sign in with Apple quando há login social de terceiros (App Review 4.8): `[NÃO CONFIRMADO]` nesta sessão | Opcional; só aparece onde a loja o exige | Mesmo tratamento do Google no Android; no iOS manter conforme App Review. Esforço P junto da tela neutra |
| in_app_purchase (Play Billing) | F1/F3: sem proibição; só vedações de manipulação | Sem moeda virtual; sem oferta agressiva | Texto "menores: compre com autorização do responsável"; manter paywall sem pressão ou contagem regressiva. Esforço P (o paywall fica em `lib/features/paywall`: só descrever) |
| Apple IAP (storekit) | Fora do Play; regras da App Store para Kids Category não aplicáveis (não está na categoria) `[NÃO CONFIRMADO]` | Idem | Idem; checar quando o iOS for submetido |
| supabase_flutter / Auth / PostgREST (Supabase) | F5: prestador em nome do app não é "compartilhamento". F1: SDK deve ser aprovado para crianças pelo termo do provedor: **termos do Supabase sobre crianças `[NÃO CONFIRMADO]`** | Armazena conta, progresso, compras. Região/DPA a confirmar com o dono | Ler ToS/DPA do Supabase quanto a menores (gratuito, esforço P); registrar na política como operador (LGPD art. 39) |
| flutter_secure_storage, shared_preferences | Armazenamento local; sem transmissão | ok | Nenhuma |
| url_launcher, share_plus | Abre navegador/folha de compartilhamento do SO; sem dados de criança enviados pelo app | ok | Nenhuma (garantir que o compartilhamento não inclua dados pessoais) |
| Mercado Pago (Web, `mp-checkout`/`mp-webhook`) | Fora do escopo do Play (não está no APK Android; sem pagamento externo no app Android). Termos do Mercado Pago exigem pagador capaz `[NÃO CONFIRMADO]` | Cobrança do titular adulto | Web: exigir declaração "sou o responsável/maior de 18" antes do checkout. Esforço P |
| Provedores de IA (Groq, Cloudflare Workers AI; Gemini desligado) | F1: API/SDK tem de ser aprovada p/ crianças; F5: texto da redação é compartilhado; F7: denúncia | Habilitados no banco desde 01/12; termos de uso por idade `[NÃO CONFIRMADO]` (nos docs: Gemini exige 18+) | Desativar IA para menor de 13/idade desconhecida; para 13-17 só com autorização e após ler termos Groq/Cloudflare; botão "denunciar" no resultado. Esforço M |
| Edge Functions (`guardian-authorization`, `delete-account`, pagamentos) | Operador; minimização | Token só com hash; função de exclusão existe | Manter; ver §4 |
| Resend (e-mail ao responsável) | Operador; recebe e-mail do responsável (adulto) | ok | Registrar na política |
| Biometria (USE_BIOMETRIC) | Local; sem coleta | vem de plugin transitivo | Conferir qual plugin; sem ação se for local |

## 4. Acompanhamento por professores (implicações e lacunas)
**Fluxo real** (migrations 20261213, 20261229, 20261231000200, unificada em 20270101000100/200; `guardian_portal_page.dart`; `study_sharing_section.dart`). ATUALIZADO na 1.3.1: fluxo do responsável único (ver `ADEQUACAO_MENORES_1_3_1.md`):
- Compartilhamento desligado por padrão e revogável. Sem autorização o professor vê só pseudônimo, data do vínculo, assinatura e comissões; com autorização e elegibilidade vê nome, usuário, desempenho (coorte mínima 5 em agregados).
- Adulto: `set_my_age_band('adult')` + `authorize_adult_sharing` (autodeclaração). Menor: a Edge Function envia link ao **e-mail do responsável** (token 256 bits, só o hash no banco, validade 7 dias, 5 pedidos/24 h, e-mail do responsável diferente do aluno); o responsável abre `/responsavel?t=...`, confirma, recusa ou revoga depois, sem login. Idade desconhecida = bloqueado; quem se declarou menor não volta a adulto.

**Implicações:** compartilhar dados de criança com professor é transferência a terceiro: aparece no Data Safety como "compartilhado" (hoje só a redação consta; o compartilhamento com professor, condicionado à autorização, precisa constar também, ou ser explicado como iniciado pelo usuário/consentimento destacado, exceção prevista em F5). F1 exige consentimento parental "quando exigido" por lei (COPPA, LGPD art. 14).
**Contexto legal (não verificado nesta sessão):** COPPA (EUA) exige consentimento parental **verificável** para divulgar dados de menor de 13 a terceiros, e o método "e-mail com link" é, em regra, só aceito para uso interno, não para divulgação `[NÃO CONFIRMADO]`. LGPD art. 14: tratamento de dados de crianças (<12) com consentimento específico e em destaque de ao menos um dos pais; adolescentes pelo melhor interesse. ECA Digital (Lei 15.211/2025, em vigor em 2026): exigências de verificação de idade e vínculo a responsável `[NÃO CONFIRMADO nos detalhes]`.

**Lacunas:**
1. **Não existe tela neutra de idade no cadastro** (a faixa só é declarada ao ativar o compartilhamento). Para o Play (público misto) é a lacuna principal.
2. **Conta de criança sem consentimento:** o app exige conta (nome, usuário, e-mail) e não tem modo convidado. Se o Play marcar <13, há coleta de dado pessoal de criança sem consentimento parental. A autorização do responsável cobre só o compartilhamento com professor, não a criação da conta.
3. O responsável **não é verificado** (qualquer e-mail diferente do aluno; criança pode informar um e-mail próprio). Adulto também é autodeclarado. Isso é consentimento fraco para <13 (ver contexto acima).
4. IA e login social não têm gate por idade.
5. Exclusão: o responsável pode pedir exclusão? Hoje só o titular da conta (fluxo do responsável só revoga) `[CONFIRMAR]`.
6. Data Safety e política: incluir o compartilhamento com professor e a coleta de e-mail do responsável (dado de terceiro; ver `guardian_consent_requests`).
(Outro agente homologa o fluxo; esta seção só aponta lacunas para o Play.)

## 5. Adaptações exatas (todas gratuitas)
| # | Adaptação | Como | Esforço |
|---|---|---|---|
| A1 | **Tela neutra de idade no cadastro** (Play: campo de data de nascimento livre, sem idade pré-preenchida nem aviso do mínimo) | Antes de criar conta; guardar só a faixa (`under_13`, `13_15`, `16_17`, `adult`) via `set_my_age_band` já existente, **não** a data. Em cadastros por Google/Apple, exibir a tela logo após o 1º login (antes de gravar perfil). Falha em informar = tratar como idade desconhecida (regime de menor) | M |
| A2 | **Menor de 13: cadastro assistido** (sem restringir uso) | Conta nasce só com e-mail do responsável (ou e-mail do aluno + pedido ao responsável), sem sobrenome, sem usuário público, sem campos opcionais; consentimento do responsável (já existente, `guardian_consent_requests`) estendido para **criar/ativar a conta** e não só para compartilhar. Antes da confirmação: sem dados além do e-mail. Alternativa mais leve: modo sem conta (questões sem salvar progresso) [produto novo] | G |
| A3 | Login social só para 13+ | Esconder Google/Apple (`social_sign_in_buttons.dart`) quando faixa = menor de 13/desconhecida; manter e-mail/senha. Texto "opcional" | P |
| A4 | IA por idade | Flag no servidor: `evaluate-essay` recusa quando faixa <13/desconhecida (e para 13-17 sem autorização, se o dono decidir); botão "denunciar/relatar" no resultado (grava em tabela + e-mail) | M |
| A5 | Premium e compras | Texto no paywall: "menores devem comprar com autorização do responsável"; Web (Mercado Pago): caixa "sou maior de 18 / responsável" antes de pagar; sem urgência artificial. (Alterar `lib/features/paywall` e `payments` fica com o agente dono dessas pastas) | P |
| A6 | Política de privacidade e termos | Seção de menores: todas as idades, bases (LGPD art. 14), coleta mínima de menores, e-mail do responsável, professor, IA, operadores (Supabase, Cloudflare, Resend, Groq), COPPA/LGPD, contato do responsável para acesso/exclusão | P |
| A7 | Data Safety | Acrescentar "compartilhamento com professor (iniciado pelo usuário/responsável, consentimento destacado)" e e-mail do responsável; só então marcar "Committed to follow the Play Families Policy" | P |
| A8 | Exclusão de conta pelo responsável | Link no e-mail de consentimento e na página `/responsavel` para pedir exclusão do aluno (nova função em `partners`/Edge; **descrever** ao dono do módulo) | M |
| A9 | Age Signals (opcional) | Ler faixa do Play como sinal adicional (canal nativo Kotlin, sem plugin); só para adequar experiência, nunca analytics | M |
| A10 | Conferência final | Manifesto mesclado do AAB de release (sem `AD_ID`), IARC coerente, ficha sem visual infantil exagerado | P |

Esforço: P < 1 dia, M 1 a 3 dias, G > 3 dias. Código pode ser proposto mas **não alterado** aqui: A2, A5 e A8 tocam `lib/features/{access,partners,paywall,payments}` e migrations, que ficam com os donos desses módulos.

## 6. Plano em fases e faixas etárias do Play
**Fase 0 (agora):** manter 13-15, 16-17 e 18+ declarados (já conforme: Famílias não é acionada). Preparar A1, A3, A4, A6, A7, A10.
**Fase 1:** entregar A1+A3+A4+A6+A7 e publicar a política atualizada. Com isso, "9-12 em diante" já cobre quase todo o público real do ENEM/concursos e tem justificativa.
**Fase 2:** A2 e A8 (consentimento de conta e exclusão pelo responsável), revisão jurídica do método de consentimento (COPPA/LGPD/ECA Digital). Só então marcar "6-8" e "9-12" (e, se o dono insistir, "5 ou menos").
**Fase 3 (decisão do dono):** ativar o selo "Committed to follow the Play Families Policy".
**Recomendação sobre faixas:** (a) não mexer no Play antes da Fase 1; (b) na Fase 2 adicionar 9-12 e 6-8; (c) "5 ou menos" por último, com ressalva de que é a faixa mais difícil de defender para um app de provas. Isso respeita a decisão de não restringir o uso por idade: o app continua utilizável por qualquer idade em qualquer fase, mudando só o que é **declarado** ao Play.
**Riscos de rejeição:** (1) marcar <13 sem tela neutra e sem política de menores: revisão manual e possível pedido de ajuste/remoção; (2) Data Safety sem compartilhamento com professor e IA: divergência declarada x real; (3) ficha ou ícone com apelo infantil e público declarado só 13+ (F2 prevê rejeição); (4) IA sem canal de denúncia no app; (5) responsável não verificado: risco regulatório, não de aprovação do Play; (6) mudar público-alvo exige avisar usuários existentes (F1: notificar mudanças de público-alvo, anúncios ou compras).

## 7. O que depende do dono
1. Aprovar as fases e quando alterar o Play Console (a alteração é manual do dono; nada foi feito).
2. Decidir se "5 ou menos" será declarado e se aceita a recomendação de ordem da §6.
3. Escolher a política para menor de 13: cadastro assistido por responsável (A2) ou modo sem conta; aceitar que o e-mail do responsável é método de consentimento fraco, ou buscar método mais forte (custo zero conhecido: nenhum equivalente verificável; `[NÃO CONFIRMADO]`).
4. Decidir IA para menores (A4): bloqueio total para <13; 13-17 só com autorização.
5. Autorizar Web (Mercado Pago) com declaração de responsável; confirmar com Supabase, Groq, Cloudflare e Apple os termos sobre menores.
6. Revisão por advogado (COPPA, LGPD art. 14, ECA Digital) antes de declarar <13.
7. Publicar a política atualizada e o Data Safety (A6/A7).
