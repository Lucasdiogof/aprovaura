# Translation Engine (AprovAura)

Traduz PT-BR → EN/ES em massa (questões, flashcards, fichas teóricas) **fora do contexto do Claude**:
o texto vive no SQLite local; o Claude só recebe estatísticas, erros e amostras curtas.
Python 3.9+, **sem dependências**. Nada é executado em produção: a exportação só gera arquivos `.sql`.

```powershell
cd tool\translation_engine
python -m te --help
```

## Fluxo

| Passo | Comando | O que faz |
|---|---|---|
| 1 | `te seed <zips R0x / chatgpt-*.json / jsonl>` | registra traduções **existentes** (nunca sobrescritas por MT) |
| 2 | `te ingest <fontes>` | registra fontes PT-BR (fichas `originais.json`, flashcards `records`, questões `jsonl`, formato nativo) |
| 3 | `te plan --provider azure` | itens pendentes, caracteres estimados e se cabe na franquia |
| 4 | `te run --provider azure --workers 4 [--limit N] [--max-chars N]` | traduz; retoma sozinho (checkpoint por item) |
| 5 | `te status` / `te review -n 8` / `te show <kind> <id> <lang>` | números, erros agrupados, amostras truncadas |
| 6 | `te export [--dry-run]` | SQL incremental em `state/export/<UTC>/` + `manifest.json` (sha256) |
| — | `te compare pilot/amostra_20.jsonl --providers azure,google,libre,ollama` | comparativo em bases isoladas (sem TM compartilhada) |
| — | `te mcp` | servidor MCP (stdio) com `te_status`, `te_review`, `te_show`, `te_run`, `te_export` |

Itens fonte alterados depois da tradução viram `stale` (não são retraduzidos sem `--retranslate-stale`).
`ingest` + `seed` podem ser reexecutados à vontade (idempotentes).

## Provedores e franquia gratuita

| Provedor | Custo | Configuração (só variáveis de ambiente) | Trava |
|---|---|---|---|
| `azure` (Translator F0) | 2 M caracteres/mês grátis | `AZURE_TRANSLATOR_KEY`, `AZURE_TRANSLATOR_REGION` | 90% de 2 M; throttling 30 k/min |
| `google` (Cloud Translation v2) | 500 k/mês grátis | `GOOGLE_TRANSLATE_API_KEY` | 90% de 500 k |
| `libre` (LibreTranslate local) | sem cobrança | servidor em `http://localhost:5000` | — |
| `ollama` (LLM local, baseline) | sem cobrança | `gemma3:12b` em `localhost:11434` | — |
| `mock` | testes | — | — |

* **Sem cobrança por construção:** antes de cada requisição o engine *reserva* os caracteres no ledger (SQLite) e **interrompe** a execução se passar do limite gratuito. A config só pode **reduzir** `monthly_limit`/`safety`, nunca elevar acima da franquia. O Azure F0 também bloqueia sozinho ao esgotar (não cobra).
* O ledger só conhece o uso **desta ferramenta**. Se a mesma chave é usada em outro lugar, confira o consumo no portal e ajuste `safety`. O ciclo de cobrança do Azure não coincide necessariamente com o mês UTC.
* Caracteres contam o que é enviado (inclui as tags HTML mínimas) e o Azure cobra **por idioma de destino**; o ledger já conta cada requisição EN e ES separadamente.
* **Credenciais:** injete a partir do cofre direto no processo (nunca em arquivo/log). `te_config.example.json` só tem nomes de variáveis.
* **Novo provedor:** subclasse de `te.providers.Provider` (`translate(lista_html, 'pt', 'en')`) + `register('nome', Classe)`; carregue por `"plugin": "meu.modulo"` na config do provedor.

## Como preserva a estrutura

1. Antes de traduzir, troca por tokens `XQnX` (dentro de `<span class="notranslate">`): blocos de código, `$$…$$`, `$…$`, `` `código` ``, alvos de link e URLs, HTML cru, referências a alternativas `(C)`/`C)` e **termos do glossário** (já no valor-alvo da disciplina).
2. O Markdown é processado **linha a linha**: prefixos (`##`, `-`, `1.`, `>`) e linhas separadoras de tabela ficam fora; cada célula de tabela é um segmento. Linhas, títulos, listas e colunas **não mudam**. `**negrito**`/`*itálico*` viram `<b>`/`<i>`.
3. Cada segmento volta validado (mesmos tokens, tags, negritos) ou o item vai para `review`.
4. `te/validate.py` compara origem × tradução: forma Markdown, LaTeX/código/URL/alternativas idênticos, números, tamanho, não-traduzido, português residual (aviso), nº de alternativas (gabarito), limites dos flashcards (600/2000/600). **Erros bloqueiam a exportação**; avisos entram na amostra de revisão.
5. IDs, `version`, `correct_index`, `refs`, `tags` etc. **nunca passam pelo provedor**: o export usa só `id`/`version` da fonte e as colunas traduzíveis.

## Memória de tradução e cache

* Nível segmento: chave = `sha256(idioma | versão do glossário | texto original do segmento)`. Frases repetidas (opções de prova, cabeçalhos) não gastam franquia.
* Nível item: itens `existing`/`done` com mesmo hash da fonte não são tocados.
* Traduções existentes entram como `existing:<origem>` e têm prioridade absoluta.

## Glossários

`glossaries/_common.json` + `glossaries/<disciplina>.json` (`terms`: `{"termo PT": {"en": "...", "es": "..."}}`, `keep`: termos que ficam em PT). Aplicação: palavra inteira, sem diferenciar maiúsculas, mais longo primeiro. **Os glossários incluídos são iniciais (`starter`) e precisam de revisão**; mudar um glossário muda a chave da TM daquela disciplina.
Limite conhecido: não flexiona gênero/número (use termos que funcionam em qualquer contexto).

## Exportação Supabase

`state/export/<UTC>/` → `sheet_001.sql`, `question_001.sql`, `flashcard_001.sql`… (100 linhas, transação, strings em dollar-quoting) e `manifest.json`. Todas usam `on conflict … do nothing`, então **nunca sobrescrevem** tradução existente. Só `done` é exportado (`--include-existing` inclui as semeadas; as das rodadas R01–R06 já têm seus próprios `importacao_incremental_R0x.sql`). Flashcards entram com `approved=false`. Cada exportação marca os itens e a seguinte só traz o que é novo.
Atenção: `theory_sheet_translations` e `question_translations` **não têm coluna de aprovação**; revise a amostra (`te review`) antes de aplicar. As tabelas de flashcards ainda não estão em produção (migration 20270112000300 sem aplicar).

## Testes

```powershell
python -I -m unittest discover -s tool/translation_engine/tests
```
