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

Serialização JSON roda na thread principal; só vai para isolate se a medição
(`storage_scale_test`, bloco F) mostrar bloqueio perceptível.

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
