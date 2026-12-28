# E5f — prontidão para um lote real e o que falta para a E6 (28/12/2026)

Sem banco, sem API paga, sem `orq/AUTORIZADO` novo, sem push. `orq/fila.json` e `uso.jsonl` intocados (teste confere). O lote real **não** foi executado: ele gasta API e precisa do OK explícito do dono.

## O que foi feito
- `tool/content/api/prontidao_lote.py`: verificador offline (`python tool/content/api/prontidao_lote.py [disciplina] [categoria]`). Confere catálogo, agentes, `qc` com 4 e 5 alternativas, dry-run do orquestrador (autoria → cega → `revisao_enade`) em pasta temporária, matriz de tópicos, revisão humana e a decisão do dono.
- `tool/content/curriculum/gen_topicos_novas.py` + `topicos_novas_local.json`: tópicos das 38 disciplinas novas que já constam nas migrations locais (F14, só leitura; nada aplicado). **Foto parcial**: 34 disciplinas, 111 tópicos. **Sem nenhum tópico local: `medicina`, `fisioterapia`, `veterinaria`, `servico_social`.** A matriz completa só existe no servidor.
- Testes: `tool/content/api/test_e5f.py` (4).

## Status objetivo (medicina/ENADE)
| Item | Status | Detalhe |
|---|---|---|
| disciplina e categoria no catálogo | OK | medicina/enade |
| agentes do lote existem | OK | aura-conteudo, valida-gabaritos, revisor-pedagogico, revisor-enade |
| qc aceita 4 e 5 alternativas | OK | 4alt=[] 5alt=[] |
| orquestrador monta autoria→cega→revisão (dry-run) | OK | [('a', 'aura-conteudo'), ('c', 'valida-gabaritos'), ('r', 'revisor-enade')] |
| matriz de tópicos da disciplina em arquivo | BLOQUEIO | 0 tópicos locais (foto parcial); a matriz completa está no servidor |
| revisão humana especializada prevista | OK | obrigatória (conselho profissional) antes de 'publicavel' |
| decisão do dono para gastar API neste lote | BLOQUEIO | orq/AUTORIZADO existe (créditos promocionais), mas cada lote pago precisa do OK explícito do dono |

Veredito: tecnicamente pronto, com 2 bloqueio(s): matriz de tópicos da disciplina em arquivo; decisão do dono para gastar API neste lote

## O que falta para o lote real pequeno
1. **Tópicos de medicina**: ou o dono autoriza uma leitura única dos nós de `medicina` no servidor, ou fornece a lista; o `aura-conteudo` não deve inventar tópicos (`qc` só avisa `topico_nao_conferido`).
2. **OK do dono para o gasto**: `orq/AUTORIZADO` existe, mas cada lote pago é decisão do dono (sugestão: 5 questões, estimativa US$ 0,63, pior caso US$ 1,50, conforme o dry-run da E5b).
3. **Revisão humana de saúde** antes de qualquer questão virar `publicavel`; nada é promovido a servível sem `content_promote_batch` autorizado.

## O que falta para destravar a E6
1. Lote real validado (itens acima).
2. Migrar a fila (309 tarefas `esp-*`), `auditoria_agentes.py`, `test_agents.py` e `mapa_materia_agente.json` para "todo código do catálogo está em `disciplinas.json`".
3. `coordenador-pedagogico` trocar `Agent(esp-*, …)` por `aura-conteudo`; regerar `INDICE_AGENTES.md`; `git rm` dos 82.
4. Autorização expressa do dono para aposentar os 82. **Continuam intactos.**
