# Homologação dos portais (professores / admin) — 01/12/2026

Portal único: `https://aprovaura.lucksrei.com/partners` (admin e professor usam o mesmo portal; o papel decide o menu).
`/admin` agora redireciona para `/partners`. Link público do responsável: `/responsavel?t=TOKEN`.

## Como foi testado
- **Interfaces reais** (Flutter web release + Chrome/Playwright, digitação real nos campos) contra um stack Supabase **local** descartável: GoTrue real, Mailpit (e-mails reais de convite/OTP/recuperação), Edge Functions reais (`admin-provision-partner`, `guardian-consent-request`, `delete-account`). Scripts: `tool/qa/ui_portais_1..6.py` (+ `ui_portais_lib.py`, `ui_portais_4b/4c.py`). Contas `@ui.test`, só no banco local.
- **Produção**: apenas leitura/smoke (login com `next`, consultas de estado via `qw.py`). Nenhuma conta, dado ou pagamento real foi criado, alterado ou apagado. Nenhum e-mail foi enviado a usuário real.
- SQL: `supabase/tests/local` (suite inclui `test_guardian_consent.sql`, `test_invite_proof.sql`); concorrência: `tool/qa/concorrencia_portais.py` (psycopg, barreira, 11 cenários + hardening de repasses).
- Sem CAPTCHA, sem restrição a 18+, acompanhamento de menores não bloqueado (depende de autorização do responsável), sem serviços pagos, sem repasse real.

## Resultado por fluxo
| # | Fluxo | Resultado |
|---|---|---|
| F1 | `/partners` e `/admin` sem sessão exigem login (next preservado) | PASSOU (`/admin` mostrava GoException: CORRIGIDO) |
| F2 | Senha errada não entra; aluno comum não acessa o portal; admin entra e vê o menu admin | PASSOU |
| F3 | Admin cadastra professores pela UI (Edge) e o convite chega por e-mail | PASSOU |
| F4 | Professor cria a senha pelo convite e entra; link usado não reabre; login e-mail/senha | PASSOU após correção (laço `email_unverified`: CORRIGIDO, migration 20261231000300) |
| F5 | Professor navega Meus alunos / Estatísticas / Financeiro / Indicações / Minha parceria | PASSOU |
| F6 | Cadastro de aluno pelo link do professor + OTP real; vínculo e prova de e-mail gravados | PASSOU |
| F7 | Aluno adulto autoriza/desativa/reativa em Minha conta; professor só vê o nome com autorização | PASSOU (tela de autorização: CORRIGIDO, não existia) |
| F8 | Menor: pedido por e-mail ao responsável, página pública, autoriza, revoga, link usado/expirado/inválido | PASSOU (fluxo inteiro: CORRIGIDO, não existia) |
| F9 | Isolamento entre professores (lista, URL direta, RPCs, tabela payouts, RPC admin) | PASSOU; professor abrindo URL admin caía em tela vazia: CORRIGIDO (`partnerMayOpen`), verificado no web reconstruído |
| F10 | Admin encerra/reativa parceria: perde/volta o portal e some/volta da lista pública | PASSOU |
| F11 | Financeiro: registrar repasse (Pix manual), reverter com motivo, conciliação por CSV Mercado Pago (importar, conferir, aplicar), financeiro do professor | PASSOU |
| F12 | Recuperação de senha: código por e-mail, senha nova vale, antiga recusada | PASSOU |
| F13 | E-mail não confirmado: login leva à tela do código; código real libera o acesso | PASSOU |
| F14 | Exclusão de conta pela UI (Edge delete-account) | PASSOU (conta removida; teste de preservação financeira é fraco: o aluno de teste não tinha pagamentos; a preservação é coberta pelos testes SQL) |
| F15 | Botões Google/Apple presentes | PASSOU (presença); login social efetivo: PENDENTE DO DONO |
| F16 | Detalhe de pagamento pendente: botão "Informar imposto" (novo) | PASSOU: sem valor padrão, negativo/acima do bruto recusados no cliente, confirmação, concilia via `admin_reconcile_payment_tax`, não-admin recebe 42501; P0050 do servidor (nulo, acima do bruto, taxa ainda estimada) tem mensagem própria; textos pt/en/es; `test/features/portal/payment_tax_dialog_test.dart` |

