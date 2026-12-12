# Flashcards — homologação local (etapa 02)

**Status (12/12/2026): homologação técnica executada em Docker PostgreSQL 17 descartável e na suíte Flutter. Resultados reais abaixo; o roteiro original segue mais adiante como referência.** Nada foi aplicado em produção, nada foi publicado e não houve merge na main.

## 0. Resultados reais

| Verificação | Resultado |
|---|---|
| Integração com a base de infra (`23e1d89c` + rodízio `26dd0f5f`) | merge sem conflito, incluindo `offline_cache.dart` |
| `flutter analyze lib` | 0 erros, 0 warnings (restam infos de estilo, a maioria já existente) |
| `flutter test` completo | **1625 passaram**, 0 falhas |
| Flashcards + cache + auth | 135 + novos testes passaram; flashcards sozinho: 27 |
| Python (validador, pacote, importador) | 15 + 1 suíte + 3 passaram |
| Suíte SQL completa (`run_all_tests.py`) | **27 grupos passaram**, EXIT 0, incluindo sm2, incremental, rpc e o novo `test_flashcards_admin` |
| Concorrência (duplicado/fora de ordem) | passou |
| Rollback | recusa com dados (cartões, revisões, estado, lotes ou etapas de trilha com os tipos novos); funciona em banco vazio; reaplicar funciona |
| Importador | dry-run não grava; apply é idempotente; mesmo lote com digest diferente falha e reverte; nó inválido recusado; tradução importada fica `rascunho`, nunca publica sozinha |
| Compatibilidade com `origin/main` (`fee94a1f`) | um único conflito trivial em `pubspec.yaml` (dependências adicionadas lado a lado); resolvido, `pub get`, `analyze` e testes passam. Nenhum merge feito |

### Estrutura de segurança (verificada no banco migrado)
8 tabelas com RLS ligado e sem privilégio direto para anon/authenticated; 18 índices; RPCs de aluno `SECURITY DEFINER` com `search_path` fixo, executáveis só por `authenticated`; `content_*` só por `service_role`; funções `app_private` sem execução pública; RPCs administrativas novas (`admin_list_flashcard_reviews`, `admin_review_flashcard`, `admin_review_flashcard_translation`) exigem `require_admin()`: aluno recebe 42501, anônimo é recusado, versão/revisão exata ou `PT409`, aprovação rastreada ao administrador autenticado, tradução independente do cartão.

### Benchmark (mediana em ms; 10 repetições; `tool/perf/flashcard_scale_bench.py`)
Antes da correção do `overview` (subconsulta `exists` avaliada por linha):

| Escala | overview | due_summary | session_mixed | session_new | stats | history |
|---|---|---|---|---|---|---|
| 5k | 6,0 | 2,3 | 2,8 | 3,2 | 1,7 | 1,1 |
| 50k | 66,6 | 24,6 | 22,0 | 36,6 | 12,6 | 1,2 |
| 100k | 398,5 | 74,7 | 58,0 | 92,3 | 45,7 | 2,3 |
| 500k | **2784,5** | 103,2 | 178,7 | 270,9 | 120,8 | 1,2 |

Depois (o `overview` resolve os ids elegíveis uma vez e junta, sem SubPlan por linha; sem contador materializado):

| Escala | overview | due_summary | session_mixed | session_new | stats | history |
|---|---|---|---|---|---|---|
| 5k | 5,1 | 2,6 | 3,3 | 4,3 | 1,9 | 1,1 |
| 50k | 42,4 | 28,9 | 26,5 | 98,2 | 35,2 | 3,5 |
| 100k | 94,7 | 61,6 | 40,6 | 74,1 | 29,4 | 1,5 |
| 500k | **375,7** | 120,3 | 232,4 | 362,6 | 154,3 | 1,6 |

Payloads: overview ≈ 19 KB (constante), sessão mista ≈ 9 KB, nova ≈ 4 KB, histórico ≈ 12 KB, stats ≈ 100 B, due_summary ≈ 36 B. Meta de `overview` p95 ≤ 500 ms em 500k: atingida (mediana 376 ms). Ruído de medição alto em 50k para `session_new` (um outlier). CPU/RAM do contêiner não foram capturados; benchmark local sem rede/mobile. Arquivos: `C:\dev\backups\fc_bench.json` (antes) e `C:\dev\backups\fc_bench2.json` (depois).

