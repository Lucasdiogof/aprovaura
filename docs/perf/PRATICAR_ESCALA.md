# Praticar → Matéria → Conteúdo → Questões: arquitetura para 400 mil a 1 milhão de questões

Branch `feat/practice-performance-and-scalability` (base `4112c3bf`). **Nada foi aplicado em produção.**
Medições: `docs/perf/baseline_prod_antes.json` (produção, somente leitura) e `docs/perf/escala_local.json` (banco local, conteúdo real multiplicado).

## 1. Arquitetura anterior e gargalos

| Etapa | Antes | Custo |
|---|---|---|
| Praticar (abrir) | 3× `content_category_subjects` + `my_subject_activity` (4 requisições) | cada uma varre `servable_questions ⨝ catalog_nodes` (O(questões)) |
| Matéria / subtema | `catalog_children` e **depois** `catalog_node_progress_by_category` (2 idas sequenciais) | árvore recursiva + contagem por questão a cada abertura |
| Resolução | `get_catalog_questions` devolve o tópico **inteiro** (555 questões ≈ 378 KB) | payload e tempo O(tamanho do tópico); o cubit guarda tudo |
| Contadores | calculados na leitura | nenhum agregado |

Em produção hoje (16,5 mil questões) tudo é rápido (Praticar ≈ 70 ms por objetivo, filhos ≈ 25 ms, progresso ≈ 75 ms, deck de 557 ≈ 16–36 ms). O problema é estrutural: custo O(N) por abertura de tela, duas idas ao servidor e download do tópico inteiro. `pg_stat_statements` já registrou versões antigas do progresso com média de 14,6 s e `content_category_subjects` com máximo de 5,9 s.

## 2. Arquitetura nova

```
questions / categories / provenance / quality_flags / catalog_nodes
        │  (triggers de COMANDO só marcam nós; 1 recontagem por commit)
        ▼
 app_private.catalog_stats_dirty ──(gatilho adiado no COMMIT)──► catalog_node_question_stats
                                                                  catalog_subject_question_stats
                                                                  catalog_stats_meta.version
        ▲ leitura (INVOKER, RLS: content_access_ok())
 practice_overview() · catalog_children_overview() · get_catalog_questions_page()
```

### Tabelas (migration `20270111000100`)
- `catalog_node_question_stats (node_id, category, difficulty, five_options, expires_on, question_count)`: contagem **do próprio nó**; descendentes são somados na leitura (árvore pequena: ≤ 1 mil nós, profundidade 5). `category` = `all` ou a categoria; questão em várias categorias conta uma vez em cada; **sem categoria conta em `enem` e `vestibular`** (regra de compatibilidade). Nunca se somam categorias.
- `catalog_subject_question_stats`: o mesmo por matéria (alimenta o Praticar).
- `catalog_stats_meta.version`: sobe a cada recontagem; chave de revalidação do cache do app.
- Dimensões **decididas na leitura**, para não exigir recontagem: `five_options` (cabeçalho `x-aura-options-max`) e `expires_on` (virada de dia). Fora da contagem (recontados por trigger): `em_revisao`/`aposentada` e quarentena.
- Progresso do usuário **não** tem agregado: é esparso, calculado a partir das linhas do próprio usuário em `user_question_progress` (sem pré-criar usuário×nó; seguro para repetição, offline reenviado, vários dispositivos e correção administrativa, pois a fonte de verdade continua sendo a linha idempotente).

### Atualização dos contadores
Triggers de comando (com tabelas de transição) em `questions`, `question_categories`, `question_provenance`, `question_quality_flags` e `catalog_nodes` apenas **marcam** nós/matérias. Um gatilho de constraint `DEFERRABLE INITIALLY DEFERRED` roda no COMMIT, serializado por `pg_advisory_xact_lock`, e recalcula os nós marcados com a **mesma consulta** usada para verificar (`app_private.catalog_stats_expected`). Importação em lote de 3.000 questões = 1 recontagem. Falha na recontagem **não derruba** a importação: o erro vai a `catalog_stats_meta.last_error`, o nó permanece marcado e a próxima transação (ou `catalog_stats_rebuild_all()`) repara.
Operação: `select * from catalog_stats_verify()` (service_role; vazio = íntegro) e `select app_private.catalog_stats_rebuild_all()`. `TRUNCATE` de `questions`, `question_categories`, `question_provenance` e `question_quality_flags` **é coberto** (trigger de TRUNCATE marca todos os nós; recontagem no COMMIT), testado funcionalmente em banco descartável (`tool/perf/truncate_check.py`). `rebuild_all()` continua disponível.

