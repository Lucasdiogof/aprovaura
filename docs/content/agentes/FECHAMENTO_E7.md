# E7 — fechamento da série "Agentes por funcionalidade" (28/12/2026)

## Contagem final conferida
| Item | Valor | Como foi conferido |
|---|---|---|
| Arquivos em `.claude/agents/` | **21** (todos versionados) | `ls` e `git ls-files` |
| Agentes `esp-*` | **0** | `git ls-files`, teste `test_sem_agentes_orfaos` |
| Composição | 10 transversais + 9 `aura-*` funcionais + `aura-conteudo` + `revisor-enade` | lista abaixo |
| Disciplinas do catálogo | 120, todas em `disciplinas.json` | `test_disciplinas_cobrem_o_catalogo` |
| Matérias cruzadas (currículo, lotes, legado, geradores, app, planos) | 83, todas atendidas por `aura-conteudo`, 0 lacunas | `auditoria_agentes.py` |
| Fila `orq/fila.json` | 0 tarefas com `esp-*`; 309 com `agente_legado` | leitura da fila |

Agentes ativos: `auditor-duplicidades`, `auditor-fontes-licencas`, `auditor-legislacao`, `coordenador-pedagogico`, `gestor-acervo`, `revisor-concursos`, `revisor-enem`, `revisor-pedagogico`, `revisor-vestibulares`, `valida-gabaritos` (transversais); `aura-acesso-pagamentos`, `aura-aprendizagem`, `aura-aurudo`, `aura-conta`, `aura-estudo`, `aura-nucleo`, `aura-portal`, `aura-redacao`, `aura-release-web` (funcionais); `aura-conteudo`; `revisor-enade`.

## Linha do tempo (commits locais, sem push)
E0–E4 `5e5eb8c3`…`36a55630` · E5 `62b9536a` · E5b `a4992ef9` · E5c `c957d28a` · E5d `5284d7b5` · E5e `ede68f31` · E5f `f816033c` · E5g `56c1400b` · E5h `504b4c63` · E5i `1d5e7086` · E6 `38382e2e` (código e fila), `c627219f` (docs), `3fbd512d` (remoção dos 82) · E7: commit deste documento.

## O que continua pendente (fora do alcance de agente)
1. Revisão humana de saúde das 3 questões aprovadas do lote-9010 (`REVISAO_HUMANA_E5H.md`) e reescrita das 2 com "ajustar". Nenhuma questão de medicina/ENADE é servível.
2. Decisão do dono sobre aplicar `supabase/migrations/20270121000100_e5h_medicina_nodes_enade.sql` (rollback e checkup prontos; **não aplicada**).
3. `p_locale` na redação (decisão do dono) e riscos 7 a 11 do plano mestre.
4. Push dos commits locais (a `main` publica a web por Workers Builds).

## Testes finais
API 93/93, agentes 11/11, `py_compile` ok. Pipeline: 8 falhas conhecidas de `Sandbox`/`Calculo` (imagem Docker `aura-verif` ausente), idênticas à linha de base, nenhuma nova.
