# Instruções para revisores — AprovaAura (Google Play e App Store)

> Data-base: 30/11/2026. Texto para colar nos campos "App access" (Google) e "Notes" (Apple), mais anotações internas do dono. **Nenhuma senha aparece aqui**: e-mail e senha da conta demo vão **somente** nos campos seguros dos consoles ("credenciais enviadas no campo seguro"). Marcadores: **[DONO]**, **[VERIFICAR]**, **[ENDEREÇO DO CONTROLADOR PENDENTE]**.
> Seções 1 a 3 e 6 são para colar. As seções 4 e 5 trazem decisões do dono. App: `com.lucasdiogof.aprovaura`, versão 1.2.0 (11).

## 0. Antes de enviar [DONO]
1. Criar a conta demo (e-mail e senha) **sem permissão de admin**, e-mail **confirmado**, sem vínculo de parceiro, perfil completo (nome/usuário), objetivo escolhido e algum histórico (para os relatórios de progresso/erros/favoritos aparecerem). Mantê-la ativa durante toda a revisão (guideline 5.1.1).
2. Colar as credenciais apenas nos campos seguros (Play: App access; Apple: Sign-in required). Não repetir a senha em notas, e-mails ou neste repositório.
3. Publicar Termos/Política nova ou manter a Política atual (ver PRONTIDAO_LANCAMENTO §4) para que os links citados abaixo funcionem. Termos hoje: 404.
4. Conferir que o backend de produção está de pé (QA = produção, um banco só).

## 1. Visão geral (colar)
"AprovaAura is a study app with practice questions for Brazilian exams (ENEM, college entrance exams and civil service exams). Users pick a goal, practice by subject, take custom mock exams, review mistakes and favorites, and track progress. The interface is available in Portuguese, English and Spanish; questions are in Portuguese. There are no ads and no tracking. A paid Premium subscription exists in the code but is currently switched off by a remote flag; the essay AI correction feature is prepared but disabled and not advertised."

## 2. Como entrar (App access / Sign-in)
**Conta demo (e-mail e senha):** abra o app → tela inicial → **Entrar** → digite o e-mail e a senha demo (credenciais enviadas no campo seguro) → **Entrar**. A conta já está confirmada e completa; o app abre na tela inicial (Home). Se aparecer a apresentação inicial (onboarding), toque em continuar.

**Cadastro novo (opcional):** **Criar conta** → nome, nome de usuário, e-mail, senha, aceite de Termos e Política; o campo "professor parceiro" é opcional; depois o app pede o **código de 6 dígitos enviado por e-mail** (o revisor precisaria ler um e-mail real; use a conta demo para evitar). [VERIFICAR o comprimento do código no build.]

**Login com Google:** botão **Continuar com Google** → abre o navegador do sistema (OAuth) → escolha uma conta Google → retorna ao app. Conta nova cai em **"Complete seu cadastro"** (nome, nome de usuário, aceites; professor opcional) e depois no onboarding. Requer uma conta Google do próprio revisor; a conta demo de e-mail dispensa isso.

**Login com Apple (iOS e web/Android via navegador):** **Continuar com Apple** → folha nativa no iOS → escolha "Compartilhar e-mail" ou "Ocultar meu e-mail". Mesma jornada "Complete seu cadastro". Requer Apple ID do revisor. O e-mail ocultado funciona (relay cadastrado). [VERIFICAR com Apple real: nunca testado; roteiro em PRONTIDAO_LANCAMENTO §6.]

**Senha opcional:** quem entra por Google/Apple não precisa de senha; em **Perfil → Minha conta → Segurança** pode **Criar senha** (e depois **Alterar senha**). Recuperação: tela de login → **Esqueci minha senha** → código/link por e-mail.