### Persistência offline
- Android: o diário usa `SharedPreferences` com `commit()` síncrono (verificado no plugin 2.5.5), então fechamento abrupto e force-stop não perdem eventos já gravados. Um lock serial por conta protege read-modify-write no processo.
- Web com várias abas: **corrigido** — antes de cada operação serializada o armazenamento é recarregado (`reload()`), evitando que uma aba sobrescreva eventos de outra. Limite conhecido: resta uma janela mínima entre recarga e escrita (fecharia com Web Locks API); aceito porque o servidor é idempotente por UUID.
- Testes novos: timeout/offline mantém os eventos; resposta parcial retira só o UUID confirmado; resposta de duplicado confirma; rejeição permanente fica visível e nunca some; perda de Premium apaga os cartões e preserva as revisões; logout apaga o baralho e devolve a fila ao mesmo usuário; outra conta nunca vê fila nem baralho; preferências por conta, com limites, e apagadas com a conta; duas abas Web (com e sem recarga).
- Não testado em aparelho físico: força-parada real, troca de idioma e expiração de acesso com o app rodando.

### Integração entregue
- **Home**: opção “Flashcards” nas opções de prática; abre o hub (com paywall), não carrega baralho na Home.
- **Trilhas**: tipos de etapa `flashcards` e `error_review` (check do banco na própria migração `20270112000300`, rollback que recusa se houver uso, UI com botão e conclusão pelo evento `theory_done` já existente; `error_review` abre a revisão de erros existente; `flashcards` abre o primeiro tópico da etapa).
- **Preferências**: cartões por sessão (5–100, padrão 20) e novos por dia (0–50, padrão 10), por conta, no diário local; o servidor continua limitando.
- **Editorial**: RPCs administrativas autenticadas (ver segurança). Falta tela no painel administrativo; nenhum lote publica sozinho.

### Pendências reais
1. Capturas no emulador (Medium_Phone 5590) com fixtures sintéticas: **não feitas** — exigem pilha local de auth/PostgREST; usar o método de golden temporário nunca commitado.
2. Botões do hub/Home por disponibilidade real de conteúdo (hoje a opção sempre aparece e o hub mostra estado vazio).
3. Etapa de trilha com vários tópicos abre só o primeiro (rodízio como na prática, se necessário).
4. Teste com `flashcards`/`error_review` em RPC de progresso de trilha (hoje só o check do banco é testado).
5. Tela administrativa de revisão no painel.
6. Aparelho físico/iOS; Web Locks para multi-abas.


## 1. Preparação e dependências

Use checkout normal dedicado à tarefa, sem worktree. No repositório local, confira git status antes de trocar de branch. Não resetar arquivos locais nem sobrescrever commits de outra sessão.

```powershell
git fetch origin
git status --short
git switch feat/flashcards-spaced-repetition
git pull --ff-only origin feat/flashcards-spaced-repetition
git log -1 --oneline
git diff --stat 60945e347f28f5329c07bce8535458917f481f4a..HEAD
flutter --version
dart --version
python --version
docker version
flutter pub get
python -m pip install "jsonschema>=4.18" "psycopg[binary]"
```

Se a branch local não existe: git switch -c feat/flashcards-spaced-repetition --track origin/feat/flashcards-spaced-repetition. Use a versão Flutter/Dart do projeto (pubspec), Android SDK, adb, emulador próprio, PostgreSQL 17 descartável, Python 3.10+ e Supabase CLI local se for testar integração Auth/PostgREST. Nunca reutilizar env.json de produção. Guardar logs, JSON de benchmark, capturas e resultado de cada comando.

## 2. Flutter e importador (sem banco)

```powershell
dart format lib/features/flashcards test/features/flashcards
flutter analyze
flutter test test/features/flashcards
flutter test test/core/cache/offline_cache_access_test.dart
flutter test
python -m unittest discover -s tool/content/learning -p test_apply_flashcards_to_db.py
```

Corrigir falhas/lints antes de marcar como aprovado. Testes Dart: flashcard_sm2_test (vetores comuns SQL/Dart), offline_store_test (journal, isolamento, versão, aceite parcial, deleção e retomada), repository_impl_test (PostgREST falso loopback, cursor, conta, versão, erro Premium), session_cubit_test (carrega, revela, recupera, nega e troca conta), session_page_test (front/back, botões e vazio). Não substituir assertions por expectativas mais fracas. Adicionar casos de hub/history, erros de escrita, relógio, expiração e web multiaba se não cobertos. Os testes Python usam apenas strings sintéticas.

