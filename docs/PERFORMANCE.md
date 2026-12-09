# Performance — listagem de matérias e caches

Branch `feat/materias-secoes-perf`. Este documento descreve o que mudou, os
limites adotados, como reproduzir as medições e o que ficou de fora.

## 1. Listagem de matérias (Praticar)

- Matérias agrupadas em seções por `SubjectArea` (a mesma classificação dos
  filtros). Os chips ficam fixos no topo (`SliverPersistentHeader` pinned) e
  funcionam como atalhos de rolagem; ao rolar à mão, o chip da seção visível
  é destacado (scroll-spy; no fim da lista, a última seção).
- A seção selecionada reutiliza o brilho do nível do perfil
  (`AuraAnimatedBorder`). O brilho descansa enquanto a lista rola (evita
  repintar a cada quadro) e respeita "reduzir animações".
- A tela **sempre abre em "Todas"**. O primeiro chip depois de "Todas" é o
  último filtro usado (guardado por objetivo); a ordem dos chips fica fixa
  durante a visita.
- Alinhamento: `getOffsetToReveal` já considera o cabeçalho fixo; não se
  subtrai a altura dele de novo.

## 2. Caches e limites

| Item | Regra |
|---|---|
| Catálogo de matérias (`SubjectCatalogRepositoryImpl`) | memória por usuário; TTL 2 min (ordenado) / 10 min (outros objetivos); requisições simultâneas compartilhadas; trocar de conta zera. `peekSubjectKeys` mostra de imediato a ordem provisória (sem atividade) enquanto a ordenada carrega. |
| Cache offline de baralhos (`OfflineCache.writeBounded`) | no máx. 40 baralhos **e** 3.000.000 caracteres por prefixo (LRU; nunca expulsa a entrada recém-gravada). |
| Prática rápida offline | amostra até 6 baralhos embaralhados. |
| `CatalogCubit.refresh()` | com dados já carregados, atualiza só o progresso (1 RPC), não a lista. |
| `HomeSummaryCubit.load()` | chamadas simultâneas compartilham a mesma execução. |
| Abas do shell (`ActiveTabStack`) | `IndexedStack` + `TickerMode`: abas ocultas não animam (loaders, chama, brilho). |

Serialização JSON fica na thread principal. Medido no emulador (profile):
baralho de 1.000 questões (1,2 M caracteres) = 4 ms para codificar e 3 ms para
decodificar; 6.000 questões (7,5 M) = 26 ms / 16 ms; nenhum bloqueio de UI
medido. Via `Isolate.run` ficou **mais lento** (7–49 ms) e bloqueou a UI até
33 ms só copiando a mensagem. Decisão: sem isolates.

## 2.1 Medições (emulador, profile, backend falso com 250 ms de latência)

| Cenário | Resultado |
|---|---|
| Abertura fria de Praticar (cache miss) | 313 ms (≈ latência simulada: 3 RPCs de matérias em paralelo + atividade) |
| Troca de objetivo, 1ª visita (matérias já conhecidas) | 0,1–0,7 ms (ordem provisória por `peekSubjectKeys`) |
| Troca de objetivo, repetida (cache hit) | p50 0,23 ms, p99 9,5 ms; 0 requisições novas de matérias |
| Reabrir a tela 50× (cache hit) | p50 0,1 ms, máx 0,44 ms; **0 requisições**; RSS 272→272 MB |
| Revalidação em segundo plano | 1 RPC (`my_subject_activity`), sem bloquear a tela |
| Rolagem (550 quadros, Concursos) | build p99 3,9 ms; raster p50 2,4 ms / p99 16,8 ms; 12 quadros > 16 ms, 0 > 33 ms |
| Cache de baralhos, 100 baralhos de 400 questões | sem limite: 100 baralhos / 49,9 M caracteres, RSS 264→342 MB; com limites: 6 baralhos / 3,0 M caracteres, RSS →252 MB |
| Banco de 15 mil / 50 mil / 100 mil questões | abertura de matérias 251–253 ms, tópicos 251–252 ms, maior tópico 254–273 ms; UI bloqueada ≤ 10 ms; RSS estável (236–252 MB) |

Limitações: o emulador usa GL por software (raster exagerado), a latência é
simulada e o servidor real não foi medido (planos de execução não avaliados). O
alinhamento por seção está no bloco E do JSON: toda seção com espaço para rolar
para no mesmo y (113 px, logo abaixo do cabeçalho fixo); as últimas seções
param no fim da lista, o que é esperado.

## 2.2 Navegação alternada (100 ciclos) e telas ocultas

`integration_test/perf/navigation_perf_test.dart` (`PERF_NAME=navigation`): o
shell real (Início/Praticar/Perfil) com 100 navegações alternando abas e telas
empilhadas (Favoritos, Revisão de erros, Tópicos de uma matéria).

