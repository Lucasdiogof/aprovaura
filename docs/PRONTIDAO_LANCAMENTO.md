# Prontidão de lançamento — AprovaAura (30/11/2026)

Avaliação com leitura de produção (somente leitura, `cesuqfgrtcitatxvokez`; QA = produção) e testes locais. Nada foi escrito em produção, nenhum usuário criado, nenhum serviço pago acionado, nenhuma cobrança feita. Legenda: **FEITO** (implementado), **VERIFICADO** (rodei nesta sessão), **PENDENTE** (nosso), **DONO** (só o dono resolve).

## 0. Veredito
**NO-GO comercial.** O produto de estudo está estável; o modelo comercial segue desligado de propósito (`enforcement_enabled=false`, `launch_marker` nulo, provedores de pagamento `enabled=false`, IA de redação desligada). Bloqueios: endereço do controlador (publicar Termos), contas/produtos nas lojas, decisão jurídica sobre menores, e homologação financeira real (Pix real/relatórios).

## 1. Professores parceiros
Testes rodados em Postgres descartável (Docker, migrations até `20261213`; produção intocada):

| Teste | Resultado |
|---|---|
| `tool/db/partner_program_tests.py` (convite/promoção, código, vínculo, vínculo tardio sem retroativo, Premium do professor, Pix/conta, comissões, repasses, estorno, auditoria, permissões) | **95/95** |
| `tool/db/sql_tests.py` (financeiro, conciliação, compartilhamento, permissões) | **84/84** |
| `tool/db/concurrency_tests.py` (sessões simultâneas, saldo nunca negativo, repasse idempotente) | **22/22** |
| `tool/db/google_reconcile_tests.py` | **23/23** |
| `tool/db/email_activation_tests.py` | 12/13 (1 falha em fixture do caso "legado digita o código"; regra de produção não afetada, ver §8) |
| `tool/qa/e2e_parceria.py` (portal admin+professor via Edge Function e JWT real) | **NÃO executado**: exige a pilha local `aura-qa` com portas publicadas (as portas 56321/56322 não estão mapeadas e o Supabase CLI não está instalado). Última execução registrada em `docs/qa/RESULTADOS.md` (REST 103/103) |

Os 3 testes SQL falhavam por **fixtures defasadas** (não por bug do banco): `is_admin` passou a exigir prova de e-mail (`owner_attest_email`, migration 20261125), chave Pix `random` agora precisa ser UUID, professor ativo não é indicável (P0026, migration 20261210), trial só nasce com `confirmation_sent_at`. Corrigi os scripts (`tool/db/*`) e o stub de `auth.identities` em `empty_db_check.sh`.

Estado em produção (leitura): 1 parceiro ativo (Samara, `SAMPROF`) e 2 vínculos preservados; comissão padrão 50%; `partner_payout_accounts` e método Pix/conta existem; compartilhamento de desempenho só por elegibilidade verificada (0 elegíveis).

Lacunas: (a) E2E de portal/Edge Function não reexecutado hoje (precisa da pilha local); (b) agendamento da conciliação e do `purge_trial_identity_grants` inexistente (`pg_cron`/`pg_net` não instalados, de propósito); (c) importador de relatório real (Apple/Google/MP) validado só com formato suposto; (d) repasse real nunca executado (0 payments); (e) vínculo com professor ativo hoje: 1 professor, a tela de busca já funciona.

## 2. Pagamentos e Premium
Revisão das funções `payments-apple`, `payments-google`, `mp-checkout`, `mp-webhook`, `payments-reconcile` (todas no ar, `verify_jwt=false` com validação no código) e do lado Flutter.

