# Instruções para revisores — AprovAura (Google Play e App Store)

> **Atualização 1.3.1 (01/12/2026): como o revisor acessa as novas funcionalidades.** A conta demo de revisão é **preservada** (não recriar, não trocar o e-mail). Ela é conta adulta e **precisa ter data de nascimento adulta já registrada antes do envio** (conta antiga sem data cai na tela de idade no primeiro login; menor não consegue "envelhecer" a data depois, então o dono deve registrar uma data adulta logando uma vez no app 1.3.1 e informando-a). Funcionalidades novas, para colar nas notas dos dois consoles:
> - **Idade e responsável**: a tela "data de nascimento" é neutra e aparece uma vez. Para ver o fluxo de menor, criar uma conta NOVA com data que dê menos de 16 anos, informar um e-mail de responsável que o revisor controle; o link único (7 dias) abre a página pública https://aprovaura.lucksrei.com/responsavel (declaração de maior de 18 e responsável; escolhas separadas "uso" e "compartilhamento com professor"; revogar cada uma; excluir a conta em duas etapas). Sem autorização, a conta de menor só pode informar idade, pedir autorização, ver termos, sair e excluir. É autodeclaração mais e-mail; não há verificação de identidade.
> - **IA**: a correção de redação exige autorização do responsável para menores de 18 (corte configurável); o botão "Denunciar esta correção" fica no resultado.
> - **Professor**: Minha conta > Acompanhamento pelo professor (compartilhamento de desempenho; para menores precisa da autorização separada do responsável).
> - A conta demo adulta acessa tudo isso sem bloqueio. Não há Kids Category, anúncios, chat ou localização.
> Textos finais por loja: `APPLE_PROXIMA_VERSAO_PRONTO.md` (§3, nota de revisão) e `GOOGLE_PLAY_DECLARACOES.md` (§3 e §8).

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA sem limite diário, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

> Data-base: 30/11/2026 (consolidação para a versão **1.3.0 (12)**, `com.lucasdiogof.aprovaura`). Texto para colar nos campos "App access" (Google) e "Notes" (Apple), mais anotações internas do dono. **Nenhuma senha aparece aqui**: e-mail e senha da conta demo vão **somente** nos campos seguros dos consoles. Onde o texto precisa da senha, use o marcador `[SENHA FORNECIDA PELO DONO NO CONSOLE]` (nunca inventar nem copiar a senha para este repositório). Marcadores: **[DONO]**, **[VERIFICAR]**, Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil.
> Seções 1 a 3 e 6 são para colar. A seção 4 registra a estratégia comercial decidida; a seção 5 vale só para a versão que ativar a cobrança.

## 0. Antes de enviar [DONO]
1. Criar a conta demo (e-mail e `[SENHA FORNECIDA PELO DONO NO CONSOLE]`) **sem permissão de admin**, e-mail **confirmado**, sem vínculo de parceiro, cadastro completo (nome/usuário), objetivo escolhido e algum histórico (para progresso/erros/favoritos aparecerem). Mantê-la ativa durante toda a revisão (guideline 5.1.1).
2. Colar as credenciais apenas nos campos seguros (Play: App access; Apple: Sign-in required). Não repetir a senha em notas, e-mails ou neste repositório.
3. Links legais: a Política publicada hoje é a versão `2026-09-28` (página atualizada em 22/10/2026) e **não cita login com Google/Apple** (ver PENDENCIAS_EXTERNAS, bloco 30/11). Termos: 404 até publicar (depende do endereço do controlador).
4. Conferir que o backend de produção está de pé (QA = produção, um banco só) e que `enforcement_enabled=false` (app gratuito).
5. Enviar o AAB/IPA que envia o cabeçalho `x-aura-client` (RELEASE_CANDIDATO §2).

## 1. Visão geral (colar)
"AprovAura is a study app with practice questions for Brazilian exams (ENEM, college entrance exams and civil service exams). Users pick a goal, practice by subject, take custom mock exams, review mistakes and favorites, and track progress. The interface is available in Portuguese, English and Spanish; questions are in Portuguese, with English and Spanish translations being added. This version is free: there are no in-app purchases, no paywall and no purchase buttons. There are no ads and no tracking. The essay AI-correction feature is disabled in this version and no essay text is sent to any AI provider."

## 2. Como entrar (App access / Sign-in)
**Conta demo (e-mail e senha):** abra o app → tela inicial → **Entrar** → digite o e-mail e a senha demo (`[SENHA FORNECIDA PELO DONO NO CONSOLE]`, enviada no campo seguro) → **Entrar**. A conta já está confirmada e completa; o app abre na Home. Se aparecer a apresentação inicial (onboarding), toque em continuar.

