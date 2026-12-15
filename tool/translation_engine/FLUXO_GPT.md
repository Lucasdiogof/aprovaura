# Fluxo GPT Work (a engine NAO traduz; o GPT traduz)

Provedores automaticos (Azure/Google/Libre/Ollama/TranslateGemma) continuam no codigo, **desativados**: `run` falha a menos que `"auto_translate": true` no `te_config.json`.
Veredito da avaliacao: `RESULTADO_AVALIACAO.md`.

## Ciclo
1. **Atualizar fonte e producao** (so leitura): `sbread.py` gera `state/src/*.json` e `state/src/prod_presence.json`; depois
   `python run_te.py ingest <fontes>` e `python run_te.py reconcile state/src/prod_presence.json` (marca como `existing` o que ja esta no Supabase; nada e retraduzido).
2. **Pacotes**: `python run_te.py pack --kinds sheet,question --batches 4 [--max-chars 24000]`
   -> `state/gpt/<LOTE>.zip` (`entrada.json` enxuto + `prompt.md` com regras e glossario). Anexar o zip no GPT Work; ele devolve **somente** `saida_<LOTE>.json`.
   Lotes ja abertos e fontes identicas (mesmo `src_hash`) nao sao reenviados; as identicas recebem a mesma traducao (`dedupe`, 0 tokens).
3. **Importar**: salvar a saida em qualquer pasta e `python run_te.py import saida_S001.json ...`
   -> validacao estrutural (formulas, numeros, tabelas/linhas, n. de alternativas/gabarito, limites, PT residual), omissoes, duplicados, ids desconhecidos, fonte alterada desde o pacote (`stale`, nao importa). Resultado `done` ou `review`.
4. **Correcao**: `python run_te.py fixpack` -> `state/gpt/<X>f<N>.zip` so com campo + PT + traducao atual + erro (ou itens omitidos). Importar a saida com o mesmo `import`.
5. **SQL**: `python run_te.py export` -> `state/export/<stamp>/*.sql` (incremental, `on conflict do nothing`, nunca executa em producao, ignora o que ja esta em producao; flashcards `approved=false`).
6. Mesmo fluxo no MCP: `te_pack`, `te_import`, `te_fixpack`, `te_export`, `te_status`, `te_review`.

## Limite importante
A validacao e **estrutural**. Nao detecta erro de sentido, negacao trocada, termo tecnico errado. Antes de aplicar o SQL, revisar uma amostra (`te_review`/`te show`) ou aceitar o risco; itens `review` nunca sao exportados.
Flashcards so podem ser traduzidos se ja existirem em `flashcards` (FK); o `pack` avisa os que nao existem.
