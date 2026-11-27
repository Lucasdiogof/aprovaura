# API Anthropic para conteúdo (preparação, NADA executado)

Só biblioteca padrão do Python. Estratégia, achados e go/no-go: `docs/content/CUSTO_API_ESTRATEGIA.md`.

- `estimar.py`: dry-run. `python estimar.py --tabela` compara modelos; `--tarefa autoral --n 500 --modelo sonnet-5.5 --batch --cache`; `--arquivo jobs.jsonl` estima por matéria. Sai com código 2 se estimativa + margem (30%) > orçamento (US$ 100 por padrão).
- `executor.py`: dry-run por padrão. Só chama a API com `--executar` **e** variável de ambiente `ANTHROPIC_API_KEY` (nome ajustável com `--env-chave`) **e** arquivo `AUTORIZADO` (vazio) criado à mão pelo dono nesta pasta. A chave nunca é impressa nem gravada. Teto efetivo = orçamento / (1 + margem); o executor para antes de qualquer chamada cujo pior caso estoure o teto. Erro de limite de gasto do Console (HTTP 429 `enforced_spend_limit_reached` ou 400 "specified API usage limits") interrompe sem retry. `--batch` usa Message Batches (50% de desconto, um batch por vez, retomável).
- Entrada JSONL: `{"materia","tarefa","lote","id","system","prompt","max_tokens","modelo"?}`.
- Saída em `uso/`: `uso.jsonl` (tokens e custo por chamada/lote/matéria), `resultados.jsonl`, `estado.json` (batches pendentes). Retomar = rodar de novo o mesmo comando; dedupe por SHA-256 de modelo+system+prompt+max_tokens.
- Testes (cliente HTTP falso, sem rede): `python test_api.py`.

Antes de criar `AUTORIZADO`, cumpra os pré-requisitos do documento de estratégia (Console: crédito comprado zerado, auto-reload desligado, spend limit mensal baixo, confirmados pelo dono). `uso/` e `AUTORIZADO` não devem ser commitados.

## Orquestrador de agentes (`orquestrador.py`) — usa `claude -p --agent` com Sonnet 5.5 / effort medium
Cada tarefa = um processo independente: `claude -p --agent <ag> --model claude-sonnet-5-5 --effort medium --max-budget-usd <orç.> --output-format json --permission-mode acceptEdits --allowedTools ... --no-session-persistence` (flags conferidas em `claude --help`, v2.1.329). Fila persistente `orq/fila.json` (id, matéria, agente, lote, objetivo, qtd, orçamento, estado, entradas/saídas, tentativas, consumo, checkpoint, validação). Testes: `python test_orquestrador.py`.
Comandos: `semear` · `expandir --lote lote-0006 --materias 10 --qtd 40` · `dry-run` (obrigatório) · `executar [--max N] [--concorrencia 3] [--lote L]` · `status` · `relatorio` (→ `docs/content/RELATORIO_FINANCEIRO_PIPELINE.md`) · `retomar <id>`.
Controles: teto global **acumulado** (não mensal), teto mensal do Console, teto por lote e por tarefa, reserva antecipada, margem 15%, HALT em erro financeiro/custo ilegível/timeout, backoff em rate limit, lock de coordenador único, saídas exclusivas por agente, entrega existente nunca sobrescrita. Tarefas locais (ingest/dedupe/blind-export/ingest-*/relatório) rodam só no coordenador, com nenhum agente em voo. Chave lida só de `ANTHROPIC_API_KEY` do ambiente; saídas gravadas são redigidas.
Gate de execução: `orq/orcamento.json` com `consumo_externo_usd` numérico **e** `orq/AUTORIZADO` (JSON com 3 confirmações `true`: `creditos_promocionais_cobrem_claude_p_com_api_key`, `saldo_nao_pago_esclarecido`, `sem_forma_de_pagamento_e_sem_recarga_automatica`).
Limitação: a resolução "cega" depende de instrução (o agente tem acesso ao disco); o agente ≠ autor é garantido pela atribuição.

### Comando exato (PowerShell, só após o dono liberar os gates)
```powershell
cd C:\Users\lucas\AndroidStudioProjects\aura\tool\content\api
$env:ANTHROPIC_API_KEY = (Read-Host -AsSecureString "chave" | ConvertFrom-SecureString -AsPlainText)   # só nesta janela; ou carregue do cofre sem imprimir
python orquestrador.py dry-run
python orquestrador.py executar --max 6 --concorrencia 1 --lote lote-0002   # piloto: calibra custo real
python orquestrador.py relatorio
python orquestrador.py executar --concorrencia 3                            # produção em escala (respeita todos os tetos)
Remove-Item Env:ANTHROPIC_API_KEY
```

### Recuperação e retomada (2026-11-27)
- Produção e teoria são tarefas independentes; cada uma exige só a sua saída. Autoria concluída (`concluida`, `validacao.pedagogica=false`) ≠ aprovação.
- `python orquestrador.py consolidar` (SEM API): migra a fila (separa teoria), reconhece entregas existentes (nunca sobrescreve), cria complemento `<id>-compl` para entrega parcial, marca `sem_itens_elegiveis` (terminal) quando a área não tem questão elegível, e roda só ingest/dedupe locais. Preserva consumo, tentativas e `historico_estados`.
- `python recuperar.py lote-0005 --md docs/content/RECUPERACAO_LOTE_0005.md`: auditoria somente leitura das entregas.
- Retomar: `python orquestrador.py dry-run` e depois `executar --concorrencia 3 --lote lote-0005` (gates, chave e AUTORIZADO inalterados).

### Rodada de recuperação + lote-0006 (2026-11-27)
`auditoria/classificar.py` (rejeições), `auditoria/teoria.py`, `auditoria/cobertura.py`; `preparar_rodada.py [--gravar]` (idempotente) adiciona as tarefas; `estimativa_grupos.py` mostra o dry-run por grupo; `run.py reabrir|ingest-fontes|herdar-resolucao <lote>`. Estimativas usam `CALIBRACAO` (custo real). Não relaxa gates.