**Cadastro novo (opcional):** **Criar conta** → nome, nome de usuário, e-mail, senha, aceite de Termos e Política; o campo "professor parceiro" é opcional; depois o app pede o **código de 6 dígitos enviado por e-mail** (o revisor precisaria ler um e-mail real; use a conta demo para evitar).

**Login com Google:** botão **Continuar com Google** → Android: seletor nativo de contas; iOS/Web: navegador do sistema (OAuth) → escolha uma conta Google → volta ao app. Conta nova cai em **"Complete seu cadastro"** (nome, nome de usuário, aceites; professor opcional) e depois no onboarding. Requer uma conta Google do próprio revisor; a conta demo dispensa isso.

**Login com Apple (iOS nativo; Android/Web via navegador):** **Continuar com Apple** → folha nativa no iOS → "Compartilhar e-mail" ou "Ocultar meu e-mail" (o e-mail oculto funciona; relay cadastrado). Mesma jornada "Complete seu cadastro". Requer Apple ID do revisor. [VERIFICAR com Apple real antes de enviar: provedor ativo em produção, nenhuma conta Apple real criada até 30/11.]

**Mesmo e-mail:** entrar com Google/Apple usando o mesmo e-mail (já comprovado) de uma conta existente abre essa mesma conta; com e-mail diferente (ex.: "Ocultar meu e-mail") cria uma conta nova. Não há tela para conectar ou desconectar provedores.

**Senha opcional:** quem entra por Google/Apple não precisa de senha; em **Perfil → Minha conta → Segurança** pode **Criar senha** (depois **Alterar senha**). Recuperação: tela de login → **Esqueci minha senha** → código de 6 dígitos por e-mail.

## 3. Onde está cada coisa
| O que o revisor procura | Caminho |
|---|---|
| Escolher objetivo (ENEM, Vestibulares, Concursos) | Onboarding (primeiro acesso) ou cards de objetivo em **Praticar** |
| Questões por matéria/tópico, simulados, revisão de erros, favoritos, progresso | Home e **Praticar**; **Perfil** mostra XP/nível e progresso |
| Idioma (PT/EN/ES) e tema claro/escuro | **Perfil → Configurações → Idioma / Tema** |
| **Excluir conta** (guideline 5.1.1(v); Play: exclusão) | **Perfil → rolar até o fim → "Excluir minha conta"** → confirmação. Apaga a conta e os dados; para quem entrou com Apple revoga o token na Apple antes de apagar (se a Apple não responder, a exclusão **não** conclui e pode ser repetida). Web: https://lucksrei.com/projects/aura/data-deletion/ |
| Professor parceiro / indicação | No cadastro (campo opcional) ou **Perfil → Minha conta** (vínculo único, sem troca livre; não muda nada para o aluno nesta versão gratuita). Professor **não** vê dados de estudo do aluno (recurso indisponível nesta versão) |
| Política de Privacidade e Termos no app | **Perfil → Política de Privacidade** (rota `/privacidade`; abre as páginas do site) |
| Política (web) | https://lucksrei.com/projects/aura/privacy/ |
| Termos (web) | https://lucksrei.com/projects/aura/terms/ (404 até publicar; Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil) |
| Suporte | https://lucksrei.com/projects/aura/support/ · marketing@lucksrei.com |
| Redação | Tela de redação: escrever e salvar rascunho funciona; a correção automática aparece como **não habilitada no momento** (estado planejado, não erro; nenhuma redação é enviada a IA) |
| Compras | **Nenhuma nesta versão.** Sem paywall, sem "Minha assinatura", sem botão de compra |
| Anúncios/rastreamento | Nenhum. Sem ATT. Sem SDK de anúncios, analytics ou crash reporting |

## 4. Estratégia comercial desta versão (decidida em 30/11/2026)
- A 1.3.0 vai às duas lojas com o modelo comercial **DESLIGADO**: `enforcement_enabled=false` e provedores de pagamento de produção (`apple`, `google`, `mercadopago`) com `enabled=false`. O app é **gratuito**: nenhum paywall, nenhuma tela de assinatura, nenhum botão de compra. Fato do código: com o modelo desligado, `AccessGate` fica sempre aberto e "Minha assinatura" não aparece em build de loja (só com `--dart-define=BILLING_TEST_ENTRY=true`, que builds de loja não definem).
- **Apple:** a documentação oficial exige que a primeira assinatura auto-renovável seja enviada junto com uma nova versão do app. Por isso a 1.3.0 vai **sem assinaturas anexadas**, e a ativação comercial no iOS exigirá **enviar uma versão seguinte** (ex.: 1.3.1, mesmo código, novo build) com o grupo de assinaturas e os produtos `aprovaura_premium_monthly`/`aprovaura_premium_annual` anexados, conta de revisão com acesso ao paywall e Paid Apps Agreement assinado. **Não é possível ativar a cobrança no iOS depois sem nova submissão.**
- **Google:** os produtos (`aprovaura_premium` + base plans `monthly`/`annual`) podem ser criados depois, sem nova versão: a 1.3.0 já tem Play Billing.
- O binário contém Play Billing/StoreKit, mas nada é vendável nesta versão; as notas abaixo dizem isso.

