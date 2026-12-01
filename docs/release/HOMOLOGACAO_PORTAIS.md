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
