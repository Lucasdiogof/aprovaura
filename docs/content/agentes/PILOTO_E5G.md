# E5g — tópicos de medicina lidos do servidor (28/12/2026)

## A leitura (autorizada pelo dono, uma só)
- 1 consulta `SELECT` em `catalog_nodes` + `catalog_node_categories` (`subject = 'medicina'`), em transação `read only` com `ROLLBACK`; URL do banco obtida do cofre e nunca impressa, gravada ou passada em argumento. Nenhuma escrita, migration ou outra leitura.
- Resultado: **8 nós, todos raiz**: Clínica médica · Cirurgia e trauma · Pediatria · Ginecologia e obstetrícia · Saúde coletiva e medicina preventiva · Urgência e emergência · Saúde mental e psiquiatria · Ética e legislação médica.
- Artefato revisável: `tool/content/curriculum/topicos_servidor.json` (títulos, ids dos nós, ordem e categorias; nenhum segredo, e um teste confere isso).

## O que mudou
- `qc.py`: `carregar_topicos_servidor()`; disciplina presente no arquivo passa a ter matriz **completa**: tópico fora da lista é erro (`topico_desconhecido`), em vez do aviso `topico_nao_conferido`. Formato: `medicina.<título exato>`.
- `ctx.py`: para disciplina com matriz do servidor imprime os tópicos que o `aura-conteudo` deve usar.
- `prontidao_lote.py`: matriz completa conta como OK; o `qc` do dry-run usa um tópico real.
- Testes: `test_e5g.py` (4) e ajustes em `test_e5c.py`/`test_e5f.py`.

## Status objetivo do lote medicina/ENADE (5 questões)
| Item | Status | Detalhe |
|---|---|---|
| disciplina e categoria no catálogo | OK | medicina/enade |
| agentes do lote existem | OK | aura-conteudo, valida-gabaritos, revisor-pedagogico, revisor-enade |
| qc aceita 4 e 5 alternativas | OK | 4alt=[] 5alt=[] |
| orquestrador monta autoria→cega→revisão (dry-run) | OK | [('a', 'aura-conteudo'), ('c', 'valida-gabaritos'), ('r', 'revisor-enade')] |
| matriz de tópicos da disciplina em arquivo | OK | 8 tópicos completos (leitura do servidor, topicos_servidor.json) |
| revisão humana especializada prevista | OK | obrigatória (conselho profissional) antes de 'publicavel' |
| decisão do dono para gastar API neste lote | BLOQUEIO | orq/AUTORIZADO existe (créditos promocionais), mas cada lote pago precisa do OK explícito do dono |

Veredito: tecnicamente pronto, com 1 bloqueio(s): decisão do dono para gastar API neste lote

**Único bloqueio restante: a autorização de gasto do lote.** Nada foi executado: nenhum agente pago, `orq/AUTORIZADO`, `fila.json` e `uso.jsonl` intactos.

## Achado importante
Os 8 nós de medicina estão vinculados só à categoria **`concurso`** em `catalog_node_categories`; nenhum a `enade`, embora existam 248 questões ENADE de medicina (vínculos em `question_categories`). Questões novas ENADE de medicina só aparecerão na navegação por tópico do ENADE se os nós também forem vinculados a `enade` (mudança de dados no servidor, via migration autorizada; **não feita aqui**). A decisão pertence ao dono e ao agente do banco.

## Para destravar o lote real e a E6
1. OK do dono para o gasto (sugestão: 5 questões, estimativa US$ 0,63, pior caso US$ 1,50).
2. Decidir o vínculo dos nós de medicina com `enade` (migration revisada) antes de promover qualquer questão.
3. Revisão humana de saúde antes de `publicavel`.
4. E6: migrar fila (309 `esp-*`), `auditoria_agentes.py`, `test_agents.py`, `mapa_materia_agente.json`, `coordenador-pedagogico`; autorização expressa para aposentar os 82. **Continuam intactos.**
