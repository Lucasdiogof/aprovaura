> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# Adequação para menores — Aprovaura 1.3.1

Branch de integração `feat/1.3.1` (merge de `feat/1.3.1-menores`, `-ia` e `-lojas` sobre a main 593e7a2). **Nada foi publicado, enviado ao remoto ou aplicado em produção.** Base legal e das lojas: `FAMILIAS_REQUISITOS_OFICIAIS.md` (pesquisa em fontes oficiais; não é parecer jurídico).

## Integração final (branch `feat/1.3.1-final`, 01/12/2026)
Mescla de `feat/1.3.1` + `-backend` + `-flutter` + `-email` + `-legal-lojas` + `origin/main` (portal Meu perfil/Alterar senha, migration `20261231000600`). Um único conflito de texto (`lib/core/router/app_router.dart`, imports: ficou `account_pages.dart` da main e sem `GuardianConsentPage`, removida na unificação); `guardian-authorization/index.ts` mesclou sem conflito e contém rate limit (`guardian_public_check`), escopo `ai` (`decide` com `ai`, `set_scope`) e os envios de e-mail por tipo (`requestMail/doneMail/revokedMail/deletedMail`). As migrations 2027* ficam depois de `20261231000600`; `app_pre_request` (20270101000100) contém o gate Premium (PT402) e o gate de idade (PT403). Nenhuma migration já aplicada foi editada.

**Escopo de IA ponta a ponta.** O servidor devolve `needs_ai`/`ai_granted` (`get_my_age_status`, `guardian_status`) e aceita `ai` em `decide` e `set_scope('ai')`. Agora:
- Página `/responsavel` (`GuardianPortalPage`): quando `needs_ai`, mostra a caixa **"IA de correção"** (pt/en/es), opcional e desmarcada, com o aviso de que é **separada do uso do app e do compartilhamento com o professor**; autoriza junto da decisão (`ai: true`) e, depois, revoga/autoriza por `set_scope('ai')`. Sem `needs_ai` a caixa não aparece. Marcar só a IA não habilita o botão quando o uso é obrigatório.
- App: `AgeStatus` e `GuardianView` leem `needs_ai/ai_granted`; Minha conta (`GuardianAccountSection`) ganhou a linha "Correção de redação por IA" com "Pedir autorização". Esse botão e o atalho de `EssayAiAccessNote` (tela da redação) abrem o MESMO pedido (`showGuardianRequestSheet`: mesma edge, mesmo e-mail, mesmo link) com texto próprio de IA (`aiGuardianIntro`); o responsável decide na caixa acima.
- Testes novos (4) em `test/features/age/age_pages_test.dart`: caixa ausente sem `needs_ai`; presente, separada e desmarcada; `ai=true` no decide e `scope ai false` ao revogar; parse de `needs_ai/ai_granted`.
- Limitação: o e-mail de pedido ainda descreve só uso/compartilhamento (a caixa de IA aparece na página que o link abre); citar a IA no texto do e-mail é opcional e não foi feito.

**Marcadores legais.** `CONDICIONAL-IA18` e `CONDICIONAL-UI` resolvidos nos 3 idiomas (Política e Termos): corte 18 no servidor (`age_policy.ai_guardian_below = 18`), cartão "Acompanhamento pelo professor" e e-mail de confirmação ao responsável existem. Restam `CONDICIONAL-ZDR` e `CONDICIONAL-TERRITORIO` (dependem do dono; `tool/legal/build_site_pages.py --check` continua bloqueando a publicação, de propósito). Lista do dono: `PENDENCIAS_DO_DONO.md`.

**Resultados (container próprio `pgtest_final`, nada remoto):** `flutter analyze` 41 infos (0 erro/aviso; as mesmas da main); `flutter test` **1303 passaram**; SQL `run_all_tests.py` **22 arquivos, todos PASSOU, 630 asserções** (inclui `test_age_gate_matrix` 39, `test_guardian_abuse` 39, `test_essay_ai_minors_reports` 40, `test_menores` 57, `test_portal_profile` 15); `deno test supabase/functions` 90 ok; `deno check` das 10 edges ok; `tool/qa/concorrencia_guardian.py` passou (13 verificações); `tool/qa/migration_rehearsal.py` passou (A1-A2, B1-B3, 25+6 asserções).