### RPCs (migration `20270111000200`, todas `SECURITY INVOKER`, `auth.uid()` interno, sem `user_id` de entrada)
- `practice_overview()` → `{version, subjects:{enem|vestibular|concurso:[{subject,count}]}, activity:{cat:[{subject,answered,last}]}}`. Substitui 4 requisições.
- `catalog_children_overview(p_subject, p_parent, p_locale, p_category, p_difficulty)` → filhos + `total` + `completed` + `content_version`. Substitui 2 idas sequenciais. Mesma regra de visibilidade das RPCs antigas (categoria; dificuldade manual do nó ou subárvore com a dificuldade).
- `get_catalog_questions_page(node, difficulty, locale, category, after_order, after_id, limit=20)` → mesmas colunas de `get_catalog_questions` + `order_index` e `total_count` (dos contadores). Cursor por `(order_index, id)` (há 329 empates de `order_index`); sem OFFSET; índice novo `questions_node_order_id_idx`.
- As RPCs antigas **não foram alteradas** (apps publicados continuam funcionando).

### Cliente
- `SubjectCatalogRepositoryImpl`: `practice_overview` primeiro (1 requisição); troca de objetivo sai da memória; cai no caminho antigo se a RPC não existir (`PGRST202`/`42883`) ou não responder um `Map`.
- `CatalogCubit`/`CatalogRepositoryImpl.getOverview`: lista + progresso em 1 chamada; o cache público guarda **só** os campos do nó (progresso é por usuário, vai para a chave do usuário); fallback para o caminho de 2 etapas.
- `QuestionRepositoryImpl.getQuestionPage` + `MultipleChoiceCubit`: 1º bloco de 20, **pré-busca** quando restam ≤ 5 (uma requisição por vez), espera se a pessoa chegar antes, tela mostra `N de TOTAL` com o total do servidor, embaralhamento das alternativas por questão mantido, ordem das questões idêntica à anterior. Cada bloco recebido é gravado no cache offline (ver §6). **O deck completo não é mais gravado ao terminar a sessão** (a chave antiga `questions.*` só é lida como último recurso offline, se existir de versões anteriores do app). Um tópico de 555 questões continua sendo uma sessão de 555.

## 3. Compatibilidade e segurança
- Aditivo: nenhuma tabela, view ou RPC existente alterada. Rollbacks em `supabase/rollbacks/20270111000{100,200}_*.down.sql` (testados no banco local: reverter e reaplicar).
- Tabelas de contagem: RLS com `content_access_ok()`; `anon`/`authenticated` só têm SELECT; fila `app_private.catalog_stats_dirty` e funções de manutenção sem EXECUTE para clientes; `catalog_stats_verify` só `service_role`.
- Cabeçalho de 5 alternativas, cota/entitlement (`content_access_ok`), quarentena, revisão e validade preservados (verificado por `tool/perf/equivalence_check.py`).
- `practice_overview` não é concedida a `anon` (a atividade depende de `auth.uid()`).

## 4. Verificação (todas contra Postgres local com o conteúdo real copiado; nada em produção)
- `tool/perf/equivalence_check.py`: antigo × novo, como `authenticated`, com e sem cabeçalho de 5 alternativas, usuários com 3.000/120/0 respostas — Praticar (3 objetivos + atividade), 8.928 comparações de filhos (categoria × dificuldade × nó, com e sem cabeçalho de 5 alternativas) incluindo `completed`, 1.820 decks (conjunto, ordem, tradução `en`, `total_count`). **0 divergências.**
- `tool/perf/stats_triggers_check.py`: publicar/excluir/mover, categoria, dificuldade, 5 alternativas, quarentena e reativação, revisão/aposentadoria, validade, troca de matéria, exclusão de nó, lote (1 recontagem), várias instruções por transação, rollback, idempotência do rebuild, 8 sessões concorrentes, falha isolada com recuperação, e acesso negado a `authenticated`.
- Flutter: testes de repositório (overview, páginas, offline, fallback), cubits (lista+progresso numa chamada, paginação, prefetch único, espera, retentativa, total exato, múltiplo exato de 20) e regressão das telas.