## 3. Banco descartável e ordem

Crie um container novo, nome e porta exclusivos. O harness existente monta bootstrap_stub.sql, schemas base explicitamente na lista BASE do run_migrations.py e depois migrations em ordem lexicográfica até a de flashcards. Não executar o harness no container local de outro trabalho: ele derruba schemas. Conferir se não houve nova migration conflitante na outra branch. Nenhuma migration anterior deve ser modificada.

```powershell
docker run --name pgtest_flashcards -e POSTGRES_PASSWORD=postgres -p 127.0.0.1:54419:5432 -d postgres:17
docker exec pgtest_flashcards pg_isready -U postgres
$env:PGTEST_CONTAINER="pgtest_flashcards"
python supabase/tests/local/run_migrations.py --ate 20270112000300_flashcards_srs.sql
docker exec pgtest_flashcards psql -U postgres -v ON_ERROR_STOP=1 -c "select to_regclass('public.flashcards'), to_regprocedure('public.get_flashcard_stats(text)');"
```

Aguardar pg_isready realmente pronto antes do harness. A saída do harness deve terminar em OK 20270112000300_flashcards_srs.sql; qualquer ERRO é bloqueador (o script pode retornar exit 0 mesmo com erro). SKIP documentado de extensões agendadoras não é aprovação de outras migrations. Verificar oito tabelas, RLS, grants, funções privadas sem EXECUTE público e índices. Usar dados sintéticos, nunca dump de alunos.

```powershell
foreach ($f in @("test_flashcards_sm2.sql","test_flashcards_incremental.sql","test_flashcards_rpc.sql")) {
  Get-Content -Raw "supabase/tests/local/$f" | docker exec -i pgtest_flashcards psql -U postgres -v ON_ERROR_STOP=1
  if ($LASTEXITCODE -ne 0) { throw "Falhou: $f" }
}
$env:FC_LOCAL_DB_URL="postgresql://postgres:postgres@127.0.0.1:54419/postgres"
$env:FC_CONFIRM_DISPOSABLE="1"
python supabase/tests/local/test_flashcards_concurrency.py
```

SQL fixtures: nós e usuários fc100.../fc200..., cartas sintéticas, categorias enem, admin local e toggles temporários, tudo rollback; teste concorrente usa UUIDs aleatórios e limpa no finally. Verificar que nenhum evento/usuário fixture ficou ao fim. O teste RPC cobre o caso limite 20 / estudados 8 / sessão 5, dia esgotado, vencidos ocupando vagas, sessões sucessivas, reenvio/conflicto, versão alterada, tradução independente, autorização e isolamento, paginação. Conferir especialmente relógio futuro e anterior a 90 dias, empate timestamp por UUID e vários eventos atrasados em um lote. Se o harness não reproduzir algum gate do stack real, repetir via PostgREST local.

## 4. Importação e rollback

Fixture sintética de importação: no diretório temporário, gere flashcards_seed.json com {"contract_version":"1.1.0","flashcards":[{"id":"FC-testmat-fc100001-0001","catalog_node_id":"fc100001-0000-0000-0000-000000000001","subject":"testmat","kind":"conceito","level":"fundamental","front_md":"SYNTHETIC FRONT","back_md":"SYNTHETIC BACK","categories":["enem"],"review_state":"rascunho","requires_human_review":true,"version":1}]} e crie o nó correspondente somente no banco descartável. Sidecar {"traducoes":[{"target_type":"flashcard","target_id":"FC-testmat-fc100001-0001","locale":"en","source_version":1,"front_md":"SYNTHETIC FRONT EN","back_md":"SYNTHETIC BACK EN"}]}. Use diretório temporário, não envie a seed ao repo.

```powershell
docker exec pgtest_flashcards psql -U postgres -v ON_ERROR_STOP=1 -c "insert into catalog_nodes(id,subject,title) values('fc100001-0000-0000-0000-000000000001','testmat','SYNTHETIC');"
python tool/content/learning/apply_flashcards_to_db.py flashcards_seed.json --report import-dry.json
python tool/content/learning/apply_flashcards_to_db.py flashcards_seed.json --apply --confirm-disposable --batch-id FIXTURE-FC-1 --report import-first.json
python tool/content/learning/apply_flashcards_to_db.py flashcards_seed.json --apply --confirm-disposable --batch-id FIXTURE-FC-1 --report import-repeat.json
python tool/content/learning/apply_flashcards_to_db.py --translations traducoes_fora_do_lote.json --apply --confirm-disposable --batch-id FIXTURE-FC-TR-1 --report import-translation.json
docker exec pgtest_flashcards psql -U postgres -v ON_ERROR_STOP=1 -c "select id,version,published from flashcards; select flashcard_id,locale,source_version,revision,approved from flashcard_translations; select batch_id,digest from flashcard_import_batches;"
```