## Ordem exata de publicação (NADA executado; cada passo só com ok do dono)
1. **Backup** do banco (`tool/qa/backup_131.py` ou dump do projeto), guardado fora do repositório.
2. **Migrations**, uma por vez, no SQL Editor (não transacional; se falhar, rodar o `.down` dela e das anteriores na ordem inversa): `20270101000100_menores_cadastro_assistido` (0100), `20270101000200_guardian_unify` (0200), `20270102000100_essay_ai_minors_gate_and_reports` (0102). Antes, conferir que `20261231000600_portal_profile` já está em produção (a main já a aplicou).
3. **Secrets** das edges: `RESEND_API_KEY`, `GUARDIAN_MAIL_FROM`; opcionais `GUARDIAN_PAGE_BASE`, `GUARDIAN_IP_SALT` (e DMARC do domínio).
4. **Edges**: `guardian-authorization` e `evaluate-essay` (e as que usam `_shared/common.ts`: `delete-account`, `mp-checkout`, `payments-*`). Remover `guardian-consent-request` depois.
5. **Web** (build com a página única `/responsavel`, com a caixa de IA) ANTES de ativar qualquer portão.
6. **Homologação do fluxo real** (humana): conta de 10 anos, pedido, e-mail chegou, link, autorizar uso/compartilhamento/IA, revogar cada escopo, excluir; redação de menor bloqueada sem `ai` e liberada com `ai`.
7. **Legais**: resolver `ZDR` e `TERRITORIO`, revisão humana/advogado, `build_site_pages.py --check` limpo e executar `docs/legal/ATIVACAO_2027-01-15.md` (nova versão, novo aceite) só com web/app no ar.
8. **Builds** (só por pedido): Android versionCode 13 / 1.3.1 e iOS/Mac (capability Declared Age Range, `PrivacyInfo.xcprivacy`).
9. **Lojas**: Play (público-alvo, Data Safety, IARC, ficha) e Apple (App Privacy, questionário até 12/01/2027, notas ao revisor); enviar.
10. **Aprovação** nas duas lojas e 1.3.1 disponível.
11. `admin_set_age_policy('{"unknown_blocked_since":"<data>"}')`.
12. Subir `min_version_android/ios/web` para 1.3.1 (`commercial_config`).
13. **Ativar a IA** (provedor/flag) só depois do item 5 de `PENDENCIAS_DO_DONO.md` (ZDR e suficiência da autorização do responsável).

## Estado integrado (feat/1.3.1)

**Fluxo do responsável UNIFICADO.** A main tinha um portal próprio (20261231000200: `guardian_consent_requests`, edge `guardian-consent-request`, página `/responsavel`, RPCs `service_create/peek/respond_guardian_*`) e a branch de menores criou outro. Ficou o modelo mais completo (menores: uso + compartilhamento separados, revogação por escopo, exclusão pelo responsável, token único de 7 dias):
- Uma rota pública: `/responsavel` -> `GuardianPortalPage`. Uma edge: `guardian-authorization`. Removidos: edge `guardian-consent-request`, `GuardianConsentPage` e as RPCs duplicadas.
- `20261231000200` (já em produção) **não foi editada**. A nova `20270101000200_guardian_unify.sql` migra os dados antigos para `guardian_requests/guardian_grants` **mantendo o token** (mesmo sha256): links já enviados por e-mail seguem válidos na página única (pendente = pendente; confirmado = escopo `share` concedido; revogado = `share` negado). `guardian_consent_requests` fica como legado somente leitura. Elegibilidade antiga (`method='guardian_consent'`) segue valendo para contas sem data; revogar o escopo pelo link a derruba.
- `authorize_adult_sharing` e `get_my_sharing_authorization` (cartão "Acompanhamento pelo professor") permanecem, agora sobre o modelo único; a data de nascimento de menor prevalece sobre a faixa declarada. No app, menor que pede o acompanhamento usa o MESMO pedido da conta (`showGuardianRequestSheet`), sem a antiga caixa de faixas/e-mail.
- Diferença de comportamento: antes, o "confirmar" do responsável já ligava o consentimento do aluno; agora ele só AUTORIZA (`share`) e o aluno liga no cartão (mais restritivo).
- Rebase de funções: `app_pre_request` da migration de menores foi refeito sobre o corpo de `20261230000102` (gate de conteúdo, exceção legada limitada, erro PT402 estruturado) + bloco de idade; `_share_eligible` (conta sem data) segue a regra de `20261229` (admin, adulto ou `guardian_consent`).

**IA de redação** (`20270102000100`): `_essay_ai_age_info(uid)` (mesma assinatura) deixou de ser stub e lê `user_birth`, `age_policy` e `guardian_grants`. Política: data conhecida = menor se < 18, autorizado se escopo `use` concedido OU idade >= `use_guardian_below` (16); sem data mas com faixa declarada = faixa de menor bloqueia, `adult` libera; sem nenhum dado = idade DESCONHECIDA, permitida (conta antiga) EXCETO se a política de corte (`unknown_blocked_since`) barraria a conta por falta de data (fail-closed). A IA continua `enabled=false`.

