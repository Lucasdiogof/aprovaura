# Seguranca Supabase - Etapa 02 (02/12/2026)

## Migrations (aplicadas em producao via SQL; rollback em `supabase/rollbacks/*.down.sql`)
| Migration | Finalidade |
|---|---|
| 20270105000100 | `servable_questions` security_invoker + `app_private.hidden_question_ids()` (criterio unico de ocultas) |
| 20270105000200 | policies de leitura de `questions`, `question_translations`, `question_categories` exigem `content_access_ok()` E nao-oculta |
| 20270105000300 | privilegio minimo: 7 funcoes de trigger sem EXECUTE para API; 17 funcoes que exigem `auth.uid()` perdem `anon`/PUBLIC |
| 20270105000400 | `search_path = public, pg_temp` nas 34 funcoes invoker apontadas pelo Advisor |
Obs.: o prefixo `20270105` e posterior a data de hoje, mas o repo ja usava datas futuras (20261230..20270104); a ordenacao lexical esta consistente e nenhuma migration aplicada foi renomeada. Nao existe `supabase_migrations.schema_migrations` neste projeto (aplicacao via SQL), entao a fonte de verdade e a pasta `supabase/migrations`.

## Protecao do acervo
- Antes: qualquer conta com acesso lia pela REST as 91 questoes ocultas (gabarito e explicacao) e 98 traducoes delas, direto e por embed (`questions?select=*,question_translations(*)`).
- Depois: 0 vazamentos em trial, premium, parceiro ativo/encerrado e admin (diretas, view, categorias, traducoes, embeds nos dois sentidos). service_role/postgres continuam vendo tudo (importacao/traducao).
- RPCs invoker que leem `questions` (historico/revisao, favoritos, simulado, catalogo, estatisticas) herdam o filtro. Linhas do aluno (`user_question_progress`, favoritos, `mock_exam_items`) ficam intactas; so o conteudo oculto deixa de ser devolvido. Efeito esperado: simulado em andamento com questao que virou oculta nao exibe esse item.

## Auditoria SECURITY DEFINER executavel por API (127 authenticated / 28 anon antes; 125 / 8 depois)
- `admin_*` (62): todas chamam `require_admin()` -> `is_admin(auth.uid())`. Necessario e seguro. Testado: nao-admin recebe erro em `admin_assert` e `admin_grant_premium`.
- `partner_*`, `get_my_partner*`, `link_partner`, `request_partner_change`: portal usa `_active_partner_id()` (parceiro ativo, `ended_at` futuro/nulo). Parceiro encerrado negado. Seguro.
- Funcoes do proprio aluno (`get_my_*`, `set_my_*`, mock exam, redacao, streak, assinatura): filtram por `auth.uid()`. Seguro.
- Anon mantido (8): `app_pre_request`, `content_access_ok`, `get_public_app_config`, `is_username_available`, `list_active_partners`, `search_active_partners`, `resolve_referral_code`, `discard_unconfirmed_signup` (exige senha da conta nao confirmada; atraso fixo).
- Permissao excessiva (corrigida): anon/PUBLIC em 17 funcoes com `auth.uid()` + 7 funcoes de trigger.
- `app_private.hidden_question_ids()`: definer, `search_path = pg_catalog, public`, EXECUTE so authenticated/service_role, schema fora de `db_schema` (public, graphql_public). Devolve apenas ids.
- Pendencia aceita (gamificacao, sem efeito comercial): `award_quiz_xp` aceita `p_correct_count` do cliente; conta autenticada pode inflar o proprio XP. Corrigir exige validar contra o simulado/quiz no servidor (mudanca de contrato do app).

## RLS sem policy (57): todas intencionais
Nenhuma tem SELECT para anon/authenticated; o app (lib/) nao as acessa direto. Acesso apenas por service_role (Edge Functions: `apple_signin_tokens`, `mp_pending_charges`, `payment_catalog`, `payment_providers_config`, `payments`, `provider_subscriptions`, `purchase_account_tokens`) ou por funcoes definer (admin/partner/essay/guardian/legal/financeiro: `admin_audit_log`, `age_policy`, `app_admins`, `commercial_config`, `commission_ledger`, `entitlements`, `partners`, `payouts`, `expenses` etc.) ou por scripts de conteudo como postgres (`content_*`, `editorial_revisao_log`, `question_provenance`, `question_quality_flags`, `question_category_classification`). Nada a corrigir; nao criar policies. Candidata a revisao futura (sem referencia em funcoes nem app): `guardian_consent_requests`.

## Senhas vazadas
`password_hibp_enabled` exige plano Pro ou superior (API: 402 entitlement_required). Nao alterado; apenas informar.

## Search path
34 funcoes (todas SECURITY INVOKER, sem objetos de extensao) agora com `public, pg_temp`; assinaturas e corpos inalterados.

## Testes (producao, JWTs reais; `tool/qa/etapa02_validate.py`, `gate_prod_validate.py`, `servable_invoker_validate.py`)
etapa02: 61/106 antes (45 falhas = exposicao confirmada) -> 106/106 depois. gate: 58/58 (expectativa de `catalog_nodes` para conta vencida corrigida para 402, mais estrita). servable: 16/16. Usuarios de teste e linhas em partners/app_admins removidos (0 restantes).

## Fechamento (02/12/2026)
- **Marca nos e-mails de autenticacao:** `AprovaAura` -> `AprovAura` em `supabase/templates/build_templates.py` (gerador), nos 13 HTMLs PT/EN/ES e em `subjects.json`; aplicado em producao com `apply_templates.py --apply` (26 chaves; 0 ocorrencias da grafia errada, 26 corretas). Diff so de marca: layout, variaveis (`.Token`, `.ConfirmationURL`, `.Data.lang`...) e links preservados; assuntos conferidos nos 3 idiomas. Pendente fora do escopo: `smtp_sender_name` ainda e "AprovaAura" (nome do remetente) e `docs/AUTH_SOCIAL.md` cita a grafia antiga.
- **CREATE no schema public:** confirmado que PUBLIC, anon, authenticated e service_role NAO tem CREATE em `public`, `app_private` nem `extensions`; todas as funcoes SECURITY DEFINER tem `search_path` fixo.
- **Pendencia tecnica (proxima atualizacao do app):** `award_quiz_xp` aceita `p_correct_count` do cliente; conta autenticada pode inflar o proprio XP. Corrigir exige calcular o XP no servidor a partir do simulado/quiz, o que muda o contrato do app. Sem efeito comercial/Premium.
- **Pendencia operacional:** validar uma importacao real de questoes (novas linhas nascem ocultas/servaveis conforme `question_provenance`) na proxima importacao normal, sem interferir nos trabalhos paralelos; service_role/postgres ja foram provados com leitura das ocultas.
- Proxima etapa de seguranca: nenhuma aberta. Senhas vazadas (HIBP) dependem do plano Pro; nao contratado.
