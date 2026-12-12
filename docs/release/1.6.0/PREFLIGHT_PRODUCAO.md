# Preflight de produção — migrations de Teoria/Trilhas e Flashcards (1.6.0)

Data: 12/12/2026 · Branch `feat/learning-release-1.6.0` @ `31a89f02` · Produção consultada **somente em leitura** (`--read-only`); nada foi aplicado.

## 1. Produção (leitura)
- Projeto `cesuqfgrtcitatxvokez`, PostgreSQL 17.11, 94 tabelas em `public`, 19 usuários, 1 admin.
- Histórico `supabase_migrations.schema_migrations`: 2 entradas, `20261211235542 catalog_question_stats` e `20261211235604 practice_navigation_rpcs` (= arquivos `20270111000100/200`). As demais migrations foram aplicadas por `db query` e não constam no histórico; **o histórico não serve para decidir o que falta**, vale o estado dos objetos.
- Teoria/trilhas/flashcards: **nenhuma** tabela nem função existe (as duas migrations estão de fato pendentes). Performance: 4 tabelas e 6 RPCs presentes, `catalog_stats_meta` versão 9 sem erro, fila `dirty` = 0.
- Contadores: soma de `catalog_node_question_stats` (categoria `all`) = 16.577 questões servíveis; `questions` = 17.021; a diferença (444) são questões ocultas (em revisão/aposentadas/expiradas, inclui as 369 MMMLU importadas ocultas). Todo nó com questões tem linha de stats. `catalog_stats_verify/health` são só de `service_role` (não consultadas).
- Cron ativo: `payments-reconcile`, `campaign-retention`. Extensões: pg_cron, pg_net, supabase_vault, pgcrypto.
- `auto_share_study_stats` **não** foi tocada nem entra no plano.

## 2. Backup lógico novo e validado
Pasta: `C:\dev\backups\aprovaura\20261212_181145\` (80 MB; contém dados pessoais, não versionar). Arquivos: `roles.sql`, `schema_auth_storage.sql`, `schema.sql`, `auth_triggers_after_public.sql`, `data.sql`, `cron_jobs.json`, `vault_secret_names_only.json`, `SHA256SUMS.txt`, `LEIA-ME.txt`, `validacao/`. Checksums conferidos (`sha256sum -c`).
Restauração testada em banco descartável (Supabase Postgres 17.12): produção × restaurado idênticos em tabelas (94), funções (293), policies (39), usuários (19), questões (17.021, md5 igual), traduções (33.300), nós (998), progresso (589), stats (6.957), perfis, entitlements. Só os 6 erros esperados de triggers de `auth` (recriados pelo arquivo de triggers, sem erro). Não cobre arquivos de Storage (0 objetos) nem valores do Vault.

## 3. Migrations preparadas (versões finais da branch)
| Arquivo | sha256 (16 primeiros) | Rollback |
|---|---|---|
| `20270110000100_learning_theory_tracks.sql` | `557817639d0a820d` | `rollbacks/20270110000100_learning_theory_tracks.down.sql` (move 13 tabelas para `learning_archive`; reaplicar devolve) |
| `20270112000300_flashcards_srs.sql` | `d01495e9879a42aa` | `rollbacks/20270112000300_flashcards_srs.down.sql` |
Não entram: `20270111000100/200` (já em produção), `auto_share_study_stats`, nenhuma outra. Sem `db push`.

Resultado sobre **cópia restaurada de produção**: M1 e M3 aplicam sem erro; 94 → 115 tabelas (21 novas, todas com RLS, 13 policies); 34 funções novas, nenhuma com EXECUTE para `anon`/`public`, nenhuma `SECURITY DEFINER` sem `search_path`; dados existentes intactos (questões, md5); tabelas novas vazias. M1 reaplicável (idempotente). **M3 não é idempotente** (`create table` sem `if not exists`): aplicar uma única vez; se falhar no meio, rodar o `.down` antes de repetir. Rollback na ordem M3 → M1 devolveu exatamente 94 tabelas e 13 em `learning_archive`; reaplicar restaurou 115. Nenhuma função, policy ou coluna preexistente foi alterada (24 diferenças de hash foram só normalização do dump em `is_admin` e policies com `auth.uid()`; as migrations não as citam). Dependências usadas já existem em produção (`content_access_ok`, `servable_questions`, `catalog_nodes`, `register_activity_completion`, `is_admin`, `audit_event`).
Compatibilidade: tudo aditivo; app 1.5.1+18 não usa os objetos novos.

Execução recomendada (após autorização): cada arquivo embrulhado em `begin; … commit;` (os arquivos não têm transação própria), via `supabase db query -f` (sem `--yes` implícito: pede consentimento do dono), M1 e depois M3, conferindo contagens do checklist A.

## 4. Integração na main
`origin/main` = `fee94a1f`, **ancestral** da branch (0 commits atrás, 111 à frente): merge é fast-forward, sem conflitos. Preservado: Aurudo 2.0, WebP, performance. Comando futuro: `git merge --ff-only feat/learning-release-1.6.0` na main (só com autorização).

## 5. Versão
Atual 1.5.1+18 (Play: produção = versionCode 18; bundles enviados: 10, 14–18). Apple: sem credencial de App Store Connect no cofre; confirmar no painel. Recomendado **1.6.0+19** (maior que qualquer build usado no Play; na Apple, 1.6.0 é versão nova e 19 > 18).

## 6. Implantação em produção (12/12/2026)
Aplicadas, cada uma em transação própria (`begin; …; commit;`) via `supabase db query -f --yes` (autorização expressa do dono), na ordem M1 → M3, sem `db push`:
| Arquivo do repositório | Registro em `supabase_migrations.schema_migrations` |
|---|---|
| `20270110000100_learning_theory_tracks.sql` | `20270110000100 learning_theory_tracks` |
| `20270112000300_flashcards_srs.sql` | `20270112000300 flashcards_srs` |
Pós: 115 tabelas em `public`, 0 sem RLS, 34 funções novas sem EXECUTE para anon/PUBLIC, 0 SECURITY DEFINER sem search_path, 0 grants de tabela a anon; questões 17.021 (md5 idêntico), traduções 33.300, usuários 19, entitlements 11, progresso 589, perfis 17, stats `all` 16.577, fila dirty 0; teoria/flashcards/trilhas com 0 linhas (sem conteúdo sintético). Backup pré-implantação: `C:\dev\backups\aprovaura\20261212_181145\`.