**Migrations a aplicar, em ordem** (todas depois de `20261231000500`): `20270101000100_menores_cadastro_assistido`, `20270101000200_guardian_unify`, `20270102000100_essay_ai_minors_gate_and_reports`. Rollbacks COMPLETOS em `supabase/rollbacks/` (testados em container). Revisão, mudanças e contratos do backend: `BACKEND_1_3_1.md`.

**Resultados da integração:** `flutter analyze` 41 infos (as mesmas da main, 0 erro/aviso novo); `flutter test` 1270 passaram; SQL (`run_all_tests.py`, container próprio, todos os arquivos) passam, inclusive `test_flags_commercial.sql` (51 asserções; a falha "compra Google ativa" relatada pelas branches era de base antiga), `test_study_sharing.sql` (46, inalterado), `test_menores.sql` (57), `test_guardian_consent.sql` (reescrito para a unificação, 19), `test_essay_ai_minors_reports.sql` (27); `deno test supabase/functions/_shared` 76 ok e `deno check` de `guardian-authorization` e `evaluate-essay` ok.

## Pendências do dono para publicar a 1.3.1 (ordem antiga; vale a Ordem exata de publicação acima)
1. **Backup** do banco; aplicar as 3 migrations acima (SQL Editor/CLI do projeto aura; nenhuma foi aplicada).
2. **Secrets** das Edge Functions: `RESEND_API_KEY`, `GUARDIAN_MAIL_FROM` (remetente verificado); opcionais `GUARDIAN_PAGE_BASE`, `GUARDIAN_IP_SALT`. Sem eles o pedido devolve 503 (seguro).
3. **Deploy das edge functions**: `guardian-authorization` (nova), `evaluate-essay`, e as que usam `caller()` (`_shared/common.ts`: `delete-account`, `mp-checkout`, `payments-*`). A `guardian-consent-request` já implantada pode ser removida do projeto depois que `guardian-authorization` estiver no ar.
4. **Web**: deploy do build que contém a página única `/responsavel` ANTES de ativar o portão de idade.
5. **Ativação gradual**: depois da 1.3.1 nas lojas, `admin_set_age_policy('{"unknown_blocked_since":"<data>"}')` e só então subir `min_version_android/ios/web` para 1.3.1 (`commercial_config`). Sem isso, contas novas de app antigo escapam da tela de idade.
6. **Versão**: `pubspec.yaml` proposto 1.3.1+13 (commit separado nesta branch). Gerar AAB/IPA só por pedido.
7. **Play Console**: público-alvo 13–15, 16–17, 18+ (fora de Famílias), reenviar IARC, Data Safety (data de nascimento, e-mail do responsável, envio da redação a IA), corrigir a inconsistência 18+ x 13+ nas declarações; ver `ANDROID_EDGE_TO_EDGE.md`.
8. **Apple**: seguir `APPLE_PROXIMA_VERSAO_PRONTO.md` (textos, notas ao revisor sobre `/responsavel`, age rating, Privacy Nutrition Label com data de nascimento e e-mail de contato; `PrivacyInfo.xcprivacy` já alinhado).
9. **Jurídico**: parecer sobre limiar 12–15, texto do responsável (`guardian_text_version = g1`), política para pedidos vencidos, IA com menores (LGPD arts. 14 e 33, ZDR na Groq), ECA Digital.
10. **Documentos legais da versão 2026-12-?? (nova)**: redigir (menores, responsável, `birth_date`, e-mail do responsável, retenção, revogação/exclusão, IA) e publicar com `publish_legal_version` SOMENTE depois de web/app no ar (exige novo aceite; usar a data real da publicação).
11. Revisão humana pt/en/es dos textos novos e teste ponta a ponta manual (criar conta, data de 10 anos, pedido, link do e-mail, autorizar, revogar `share`, excluir) — não executado.

## Decisões aplicadas
| Tema | Decisão |
|---|---|
| Idades permitidas | Todas. Nenhum corte 13+/18+. App não se declara infantil nas lojas. |
| Uso do app | Menores de **16** exigem autorização do responsável (`age_policy.use_guardian_below`, ajustável sem migration). <12: obrigação LGPD art. 14; 12–15: recomendação/melhor interesse (não é exigência do ECA Digital: o art. 24 está no capítulo de redes sociais). 16–17: sem portão de uso. |
| Compartilhar com professor | Autorização **separada** (`scope='share'`), exigida do responsável abaixo de **18** (`share_guardian_below`). Revogável sozinha, sem afetar o uso. |
| Método | Data de nascimento neutra + e-mail do responsável com link de uso único (7 dias) + declaração "maior de 18 e responsável" + registro (versão do texto, data, método, hash de IP) + e-mail de confirmação. É **esforço razoável** (LGPD art. 14 §5), **não prova** de que quem assinou é adulto; os textos públicos não devem dizer "verificado". Custo zero (Resend já usado pelo Auth). |
| Dados guardados | Só `birth_date` (precisa para saber quando a restrição acaba), sem documento/biometria. Token: só o hash. E-mail do responsável: apagado ao vencer/cancelar/substituir; some com a conta. |

