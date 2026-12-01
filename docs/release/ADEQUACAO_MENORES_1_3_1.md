# Adequação para menores — Aprovaura 1.3.1

Branch `feat/1.3.1-menores`. **Nada foi publicado, enviado ao remoto ou aplicado em produção.** Base legal e das lojas: `FAMILIAS_REQUISITOS_OFICIAIS.md` (pesquisa em fontes oficiais; não é parecer jurídico).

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
- SQL (container próprio, ex.: `docker run -d --name pgtest_menores -e POSTGRES_HOST_AUTH_METHOD=trust postgres:17-alpine`; `PGTEST_CONTAINER=pgtest_menores python supabase/tests/local/run_all_tests.py`): `test_menores.sql` (57 asserções: bloqueio, token de uso único, revogação individual, share separado, vencimento, política de corte, exclusão em cascata, funções de serviço fechadas). Resultado: todos passam, **exceto `test_flags_commercial.sql`, que já falhava antes desta branch** ("compra Google ativa => liberado", provável efeito do endurecimento sandbox de 20261228; não investigado/corrigido aqui).
- Deno: `deno test supabase/functions/_shared/guardian_mail_test.ts` (3 ok); `deno check` da função ok.
- Flutter: `flutter test test/features/age test/features/access ...` (282 testes passaram); `flutter analyze`: 0 erro/aviso novo (41 infos antigas).
- Manual (ponta a ponta, **não executado**): criar conta, informar data de 10 anos, pedir autorização, abrir o link do e-mail, autorizar, revogar `share`, excluir.

## Limitações honestas
- Autorização por e-mail **não prova** que o signatário é adulto nem responsável legal; nenhum método gratuito prova. Registrado como esforço razoável.
- Sem CAPTCHA (decisão do dono): proteção contra abuso = limites no banco (1 pedido/5 min e 5/24h por conta; 10/24h por e-mail de responsável) e token de 256 bits. A rota pública de token não tem limite por IP.
- Play Age Signals (obrigatório no Brasil a partir de jan/2027 segundo a pesquisa) e Apple Declared Age Range **não foram integrados**; ficam como camada futura.
- COPPA (se houver distribuição nos EUA): e-mail plus não cobre divulgação a terceiros (professor). Sem método gratuito; recomendação: bloquear compartilhamento de menores de 13 fora do Brasil. Países de distribuição não estão documentados [NÃO CONFIRMADO].
- A interface de compartilhamento do aluno com professor **não existe no app Flutter deste repositório** (só RPC/portal); a UI do aluno fica para o dono decidir. O pedido de autorização `share` já está disponível na seção de Minha conta.
- Rollback SQL é parcial (reaplicar manualmente as funções substituídas das migrations anteriores citadas no arquivo). Não há agendador que apague e-mails vencidos além da limpeza oportunista a cada novo pedido.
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