## Defeitos encontrados e corrigidos
1. `/admin` gerava GoException (rota inexistente) — redireciona para `/partners`.
2. Convite de professor: com `email_verification_required=true` (produção) o professor nunca passava do login (prova de e-mail ausente). Latente em produção. Migration `20261231000300_invite_email_proof` (+ rollback + teste).
3. Professor que digitava URL administrativa via shell sem dados; agora vai para o portal do professor.
4. Não havia como o aluno autorizar o acompanhamento nem consentimento de responsável: `20261231000200_guardian_consent` (token sha256, 7 dias, 1 pendente por aluno, limite 5/24h, revogável pelo mesmo link, auditado), Edge `guardian-consent-request` (SUBSTITUÍDA na 1.3.1 por `guardian-authorization`; a migration 20261231000200 já está aplicada em produção e foi migrada por 20270101000200), página `/responsavel` (hoje única: `GuardianPortalPage`), cartão "Acompanhamento pelo professor" em Minha conta.
5. `payouts` aceitava DELETE/TRUNCATE: `20261231000100_payouts_hardening` (só INSERT como `paid`; UPDATE só `paid -> reversed` com motivo, demais colunas imutáveis; DELETE/TRUNCATE bloqueados; TRUNCATE também no `commission_ledger`). Reversão legítima segue funcionando (F11) e foi testada sob concorrência.
6. Lacuna de UI: conciliação de imposto pendente só pelo RPC — botão "Informar imposto" (F16).

## Pendente do dono / do coordenador
- **Aplicar em produção** (nada foi aplicado): migrations `20261231000100`, `20261231000300` (independentes das 20261230000101/102) e, se quiser o fluxo de menores, `20261231000200`; fazer backup antes (payouts em produção está vazio). Deploy do web e da Edge `guardian-consent-request`.
- **E-mail do responsável em produção**: secrets `RESEND_API_KEY` e `GUARDIAN_MAIL_FROM` (domínio remetente verificado). Sem eles a função responde 503 `mail_unavailable` e a UI informa indisponibilidade.
- **Google/Apple Sign-In**: botões presentes; falta homologar com provedores reais: Google (Client ID/Secret web no Supabase Auth, URIs de redirecionamento do projeto e do site) e Apple (Services ID, Team ID, Key ID e chave .p8 no Supabase Auth, domínio/return URL). Exige conta do dono.
- **OTP real em produção** (e-mail via SMTP do projeto) e login do professor Samara real: não testados em produção por regra (sem contas reais). O OTP real foi homologado com GoTrue real + Mailpit.
- Concorrência: 26 verificações OK, 0 falhas (`concorrencia_portais.py`); suite SQL local toda PASSOU.

## Perfil e senha do portal (admin e professor) — 01/12/2026

**Entrega.** Menu da conta no canto superior direito (avatar com iniciais, nome, "Administrador" / "Professor parceiro", seta; no celular só avatar e seta) com *Meu perfil*, *Alterar senha* e *Sair da conta*. Rotas `/partners/profile` e `/partners/password` (liberadas também ao professor encerrado/suspenso: `partnerMayOpen`). Textos pt/en/es no padrão do portal (`PortalStrings`), tema claro/escuro. Código: `lib/features/portal/presentation/widgets/account_menu.dart`, `pages/account_pages.dart`, `PortalApi.updateMyName/changePassword`.

**Meu perfil.** Nome completo (editável), e-mail (somente leitura), tipo de conta, status da parceria (professor), Premium (`get_my_access`: ativo/inativo, prazo) e idioma (o mesmo seletor do portal; é preferência do navegador/aparelho, não vai ao banco). Só o nome é gravado, pela RPC `update_my_profile_name` (migration `20261231000600_portal_profile.sql`, aditiva, + `supabase/rollbacks/...down.sql`): `security definer`, `search_path = public, pg_temp`, usa só `auth.uid()`, nome de 2 a 80 caracteres, `execute` apenas para `authenticated`. Papel, parceria, comissão e permissões vivem em `app_admins`/`partners`, travadas sem acesso direto; o nome de divulgação do professor (`partners.display_name`) não muda por aqui. Teste SQL novo `supabase/tests/local/test_portal_profile.sql` (anon não executa; nome inválido recusado; professor não altera comissão/status, não vira admin, não lê `app_admins`, não reatribui parceria; perfil de outro usuário e parceria intactos). Migration aplicada em produção (aditiva).