## 5. Resultados (ver `escala_local.json`, `commit_cost_local.json`)

> **Erro registrado do benchmark anterior.** A rodada antiga foi feita num banco local contaminado: o `shrink()` do script apagava os clones de `questions` com triggers/FKs desligados, então o `ON DELETE CASCADE` não rodava e sobraram **~2,7 milhões de linhas órfãs em `question_categories`** (mais traduções), além de estatísticas desatualizadas. As colunas "antigo" daquela rodada (1,4 s e 120 s em 17 mil questões) eram artefato e **não devem ser reutilizadas**. O script agora apaga os órfãos explicitamente, roda `VACUUM ANALYZE` entre etapas e **aborta se encontrar órfãos** (`orfas_question_categories` = 0 registrado em cada ponto).

**Rodada definitiva** (Postgres local 32 CPUs, conteúdo real multiplicado, ambiente íntegro: 0 órfãos, 0 divergências de agregados, estatísticas atualizadas; usuário com até 50 mil respostas; tempo de EXECUÇÃO NO SERVIDOR via `EXPLAIN ANALYZE`, sem rede/desserialização/renderização). 30 amostras aquecidas por consulta (1M: 9 no Praticar antigo, 0 no progresso antigo, que estourou 120 s); a 1ª execução (frio) fica no JSON (`primeira_ms`). Com n=30 o p99 é praticamente o máximo. Observação: a escala nominal "20 mil" ficou com 34 mil questões (o multiplicador é o conteúdo real inteiro, 17 mil).

Mediana (p95) em ms:

| Questões | Praticar antigo (3 objetivos não somados; só `enem`) | Praticar novo | Progresso antigo | Filhos+progresso novo | Deck antigo do maior tópico | 1º bloco novo (20) |
|---|---|---|---|---|---|---|
| 34 mil | 35,8 (38,6) | 1,2 (1,5) | 38,4 (40,4) | 1,7 (1,9) | 4,6 (5,4) · 761 KB | 3,4 (3,8) · 12 KB |
| 51 mil | 56,7 (62,2) | 1,2 (1,3) | 57,4 (62,1) | 1,8 (2,1) | 6,2 (7,4) · 1,1 MB | 3,4 (4,2) |
| 102 mil | 139 (157) | 1,9 (2,6) | 139,5 (185) | 2,1 (2,3) | 12,9 (14,9) · 2,3 MB | 7,2 (8,2) |
| 204 mil | 309 (403) | 1,2 (1,3) | 392 (455) | 2,5 (2,9) | 28,1 (34,3) · 4,6 MB | 3,4 (4,5) |
| 409 mil | 571 (671) | 1,6 (1,8) | 653 (752) | 2,0 (2,2) | 75,6 (92,4) · 9,2 MB | 6,5 (7,3) |
| 1,0 mi | 2.137 (2.389) | 1,1 (1,4) | **>120.000 (estouro)** | 1,6 (1,8) | 159 (165) · 22,6 MB | 11,7 (12,9) |

