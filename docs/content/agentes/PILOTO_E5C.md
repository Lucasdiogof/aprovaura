# E5c — pipeline de conteúdo pronto para ENADE e para as 120 disciplinas (28/12/2026)

Sem banco, sem migration, sem push, sem rodar agente. `SCHEMA.md` alterado com autorização expressa do dono para esta etapa. `orq/fila.json` e `uso.jsonl` intocados.

## O que mudou
- `tool/content/pipeline/qc.py`
  - `CATEGORIAS` inclui `enade`; `enade` não pode vir junto de outra categoria (`enade_nao_compartilha`).
  - `carregar_catalogo()` lê `curriculum/disciplinas.json` (120). Disciplina só do catálogo (38) é aceita; o tópico precisa ser `<disciplina>.<tema>` e sai o aviso `topico_nao_conferido:matriz_no_servidor` (a matriz de tópicos está no servidor e não foi lida). Disciplinas antigas continuam conferidas contra a matriz em arquivo e ganham `enade` quando o catálogo diz que a têm.
  - 4 ou 5 alternativas (`alternativas_nao_4_ou_5`), gabarito dentro do intervalo real, duplicadas contadas sobre o total.
  - `preserve_option_order` opcional e booleano; só entra no `content_hash` quando verdadeiro (hashes existentes não mudam).
  - Disciplinas do catálogo com perfil de área "normativo" entram em `NORMATIVAS` (referência + data); normativas e de saúde entram em `ESPECIALISTA` (revisão humana) e `MUTAVEIS` (data de referência). Hoje: NORMATIVAS 34, ESPECIALISTA 44, MUTAVEIS 48.
- `tool/content/pipeline/embaralhar.py`: questão com `preserve_option_order` não é embaralhada (`embaralhar_motivo=ordem_fixa`).
- `tool/content/pipeline/run.py`: `export-sql` grava `preserve_option_order` em `content_question_staging` (a coluna já existe na migration `20270120000100`; nada foi aplicado).
- `tool/content/pipeline/SCHEMA.md`: `categorias` (enade sozinha, 120 disciplinas), `alternativas` 4 ou 5, `gabarito` até 0–4, campo `preserve_option_order`.
- `tool/content/api/orquestrador.py`: novo tipo `revisao_enade` (agente `revisor-enade`, mesmo formato de saída da revisão pedagógica, entra no `ingest-review`); prompt de classificação cita `enade`; resolução cega e dúvidas aceitam índice 0–4.
- Testes: `tool/content/api/test_e5c.py` (11).

## Validação
- `tool/content/api`: 55 testes OK (44 anteriores + 11 novos). `tool/content/agents`: 12 OK. `py_compile` dos arquivos alterados OK.
- `tool/content/pipeline`: 102 testes, **8 falhas, as mesmas de antes da E5c** (`Sandbox` e `Calculo`, dependem de docker/sandbox indisponível). Nenhuma falha nova.
- Dry-run sintético `lote-9006` (pasta temporária): `p-aut` `aura-conteudo` categoria `enade` → `p-cega` `valida-gabaritos` → `p-rev` `revisao_enade`/`revisor-enade`. `qc.estrutura` de medicina/ENADE com 4 e 5 alternativas: estrutura aceita; sobram só `sem_data_referencia` (saúde exige) e o aviso editorial do registro sintético. Nada foi promovido a servível.

## Pendências para liberar a E6
1. Lote real pequeno de medicina/ENADE (autoria, cega, `revisor-enade`, `ingest`) com o dono autorizando `orq/AUTORIZADO`.
2. Matriz de tópicos das 38 disciplinas novas (hoje só no servidor).
3. `mover`/relatórios em `run.py` e `gabaritos.py`/`vies_alternativas.py`/`qualidade_conteudo.py`/`controles.py` ainda assumem 4 alternativas em estatísticas e detectores (o `qc` aceita 5, os relatórios os ignoram ou contam só 4).
4. Migrar a fila (309 `esp-*`) e `auditoria_agentes.py`/`test_agents.py`; autorização do dono para aposentar os 82.
