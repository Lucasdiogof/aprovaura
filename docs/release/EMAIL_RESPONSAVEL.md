> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# E-mail do responsável (menores) — estado e passos do dono

Data: 01/12/2026 · Branch `feat/1.3.1-email` · Edge `guardian-authorization` · Projeto Supabase `cesuqfgrtcitatxvokez`.

## 1. O que existe (levantado, somente leitura)

| Item | Estado |
|---|---|
| Auth do Supabase (aura) | SMTP próprio: `smtp.resend.com:465`, usuário `resend`, remetente `AprovaAura <no-reply@lucksrei.com>`, senha configurada (valor não legível pela API). Limite de e-mails do Auth: 15/hora. |
| Domínio | `lucksrei.com`: DKIM do Resend presente (`resend._domainkey`), subdomínio de retorno `send.lucksrei.com` com MX e SPF do Resend. Logo o domínio está verificado/operante para envio (o Auth já envia por ele). |
| SPF raiz | `v=spf1 include:_spf.mx.cloudflare.net ~all` (só Cloudflare Email Routing; o Resend usa o subdomínio `send.`, então não precisa mudar). |
| DMARC | **Ausente** (`_dmarc.lucksrei.com` sem TXT). |
| Secrets do projeto aura (nomes) | Não existem `RESEND_API_KEY` nem `GUARDIAN_MAIL_FROM`. Sem eles, `sendMail` devolve falso e o pedido responde **503 `mail_unavailable`** (seguro; o pedido é cancelado). |
| Cofre local | Chaves Resend existem só para `unassigned`, `jardim` e `planta`. **Nenhuma é do aprovaura** e não há `shared_with` incluindo o aprovaura. Por regra do cofre (correspondência inequívoca), não usei nenhuma e não configurei os secrets. |

## 2. O que o dono precisa fazer (exato)

1. Resend (resend.com, conta que contém o domínio `lucksrei.com`): **API Keys > Create API Key**, nome `aprovaura-guardian`, permissão **Sending access**, domínio **lucksrei.com**. Copie a chave (aparece uma vez).
2. Salve no cofre (sem colar no chat): `vault.ps1 add --service resend --project aprovaura --environment production --purpose api-key --stdin`.
3. Supabase > projeto aura > **Edge Functions > Secrets** (ou `supabase secrets set --project-ref cesuqfgrtcitatxvokez`):
   - `RESEND_API_KEY` = a chave do passo 1
   - `GUARDIAN_MAIL_FROM` = `AprovaAura <no-reply@lucksrei.com>`
4. (Recomendado, não bloqueia) DNS do Cloudflare, registro **TXT**, nome `_dmarc`, valor `v=DMARC1; p=none; rua=mailto:no-reply@lucksrei.com`. `p=none` só monitora e não afeta a entrega dos outros produtos Lucksrei; endureça depois de observar os relatórios.
5. Publicar a função: `supabase functions deploy guardian-authorization --project-ref cesuqfgrtcitatxvokez` (verify_jwt=false já está no `config.toml`).
6. Teste controlado: no app, com uma conta de teste, peça autorização informando uma caixa SUA como responsável; confirme a chegada dos e-mails (pedido, decisão, revogação, exclusão) e que o link abre `/responsavel`.

Com a chave e o remetente configurados, nada mais muda no código.

## 3. Limites do plano gratuito do Resend (conferir no painel)

Referência pública: 3.000 e-mails/mês e 100/dia, 1 domínio no plano gratuito (o domínio já é usado). Cada pedido do menor consome 1 e-mail, cada decisão/revogação/exclusão mais 1. O Auth do aura consome da mesma cota. Sem custo adicional; se a cota acabar o envio falha e o app recebe 503 (sem cobrança automática).

## 4. Modelos

Código: `supabase/functions/_shared/guardian_mail.ts` (`guardianMail(kind, lang, link, days)`; atalhos `requestMail`, `doneMail`, `revokedMail`, `deletedMail`). Prévias: `docs/release/email_previews/{use,academic,done,revoked,deleted}_{pt,en,es}.html` (regerar com `guardian_mail_preview.ts`).

| Tipo | Quando | Link |
|---|---|---|
| `use` | pedido sem compartilhamento com professor | botão para `/responsavel?lang=..#t=TOKEN`, validade 7 dias |
| `academic` | pedido com acompanhamento acadêmico (duas autorizações separadas) | idem |
| `done` | decisão registrada | gerenciar |
| `revoked` | autorização revogada pelo link | gerenciar |
| `deleted` | conta excluída pelo link | sem link |

Regras: assunto curto (`AprovaAura: ...`), PT/EN/ES, HTML em tabelas com CSS inline e cores claras fixas (cartão com fundo próprio, seguro em modo escuro), versão texto, orientação para ignorar se não reconhecer, links de Privacidade (`aprovaura.lucksrei.com/privacidade`) e Termos (`lucksrei.com/projects/aura/terms/`, único endereço de termos confirmado; a exclusão é feita pelo próprio link do e-mail). Sem senha nem dado acadêmico/financeiro; o token vai no fragmento do link.

Falha do provedor ou ausência de secrets: `sendMail` devolve falso, o pedido é cancelado e a API responde 503 `mail_unavailable` sem detalhe do provedor. E-mails de confirmação (decisão/revogação/exclusão) são melhor esforço e nunca falham a ação.

## 5. Homologação

- Testes Deno (`deno test --allow-env supabase/functions/_shared/guardian_mail_test.ts`): 8 passam (15 combinações tipo x idioma, assuntos distintos, links, validade, legais, escape, sem segredos, falha do provedor).
- Envio real: **não realizado** (sem chave Resend do aprovaura; não enviei a nenhuma caixa). Pendente após o passo 3.
