# Informações de privacidade — AprovAura 1.3.0+12 (mapa de dados para as lojas)

> **Atualização 1.3.1 (01/12/2026), prevalece sobre o texto abaixo onde divergir:**
> - **Dados novos**: data de nascimento (dia/mês/ano, autodeclarada); e-mail do responsável (informado pelo menor; apagado ao vencer em 7 dias, cancelar ou substituir, e com a conta); registro da autorização (escopos "uso" e "compartilhamento", data/hora, versão do texto `g1`, método, hash de IP, hash do token e do e-mail); denúncias de correção de IA e de questão.
> - **Público e idade**: o app é para todas as idades (decisão do dono); público-alvo declarado nas lojas 13+ (Play: 13–15, 16–17, 18+); classificação indicativa não é limite de uso; menores de 16 precisam de autorização do responsável para usar, menores de 18 para IA e compartilhamento com professor (limites configuráveis em `age_policy`, não exigência universal); "13+" não é piso de uso.
> - **Verificação**: e-mail confirmado NÃO é verificação de identidade (`VERIFICACAO_RESPONSAVEL.md`); nenhum texto público diz "verificado".
> - **IA**: provedores Groq e Cloudflare Workers AI (Gemini não usado e nunca para menores); termos e retenção relidos em 01/12/2026 em `IA_PROVEDORES_MENORES.md`; menores: "não comprovado".
> - **Professor**: compartilhamento pelo cartão "Acompanhamento pelo professor" no app, com autorização separada do responsável para menores de 18 (não é mais só pelo suporte).
> - **Lojas**: Apple App Privacy: acrescentar Other Data Types (data de nascimento) e conferir `PrivacyInfo.xcprivacy` (tarefa da frente iOS); Play Data Safety: ver `GOOGLE_PLAY_DECLARACOES.md` §4. Textos legais: `docs/legal/` (minuta 2027-01-15, não publicada).

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA sem limite diário, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

> Data-base: 30/11/2026 (revisado na consolidação de publicação: grep em `lib/` por analytics, crash, login social, e-mail, redação e compartilhamento). Base: `lib/`, `pubspec.yaml`, `AndroidManifest.xml`, `Info.plist`, `PrivacyInfo.xcprivacy`, `supabase/functions/`, `docs/legal/POLITICA_DE_PRIVACIDADE.pt-BR.md` (minuta 2026-12-01, NÃO publicada), `docs/release/MATRIZ_DADOS_PRIVACIDADE.md`, `docs/PRIVACIDADE_COMPARTILHAMENTO_PROFESSOR.md`.
> Legenda: **V** verificado no código/doc lido; **[VERIFICAR]** não confirmado; Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil. Isto NÃO é parecer jurídico. Em conflito entre este mapa e a Política publicada, vale a Política; corrigir o que divergir (ver §9).
> Este arquivo alimenta o Data Safety (Google) e o App Privacy (Apple): ver CHECKLIST_GOOGLE_PLAY_CONSOLE.md §6 e CHECKLIST_APP_STORE_CONNECT.md §5.

## 1. Controlador e contato
Lucas Diogo Franca (marca Lucksrei), CNPJ 54.868.173/0001-55, Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil. Canal de privacidade/suporte: marketing@lucksrei.com. Encarregado: o próprio controlador pelo mesmo canal (dispensa de pequeno porte a confirmar com advogado). URLs: Privacidade https://lucksrei.com/projects/aura/privacy/ · Exclusão https://lucksrei.com/projects/aura/data-deletion/ · Termos https://lucksrei.com/projects/aura/terms/ (**404 até publicar**, ver PRONTIDAO_LANCAMENTO §4).