- **VERIFICADO**: Deno `_shared` **69/69** (assinatura HMAC do MP, eventos Apple, processadores Google/MP, chaves); Flutter `payments/paywall/access/portal` **46/46** (acesso offline/5xx nunca estende acesso vencido, reaceite legal); `edge_smoke` em produção **19/19** recusam sem credencial.
- **Idempotência**: tudo passa por `payments_ingest_event` (event_id único), Pix com `X-Idempotency-Key`, conciliação reaplica pelo mesmo caminho; concorrência 22/22.
- **Preços/trial**: catálogo em produção: mensal R$ 19,90 (Apple, Google, MP); anual R$ 190,00 no Google e MP, **R$ 189,90 na Apple** (Apple não tem ponto de preço de R$ 190,00; decisão aceita em 25/11). Trial 72 h: só no servidor, após prova de e-mail, 1 por identidade; `trial_hours=72`.
- **Renovação/cancelamento**: Apple Sandbox oficial (compra, renovação, troca, cancelamento, notificações V2, isolamento); Google Play em emulador (compra, carência, retenção, estorno, restauração); MP sandbox (cartão recorrente + webhook HMAC). Detalhe em `docs/qa/*_HOMOLOGACAO.md`.
- **Sandbox Mercado Pago hoje**: credenciais sandbox existem no cofre, mas **não repeti o fluxo**: as Edge Functions publicadas gravam em produção (QA=produção), e o fluxo já está homologado e documentado; repetir só poluiria registros financeiros. Pix e reembolso no sandbox continuam com 401 do MP (só mocks).
- **Acesso online/offline**: TTL offline 168 h (usuário) / 24 h (staff); sem rede e sem histórico segue aberto; com modelo ligado exige conexão após vencer. Coberto por testes.
- **Cobertura fraca no Flutter**: `payments_repository_impl` e `payments_cubit` sem teste unitário (só `pix_payment_panel_test` e `paywall_frame_test`). PENDENTE (nosso, baixo risco).
- **Pontos de atenção no código**: `mp-checkout` cria o Pix no MP antes de gravar `mp_pending_charges` (falha entre os dois deixa cobrança órfã que expira em 30 min; sem dano); conciliação periódica depende de agendador que não existe (só na ativação).
- **Depende das lojas/dono**: Apple (nova versão com assinaturas, localização/imagem/captura do grupo, backup do `.p8`, Small Business Program, nível do produto); Google (ativar base plans, RTDN não usado, compra de teste com 2ª conta, Cloud sem faturamento); MP produção (decidir app, segredo do webhook, 1 Pix real mínimo, relatório de liberações).

## 3. Correção de redação por IA (DESATIVADA — não habilitei)
Estado verificado: `essay_ai_providers` = google/groq/cloudflare, todos `enabled=false`; secrets de provedores presentes; `ESSAY_AI_PROVIDER=disabled` (falha fechada, responde 503 antes de debitar cota); `essay_daily_limit=3`.
- **Pronto/testado**: edge function `evaluate-essay` v38 com fallback multi-provedor e breaker, idempotência, cota 3/dia no banco, prompt sem identificadores, homologação técnica com redações sintéticas (26/11, custo R$ 0), testes SQL de IA (`essay_ai_sql_tests.sql`), fichas das lojas **não anunciam** IA.
- **Pendente para habilitar**: (1) parecer jurídico sobre menores (LGPD art. 14, ECA Digital) e transferência internacional (Groq/Cloudflare, DPA); (2) confirmar plano Free da Cloudflare e se divide a cota de 10 mil neurons/dia com o `studio-worker` do Beard; (3) RIPD simples; (4) avisos no app e na Política (envio a terceiros, nota estimada) e rever Data Safety/App Privacy ao ligar; (5) restaurar o texto de IA nas fichas; (6) fila/limite global: hoje não há fila assíncrona, o teto é a cota gratuita dos provedores (decidir o que mostrar quando esgotar); (7) autorização do dono (ligar provedores + `ESSAY_AI_PROVIDER=multi`).

## 4. Google — verificação de marca e documentos legais
- Verificado hoje: `lucksrei.com/projects/aura/`, `/privacy/`, `/support/`, `/data-deletion/` respondem 200. **`/terms/` responde 404** (exigido pelo documento de marca): a publicação das páginas geradas ainda não foi feita. No banco só existe `privacy` (2026-09-28) em `legal_documents`; **Termos não publicados** (EULA padrão Apple até lá).
- Pronto: logotipo 120x120, páginas PT/EN/ES, gerador `python tool/legal/publish_site.py --address "<endereço>" [--push]`.
- **DONO**: endereço do controlador (único marcador faltante); Search Console (TXT no DNS da `lucksrei.com` por Cloudflare); Google Auth Platform > Branding (nome, e-mail, URLs, domínios `lucksrei.com`/`supabase.co`, público Externo, **Em produção**); clicar "Verificar marca"; decidir texto de menores <12 e ausência de prazo fiscal numérico; DMARC `_dmarc.lucksrei.com`; revisão por advogado (opcional, recomendada). **A Redirect URL temporária `http://127.0.0.1:8099/` AINDA está na lista permitida do Auth** (verificado hoje): remover ao fim da homologação do Google (autorização do dono; é mudança de configuração de produção, não feita por mim).