- Antigo cresce ~linear (Praticar e progresso) e estoura em 1 mi; novo fica em 1–3 ms e o bloco é ≈12 KB constante (11,7 ms a 1 mi, crescendo com o índice, não com o tópico).
- Filhos antigo (`catalog_children`): 11 → 92 ms (34 mil → 1 mi) contra 1,6–2,5 ms.
- Sob uma importação de 50 mil questões, leituras do Praticar tiveram pior caso de 8 ms (415 leituras).
- Manutenção: reconstrução completa dos contadores 0,35 s (51 mil) · 1,3 s (204 mil) · 5,4 s (1 mi). Carga sintética de 1 mi: ~53 s (não é custo de produção).
- **Custo no COMMIT** (`commit_cost_check.py`): importar 1.000 / 3.000 / 10.000 / 50.000 questões custa +0,04 / +0,04 / +0,07 / +0,35 s (INSERT sem contadores 0,02 / 0,04 / 0,12 / 0,44 s); remover 50.000 = 1,8 s. Concorrência sem erro, deadlock ou linha perdida: 4×3.000 e 8×3.000 em nós distintos (0,27 / 0,39 s), 8×3.000 e 4×10.000 no mesmo conjunto de nós (0,78 / 0,80 s de parede; o advisory lock serializa só a recontagem). Contadores consistentes em todos os casos. A recontagem no COMMIT **não é problemática** nesses volumes; alternativa não necessária.
- Limites desta medição: tempo de servidor local (não do plano do Supabase), sem rede nem aparelho; dados multiplicados (sem tópicos distintos de milhares de questões além do multiplicado); 4/5 alternativas, quarentena, traduções e categorias sobrepostas vêm do conteúdo real, não de distribuição sintética própria.
Tempos de cliente (≤ 50/100 ms com cache) dependem do aparelho e **não** foram medidos.

### Recuperação automática dos contadores
- `catalog_stats_health()` (service_role): versão, último erro, nós/matérias pendentes. `catalog_stats_heal(p_full)` (service_role): `false` reaplica a fila; `true` também compara TODOS os agregados (nós e matérias) com a contagem ao vivo e recontagem os divergentes (0,2 s com 17 mil). Falhas repetidas não geram laço; ao remover a causa, a próxima escrita ou o heal recupera. TRUNCATE de `questions`/categorias/proveniência/quarentena marca todos os nós.
- Rotina periódica **opcional**, não ativada: `supabase/ops/catalog_stats_heal_cron.sql` (pg_cron; só com autorização). Monitorar `dirty_nodes > 0` persistente ou `last_error` não nulo.
- Validade que expira com o tempo não exige recontagem (decidida na leitura por `expires_on`).

### Rollbacks (`tool/perf/rollback_check.py`, só local)
aplicar 1 e 2 → rollback 2 (RPCs novas somem, antigas funcionam: app novo com backend revertido cai no fallback PGRST202/42883) → rollback 1 (0 objetos residuais) → reaplicar 1 e 2 → verify vazio, saúde ok, grants corretos: **tudo OK**.

### Teste instável `answer_progress_flow_test`
Causa: o teste tocava a *primeira opção na tela*, mas o app embaralha as opções (desde 19/08, commit 39a2b213), então o nº de respostas erradas (esperado 2) variava (2, 3 ou 4). Defeito do teste, anterior a esta frente. Correção: escolher a opção pelo texto da opção armazenada; asserções e timeouts intactos. 6/6 execuções isoladas passam.

## 6. Cache offline e acesso Premium (revisado)
**Controles já existentes (suficientes para a leitura *online* e para o acesso offline autorizado):** o `AccessCubit`/roteador barra o app inteiro (paywall, conexão obrigatória, versão mínima) — sem acesso não se chega às telas de questões; offline vale só a autorização assinada (`authorizationExpiresAt`), que ao vencer leva à tela "conecte-se"; o servidor continua aplicando `content_access_ok()` em toda RPC; o cache de questões é **público** (sem progresso; progresso fica em chave por usuário e sai no logout).
**Lacuna encontrada:** o texto salvo (`questions.*` antigo e `qpages.*` novo) sobrevivia ao logout, à exclusão da conta, à perda confirmada do acesso e a mudanças de conteúdo no servidor (ex.: questão posta em quarentena continuava legível offline até o bloco ser rebaixado online). **Correção implementada:**
- `OfflineCache.clearProtectedContent()` apaga `questions.*` e `qpages.*` (e seus índices) — chamada no `signOut()`, na exclusão de conta e quando o gate vira `paywall` (servidor confirmou a perda: assinatura vencida/cancelada, período gratuito encerrado, revogação). `connectionRequired` (autorização offline vencida) **não** apaga: o gate já bloqueia e, ao reconectar com acesso válido, o conteúdo segue disponível.
- `OfflineCache.syncContentVersion(v)` com a versão de `practice_overview`: se o servidor reporta outra versão (publicação, remoção, **quarentena**, mudança), o texto salvo é descartado e rebaixado ao abrir cada tópico online. Custo: após uma mudança de conteúdo o aluno precisa reabrir online os tópicos que quiser levar offline.
- Mantido: assinante autorizado lê offline os blocos já baixados, sem terminar o tópico.
- Limite de tamanho: antes contava **caracteres** (`String.length`); agora conta **bytes UTF-8** (`maxCachedPageBytes = 2.500.000`). O arquivo do SharedPreferences no Android pode ocupar um pouco mais (escape XML/protobuf do backend); o limite é do texto armazenado, não do arquivo.
- Testes: `test/core/cache/offline_cache_access_test.dart` (limpeza seletiva, versão, bytes) e os existentes de cache/paginação.
- Não coberto por teste automatizado: a ligação `signOut()`/gate → `clearProtectedContent()` (uma linha em cada ponto; exige Supabase real).