## 2. Fatos técnicos do app (V)
| Item | Resultado |
|---|---|
| Permissões Android declaradas | Somente `INTERNET` no manifesto do app. A permissão de cobrança (`com.android.vending.BILLING`) entra por mesclagem do plugin `in_app_purchase_android` **[VERIFICAR no manifesto mesclado do AAB]** |
| Permissões iOS (Info.plist) | Nenhuma chave `NS*UsageDescription` (sem câmera, microfone, localização, contatos, fotos, rastreamento). `ITSAppUsesNonExemptEncryption=false`. Capability Sign in with Apple (`Runner.entitlements`) |
| SDKs/plugins relevantes (`pubspec.yaml`) | `supabase_flutter` (auth/banco), `google_sign_in`, `sign_in_with_apple`, `in_app_purchase` (+android/+storekit), `flutter_secure_storage`, `shared_preferences`, `share_plus`, `url_launcher`, `flutter_map`/`latlong2` (quiz de mapa com dados locais; não há `TileLayer`/`urlTemplate` em `lib/`, logo nenhum tile de rede), `crypto` |
| Anúncios | **Nenhum** SDK de anúncios |
| Rastreamento/analytics/crash de terceiros | **Nenhum** SDK de analytics, atribuição ou crash reporting no `pubspec.yaml` (conferido em 30/11). `NSPrivacyTracking=false`, `NSPrivacyTrackingDomains` vazio. Única telemetria própria: `touch_activity` (último acesso + plataforma, no máximo a cada 10 min) |
| Deep link | `com.lucasdiogof.aprovaura://login-callback` (retorno do login OAuth) |
| Armazenamento local | `shared_preferences` (tema, idioma, `intro_seen`, confirmação pendente, código de professor pendente, instante visto, autorização offline assinada pelo servidor); `flutter_secure_storage` (sessão) |
| Upload de arquivos/fotos | Nenhum. A 1.3.0 não tem campo de foto na interface (`avatar_url` só é lido do banco). O Google informa a URL da foto do perfil, que o serviço de autenticação grava nos metadados da conta; o app não usa nem exibe |
| Compra | Apple StoreKit / Google Play Billing; o app não vê cartão. Web (fora das lojas): Mercado Pago |
| IA de redação | **Ativa na 1.3.0 (sem limite diário por usuário; Groq e Cloudflare Workers AI, Gemini não usado; ver docs/release/v1.3.0/google-play/)**. [Texto de 30/11 abaixo sobre "desligada" está superado]: nenhum texto de redação sai do Supabase. O app trata a resposta `not_configured` como "correção não habilitada no momento" |
| Compartilhamento pelo app | Só o portal do professor usa `share_plus` (compartilhar o próprio link de indicação). Nada de dados de aluno é compartilhado pelo app |

## 3. Mapa de dados
Coluna "Opcional?": se o usuário pode usar o app sem fornecer o dado.