## O que foi implementado
**Banco** — `supabase/migrations/20270101000100_menores_cadastro_assistido.sql` (+ rollback parcial em `supabase/rollbacks/`):
- Tabelas `age_policy`, `user_birth`, `guardian_requests`, `guardian_grants` (histórico append-only; todas fechadas ao cliente).
- RPC do app: `set_my_birth_date` (valida; menor não "envelhece" a data depois de informada: P0054, só suporte), `get_my_age_status`. RPC de serviço (só service role): `guardian_create_request/status/decide/set_scope/account_for_delete/email_for/cancel_request`. Admin: `admin_set_age_policy` (auditado).
- **Portão no servidor** em `app_pre_request`: menor sem autorização (ou idade exigida e não informada) recebe `PT403 guardian_required|age_required` em tudo que não seja o mínimo (perfil, termos, idade). Vale com o modelo comercial ligado **ou desligado**. Não quebra o gate Premium (PT402 e o resto ficam como estavam) nem o trial.
- `get_my_access` devolve `age_block`, `allowed=false` e **não emite autorização offline** para barrados.
- **Teste de 72h só começa** quando a exigência é cumprida (`maybe_grant_trial`: contagem a partir da data informada/autorização). Mantidos 72h, preços e parceiros.
- Compartilhamento: `_share_eligible` — menor com data conhecida = autorização `share` do responsável (+ `use` quando exigido) **e** liga do aluno; demais casos seguem a regra do endurecimento de 01/12 (adulto só por elegibilidade verificada; autodeclaração não basta). Revogar `share` desliga também o consentimento do aluno.
- **Correção de bug existente**: o histórico `study_sharing_consents` (imutável) impedia a exclusão em cascata da conta de quem já usou o compartilhamento. Agora só o delete vindo da exclusão do usuário é permitido.

**Edge Function** `supabase/functions/guardian-authorization` (+ `_shared/guardian_mail.ts`, teste Deno): `request` (JWT do menor; token nunca volta ao app; e-mail via Resend; sem configuração devolve 503 e cancela o pedido — não simula envio), `status`, `decide` (uso único), `set_scope`, `delete` (revoga token Apple antes, como `delete-account`). Link: `https://aprovaura.lucksrei.com/responsavel?lang=..#t=TOKEN` (token no fragmento). Compras (`caller()` em `_shared/common.ts`) recusam menor barrado.

**Flutter** (`lib/features/age/`): tela neutra `/idade` (dia/mês/ano sem valor inicial, sem dica de idade mínima), `/autorizacao-responsavel` (e-mail do responsável, opção de compartilhamento separada e desmarcada, estado aguardando, reenviar; sem urgência/contagem), página pública `/responsavel` (declaração obrigatória, escopos separados, revogar cada um, excluir conta em dois passos), seção em Minha conta, gates `ageRequired`/`guardianRequired` (após cadastro social e aceite legal, antes do paywall), falha de rede nunca bloqueia, sem contagem regressiva do teste para menores. pt/en/es. Login Google/Apple e e-mail/senha passam pelo mesmo gate (é por conta).

## Compatibilidade e transição
- **Contas existentes sem data**: não são bloqueadas no servidor. O app 1.3.1 pede a data no próximo login (tela `/idade`); depois segue normal.
- **App antigo** (sem a tela): continua funcionando para contas sem data. Se uma conta *já tem* data de menor sem autorização, o app antigo recebe 403 genérico (só ocorre com data informada pelo app novo).
- **Contas novas feitas por app antigo** escapariam da tela. Por isso existe `age_policy.unknown_blocked_since`: ao ativar (passo do dono, abaixo), contas criadas depois dessa data sem data de nascimento ficam em `age_required` (admin/parceiro isentos). Recomenda-se elevar `min_version_*` para 1.3.1 junto.
- Nenhuma exclusão automática de contas. Pedidos vencidos só perdem o e-mail do responsável; a conta fica sem acesso aos dados (decisão do dono se e quando apagar).
- Assinatura: menor sem autorização não compra nem restaura compra (gate + `caller()`); o pagamento é sempre da conta de loja de quem paga. O texto da autorização deve dizer que o responsável responde pelas assinaturas.

