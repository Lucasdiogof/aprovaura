# E5i — o que foi feito e o que depende de gente (28/12/2026)

Sem aplicar a migration (`20270121000100_e5h_medicina_nodes_enade.sql` segue **não aplicada**), sem promover questão, sem tocar em `orq/fila.json`, `uso.jsonl`, nos 82 `esp-*`, `.dart`, paywall ou redação.

## Itens da E5i
| Item | Status |
|---|---|
| Revisão humana de saúde das 3 aprovadas (002, 004, 005) | **Preparada, não feita**: pacote `docs/content/agentes/REVISAO_HUMANA_E5H.md` (enunciado, alternativas, gabarito, explicação, parecer cega e do revisor ENADE, checklist e campo de parecer humano). Só um profissional pode concluir. |
| Reescrita das 2 com "ajustar" (001, 003) | **Não feita, de propósito**: reescrever exige nova rodada autor → cega → revisor (3 subagentes) e, na 003, fonte oficial datada que não existe localmente; editar eu mesmo quebraria autor ≠ validador. Os motivos do revisor constam no pacote. |
| Decisão do dono sobre aplicar a migration do vínculo ENADE | **Pendente do dono** (migration, rollback e checkup prontos e testados em Postgres descartável; nada aplicado). |
| Plano objetivo para destravar a E6 | **Feito**: `docs/content/agentes/PLANO_E6.md` (lista exata dos arquivos tocados e dos preservados, ordem, reversão) e `tool/content/api/migrar_fila_e6.py` + `PLANO_E6_FILA.json` (309 tarefas, plano reversível, só leitura). |

## Achados da migração da fila
- As 309 tarefas `esp-*` estão todas `concluida` (305) ou `sem_itens_elegiveis` (4): nenhuma em andamento. Migrar é só ajustar registro, e hoje o orquestrador ainda lê essas tarefas normalmente (E5b).
- Só 11 das 309 têm disciplina de categoria única; as 298 restantes continuam sem `categoria` (recomendado: não inventar).
- O que quebra de verdade ao apagar os 82: `auditoria_agentes.py` e 4 testes de `test_agents.py`, `gen_agents.py` (regera os `esp-*`) e a ferramenta `Agent(esp-*, …)` do `coordenador-pedagogico`; os 4 scripts `preparar_*` só mudam se forem reusados.

## Validação
API, agentes e `py_compile` verdes; pipeline com as mesmas 8 falhas de Sandbox/Docker. Testes novos: `tool/content/api/test_e5i.py` (6: contagens, ida-e-volta idêntica da fila, nenhuma escrita, categoria só quando única, plano gravado confere, 82 `esp-*` ainda existem).

## Próximo passo (decisão sua)
1. Quem faz a revisão humana de saúde (pacote pronto) e se aplica a migration do vínculo ENADE.
2. Autorizar (ou não) a E6 seguindo `PLANO_E6.md`.