## 3. Onde está cada coisa
| O que o revisor procura | Caminho |
|---|---|
| Escolher objetivo (ENEM, Vestibulares, Concursos) | Onboarding (primeiro acesso) ou **Perfil → Meu objetivo** |
| Questões por matéria/tópico, simulados, revisão de erros, favoritos, progresso | Abas/atalhos da Home e **Prática**; **Perfil** mostra XP/nível e progresso |
| Idioma (PT/EN/ES) e tema claro/escuro | **Perfil → Configurações → Idioma / Tema** |
| **Excluir conta** (guideline 5.1.1(v); Play: exclusão) | **Perfil → rolar até o fim → "Excluir minha conta"** (vermelho) → confirmação. Apaga a conta e os dados; para quem entrou com Apple revoga o token na Apple antes de apagar (se a Apple não responder, a exclusão **não** conclui e pode ser repetida). Web: https://lucksrei.com/projects/aura/data-deletion/ |
| Professor parceiro / indicação | No cadastro (campo opcional) ou **Perfil → Minha conta** (informar código; vínculo tardio, sem troca livre; não muda preço). Código de teste: [DONO informa um código ativo, ex.: `SAMPROF` é o único parceiro ativo hoje; confirmar que pode ser usado em revisão]. Professor **não** vê dados do aluno sem consentimento e elegibilidade (recurso hoje indisponível) |
| Política de Privacidade e Termos no app | **Perfil → Política de Privacidade** (rota `/privacidade`) [VERIFICAR o rótulo exato no build] |
| Política (web) | https://lucksrei.com/projects/aura/privacy/ |
| Termos (web) | https://lucksrei.com/projects/aura/terms/ ([ENDEREÇO DO CONTROLADOR PENDENTE]; 404 até publicar) |
| Suporte | https://lucksrei.com/projects/aura/support/ · marketing@lucksrei.com |
| Documentos legais no repositório | `docs/legal/` (minutas PT/EN/ES; não publicadas) |
| Redação | Tela de redação (a partir de **Prática**): escrever e salvar rascunho funciona; **"Enviar para correção" mostra aviso de recurso indisponível por enquanto** (estado planejado, não erro; nenhuma redação é enviada a IA) |
| Anúncios/rastreamento | Nenhum. Sem ATT. Sem SDK de anúncios |

## 4. Como ver o paywall / Premium com a flag desligada
Fato verificado no código (`lib/features/paywall/.../my_subscription_tile.dart`): com `enforcement_enabled=false`, a linha **Minha assinatura** **não aparece** no Perfil de um build de loja, e o paywall bloqueante nunca é exibido (acesso aberto a todos). Só uma build de teste interna com `--dart-define=BILLING_TEST_ENTRY=true` mostra **"Assinatura (teste interno)"** que abre o paywall. Logo, **o revisor não verá o paywall nem comprará** num build de loja comum.
Opções [DONO decide; nenhuma foi executada]:
- **(A) Recomendada para a 1ª submissão sem cobrança:** deixar a flag desligada, declarar isso nas notas ("subscriptions are not yet purchasable in this version") e **não** enviar produtos de assinatura junto desta versão. Evita a diretriz 2.1/3.1.1 de IAP não testável.
- **(B) Enviar já com assinaturas:** ativar a cobrança de forma coordenada **antes** da revisão (`enforcement_enabled`, `launch_marker`, provedores Apple/Google ligados, Termos publicados) e então a conta demo vê o paywall e a compra sandbox funciona. É ação de produção: só com autorização do dono (ordem em PLANO_ATIVACAO_COMERCIAL.md).
- **(C) Intermediária:** build TestFlight/teste interno com `BILLING_TEST_ENTRY=true` para o dono; para a Apple, anexar **vídeo** do paywall e da compra sandbox. Pode não bastar para o revisor Apple, que testa o build enviado.
Com paywall visível, o revisor encontra: planos Mensal (R$ 19,90) e Anual (iOS **R$ 189,90**; Android/Web R$ 190,00), descrição do que a assinatura dá, renovação automática, cancelamento, links de Termos e Privacidade e **Restaurar compras** (também em Minha assinatura). Teste de 72 h: do próprio app (servidor), sem cartão e sem cobrança; não é oferta da Apple/Google.

