# Fluxo GPT Work (a engine NAO traduz; o GPT traduz)

Provedores automaticos (Azure/Google/Libre/Ollama/TranslateGemma) continuam no codigo, **desativados**: `run` falha a menos que `"auto_translate": true` no `te_config.json`.
Veredito da avaliacao: `RESULTADO_AVALIACAO.md`.

## Megapacote
Um zip = **um prompt** (`prompt.md`, glossario consolidado so com termos presentes no texto) + `lotes/<MEGA>-NN.json` (lotes internos de ~24 mil caracteres).
- Fichas: 100 por megapacote (`MS01`...). Questoes: 300 (`MQ01`...). Piloto: `MP01`. EN e ES no mesmo pacote.
- O GPT processa os lotes **em ordem, um por vez**, grava `saida_<lote>.json` a cada lote (sem reler os anteriores) e devolve os `saida_*.json` num ZIP. Sem relatorio, SQL ou auditoria.
- Cada lote interno e um checkpoint independente.

## Ciclo
1. **Fonte e producao (so leitura)**: `sbread.py` -> `state/src/*.json`; `python run_te.py ingest <fontes>` e `python run_te.py reconcile state/src/prod_presence.json` (o que ja esta no Supabase vira `existing`; nada e retraduzido).
2. **Piloto**: `python run_te.py pilot` -> `state/gpt/MP01.zip` (3 fichas + 10 questoes variadas).
3. **Megapacotes**: `python run_te.py pack sheet --megas 5` e `python run_te.py pack question --megas 8` (`--items`, `--max-chars` ajustam). Itens ja em lote aberto e fontes identicas nao reentram; identicas recebem a mesma traducao (`dedupe`, 0 tokens).
4. **Importar** (parcial vale): `python run_te.py import saidas.zip` (aceita `.json`, pasta ou `.zip` com varios arquivos; JSON cortado pelo limite da sessao tem os itens completos aproveitados). Valida estrutura (formulas, numeros, tabelas/linhas, n. de alternativas/gabarito, limites, PT residual), duplicados, ids desconhecidos e fonte alterada (`stale`, nao importa).
5. **Retomada**: `python run_te.py progress` mostra lotes/itens abertos. `python run_te.py resume MS01` gera `MS01_resto.zip` so com os lotes que nao voltaram. Itens ausentes de um arquivo entregue (ou cortado) voltam sozinhos ao proximo `pack`.
6. **Correcao**: `python run_te.py fixpack` -> zip so com campo + PT + traducao atual + erro; importar a saida com o mesmo `import`.
7. **SQL**: `python run_te.py export` -> `state/export/<stamp>/*.sql` (incremental, `on conflict do nothing`, nunca executa em producao, ignora o que ja esta em producao; flashcards `approved=false`; itens `review` nao saem).
8. MCP: `te_pack`, `te_import`, `te_resume`, `te_progress`, `te_fixpack`, `te_export`, `te_status`, `te_review`.

## Limite importante
A validacao e **estrutural**. Nao detecta erro de sentido, negacao trocada, termo tecnico errado. Revisar uma amostra (`te_review`/`te show`) antes de aplicar o SQL; o piloto serve para calibrar isso.
Flashcards so podem ser traduzidos se ja existirem em `flashcards` (FK); o `pack` avisa os que nao existem.
