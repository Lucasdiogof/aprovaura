# Relatório: `test_apply_to_db.py` e `catalog_node_not_found`

**Conclusão: problema de fixture/ambiente descartável; não é regressão de integração nem defeito do importador de teoria.** Nada no importador foi alterado.

- Sintoma: no banco descartável usado pela frente de flashcards (migrações + suíte SQL), `LEARN_DB_URL=… python tool/content/learning/test_apply_to_db.py` falha em `apply_to_db.py` com `psycopg.ProgrammingError: catalog_node_not_found` (DETAIL `catalog_node_id=cc048e8a-…`), levantado por `content_upsert_theory_sheet`.
- Causa: o docstring do teste exige como pré-requisito "banco montado por `run_migrations.py` com `catalog_nodes` do cache (`perf_learning_seed.py --seed` faz isso)". O banco das suítes SQL não tem os 998 nós reais do catálogo, e o importador recusa fichas apontando para nó inexistente (comportamento correto).
- Reprodução do diagnóstico: contêiner novo `postgres:17`, `run_migrations.py`, `perf_learning_seed.py --seed --sheets 60 --servable 2000`, depois o teste: **EXIT 0** — "OK: 223 fichas e 14 trilhas não publicadas; dry-run não grava; --apply com referência ausente recusado (exit 3); reimportação idempotente; lote rastreado…".
- Migração de flashcards no mesmo banco (`20270112000300`) não interfere: o teste passa com ela aplicada.
- Encaminhar à frente de teoria apenas como melhoria opcional: fazer o teste falhar com mensagem clara ("rode perf_learning_seed.py --seed antes") ou semear os nós sozinho. Sem ação urgente.