## 5. Versão que ativar a cobrança (NÃO usar na 1.3.0)
- **iOS (1.3.1 ou seguinte):** produtos anexados à versão; Apple ID **Sandbox** (App Store Connect › Usuários e Acesso › Sandbox; no aparelho: Ajustes › Desenvolvedor › Conta Sandbox) [VERIFICAR rótulos]; conta de revisão com Premium por cortesia ou compra sandbox; vídeo/captura do paywall por produto. Planos: Mensal R$ 19,90; Anual R$ 189,90 na App Store. Teste de 72 h do próprio app (servidor), sem cartão; não é oferta da Apple. **Restaurar compras** no paywall e em Minha assinatura.
- **Android:** contas em License testers; produtos ativos; preços R$ 19,90/R$ 189,90. Compra de teste com 2ª conta [DONO].
- **Web/Pix:** fora dos apps das lojas; o app iOS/Android não mostra link de pagamento externo.
- Ordem completa: PLANO_ATIVACAO_COMERCIAL.md.

## 6. Notas para o App Review (colar em inglês na Apple; adaptar na Play)
> **Demo account:** credentials were sent in the secure "Sign-in required" field (password: `[SENHA FORNECIDA PELO DONO NO CONSOLE]`). It is a regular user (no admin), e-mail confirmed.
> **What the app does:** study app with practice questions for Brazilian exams (ENEM, college entrance, civil service). Goal selection, subjects, mock exams, mistake review, favorites, progress. UI in Portuguese, English and Spanish; questions are in Portuguese, with translations being added. No ads, no tracking, no analytics or crash-reporting SDKs.
> **Price:** this version is free. It has no in-app purchases, no paywall and no purchase buttons.
> **Sign in:** e-mail/password, Google and Sign in with Apple. New Google/Apple users complete a short sign-up (name, username, terms). Password is optional for Google/Apple users (Profile > My account > Security).
> **Account deletion:** Profile > scroll to the bottom > "Excluir minha conta" (Delete my account). For Apple users the Apple token is revoked before the account is deleted.
> **Partner teachers:** users may optionally enter a partner teacher's referral code at sign-up or later in Profile > My account. Teachers do not see any personal study data in this version.
> **AI:** the essay AI-correction feature is disabled in this version; no essay text is sent to any AI provider; it is not advertised.
> **Encryption:** only standard HTTPS/TLS (ITSAppUsesNonExemptEncryption = NO).
> **Support/legal:** https://lucksrei.com/projects/aura/support/ · privacy https://lucksrei.com/projects/aura/privacy/ · controller: Lucas Diogo Franca (Lucksrei), CNPJ 54.868.173/0001-55.

Para a Play (App access), versão curta: "Sign in with the e-mail and password provided in the secure field (`[SENHA FORNECIDA PELO DONO NO CONSOLE]`; regular user, no admin). All features are available after login; the app is free in this version, with no purchases. Account deletion: Profile > bottom > Excluir minha conta; web: https://lucksrei.com/projects/aura/data-deletion/. Google/Apple login need the reviewer's own accounts and are optional."

## 7. Avisos honestos para quem prepara o envio
- **Nada de "IA" na ficha nem nas notas como funcionalidade ativa**: a correção está desligada.
- Não prometer aprovação em provas e não sugerir afiliação com Inep/MEC.
- Público: o app é para todas as idades (crianças, adolescentes e adultos), sem restrição 18+; sem anúncios; sem rede social aberta; sem CAPTCHA. A classificação etária das lojas é indicativa, não exige maioridade para cadastro.
- Login Apple ainda **não** exercido com conta Apple real (0 identidades Apple em produção); Google com 2 identidades reais. Homologar antes de pedir revisão: o revisor Apple espera que o botão funcione.
- Redirect URL temporária `http://127.0.0.1:8099/` ainda na lista permitida do Auth; remover ao fim da homologação do Google (autorização do dono).
- O link de Termos só pode ir para a ficha/notas depois de publicado; enquanto isso, na Apple vale o EULA padrão (CHECKLIST_APP_STORE_CONNECT §9).