| Dado | Quando/onde coletado | Finalidade | Base (conforme minuta) | Compartilhado com | Retenção | Exclusão | Opcional? |
|---|---|---|---|---|---|---|---|
| E-mail | Cadastro e-mail/senha; login Google/Apple (Apple pode dar e-mail oculto) | Conta, confirmação (código de 6 dígitos), recuperação, e-mails de segurança | Contrato | Supabase; Resend (envio SMTP) | Enquanto a conta existir | Apagado na exclusão | Não |
| Senha | Cadastro/Criar senha | Autenticação; **opcional para quem entra por Google/Apple** | Contrato | Supabase Auth (guarda hash; app nunca vê) | Idem | Idem | Sim para social |
| Nome e nome de usuário | Cadastro / "Complete seu cadastro" | Perfil, personalização | Contrato | Supabase | Idem | Idem | Não (nome e usuário pedidos no cadastro) |
| URL da foto do perfil Google | Login com Google (escopo `profile`) | Nenhuma no app (gravada pelo serviço de autenticação nos metadados) | Contrato | Supabase Auth | Enquanto a conta existir | Apagada com a conta | Só se usar Google |
| Identificador do provedor (Google/Apple) | Login social | Autenticar; associar ao mesmo e-mail comprovado (não há tela de conectar/desconectar) | Contrato | Google/Apple (emitem), Supabase | Idem | Idem | Só se usar social |
| Hash salgado do identificador do provedor / do e-mail (`trial_grants`) | Cadastro | Impedir repetir o teste de 72 h | Legítimo interesse | Supabase | **Sobrevive à exclusão** (sem vínculo com a conta) [PENDENTE: decisão do dono; informado na Política §2.1] | Não apagado com a conta | Não |
| Token de renovação Apple (cifrado) | Login com Apple | Revogar na exclusão da conta | Contrato | Supabase (cifrado); Apple recebe a revogação | Até a exclusão | Revogado + apagado | Só Apple |
| Objetivo (ENEM/Vestibulares/Concursos), ano do exame, idioma, tema | Onboarding/Configurações | Personalizar conteúdo | Contrato | Supabase (objetivo, ano); idioma e tema só no aparelho | Enquanto a conta existir | Apagado | Sim |
| Matérias de interesse (campo legado `profiles.interested_subjects`) | Versões antigas | Nenhuma na 1.3.0 (o app não lê nem grava) | Contrato | Supabase | Até a exclusão | Apagado | — |
| Progresso de estudo: respostas, acertos, favoritos, simulados, erros, XP/Aura, sequência de dias | Uso do app | Funcionalidade, progresso por objetivo | Contrato | Supabase; professor **só se** consentimento+elegibilidade (hoje 0 elegíveis) | Idem | Apagado (cascata a partir de `auth.users`, ver `supabase/DELETE_ACCOUNT.md`) | Inerente ao uso |
| Redações e rascunhos (texto) | Tela de redação | Salvar e exibir ao próprio usuário | Contrato | Supabase. **Não vai a IA nesta versão** (ao ligar a correção: Groq/Cloudflare Workers AI, sem identificadores) | Idem | Apagado | Sim |
| Código/vínculo de professor parceiro | Cadastro ou Minha conta | Vínculo comercial e comissão (50% padrão ao professor, sem custo ao aluno) | Contrato | Supabase; professor vê só rótulo pseudônimo + situação comercial | Histórico contábil preservado sem identificação | Vínculo do aluno removido; razão de comissão preservado | Sim |
| Consentimento de compartilhamento com professor (histórico) | Configuração (recurso **indisponível** nesta versão) | Autorizar estatísticas ao professor | Consentimento | Supabase | Histórico imutável de aceite/revogação | [VERIFICAR escopo na exclusão] | Sim |
| Aceites de Termos/Política (versão, data, origem) | Cadastro/reaceite | Prova de aceite | Obrigação legal / exercício de direitos | Supabase | Prazo de guarda a definir [PENDENTE-DONO] | [VERIFICAR] | Não |
| Compras/assinatura: plano, período, id de transação, valores, token de compra opaco | Quando houver compra (Premium desligado hoje) | Liberar acesso, conciliar, comissão, contabilidade | Contrato; obrigação legal | Apple/Google/Mercado Pago (processam); Supabase | Registro financeiro anonimizado e preservado por obrigação fiscal (prazo [PENDENTE: contador]) | Anonimiza `user_id`; valores/datas ficam | Só se comprar |
| Atividade (`user_activity`: último acesso, plataforma) | Uso do app (`touch_activity`) | Suporte, métricas internas do portal | Legítimo interesse | Supabase | Idem | Apagado [VERIFICAR cascata] | Não |
| IP e data/hora de acesso | Servidores (Supabase/Cloudflare) | Segurança; Marco Civil art. 15 | Obrigação legal | Cloudflare, Supabase | 6 meses | Retido por lei | Não |
| Faixa etária declarada (`user_age_declarations`) | **Não é mais perguntada no cadastro** (registro histórico: 1 declaração em produção) | Trava do compartilhamento com professor | Melhor interesse (LGPD art. 14) | Supabase | Preservada no histórico | [VERIFICAR] | — |

**Não coletamos:** localização, contatos, fotos/câmera/microfone, identificador de publicidade, lista de apps, mensagens, saúde, financeiros além do histórico de compra, dados biométricos. **Não vendemos** dados, **sem perfilamento comportamental e sem publicidade** (Política §3, §10).

## 4. Operadores (compartilhamento "em nome do app")
| Operador | Papel | Dados | Região |
|---|---|---|---|
| Supabase | Banco, autenticação, Edge Functions | Todos os dados da conta e de uso | São Paulo (sa-east-1, AWS) segundo a Política; subprocessadores podem estar fora do Brasil |
| Cloudflare | Web e entrega | IP/requisição | Global |
| Resend | E-mails (confirmação, recuperação, segurança; remetente no-reply@lucksrei.com) | E-mail, conteúdo da mensagem | [VERIFICAR região/retenção] |
| Google, Apple | Login social; Apple também recebe revogação de token | Pedido de login → nome, e-mail, id | — |
| Apple App Store, Google Play | Cobrança in-app | Dados da compra na loja | — |
| Mercado Pago | Cobrança web (cartão/Pix) | Dados de pagamento na web (fora do app das lojas) | — |
| Groq, Cloudflare Workers AI (Gemini não usado) | **Ao usar a correção de redação por IA (ativa; o AprovAura já opera comercialmente)** | Texto da redação sem identificadores | Possível fora do Brasil |
| Professor parceiro | Só com consentimento + elegibilidade verificada (hoje bloqueado) | Nome, usuário, estatísticas | — |

## 5. Menores
App para **todas as idades** (decisão definitiva do dono, 01/12): sem restrição 18+, sem CAPTCHA e sem faixa etária no cadastro; classificação etária indicativa não é exigência de maioridade. Professores acompanham alunos de todas as idades mediante as autorizações aplicáveis (ver `docs/PRIVACIDADE_COMPARTILHAMENTO_PROFESSOR.md`). Respostas das lojas: `docs/release/GOOGLE_PLAY_DECLARACOES.md` e `docs/release/APPLE_POS_APROVACAO.md`.