## 7. Paginação em sessão: semântica final
Sem snapshot de sessão. Regras (todas testadas em `multiple_choice_paging_test.dart`): cursor `(order_index,id)`; IDs repetidos descartados; questão movida para antes do cursor simplesmente não aparece nesta sessão (próxima sessão a mostra); **o total nunca encerra a sessão enquanto o servidor indicar mais blocos** (`total = max(total do servidor, carregadas+1)`); bloco vazio após despublicação encerra a sessão ali, com o total real das **apresentadas** (resultado final = acertos / questões mostradas — questão nunca apresentada não conta como respondida); falha de rede mantém o botão para nova tentativa e a pré-busca volta ao reconectar; ao voltar da suspensão o cursor segue válido (e o `ConnectionMonitor` retoma a pré-busca). Versionamento por sessão foi **descartado** por complexidade: o efeito de uma mudança no meio da sessão é limitado a um total ligeiramente diferente.

## 8. Recuperação periódica (plano definitivo, não ativo)
`supabase/ops/catalog_stats_heal_cron.sql`: `catalog-stats-heal-fast` a cada 10 min (`heal(false)`) e `catalog-stats-heal-full` às 06:15 UTC = 03:15 BRT (`heal(true)`). Revisão: permissões (job roda como `postgres`, dono das funções; `anon`/`authenticated` sem EXECUTE — testado), idempotência (`cron.schedule` com o mesmo nome atualiza, não duplica), custo (full 0,24 s com 17 mil; ~1 varredura de `questions`), concorrência (lock consultivo só serializa recontagens; heal(true) concorrente com 2 importações sem erro/deadlock), monitoramento e desativação documentados no próprio arquivo. **Ativar somente após as migrations estarem verificadas em produção.**

## 9. TRUNCATE (teste funcional)
`tool/perf/truncate_check.py` cria o banco descartável `perf_trunc_tmp` (cópia por `pg_dump` do banco local, apagado ao fim): `TRUNCATE questions CASCADE` em transação explícita → antes do COMMIT os contadores são os antigos; depois, zerados, versão sobe, `verify` vazio; `TRUNCATE question_categories` → questões voltam a contar em enem/vestibular; TRUNCATE de proveniência e flags consistentes; `heal(true)`+`heal(false)` concorrentes com 2 importações → consistente. **Tudo OK.**

