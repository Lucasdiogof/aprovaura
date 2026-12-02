# Gate de conteudo Premium no backend (01/12/2026)

Objetivo: ninguem le conteudo Premium apenas omitindo ou falsificando `x-aura-client`. O acesso e decidido no servidor por entitlement
(`access_allowed` -> `compute_access`: trial 72h, Apple, Google, web, cortesia, admin, parceiro, carencia legada), nunca por cabecalho.

## O que foi aplicado em producao (cesuqfgrtcitatxvokez)
| Migration | Estado | Efeito |
|---|---|---|
| 20261230000100_homologacao_fixes | JA ESTAVA em producao (funcoes identicas ao arquivo; aplicada antes por SQL, sem registro). Arquivo agora versionado. | set_study_sharing (menor com guardian_consent), admin_promote/create_partner (P0026) |
| 20261230000101_legacy_client_telemetry | aplicada 01/12 | `user_activity.last_header_at/last_headerless_at` via touch_activity. So mede. |
| 20261230000102_content_gate | aplicada 01/12 | hook sem atalho por cabecalho + RLS + view servable_questions + erro PT402 estruturado |
| 20270105000100_servable_questions_security_invoker | aplicada 02/12 | view servable_questions passa a security_invoker; ids ocultos via app_private.hidden_question_ids() (definer, schema nao exposto); rollback em supabase/rollbacks/ |
| legacy_client_policy | `block` (UPDATE direto) | ver decisao abaixo |

Backup pre-aplicacao: `C:\dev\aura-backups\gate_2026-12-01\pre_state.json` (funcoes, policies, view, config, colunas).

## Camadas do gate
1. `app_pre_request` (PostgREST, toda requisicao): sem `access_allowed` => PT402. A antiga excecao "sem x-aura-client" agora exige JWT de conta anterior ao `launch_marker` E `legacy_grace_until` aberta (mesma populacao que ja passa pela fonte `transition`; redundante e inofensiva). Anonimo e conta nova nunca sao isentos.
2. RLS: policies `*_premium_read` usam `content_access_ok()` (papel anon/authenticated => `access_allowed(auth.uid())`; service_role/postgres => true). Defende leitura direta fora do hook.
3. View `servable_questions` (security_invoker desde 02/12; RLS de questions vale para o chamador) embute `content_access_ok()`; `anon` perdeu SELECT.
4. Chave de emergencia: `emergency_disable=true` abre hook e RLS no ato.

## 13 tabelas com policy SELECT `true` em producao: 9 gateadas, 4 nao
(A lista anterior citava 12; pg_policies em producao devolveu 13.)
- Gateadas (conteudo): questions, question_translations, question_categories, dossiers, dossier_translations, dossier_questions, dossier_question_translations, essay_themes, essay_theme_translations.
- Nao gateadas: catalog_nodes, catalog_node_translations, catalog_node_categories, content_categories. Sao a arvore/titulos de materias e categorias (taxonomia: nome do topico, sem enunciado, alternativa, gabarito ou tema de redacao). Servem de vitrine e nao tem valor Premium. Via REST o hook ja as bloqueia a quem nao tem acesso; manter publicas na RLS evita quebrar telas internas.

## Revisao de superficies (producao)
- RPCs de conteudo (get_catalog_questions, get_quick_practice_questions, get_dossiers, get_dossier_questions, get_essay_theme, list_essay_themes_for_user, get_wrong/favorite_questions_for_node, catalog_*): SECURITY INVOKER => RLS vale; alem disso passam pelo hook. SECURITY DEFINER com conteudo (create_mock_exam, start_essay_evaluation, mock_exam_*): so alcancaveis por `/rpc/*`, gateadas pelo hook; `start_essay_evaluation` e chamada pelo edge `evaluate-essay` como o usuario (`caller.rpc`), nao com service role.
- admin_*/partner_*: liberadas no hook por prefixo, protegidas por `require_admin`/papel de parceiro; devolvem dados agregados.
- Views: `content_coverage` (security_invoker, so contagens); `servable_questions` corrigida.
- Realtime: publicacao `supabase_realtime` vazia. Storage: sem buckets nem policies. service_role/edge functions ignoram RLS por desenho; nenhuma devolve conteudo bruto ao cliente.
- Nenhuma outra tabela de conteudo tem policy/grant para anon alem das listadas.