## 6. Exclusão de conta
No app: **Perfil → Excluir minha conta** (confirmação; também no rodapé do paywall quando exibido). Web: https://lucksrei.com/projects/aura/data-deletion/. A Edge Function `delete-account` valida o JWT do próprio usuário, revoga o token Apple (se entrou com Apple; se a Apple falhar, a exclusão **não conclui** e pode ser repetida) e remove o usuário de `auth.users`, com cascata nas tabelas do usuário. Preservado: registros financeiros anonimizados; registros de acesso por 6 meses; hash antifraude do teste. **Não cancela assinaturas de loja/Mercado Pago** (avisar no app/Política).

## 7. Direitos e canal
LGPD art. 18 pelo e-mail de privacidade; reclamação à ANPD. Resposta ao titular: [PENDENTE: prazo interno].

## 8. Quando a IA de redação for ativada (não nesta versão)
Hoje: nenhum texto vai a provedor de IA; Data Safety declara redações como coletadas e **não** compartilhadas; App Privacy: Other User Content sem terceiros. Ao ligar (`admin_essay_ai_set`, sem nova versão): (a) Data Safety: User-generated content passa a **compartilhado** com provedores de IA; (b) App Privacy: revisar User Content; (c) Política: a minuta já descreve (seção 5), mas é preciso publicá-la antes; (d) notas de revisão e fichas; (e) parecer sobre menores e transferência internacional (PRONTIDAO §3). Ligar a IA sem esses passos deixa as declarações das lojas incorretas.

## 9. Divergências e lacunas encontradas (fechar antes do envio)
1. **Corrigido em 30/11:** a minuta dizia que dava para "conectar Google ou Apple a uma conta existente em Perfil". O app não tem `linkIdentity` (grep em `lib/`), "Allow manual linking" está desligado e não há tela de contas conectadas; a associação é automática só para o mesmo e-mail comprovado. Termos e Política (PT/EN/ES) reescritos com isso e com como desligar o provedor. `docs/AUTH_SOCIAL.md` §1 e `docs/ROADMAP.md` (linha de 30/11 sobre "Contas conectadas") continuam desatualizados (fora do escopo desta edição).
2. **Corrigido em 30/11:** foto e matérias de interesse saíram da tabela de Perfil da Política (não há campo na 1.3.0); a URL da foto do Google entrou no item 2.1. Ano do exame continua (onboarding).
3. Escopo exato da exclusão por tabela (aceites, consentimentos, `user_activity`, `user_age_declarations`, vínculos) está **NV** em MATRIZ_DADOS_PRIVACIDADE; a auditoria `supabase/DELETE_ACCOUNT.md` é de 24/09 e não cobre tabelas posteriores. Rodar auditoria atualizada.
4. Retenção fiscal e prazo de guarda de aceites: [PENDENTE-DONO/contador]. Política usa texto genérico.
5. **Resolvido (01/12/2026):** não há SDK de crash/analytics; `user_activity` (último acesso + plataforma) é uso, não diagnóstico. Apple App Privacy (igual ao publicado e ao `PrivacyInfo.xcprivacy` corrigido): E-mail, Nome, ID de usuário, Histórico de compras, Other User Content, Product Interaction e Customer Support (reporte de erro em questão); SEM Other Diagnostic Data e SEM Other Data Types (faixa etária não é mais coletada). Google: dentro de Interações com o app (Diagnósticos = não). Divergência anterior: o manifesto declarava Other Diagnostic Data e Other Data Types e não declarava Customer Support.
6. Região/retenção real de Resend e Cloudflare: NV.
7. Termos não publicados (404). Política em produção (`legal_documents`: `privacy` `2026-09-28`, vigente, `requires_reaccept=false`; página "atualizada em 22/10/2026", lida em 30/11): **não cita login Google/Apple nem a revogação do token Apple** e ainda descreve a correção por Gemini como ativa. Ou seja, a Política vigente NÃO cobre o login social que a 1.3.0 oferece. A minuta corrige, mas só pode ser publicada com o endereço do controlador (ver PENDENCIAS_EXTERNAS, bloco 30/11).
8. **Resolvido:** ESTADO_CONSOLIDADO atualizado: provedor Apple ativo em produção e botão Apple ligado por padrão no build, **nunca testado com Apple real** (0 identidades Apple).