## 10. QA no emulador Android (profile) — `docs/perf/emulador/*.json` (`final_*` = servidor antigo/fallback; `newrpc_*` = RPCs novas, `--dart-define=NAV_RPCS=true`), harness `integration_test/perf`
Emulador isolado `Medium_Phone` (porta 5590, x86_64, GPU **swiftshader por software**), `flutter drive --profile`, backend falso com latência de 250 ms (150 ms na sessão). O emulador do outro agente (`JF_Phone`) não foi tocado.
- **Praticar com RPCs novas:** abertura a frio 462 ms (1 requisição: `practice_overview`) contra 567 ms com 4 requisições no servidor antigo (fallback `PGRST202` funcionando); troca ENEM/Vestibular/Concursos em memória: p50 0,2 ms; 50 aberturas/fechamentos p50 0,2 ms, memória estável (296→290 MB).
- **Abrir matéria:** 1ª visita 305–345 ms com RPC nova (1 requisição) contra ~545 ms no fallback (2 requisições); retorno 66–171 ms (cache imediato + revalidação silenciosa; 3 de 5 ≤ 100 ms, 152 e 171 ms em dois casos — acima da referência de 100 ms no emulador por software). O ponto "15 s" é a matéria de redação (não é lista de tópicos; limite do harness, não do app).
- **Sessão de 555 questões (nova):** 1ª questão em 284 ms (1 bloco); 60 respostas+avanços → 4 blocos pedidos (pré-busca ≤5 restantes), **0 esperas visíveis**, ~50 ms de overhead do app por ciclo (o resto são pausas do teste); reabrir o tópico **sem conexão** mostra a questão em 170 ms a partir dos blocos salvos.
- **Quadros:** em software o raster mediano fica em 16–20 ms (> 16,7 ms) mesmo parado na tela Início; os números de jank do emulador **não representam aparelho real**; o tempo de build (UI thread) fica em p50 ≈ 1 ms e p99 ≤ 9 ms. Nenhuma tela ficou com loader desnecessário nas medições; nenhuma alteração visual foi feita (só lógica de dados/cache).
- Limitações: backend simulado (não mede plano real), sem aparelho físico, sem verificação por screenshot de regressão visual nova (não há mudança de UI; os testes de varredura visual de Praticar 3 idiomas × 2 temas × 4 janelas passam).

## 11. Limites e não verificado
- Latências de rede/dispositivo real não foram medidas; o servidor medido é Postgres local (32 CPUs), não o plano do Supabase.
- Dados sintéticos multiplicam o conteúdo real; não modelam tópicos de milhares de questões distintas além do multiplicado.
- `IntrinsicHeight` só em 3 pontos pequenos; sem alteração.
- Suíte Flutter completa e `flutter analyze` (sem erros/warnings): ver relatório final.
- `CREATE INDEX CONCURRENTLY` e pg_cron **não** habilitados.

## 12. Implantação — procedimento final (somente com autorização; nada disso foi executado em produção)
0. **Pré-checagens:** `main` == base `4112c3bf` (sem migrations novas) e a única outra migration pendente é `20270110000100_learning_theory_tracks.sql` (branch de teoria; sem sobreposição de objetos: só lê `servable_questions`/`content_access_ok`); numeração `20270111…` > `20270110…`, então a ordem de aplicação é teoria → 0111 → 0112. `select version from supabase_migrations.schema_migrations order by 1 desc limit 3;` em produção para confirmar. Conflito textual previsto no merge com a branch de teoria: `answer_progress_flow_test.dart` (mesma correção feita nas duas; resolver ficando com qualquer uma). Backup/ponto de restauração do projeto.
1. Em **horário de baixa**, aplicar `20270111000100` (cria tabelas, triggers, TRUNCATE-triggers, health/heal e faz o backfill; a reconstrução leva ~0,4 s com 51 mil questões e ~5 s com 1 mi no Postgres local).
2. Verificar: `select * from catalog_stats_verify();` (vazio), `select * from catalog_stats_health();` (`dirty_*` = 0, `last_error` nulo), `select count(*) from catalog_node_question_stats;`.
3. Aplicar `20270111000200` (RPCs + índice `questions_node_order_id_idx`; em volume maior criar o índice antes com `CREATE INDEX CONCURRENTLY`).
4. **Smoke tests** (como `authenticated` de teste, nunca com dados reais): RPCs antigas `content_category_subjects('enem')`, `catalog_children(...)`, `catalog_node_progress_by_category(...)`, `get_catalog_questions(...)`; novas `practice_overview()`, `catalog_children_overview(...)`, `get_catalog_questions_page(...)` (1º bloco e cursor); como `anon`: `practice_overview` negada; `catalog_stats_heal/health/verify` negadas a `authenticated`.
5. Publicar o app (a ordem garante que o app novo encontra as RPCs; se não encontrar, cai no fallback).
6. **Só depois** de 24–48 h estáveis: ativar os jobs de `supabase/ops/catalog_stats_heal_cron.sql` (autorização própria).
7. **Monitoramento:** `catalog_stats_health()` (alerta: `dirty_nodes > 0` por > 2 execuções ou `last_error`), `catalog_stats_verify()` diário, `cron.job_run_details`, `pg_stat_statements` das 3 RPCs novas, latência p95 das RPCs no painel.
8. **Rollback:** app → reverter a versão (nada no banco); banco → `20270111000200.down.sql` e depois `20270111000100.down.sql` (testado em `tool/perf/rollback_check.py`, inclusive app novo + backend revertido); desativar os jobs antes (`cron.unschedule`).