**Alterar senha.** Senha atual, nova e confirmação, cada uma com mostrar/ocultar; as validações do cliente espelham a política do projeto (lida da Management API, só leitura: `password_min_length = 8`, sem caracteres obrigatórios, HIBP desligado) e as mensagens do GoTrue (`invalid_credentials`, `weak_password`, `same_password`, limite de taxa, rede). Fluxo: `signInWithPassword(email, senhaAtual)` na própria sessão do portal (prova a senha atual e cria uma sessão **nova**) seguido de `updateUser(password)`.
- O projeto tem `security_update_password_require_reauthentication = true` (Minha conta do app usa código por e-mail). O GoTrue dispensa esse requisito quando a sessão foi criada há menos de 24 h, que é o caso logo após o `signInWithPassword`; por isso **não há OTP** nem foi desligada configuração alguma (nada global foi alterado; `mailer_notifications_password_changed_enabled` segue ligado: o usuário recebe o e-mail "sua senha foi alterada").
- Medido em produção (usuário descartável): ao trocar a senha o GoTrue **encerra todas as outras sessões** da conta e preserva a que fez a troca. Por isso a sessão usada é a recém-criada pelo `signInWithPassword` (a antiga seria derrubada). Resultado: o portal onde se trocou continua logado; nas outras sessões (outros navegadores, Android, iOS) o refresh token é revogado (`/auth/v1/token` 400, `/auth/v1/user` 403) e elas **saem no próximo refresh**; o access token delas ainda é aceito pelo PostgREST até expirar (`jwt_exp = 3600 s`, no máximo 1 h). A senha nova vale para portal, Android, iOS e Web (mesma conta Supabase Auth); a antiga é recusada.
- A senha só existe nos campos e na chamada ao Auth: nunca em tabela, log ou storage. Não há função administrativa nem troca de senha de terceiros.
- Conta só com Google/Apple (sem senha) não tem senha atual: o caminho é "Esqueci minha senha" na entrada (admins e professores do portal entram por e-mail e senha).

**Homologação em produção** (`https://aprovaura.lucksrei.com`, build publicado por `deploy.yml` a partir do commit `4367cc4`), com contas de teste próprias (`qa-perfil-*@aprovaura-qa.test`, uma administradora e um professor parceiro) criadas por Admin API/SQL e **removidas ao final** (auth, `app_admins`, `partners`, `profiles`; só o `audit_log`, imutável por desenho, guarda o rastro). Nenhum usuário real foi tocado (a Margarete não foi alterada). Roteiro `tool/qa/ui_perfil_senha.py` (Chrome/Playwright, digitação nos campos reais). **35 verificações, 0 falhas** (as mesmas 35 passaram antes no build local apontado para produção). Para professor e administrador: login; cabeçalho com nome e rótulo; menu com os 3 itens; Meu perfil (e-mail, tipo, Premium, idioma e, no professor, status da parceria); edição do nome e nome curto sinalizado; Alterar senha: nova curta e confirmação divergente, senha atual errada recusada, mostrar/ocultar, nova igual à atual sinalizada, troca com sucesso, sessão atual continua válida, login com a nova senha, **senha antiga rejeitada**, Sair da conta leva ao login. Evidências (42 capturas): `docs/qa/evidencias/perfil-senha/` — 1280 px pt claro (fluxo completo), 390 px pt claro e en escuro, 820 px es claro, 1280 px en escuro (perfil, senha e menu aberto).

**Verificações.** `flutter analyze`: nenhum aviso novo (41 `info` preexistentes); `flutter test`: 1250 testes passaram (novos: `test/features/portal/account_test.dart`; `partner_route_guard_test.dart` com as duas rotas); suíte SQL completa em container próprio (`pgtest_perfil`): todas PASSARAM, incluindo `test_portal_profile.sql`. Nenhuma Edge Function foi alterada (sem deno).

**Limitações.** O idioma não é guardado na conta (só no navegador/aparelho). Quem entrou só por Google/Apple não troca senha por aqui. As outras sessões só saem no próximo refresh (o access token delas vale até 1 h). O e-mail da conta não é editável. Não testado: Android/iOS reais com a senha nova (o mecanismo é o mesmo Auth; validado por login REST com a nova senha e recusa da antiga).