| Medida | Resultado |
|---|---|
| Memória (RSS) | 262 → 274 MB nos primeiros 10 ciclos (aquecimento), depois estável em 278–282 MB até o ciclo 100 |
| Requisições em 100 ciclos | Favoritos 20, Erros 40 (2 por abertura), Tópicos 20 + 20 de progresso: cada abertura refaz seus dados, sem acúmulo nem repetição extra |
| Quadros | p50 de build 0,5 ms; p99 2,2 ms. Raster p50 16 ms por causa do GL por software do emulador |

Custo parado por aba (3 s sem interação):

| Aba visível | Quadros desenhados |
|---|---|
| Início | 199 (animação contínua por desenho: chama da sequência e brilho da meta diária; isolados por `RepaintBoundary`) |
| Praticar | 3 |
| Perfil | 6 |

Quando Praticar ou Perfil estão na frente, os quadros da Início somem: abas
ocultas não animam (`ActiveTabStack`). Telas empilhadas sobre o shell não
foram medidas isoladamente. As animações da Início enquanto ela está na
frente são intencionais e não foram alteradas.

## 2.2.1 Abertura de matérias (Praticar → lista de tópicos)

`integration_test/perf/subject_open_perf_test.dart` (`PERF_NAME=subject_open`),
Concursos, 6 matérias, latência simulada de 250 ms por requisição:

| Visita | Tempo até o 1º tópico | O que acontece |
|---|---|---|
| Primeira (nada salvo) | 537–551 ms | 2 requisições em sequência (`catalog_children`, depois `catalog_node_progress_by_category`): ≈ 500 ms de rede simulada + ~40 ms do app |
| Retorno (cópia salva) | 50–53 ms | mostra a cópia salva na hora e revalida em segundo plano |
| Praticar (abertura fria) | 308 ms | 3 RPCs de matérias em paralelo + atividade |

Uma matéria (índice 4) abre página própria, sem lista de tópicos: o 15 s do JSON
é o limite de espera do teste, não tempo de abertura. Uma visita de retorno
(índice 3) levou 873 ms; não repeti nem expliquei. A 1ª visita depende de duas
idas ao servidor em série porque o progresso precisa dos ids dos tópicos; juntar
as duas exigiria mudar o RPC (não feito, sem medição do servidor real).

## 2.3 Dados antigos e limite de cache

Baralhos gravados por versões anteriores (sem índice) são aparados na primeira
gravação depois da atualização: o índice é reconstruído a partir das chaves
existentes e o corte por quantidade e por tamanho vale na hora (teste
`offline_cache_bounded_test.dart`). Sair da conta apaga só os dados pessoais;
o conteúdo público fica. Cobertos por teste: fallback offline, erro real não
escondido, resposta vazia não sobrescreve, chave por idioma, isolamento por
conta.

## 3. Painel administrativo

`DashboardPage` agora rola sozinho se for montado com altura limitada.
Corrigidos estouros reais (legenda, eixo do gráfico, barra superior em 320 px,
seletor com texto grande). `test/features/portal/dashboard_layout_test.dart`
varre 8 janelas × 2 escalas de texto e falha em qualquer overflow.

## 4. Harnesses reproduzíveis (fora do build de produção)

`integration_test` é dependência **de desenvolvimento**; nada disso entra no APK
de release. Usa um backend HTTP falso (latência simulada de 250 ms): mede o que
o **app** faz (requisições, UI thread, memória), não o tempo real do servidor.

```powershell
$env:PERF_LABEL='run1'; $env:PERF_NAME='practice'
flutter drive --profile --driver=test_driver/perf_driver.dart --target=integration_test/perf/practice_perf_test.dart -d emulator-5554

$env:PERF_NAME='storage'
flutter drive --profile --driver=test_driver/perf_driver.dart --target=integration_test/perf/storage_scale_test.dart -d emulator-5554
```

Saída: `build/perf/<label>_<name>.json`. O emulador usa GL por software: os
tempos de raster são exagerados; compare só entre execuções.

## 5. Banco de dados (nada aplicado)

- `get_mock_exam_availability` já foi reescrita em conjunto
  (`20270108000500`).
- `list_pending_error_topics`, `list_favorite_topics` e `get_profile_stats`
  chamam `question_in_category()` por linha, mas só sobre as linhas **do
  usuário** (erros/favoritos dele), e a chave primária
  `question_categories (question_id, category)` cobre o `exists`. Reescrever em
  conjunto exigiria varrer a categoria inteira — provavelmente pior. Sem
  evidência de ganho, **nenhuma migration foi criada**. Para decidir com dados
  reais, rodar `EXPLAIN (ANALYZE, BUFFERS)` dessas funções no banco de homologação.
- O banco do Aura não foi acessado nesta etapa.