## 5. Lojas (sem publicar)
Docs existentes: `docs/store-listings/{apple,google}/{pt-BR,en,es}.md`, `REVISORES_E_CHECKLISTS.md`, `docs/release/{MATRIZ_DADOS_PRIVACIDADE,INFO_ASSINATURAS,PENDENCIAS_EXTERNAS}.md`, `docs/screenshots/{pt-BR,en,es}` (18 por idioma).

| Requisito | Estado |
|---|---|
| Fichas PT/EN/ES, sem anunciar IA | FEITO |
| Exclusão de conta no app (Perfil) + web `/data-deletion/` | FEITO; link web 200 |
| Restaurar compras; descrição da assinatura | FEITO |
| `PrivacyInfo.xcprivacy`; Billing Library 9.1; target 36; iOS target 15 | VERIFICADO em repo (conferir no binário final) |
| Revogação Apple na exclusão | FEITO (função no ar), não exercida com Apple real |
| Versão: `pubspec` 1.2.0+11 (checklist cita 1.0.4+7, desatualizado) | PENDENTE: atualizar checklist; builds só sob pedido (AAB/IPA não gerados) |
| Conta demo de revisão (sem admin, e-mail confirmado) | DONO cria/guarda senha |
| App Privacy (Apple) e Data Safety (Google) | PENDENTE no console; rótulos propostos em `REVISORES_E_CHECKLISTS.md` §3-4; **incluir login Google/Apple e identificador hasheado de provedor** (não constava) |
| Classificação etária (Apple, IARC) | DONO responde o questionário (classificação indicativa, não exige maioridade); público-alvo: todas as idades. Ver `docs/release/GOOGLE_PLAY_DECLARACOES.md` e `APPLE_POS_APROVACAO.md` |
| Screenshots (iPhone 6,9", iPad 13", Play) | acervo existe; DONO escolhe/gera por loja |
| Revisão sem paywall visível (`enforcement` off) | DONO decide opção (a)/(b)/(c) do checklist §1.4 |
| Assinaturas: Apple (nova versão), Google (rascunho) | DONO |

## 6. Apple — login e roteiro de homologação
**Configuração verificada (somente leitura, sem imprimir segredos):** provedor Apple **ATIVO** em produção (`external_apple_enabled=true`; atenção: os docs de 30/11 ainda dizem "desligado"); Client IDs `com.lucasdiogof.aprovaura.signin` (Services ID) + `com.lucasdiogof.aprovaura` (bundle); secret JWT do provedor definido; Secrets das funções presentes (`APPLE_SIGNIN_TEAM_ID/KEY_ID/PRIVATE_KEY/SERVICES_ID`, `APPLE_TOKEN_ENC_KEY`); `apple-token-store` v3 e `delete-account` v23 implantadas; `apple_signin_tokens` com 0 linhas; identidades em produção: e-mail 13, google 2, **apple 0** (nunca testado de verdade). Manual linking off; autoconfirm off; Private Email Relay cadastrado pelo dono. Testes Deno da cifra/JWT/revogação passam; **nunca testado contra a Apple real**.
Riscos: (1) o **client secret JWT do provedor expira em ≤ 180 dias**: anotar a data de geração e renovar (`apple-client-secret.ps1`), sem isso Android/Web quebram; (2) se `apple-token-store` falhar no login, a exclusão segue sem revogar (aceito, mas pode ferir 5.1.1(v)); (3) Apple pode não devolver e-mail/nome após a 1ª autorização.

**Roteiro com a conta do dono (iPhone com build 1.2.0 e depois Web/Android):**
1. iOS nativo: Entrar com Apple (conta nova, "Compartilhar e-mail") → deve cair em "Complete seu cadastro" (nome, usuário, aceites, professor opcional) → onboarding.
2. Sair e repetir com "Ocultar meu e-mail": mesma jornada; confirmar que o e-mail de código chega pelo relay.
3. Web/Android (OAuth): entrar com a mesma Apple ID → mesma conta (mesmo `user.id`).
4. Em Minha conta, conferir "Criar senha" e professor vinculado tardio.
5. Excluir a conta pelo Perfil: deve revogar na Apple (Ajustes > ID Apple > Entrar com Apple: o app some) e apagar a conta; se der 502, a conta permanece e dá para tentar de novo.
6. Rodar a verificação abaixo após cada passo.