## 13. Estado real em produção e QA no backend real (11/12/2026)

**Migrations aplicadas em produção** (projeto `cesuqfgrtcitatxvokez`, via conector Supabase; **não reaplicar**). O histórico registra versões geradas na hora da aplicação, diferentes dos nomes dos arquivos:

| Arquivo no repositório | Versão no histórico do Supabase |
|---|---|
| `20270111000100_catalog_question_stats.sql` | `20261211235542` — catalog_question_stats |
| `20270111000200_practice_navigation_rpcs.sql` | `20261211235604` — practice_navigation_rpcs |

Antes disso foi feito backup lógico em `C:\dev\backups\aprovaura\20261211_192329\` (restauração validada em banco descartável). Produção não tinha `supabase_migrations.schema_migrations` antes; qualquer `db push` futuro tentaria reaplicar estes arquivos pelos nomes: usar só `db query`/conector, ou alinhar o ledger antes. Jobs de recuperação periódica **não ativados**.

**Verificações no banco (feitas pelo ChatGPT):** 17.021 questões, 16.577 serváveis, 6.957 agregados por conteúdo e 394 por matéria, 19 triggers, zero divergências; comparação antigo×novo sem diferenças (ENEM 23, vestibulares 21, concursos 81 matérias; Artes 27 nós); paginação de Eletricidade (555 questões, pt/en/es) sem duplicidade.

**QA no app (APK profile, emulador Android, Supabase real, instrumentação de rede temporária não versionada):**
- Praticar usa `practice_overview` (≈10 KB, 196–258 ms); alternar objetivo reutiliza o cache (ENEM→outro→ENEM sem nova chamada); sem fallback para as RPCs antigas.
- Matérias/conteúdos usam `catalog_children_overview` (0,9–2,7 KB, 190–260 ms); Artes → Movimentos brasileiros → Barroco e Física → Eletricidade com progresso individual.
- Questões usam `get_catalog_questions_page`: 1º bloco 7–14 KB; prefetch do 2º bloco com cursor (`after_order`/`after_id`) ao chegar perto do fim do 1º (181 ms, sem espera visível); o tópico inteiro não é baixado. Total exibido (“Question N of 71”), acerto/erro com explicação, `register_question_answered`, favoritar/desfavoritar.
- Offline (modo avião): continuar nos blocos já carregados, responder com explicação; ao voltar a rede as respostas pendentes foram enviadas na próxima ação (a fila não reage sozinha à reconexão).
- Logout: o cache `qpages.*` e todo `usr.*` foram removidos; ficam só metadados públicos (títulos/contagens de catálogo e categorias).

**Pendências de QA (não executadas):**
1. **Troca de conta** no mesmo aparelho (conta A → logout → conta B): confirmar isolamento do cache individual (`usr.*`) e que `qpages.*` da conta A não aparece para B. Precisa de uma segunda conta de QA autorizada.
2. **Perda de acesso Premium** em ambiente de QA controlado: confirmar no aparelho que o paywall/expiração chama `clearProtectedContent` e apaga `qpages.*`/`questions.*`. Exige alterar a assinatura de uma conta de QA (nunca de aluno real). O logout já foi comprovado no aparelho; o paywall só por teste unitário.
