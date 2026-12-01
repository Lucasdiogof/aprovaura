> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# Backend 1.3.1 — revisão, ensaio de migração, rollback e contratos

Branch `feat/1.3.1-backend` (sobre `feat/1.3.1`). Nada aplicado em produção. Backup lógico em `C:\dev\aura-backups\1.3.1\` (fora do repo, contém PII; `tool/qa/backup_131.py`, só leitura, `SHA256SUMS.txt`).

## Estado real de produção (agregado, 01/12/2026)
`guardian_consent_requests` existe e está **vazia** (0 pedidos: nenhum pendente/confirmado/revogado, 0 tokens). Objetos novos (age_policy, user_birth, guardian_requests/grants, essay_correction_reports) **não existem**; funções antigas (`peek/respond_guardian_consent`, `service_create_guardian_request`) existem; `app_pre_request` = corpo de 20261230000102. 18 contas, 13 perfis, 2 vínculos aluno-professor, 2 consentimentos (1 usuário), 0 elegibilidades, 1 declaração de faixa (16_17), 15 testes grátis, 9 direitos. Modelo comercial ligado (`legacy_client_policy = block`, janela até 04/12). O histórico `supabase_migrations` não existe (migrations aplicadas por SQL), então a ordem é por conferência de objetos.

## Mudanças feitas nas 3 migrations (ainda não aplicadas, editadas no lugar)
- **Bug**: `set_study_sharing` violava o CHECK `minor_needs_guardian` para menor autorizado pelo fluxo antigo (sem data); a faixa velha ('16_17') prendia quem fez 18 anos em `authorize_adult_sharing` (agora a data prevalece e a faixa é atualizada).
- **Concorrência**: `guardian_decide`/`guardian_set_scope` agora travam a linha (`for update`; antes duplo clique gerava 2 grants); `guardian_create_request` serializa por conta (advisory lock) + índice único de 1 pendente por conta.
- **Abuso**: tabela `guardian_rate_events` (só hashes), `guardian_public_check(ip_hash, token)`, limites por conta/destino/IP; token validado no SQL (`^[0-9a-f]{64}$`); IP agora é HMAC com segredo + data (antes sal público padrão, reversível); `ip_hash` fora do formato é descartado; auditoria `guardian.request|decide|scope`.
- **IA**: escopo novo `ai` em `guardian_grants`; `age_policy.ai_guardian_below` (padrão 18); `essay_ai_gate`; idade desconhecida NÃO libera; Gemini só para adulto conhecido (Edge). `_essay_ai_age_info` removida.
- **Gate**: `app_pre_request` mantém acessíveis a quem está barrado por idade: conta, pagamento (histórico/assinatura/config), privacidade, autorização e `get_my_essay_ai_status`. `get_purchase_account_token` (compra nova) segue barrado para menor sem autorização.
- Rollbacks completos (restauram o corpo exato de produção lido do backup; guarda de ordem 0102 -> 0200 -> 0100).
- Limiares 16 (uso), 18 (compartilhamento) e 18 (IA) são **provisórios/configuráveis** (`admin_set_age_policy`), não exigência legal universal. `unknown_blocked_since` permanece NULL.

## Contratos novos (para as outras frentes)
Edge `guardian-authorization`: `decide` aceita `ai: boolean`; qualquer ação com token passa por limite e pode devolver `429 {error:'rate_limited'}`; `request` pode devolver `429 too_many`. `status` devolve `needs_ai`, `ai_granted`. `set_scope` aceita `scope: 'use'|'share'|'ai'`. A página precisa mostrar a caixa "IA de correção" quando `needs_ai`.

Edge `evaluate-essay`: recusa devolve `403 {error, reason:'not_allowed', code:'age_required'|'guardian_required'|'denied'}` (o `reason` antigo foi mantido). Ordem testada (`_shared/essay_ai/pipeline.ts`): gate -> plano -> cota -> provedor.

RPCs (authenticated): `get_my_essay_ai_status() -> {code}`; `get_my_age_status()` ganhou `needs_ai`, `ai_granted`.
RPCs admin de denúncias (só `require_admin`; sem user_id/e-mail/texto da redação):
- `admin_list_essay_correction_reports(p_status text default 'open', p_limit int default 50, p_offset int default 0)` -> id, created_at, status, reason, details, evaluation_id, provider, model, prompt_version, total_score, reviewed_at, resolution, reporter_age_group. `p_status` aceita `open|reviewing|resolved|dismissed` ou `aberta|em análise|tratada|descartada`; null = todas.
- `admin_resolve_essay_correction_report(p_id uuid, p_status text, p_note text default null)` (contrato do app; mesmos rótulos).
- `admin_get_essay_correction_report(p_id) -> jsonb`, `admin_update_essay_correction_report(p_id, p_status, p_resolution)`, `admin_close_essay_correction_report(p_id, p_outcome, p_resolution)` (parecer obrigatório), `admin_essay_correction_report_counts() -> {open, reviewing, resolved, dismissed, open_minor}`. Fechada não reabre (P0042).

## Testes
`supabase/tests/local/run_all_tests.py` (todos), incluindo novos `test_age_gate_matrix.sql` (matriz idade x comercial), `test_guardian_abuse.sql`, ajustes em `test_essay_ai_minors_reports.sql`; `tool/qa/migration_rehearsal.py` (ensaio com dados sanitizados isomórficos: aplicar, verificar, desfazer, comparar catálogo e dados, reaplicar); `tool/qa/concorrencia_guardian.py` (conexões simultâneas, `PGTEST_PORT`); `deno test` (inclui `pipeline_test.ts`).

## Aplicar em produção (ordem exata) — NÃO executado
1. `python tool/qa/backup_131.py` (já feito em 01/12; refaça imediatamente antes).
2. SQL Editor do projeto `cesuqfgrtcitatxvokez`, um arquivo por vez, nesta ordem: `20270101000100_menores_cadastro_assistido.sql`, `20270101000200_guardian_unify.sql`, `20270102000100_essay_ai_minors_gate_and_reports.sql`. O Editor não é transacional: se falhar no meio, rode o `.down` da migration que falhou e a anterior, na ordem inversa.
3. Conferir: `select unknown_blocked_since from age_policy` = null; `select count(*) from guardian_requests` = 0.
4. Deploy das edges `guardian-authorization` e `evaluate-essay` (a nova `evaluate-essay` exige as RPCs `essay_ai_gate`; a antiga continua funcionando durante a janela, mas sem o gate de IA 1.3.1). Secrets: `GUARDIAN_IP_SALT` (aleatório) recomendado; sem ele usa-se a service key como chave do HMAC.
5. Deploy do web com `/responsavel` antes de qualquer ativação do corte de idade.
Rollback: `20270102000100`, depois `20270101000200`, depois `20270101000100` (`supabase/rollbacks/*.down.sql`).
