# Plano da E6 — aposentar os 82 `esp-*` (28/12/2026) · **EXECUTADA em 3 commits locais (código/fila, docs, git rm)**; o texto abaixo é o plano original

Condição para começar: autorização expressa do dono, mais o fim da E5i (revisão humana do lote de medicina). Ordem pensada para cada passo ser testável e reversível por `git revert`.

## 0. Fatos medidos (`tool/content/api/migrar_fila_e6.py`, só leitura)
- Fila `orq/fila.json`: 795 tarefas; **309 com agente `esp-*`**, 82 agentes distintos, todos com disciplina no catálogo; estados: 305 `concluida` + 4 `sem_itens_elegiveis` (**nenhuma pendente/em execução**: a migração é só de registro, não muda nenhum lote em andamento).
- Categoria: 11 tarefas têm disciplina de categoria única; 298 não (ficam sem `categoria`, como já estão hoje).
- Plano reversível gravado em `docs/content/agentes/PLANO_E6_FILA.json` (id, estado, `agente_original`, `agente_novo`, `categoria_sugerida`).

## 1. Arquivos que a E6 TOCA (lista exata)
**A. Remover (`git rm`) — 82 arquivos:** `.claude/agents/esp-<slug>.md`.

**B. Código/config a alterar — 9 arquivos:**
| Arquivo | O que muda |
|---|---|
| `tool/content/agents/gen_agents.py` | deixa de gerar `esp-*` (e do `INDICE_AGENTES.md` os 82); a definição do `coordenador-pedagogico` troca `Agent(esp-*, …)` por `Agent(aura-conteudo, valida-*, revisor-*, auditor-*, gestor-acervo)` e o texto "`esp-X` produz" por "`aura-conteudo` (disciplina X) produz" |
| `.claude/agents/coordenador-pedagogico.md` | regenerado por `gen_agents.py` (frontmatter `tools:` e as 5 linhas que citam `esp-X`) |
| `tool/content/agents/auditoria_agentes.py` | regra "todo código de `disciplinas.json` tem `aura-conteudo`"; remove `tem`/`AGRUPAMENTOS_AUTORIZADOS`; `--md` regera o mapa |
| `tool/content/agents/test_agents.py` | `test_um_agente_por_materia`, `test_sem_agentes_orfaos`, `test_especialista_exclusivo_e_totais`, `test_frontmatter_e_isolamento` (hoje exigem 82 `esp-*`) passam a exigir `aura-conteudo` + 120 disciplinas; `TOTAL_MIN` cai de acordo |
| `tool/content/agents/especializacoes.py` | deixa de ser a fonte dos `esp-*`; os "cuidados" já vivem em `disciplinas.json` (gerado por `gen_disciplinas.py`): manter só se o gerador ainda o lê, senão arquivar |
| `tool/content/api/orquestrador.py` | `TIPOS`: `"esp-{slug}"` → `"aura-conteudo"`; `agente_da_materia`/`e_agente_autor`/`slug_do_agente` perdem o ramo `esp-` **depois** que a fila migrar |
| `tool/content/api/preparar_autoral.py`, `preparar_recuperacao_0006.py`, `preparar_recuperacao_lote.py`, `preparar_rodada.py` | `agente=f"esp-{m}"` → `aura-conteudo` com `categoria` obrigatória (scripts de lotes antigos; hoje só leem matérias antigas) |
| `tool/content/api/test_orquestrador.py`, `test_assinatura.py`, `test_aura_conteudo.py` | fixtures `esp-x` → `aura-conteudo`; o teste "fila real legível" passa a conferir `agente_legado` |
| `CLAUDE.md` | linha 22: tirar "Os `esp-*` seguem existindo; a aposentadoria depende de autorização" |

**C. Dados a alterar — 1 arquivo:** `tool/content/api/orq/fila.json` (309 tarefas): `agente` = `aura-conteudo`, `agente_legado` = original, `categoria` só nas 11 de categoria única (`categoria_via_e6: true`). Reversão: `migrar_fila_e6.reverter` devolve a lista idêntica (teste prova o ida-e-volta).

**D. Documentos a regerar/editar — 8 arquivos:** `docs/content/agentes/INDICE_AGENTES.md` e `MAPA_MATERIA_ESPECIALISTA.md` (regerados), `tool/content/agents/mapa_materia_agente.json` (regerado), `docs/content/agentes/PROTOCOLO_ESPECIALISTA.md` (linha 72), `PROTOCOLO_REVISAO_AGENTES.md` (R1 deixa de ser `esp-<materia>`), `docs/ROADMAP.md` (linha 23), `docs/content/OTIMIZACAO_TOKENS.md` (seção 11), `docs/AGENTES_POR_FUNCIONALIDADE.md` (E6 feita).

## 2. Arquivos que a E6 NÃO toca (histórico, preservar)
- `tool/content/api/orq/uso_assinatura.jsonl` e `uso.jsonl` (livros-caixa append-only; citam `esp-*` como eram) e `orq/runs/`.
- `tool/content/registro/revisao_agentes*.jsonl`, `tool/content/state/revisao_agentes/**` (407 arquivos) e `revisao_agentes_r2/**` (195), `tool/content/plans/2026-11-27-*`, `tool/content/revisao_agentes/TAREFA_R1*.md`, `docs/HOMOLOGACAO_FINAL.md`, `docs/content/agentes/PILOTO_E5*.md`: são registros do que aconteceu; reescrevê-los falsificaria a trilha.
- `supabase/tests/local/rehearsal/fixtures_sanitized_prod.sql` (a ocorrência é `'resp-'`, falso positivo), `tool/content/pipeline/qc.py` e `disciplinas.json` (só comentário/texto de "cuidados").
- `lib/**`, `.dart`, paywall, redação (`p_locale`), migrations.

## 3. Passos, na ordem
1. Backup lógico: `git tag e6-antes` local (sem push) e cópia do `fila.json`.
2. Migrar a fila com `aplicar` (a partir de `PLANO_E6_FILA.json`); rodar `test_orquestrador` + `test_aura_conteudo` + o teste de ida-e-volta.
3. Trocar o código (B) e os testes; só então apagar o ramo `esp-` do orquestrador.
4. Regerar docs (D) com `gen_agents.py` e `auditoria_agentes.py --md`.
5. `git rm` dos 82 (A) **por último**, num commit próprio (fácil de reverter).
6. Rodar API + agentes + `py_compile`; conferir `auditoria_agentes.py` com 0 lacunas e `ctx.py` de 3 disciplinas.

## 4. Reversão
`git revert` do commit do passo 5 devolve os 82; `migrar_fila_e6.reverter` (ou `git checkout` do `fila.json`) devolve a fila; o resto é código versionado.

## 5. Bloqueios para começar
1. Autorização expressa do dono.
2. Revisão humana de saúde do lote de medicina (`REVISAO_HUMANA_E5H.md`) e decisão sobre a migration do vínculo ENADE (`20270121000100_e5h_medicina_nodes_enade.sql`, **não aplicada**).
3. Decidir se as 298 tarefas históricas sem categoria única ficam sem `categoria` (recomendado) ou ganham `legado`.
