# Lacunas do importador atual frente aos contratos 1.1

# Lacunas do importador frente aos contratos 1.1 (estado em 12/12/2026)

Resolvidas nesta rodada (migration `20270110000100` ainda NAO aplicada em producao; testes: `supabase/tests/local/test_learning_importer_infra.sql` e `tool/content/learning/test_apply_to_db.py`, este com Postgres 17 em Docker):

| # | Lacuna | Resolucao |
|---|---|---|
| 2 | Traducao avulsa de ficha ja existente | RPC `content_upsert_theory_translation(source_id, locale, title, body_md, source_version)` (so `service_role`, idempotente) + `apply_to_db.py --translations arquivo.json [--apply]` |
| 3 | `source_version` nao transportado | validado (1..`content_version` vigente, PT422 `invalid_source_version`) e gravado como informado, tambem na traducao embutida; `get_theory_sheet` devolve `translation_stale` (traducao mais velha que a ficha: continua servida, sinalizada) |
| 5 | `p_batch_code` nao enviado | `apply_to_db.py` registra `teoria:<lote>` em `content_batches` e envia `p_batch_code`; `theory_sheets.batch_id` rastreia o lote |
| 6 | Metadados de verificacao das referencias perdidos | `refs()` preserva `isbn`, `type`, `verified` e `verificacao` (objeto real dos seeds: data, metodo, situacao, nota, evidencia) em `theory_sheets.refs` |
| 7 | Falsos positivos do meta-texto (`ficha`, `rascunho`, `dossie`, `revisao humana`) | regra trocada por marcadores de processo (`webfetch`, `a conferir`, `rascunho desta ficha`, `revisao humana pendente`...); testes com texto legitimo e ruim em `test_validate_batch.py` |
| 9 | `order_index` de trilha | nulo = manter (existente) / lista (nova); a RPC nao zera mais |

Contratos: `reference_date` deixou de ser obrigatorio (conteudo atemporal), `verificacao.metodo` e `source` aceitam o tamanho real dos seeds, `isbn` aceito. Medido sobre as 250 fichas reais (ids/campos normalizados): 0 falsos positivos nos codigos de texto; sobram so 2 URLs `http://` reais e 3 avisos de LaTeX.

Pendentes (NAO sao desta sessao; ficam com a frente de flashcards ou sem necessidade):

| # | Lacuna | Dono |
|---|---|---|
| 1 | Tabelas/RPC de flashcards | sessao de flashcards (migration reservada `20270112000100_flashcards.sql`) |
| 4 | `learning_track_steps.kind` nao aceita `flashcards`/`error_review`; `flashcard_ids` | sessao de flashcards (a trilha depende da tabela de flashcards) |
| 8 | Markdown/LaTeX/duplicidade completos no importador | cobertos por `validate_batch.py`, que e o portao antes de `batch_to_seed.py` + `apply_to_db.py` |
| 10 | Importador nao despublica nem apaga | comportamento desejado |