## Evidencia
- Local (container `pgtest_gate`, Postgres 17): `supabase/tests/local/run_all_tests.py` 12/12 verdes. test_legacy_gate cobre anon / sem cabecalho / cabecalho falso / trial / trial vencido / legado / Apple / cortesia / admin, `block` + janela, erro estruturado e RPC direta sem hook. Parceiro ativo nao coberto localmente (fonte `partner` do compute_access ja testada em test_partner_payout).
- Causa da falha em test_flags_commercial ("compra Google ativa"): o teste usava `external_ref='sandbox:tok1'`; desde 20261228 (A2) entitlement sandbox so vale para `payment_test_users`. O teste agora usa ref de producao e ganhou asserção negativa (sandbox fora de payment_test_users NAO libera). Nenhuma asserção removida.
- Rollback testado: gate -> `down` 102 -> asserções de rollback -> reaplicar 102 (9 policies); ciclo down 102/101/100 e reaplicacao 100/101/102 sem erro.
- Producao real (`tool/qa/gate_prod_validate.py`; usuarios `gatetest_*@example.invalid` criados e removidos pelo proprio script, 0 restantes): 57/58 (a 58a e rotulo errado do script: catalog_nodes para conta vencida = 402 e o comportamento correto). anon x {sem header, header 1.3.0, header falso} em questions, servable_questions, dossiers, essay_themes, question_translations e RPCs = 402; conta vencida sem header e com header falso = 402; trial, legado (carencia) e cortesia = 200 com e sem header; essenciais (get_my_access, get_purchase_config, get_my_subscription, get_legal_status) = 200 para conta vencida. Repetido apos `block`.
- Nenhum dado de usuario real foi lido, alterado ou removido.

## Fim da transicao (lido do backend)
`legacy_grace_until` = **2026-12-04 12:39:13.634363 UTC** = 2026-12-04 09:39:13 America/Sao_Paulo (UTC-3). O "12:39" esperado e em UTC, nao em Brasilia. `launch_marker` = 2026-12-01 12:39:13 UTC. Inalterado.

## Decisao sobre `legacy_client_policy = 'block'`
Aplicado. Apos o 102 a excecao do cabecalho so alcanca contas legadas dentro da janela, que ja tem acesso pela fonte `transition` (compute_access). `block` nao encerra a transicao (o fim segue `legacy_grace_until`), nao tira acesso de legitimos (testado em producao: conta legada 200 sem header) e remove qualquer atalho por cabecalho. Reverter: `update commercial_config set legacy_client_policy='allow'`.

## Apps antigos (1.2.0 e anteriores)
- Dados, contas, assinaturas e entitlements preservados. Sempre acessiveis: get_my_access, get_purchase_config, get_my_subscription, get_my_payment_history, get_legal_status/record_legal_acceptance, token/restauracao de compra, perfil, exclusao de conta (edge delete-account).
- Conta legada segue com acesso total ate o fim da carencia, em qualquer versao.
- Depois (ou conta nova sem trial/assinatura): 402 estruturado. App 1.3.0 mapeia SQLSTATE `PT402` e abre o paywall. Apps antigos nao tem paywall; o corpo do erro traz `details` JSON `{"code":"premium_required","action":"update_or_subscribe","min_client":"1.3.0","update_url":{android,ios}}` e `hint` pedindo atualizar o app. Se o app antigo exibir a mensagem do servidor, o usuario ve; senao, erro generico (limite tecnico: nao se altera binario antigo). Nenhuma mudanca de UI no app. `min_version_*` em commercial_config segue disponivel para forcar atualizacao.
- Medir apps sem cabecalho (telemetria 101): `select count(*) filter (where last_headerless_at > now() - interval '2 days') from user_activity`.

## Riscos
- Conta nova (apos 01/12 12:39 UTC) com app 1.2.0 passa a 402 quando o trial de 72h vencer (a partir de 04/12 ~12:39 UTC). Intencional.
- Um `access_allowed` por statement nas tabelas de conteudo (avaliado como `(select ...)`): acompanhar latencia de get_catalog_questions.
- `servable_questions` nao e mais legivel por anon (nenhum consumidor em lib/).
- Producao nao tem `supabase_migrations.schema_migrations` (migrations aplicadas por SQL): nao existe registro oficial para comparar. Conferencia por impressao digital dos objetos: 20261224..20261229 e 20261230000100 presentes; 20261227 (legal) presente (coluna language, p_language). Unica divergencia: 20261230000100 estava em producao e fora do repositorio (agora versionado).

## Rollback exato
Rapido (sem DDL): `update commercial_config set emergency_disable = true;` (abre hook e RLS) ou `enforcement_enabled=false`.
Completo, via `$TEMP\qw.py <arquivo> write`: `supabase/rollbacks/20261230000102_content_gate.down.sql` (restaura policies publicas, view anterior com GRANT anon e hook original), depois, se quiser remover a telemetria, `supabase/rollbacks/20261230000101_legacy_client_telemetry.down.sql`, e `update commercial_config set legacy_client_policy='allow'`. O `down` 102 reabre o buraco do cabecalho: so em emergencia.

## Correcao Security Definer View (02/12)
- Advisor 0010 (ERROR) em `servable_questions` eliminado (0 ERROR). Validacao em producao: `tool/qa/servable_invoker_validate.py` (anon/expirado negados; trial, premium e service_role = 10.569 ids, identico ao baseline; 0 ocultas vazadas; RPCs dependentes 200).
- Risco residual: usuario COM acesso ainda le `questions` inteira (inclui retidas/quarentena) direto pela REST, pois a policy da tabela so checa `content_access_ok()`. Restringir exige ajustar RPCs que leem `questions` (historico, favoritos, simulado).