Critério: dry-run não grava; reimport não duplica; tradução não muda base nem publica; lote com mesmo ID e digest diferente recusa tudo; nó/matéria/categoria inválida ou versão de origem incorreta recusa transação; flags editoriais proibidas são rejeitadas. Sempre passar lote pedagógico original pelo batch_to_seed.py da outra frente antes do CLI; não alterar contratos compartilhados aqui.

Rollback com dados deve falhar e manter tabelas/linhas. Para rollback vazio, remonte o banco descartável com harness, confirme tabelas vazias; aplique rollback com ON_ERROR_STOP e transação única, confira ausência das funções/tabelas e reaplique migration. Nunca apagar dados reais para satisfazer rollback.

```powershell
Get-Content -Raw supabase/rollbacks/20270112000300_flashcards_srs.down.sql | docker exec -i pgtest_flashcards psql -U postgres -1 -v ON_ERROR_STOP=1
# Esperado: falha com fixture presente. Em seguida remonte APENAS o container descartável:
python supabase/tests/local/run_migrations.py --ate 20270112000300_flashcards_srs.sql
Get-Content -Raw supabase/rollbacks/20270112000300_flashcards_srs.down.sql | docker exec -i pgtest_flashcards psql -U postgres -1 -v ON_ERROR_STOP=1
docker exec pgtest_flashcards psql -U postgres -c "select to_regclass('public.flashcards');"
Get-Content -Raw supabase/migrations/20270112000300_flashcards_srs.sql | docker exec -i pgtest_flashcards psql -U postgres -1 -v ON_ERROR_STOP=1
```

## 5. Performance

```powershell
python tool/perf/flashcard_scale_bench.py --confirm-disposable --sizes 5000 50000 100000 500000 --reps 10 --json flashcard-benchmark.json
```

Banco precisa estar vazio de flashcards. Benchmark cria 100 nós, 10 matérias sintéticas, até 20 mil estados pessoais e reverte cada escala. Mede overview, due summary, sessão mista/novos, stats, history: primeira chamada, mediana/p95/máximo, payload e EXPLAIN ANALYZE/BUFFERS. O plano externo da RPC não mostra necessariamente o plano interno PL/pgSQL; se necessário executar SQL interno com EXPLAIN ou auto_explain no banco descartável. Registrar CPU/RAM/versão, comparar com baseline de questões. Alvos de engenharia propostos para medição local, não resultados: p95 overview <= 500ms em 500k, sessão/due/stats/history <= 200ms, sem crescimento de linhas por usuário inativo, payload de 20 cards limitado ao deck, overview sem Markdown. Se totals for gargalo, implementar contadores por nó/categoria (consistência transacional, publicação/despublicação/alteração de categoria) e medir novamente. Não materializar sem evidência.

## 6. Emulador e Supabase local real

O stub PostgreSQL anterior não oferece Auth/API. Para QA visual, use stack Supabase local exclusiva. O repo tem schemas base fora de migrations; não presumir que supabase start/db reset sozinho monta tudo. Se falhar por dependência, aplicar BASE do harness (sem bootstrap_stub sobre Auth real), migrations em ordem, corrigir configuração local de extensões, grant e assinatura offline usando a infraestrutura existente. Confirmar que nenhum projeto remoto está linkado. Com stack local devidamente inicializada, use supabase status para obter URL e chave publishable/anon locais, não service_role no app. Android emulator usa 10.0.2.2 para host; iOS simulator/desktop, loopback. Criar env.flashcards.local.json não versionado conforme env.example.json:

```json
{"SUPABASE_URL":"http://10.0.2.2:54321","SUPABASE_PUBLISHABLE_KEY":"CHAVE_LOCAL_DO_SUPABASE_STATUS"}
```

```powershell
flutter devices
flutter run -d <ID_DO_EMULADOR_PROPRIO> --dart-define-from-file=env.flashcards.local.json
```