SQL somente leitura (SQL Editor; trocar `<EMAIL>` ou usar o id):
```sql
-- após os passos 1-3
select u.id, u.email, u.created_at, u.email_confirmed_at, array_agg(i.provider order by i.provider) as provedores
from auth.users u left join auth.identities i on i.user_id = u.id
where u.created_at > now() - interval '1 day' or u.email = '<EMAIL>' group by u.id;
select user_id, completed_at is not null as completo from social_signups order by created_at desc limit 5;
select user_id, method, verified_at from email_verifications order by verified_at desc limit 5;
select user_id, client, length(token_enc) > 0 as token_guardado, updated_at from apple_signin_tokens;   -- esperado: 1 linha, client native ou web
select source, state, ends_at from entitlements where user_id = '<USER_ID>';                              -- trial 72h só se launch_marker definido (hoje nulo = sem trial)
-- após o passo 5: as três consultas abaixo devem retornar 0 linhas
select 1 from auth.users where id = '<USER_ID>';
select 1 from apple_signin_tokens where user_id = '<USER_ID>';
select 1 from social_signups where user_id = '<USER_ID>';
```

## 7. Login Google (contexto)
Ativo em produção; pendente a homologação final do dono com a conta Oblivion (refazer cadastro) e a verificação de marca (§4).

## 8. O que alterei nesta sessão
Só scripts de teste/infra local: `tool/db/{partner_program_tests,sql_tests,concurrency_tests,google_reconcile_tests,email_activation_tests}.py` (fixtures alinhadas às migrations atuais) e `tool/db/empty_db_check.sh` (stub `auth.identities`) + este documento. Sem migrations, sem alteração de produção. Resíduo: `email_activation_tests.py` caso 3 (legado) segue falhando por fixture; não investigado. `empty_db_check.sh` com o conjunto base padrão só aplica migrations até `20261213` (as seguintes exigem tabelas de i18n/dossiês não incluídas nos arquivos base); para as demais use `supabase/tests/local/run_migrations.py`.

## 9. Lista ÚNICA de decisões/ações do dono
**A. Jurídico/documentos (bloqueia Termos, Google e lojas)**
1. Informar o endereço do controlador (rodar `publish_site.py --address ... --push`; hoje `/terms/` dá 404).
2. Aprovar o texto sobre menores <12 e a ausência de prazo fiscal numérico (ou perguntar ao contador); decidir idade mínima e assinatura por menores; consulta pontual com advogado (menores/ECA Digital, IA, Termos, CDC art. 49).
3. Definir o método de verificação para compartilhar desempenho de menores com professor (hoje ninguém compartilha).

**B. Consoles Google/DNS**
4. Search Console (TXT no DNS), Google Auth Platform > Branding > Em produção > Verificar marca; criar DMARC `_dmarc.lucksrei.com`.

**C. Apple**
5. Backup do `.p8`; anotar a data do client secret JWT e lembrete de renovação (≤ 180 dias); homologar o login Apple com o roteiro do §6; App Store Connect: grupo/produtos (localização, imagem, captura), Small Business Program, nova versão com assinaturas, App Privacy, classificação etária, conta demo.

**D. Google Play**
6. Ativar base plans, compra de teste com 2ª conta, Data Safety, IARC, público-alvo, conta demo; decidir manter sem RTDN (conciliação periódica cobre).

**E. Mercado Pago / financeiro**
7. Escolher a aplicação de produção, copiar o segredo do webhook ao cofre, autorizar 1 Pix real mínimo; baixar 1 relatório de liberações (MP) e 1 de cada loja para validar o importador; abrir chamado no MP sobre 401 de Pix/reembolso no sandbox.

**F. Ativação (só após A–E)**
8. Autorizar `pg_cron`/`pg_net` e o agendamento da conciliação e do `purge_trial_identity_grants`; decidir `launch_marker`, `enforcement_enabled`, e-mail obrigatório e `min_version_*`; escolher como o revisor das lojas verá o paywall.

**G. IA de redação (opcional, não bloqueia)**
9. Parecer sobre menores/DPA; confirmar plano Cloudflare; aprovar RIPD e avisos; só então autorizar ligar os provedores.

**H. Outros**
10. Escolher PITR (pago, desligado), plano pago do Resend se passar de ~60 cadastros/dia, e autorizar a remoção da Redirect URL `http://127.0.0.1:8099/` do Auth ao fim da homologação do Google.