## 5. Como testar compras em sandbox (só se a opção B/C for usada)
- **iOS:** Apple ID **Sandbox** criado em App Store Connect › Usuários e Acesso › Sandbox; no aparelho, entre com ele em Ajustes › App Store › Conta Sandbox (iOS 18+: Ajustes › Desenvolvedor › Conta Sandbox) [VERIFICAR rótulos]. Comprar mensal/anual; renovação sandbox acelerada; **Restaurar compras**. Cancelamento via Ajustes › seu nome › Assinaturas. O servidor valida pela função `payments-apple` (notificações V2).
- **Android:** contas em License testers; comprar pelo Play Billing; produtos `aprovaura_premium` (base plans `monthly`/`annual`) ativos; cartões de teste do Play. Compra de teste com 2ª conta é pendência do dono (PRONTIDAO §2).
- **Web/Pix:** fora dos apps das lojas; o app iOS/Android **não** mostra link de pagamento externo [VERIFICAR no build].
- Conta única entre plataformas; se já houver assinatura em outro provedor, o app avisa e não vende uma segunda.

## 6. Notas para o App Review (colar em inglês na Apple; adaptar na Play)
> **Demo account:** credentials were sent in the secure "Sign-in required" field. It is a regular user (no admin), e-mail confirmed.
> **What the app does:** study app with practice questions for Brazilian exams (ENEM, college entrance, civil service). Goal selection, subjects, mock exams, mistake review, favorites, progress. UI in Portuguese, English and Spanish; questions are in Portuguese. No ads, no tracking, no analytics SDKs.
> **Sign in:** e-mail/password, Google and Sign in with Apple. Password is optional for Google/Apple users (Profile > My account > Security).
> **Account deletion:** Profile > scroll to the bottom > "Excluir minha conta" (Delete my account). For Apple users the Apple token is revoked before deletion.
> **Partner teachers:** users may optionally enter a referral code of a partner teacher at sign-up or later in Profile > My account. It does not change the price. Teachers do not see a student's personal study data unless the student consents and eligibility is verified; this sharing is not available in this version.
> **Subscriptions:** the Premium subscription is currently switched off by a server-side flag and cannot be purchased in this version [UPDATE if option B]. [If option B: monthly R$ 19.90, yearly R$ 189.90 on iOS; our own 72-hour trial is granted by our server after e-mail confirmation, with no payment and no automatic charge; it is not a store offer. Restore Purchases is on the paywall and on My subscription.]
> **AI:** an essay AI-correction feature is prepared in the backend but disabled; no essay text is sent to any AI provider; it is not advertised in the listing.
> **Encryption:** only standard HTTPS/TLS (ITSAppUsesNonExemptEncryption = NO).
> **Support/legal:** https://lucksrei.com/projects/aura/support/ · privacy https://lucksrei.com/projects/aura/privacy/ · terms https://lucksrei.com/projects/aura/terms/ · controller: Lucas Diogo Franca (Lucksrei), CNPJ 54.868.173/0001-55, [ENDEREÇO DO CONTROLADOR PENDENTE].

Para a Play (App access), versão curta: "Sign in with the e-mail and password provided in the secure field (regular user, no admin). All features are available after login; there is no paywall in this version. Account deletion: Profile > bottom > Excluir minha conta; web: https://lucksrei.com/projects/aura/data-deletion/. Google/Apple login need the reviewer's own accounts and are optional."

## 7. Avisos honestos para quem prepara o envio
- **Nada de "IA" na ficha nem nas notas como funcionalidade ativa.** O estado é "preparada e desativada", e a tela mostra indisponibilidade planejada.
- Não prometer aprovação em provas e não sugerir afiliação com Inep/MEC.
- Menores: o app não é restrito a 18+; sem Kids Category; público declarado 13+ [VERIFICAR com advogado].
- Se a conta demo exigir e-mail confirmado e o e-mail de confirmação depender do Resend, testar entrega antes (limite gratuito de ~60 cadastros/dia, PRONTIDAO §9-H).
- Login Google e Apple ainda **não** homologados com contas reais (PRONTIDAO §6–7): fazer a homologação antes de pedir revisão, pois o revisor Apple espera que o botão funcione.
- Redirect URL temporária `http://127.0.0.1:8099/` ainda está na lista permitida do Auth; remover ao fim da homologação do Google (autorização do dono).