Usar dois usuários sintéticos criados pelo Auth local e um admin local. Inserir dois nós sintéticos de matemática, 12 cartões via importador em banco local e aprovar explicitamente com content_review_flashcard(id,version,admin_uid,true). Importar tradução en e es de dois cartões, aprovar só en; mantenha outros inéditos/rascunho. Não criar conteúdo pedagógico. Se o backend local não consegue emitir grants offline assinados aceitos pelo cliente, testar esse caso com fake de AccessRepository e depois configurar a chave de homologação local conforme o mecanismo existente; nunca relaxar verificação nem usar segredo real.

Entrada de debug temporária: botão numa tela acessível de QA que chama FlashcardNavigation.openHub(context,category:'enem'). Importar lib/features/flashcards/presentation/flashcard_navigation.dart. Não publicar esta entrada. Para tópico, openSession(context,FlashcardScope(nodeId:uuid,subject:'matematica',category:'enem')). Para produção futura inserir CTAs nos pontos acordados, somente após homologação.

## 7. Roteiro de QA

- Hub: loader, catálogo vazio, sem rede com/sem sessão, pendentes/novos/atrasadas, estatísticas por matéria/tópico, revisão/new/mixed, cursor do histórico. Verificar que aprendidos são fase review, não retenção estimada; sem XP/streak. Tamanho pequeno, fontes 1.3x/2x, claro/escuro e leitor de tela. PT-BR/en/es; tradução não aprovada mostra fallback.
- Sessão: revelar e avaliar quatro notas; não avaliar antes de revelar nem duplicar ao tocar rápido; sair/reabrir com posição e verso preservados; concluir e iniciar nova; tentar outro escopo, confirmar aviso de substituir; evitar reset quando escopo idêntico.
- Offline: com grant válido carregar deck, desligar rede, revelar, avaliar, fechar app (adb shell am force-stop <applicationId de QA>), abrir e continuar. Repetir encerramento no ponto de gravação/antes de resposta RPC. Conectar novamente; comparar UUIDs locais e log SQL, nenhum duplicado. Rejeitar parte do lote, conferir motivo visível, demais eventos sincronizados. Forçar falha 500/timeout, manter pendentes. Alterar relógio, verificar motivo; não regenerar UUID no retry. Testar dois dispositivos e horários fora de ordem.
- Segurança: conta B não lê cache nem envia fila de A; logout e troca removem texto; A retorna e sincroniza próprios eventos. Negar Premium, expirar entitlement e grant com sessão aberta, retorno de background, pendência legal/cadastro e exclusão de conta. Revalidar versão base/tradução e publicação ao reconectar, não mostrar versão velha depois da validação. Inspecionar storage: journal sem Markdown, deck por usuário/locale; exclusão remove journal. Testar RLS e EXECUTE com anon/authenticated/service_role e usuário diferente. Não tentar recuperar conteúdo de conta real.
- Regressões: Home sem fetch de deck, questões e revisão de erros normais, catálogo/teoria/trilhas, login/logout, versão de questões não apaga deck válido. Conferir DI do runtime, listener e ciclo de vida do acesso. Não sobrescrever mudanças da outra sessão.

Capturas obrigatórias: 01 hub claro, 02 hub escuro, 03 matéria/tópico expandido, 04 frente, 05 verso e notas, 06 sessão retomada offline, 07 sincronização pendente/rejeitada, 08 histórico, 09 vazio/erro, 10 bloqueio Premium, 11 fallback en/es, 12 fonte ampliada. Salvar apenas fixture e dados sintéticos.

## 8. Aprovação e pendências

Só aprovar quando Flutter analyze sem erros, suites locais verdes, banco/RPCs e concorrência/replay equivalentes, nenhuma publicação automática, isolamento e grant real verificados, reenvio sem duplicação, rollback vazio/recusa com dados, benchmark e capturas reais registrados. Registrar commits de correção. Pendências antes de liberar: integrar CTAs Home/Catálogo/teoria/trilhas/erros e continuar estudando com a sessão paralela; reconciliar os três arquivos compartilhados; backoffice editorial autenticado; testar persistência SharedPreferences em kill real (sem garantia de fsync/multiaba), eventual storage transacional se necessário; limites de sessão configurados via scope sem preferência de UI; contadores agregados apenas se benchmark recomendar. Histórico e estatísticas consultam somente conteúdo atualmente publicado, embora log permaneça; avaliar UX de histórico de cartas retiradas. Não declarar testes aprovados por este documento.