## Como testar
- SQL (container próprio, ex.: `docker run -d --name pgtest_menores -e POSTGRES_HOST_AUTH_METHOD=trust postgres:17-alpine`; `PGTEST_CONTAINER=pgtest_menores python supabase/tests/local/run_all_tests.py`): `test_menores.sql` (57 asserções: bloqueio, token de uso único, revogação individual, share separado, vencimento, política de corte, exclusão em cascata, funções de serviço fechadas). Resultado na integração: todos passam (inclusive `test_flags_commercial.sql`).
- Deno: `deno test supabase/functions/_shared/guardian_mail_test.ts` (3 ok); `deno check` da função ok.
- Flutter: `flutter test test/features/age test/features/access ...` (282 testes passaram); `flutter analyze`: 0 erro/aviso novo (41 infos antigas).
- Manual (ponta a ponta, **não executado**): criar conta, informar data de 10 anos, pedir autorização, abrir o link do e-mail, autorizar, revogar `share`, excluir.

## Limitações honestas
- Autorização por e-mail **não prova** que o signatário é adulto nem responsável legal; nenhum método gratuito prova. Registrado como esforço razoável.
- Sem CAPTCHA (decisão do dono): proteção contra abuso = limites no banco (1 pedido/5 min e 5/24h por conta; 10/24h por e-mail de responsável) e token de 256 bits. A rota pública de token não tem limite por IP.
- Play Age Signals (obrigatório no Brasil a partir de jan/2027 segundo a pesquisa) e Apple Declared Age Range **não foram integrados**; ficam como camada futura.
- COPPA (se houver distribuição nos EUA): e-mail plus não cobre divulgação a terceiros (professor). Sem método gratuito; recomendação: bloquear compartilhamento de menores de 13 fora do Brasil. Países de distribuição não estão documentados [NÃO CONFIRMADO].
- O cartão "Acompanhamento pelo professor" (Minha conta) é a UI de compartilhamento do aluno; para menor ele abre o pedido ao responsável.
- Rollback SQL completo e testado (ver `BACKEND_1_3_1.md`). Não há agendador que apague e-mails vencidos além da limpeza oportunista a cada novo pedido.
- Se o menor tiver data errada de propósito (adulta), nada impede: é autodeclaração.

## Depende do dono / parecer jurídico
1. **Secrets das Edge Functions**: `RESEND_API_KEY` (a mesma do Auth, só envio), `GUARDIAN_MAIL_FROM` (remetente verificado), opcionais `GUARDIAN_PAGE_BASE`, `GUARDIAN_IP_SALT`; deploy de `guardian-authorization` e das funções que usam `caller()`. Sem isso o pedido devolve 503 (seguro).
2. Aplicar a migration (não aplicada em produção) e depois, na ativação: `admin_set_age_policy('{"unknown_blocked_since":"<data>"}')` e subir `min_version_*`.
3. **Parecer jurídico**: limiar 12–15 (recomendação, pode virar 12 reduzindo atrito), texto da autorização do responsável (`guardian_text_version = g1`: hoje o texto está na página/e-mail, precisa de revisão), política de apagar contas de pedidos vencidos, termos para professores e menores.
4. Publicar as novas versões da Política de Privacidade e Termos (menores, responsável, `birth_date`, e-mail do responsável, retenção, revogação/exclusão) via `legal_documents` (exige novo aceite).
5. Tradução/revisão dos textos pt/en/es por humano.

## Declarações de loja/política que devem mudar
- **Play Console**: público-alvo 13–15, 16–17 e 18+ (sem faixas infantis, fora do Programa Famílias) e reenviar IARC; Data Safety: incluir data de nascimento e e-mail do responsável (coletados, finalidade: adequação legal/segurança, não compartilhados, exclusão disponível); corrigir a inconsistência entre `05_DECLARACOES_PLAY_CONSOLE.md` ("somente 18+") e `INFORMACOES_PRIVACIDADE.md` ("13+").
- **App Store**: age rating pelo conteúdo, fora da Kids Category; Privacy Nutrition Label: data de nascimento e e-mail de contato; Notas ao revisor: explicar o fluxo de autorização e o link `/responsavel`.
- **Política/Termos/Matriz de dados** (`MATRIZ_DADOS_PRIVACIDADE.md`, `INFORMACOES_PRIVACIDADE.md`, `TEXTOS_DAS_LOJAS.md`): não dizer "verificado"; descrever compartilhamento com professor como autorização separada.
