# Lacunas do importador atual frente aos contratos 1.1

Nada abaixo foi alterado em `import_theory.py`/`apply_to_db.py`/migrations (as correções pedem SQL e o teste `test_apply_to_db.py`, que usa Docker/Postgres local e deve ser rodado pelo líder).
O adaptador `batch_to_seed.py` contorna cada item da forma indicada.

| # | Lacuna | Efeito hoje | Contorno atual | Mudança mínima necessária |
|---|---|---|---|---|
| 1 | Não existem tabelas/RPC de flashcards | `flashcards_seed.json` não pode ser importado | adaptador gera o arquivo marcado "SEM DESTINO DE BANCO" | migration (`flashcards` + traduções + progresso/SRS) e `content_upsert_flashcard`; novo passo em `apply_to_db.py` |
| 2 | Tradução de ficha só é gravada junto do upsert da ficha (`p_translations`) | tradução cuja ficha só existe no banco (`TRAD_FONTE_FORA_DO_LOTE`) não tem como entrar | adaptador a separa em `traducoes_fora_do_lote.json`; reenviar a ficha completa no lote resolve | RPC `content_upsert_theory_translation(source_id, locale, title, body_md)` + leitura de `traducoes_fora_do_lote.json` em `apply_to_db.py` |
| 3 | `source_version` da tradução não é transportado: o banco grava a `content_version` vigente | tradução desatualizada passa a constar como atual depois de importada; a checagem existe só no validador | `TRAD_VERSAO_DESATUALIZADA` barra no lote | passar `source_version` à RPC e gravar o valor informado; app/admin sinaliza `source_version < content_version` |
| 4 | Check `learning_track_steps.kind` não aceita `flashcards`/`error_review` | RPC falha (23514) | adaptador separa essas trilhas em `tracks_extensao_sem_destino.json` | ampliar o check na migration + tratamento no app; `flashcard_ids` precisa de tabela `learning_track_step_flashcards` |
| 5 | `p_batch_code` (content_batches) existe na RPC de ficha mas `apply_to_db.py` não o envia | lote só fica rastreado por `origin = 'seed:<batch_id>'` | adaptador grava `lote = batch_id` | enviar `p_batch_code` quando o lote existir em `content_batches` (pequeno, mas exige rodar `test_apply_to_db.py`) |
| 6 | `refs()` persiste só `source`, `citation`, `url` | `type`, `verified`, `verificacao` das referências se perdem | permanecem no seed (ignorados) | coluna/jsonb adicional se o app precisar exibir verificação |
| 7 | `import_theory.validate` recusa o texto "ficha", "rascunho", "revisão humana"... (`META`) em título/corpo | falso positivo para conteúdo legítimo (ex.: "ficha de cadastro"); o validador de lotes repete a regra para não divergir | `META_TEXTO_PROCESSO` | trocar a regra por marcadores explícitos de processo (decisão editorial) |
| 8 | `import_theory.validate` não checa Markdown/LaTeX completos, hierarquia do catálogo, traduções nem duplicidade de conteúdo | só `$` ímpar, HTML e meta-texto | `validate_batch.py` cobre | opcional: chamar `validate_batch` a partir do importador |
| 9 | `order_index` de trilha: sem o campo, o importador usa a posição na lista do seed (1..n) | trilhas de lotes novos competiriam com as existentes | definir `order_index` nos registros de trilha do lote | `apply_to_db.py` passar `None` quando ausente (RPC já trata nulo como "manter" só em parte: `coalesce(p_order_index,0)`) |
| 10 | Importador não despublica nem apaga o que sai do lote | comportamento desejado; remoção só pelo admin | — | — |

Itens 5 e 9 são pequenos, mas mexem em `apply_to_db.py` e precisam do teste com Docker; ficam como decisão do líder.
