# Piloto E5b — orquestrador com `aura-conteudo` (28/12/2026)

Escopo: adaptar `tool/content/api/orquestrador.py`, `assinatura.py` e `estimativa_grupos.py` para o agente `aura-conteudo`, sem quebrar os `esp-*` nem a fila existente, e fazer um dry-run de lote para `medicina` / ENADE. **Nada foi executado de verdade**: zero chamada à API ou a agente, zero escrita em banco ou produção, `tool/content/api/orq/fila.json` e `uso.jsonl` não foram tocados (o dry-run roda em pasta temporária).

## O que mudou no código
- `orquestrador.py`: `e_agente_autor()` (aceita `esp-*` e `aura-conteudo`), `slug_do_agente()`, `validar_conteudo()` e `agente_da_materia()` com fallback.
  - Uma tarefa de `aura-conteudo` carrega os 3 parâmetros: `materia` = disciplina, `categoria` (obrigatória, ou inferida quando a disciplina só tem uma) e `tipo` = tarefa. Disciplina fora das 120 ou categoria que a disciplina não tem = `ValueError` na criação.
  - Disciplina sem `esp-*` (as 38 novas) recebe `aura-conteudo` automaticamente; as 82 antigas continuam com `esp-<slug>` (compatibilidade transitória até a E6). Validadores (`valida-gabaritos`, `revisor-pedagogico`…) nunca viram autor.
  - O prompt da tarefa ganha a linha "PARÂMETROS DO AGENTE DE CONTEÚDO" com o `ctx.py <disciplina> --categoria <categoria>` e o `docs/content/categorias/<categoria>.md`.
- `assinatura.py`: o preflight de fontes e o prompt de autoria usam `e_agente_autor()` e `slug_do_agente()` (antes: `startswith("esp-")` e `agente[4:]`); o `ctx.py` do prompt leva `--categoria`.
- `estimativa_grupos.py`: só o rótulo do grupo "recuperação por reescrita".
- Testes: `tool/content/api/test_aura_conteudo.py` (7 testes: 3 parâmetros, parâmetros inválidos, categoria única inferida, fallback e compatibilidade, assinatura, estimativa, fila real). A fila real (795 tarefas, 309 com `esp-*`) é lida só para conferir que cada tarefa tem tipo conhecido e agente existente.

## Dry-run do lote `medicina` / ENADE (pasta temporária)
Três tarefas em `lote-9005` (o nome do lote precisa terminar com 4 dígitos, o prompt faz `int(lote[-4:])`):

| id | tipo | agente | qtd | estimativa | orçamento |
|---|---|---|--:|--:|--:|
| p-aut | producao (categoria `enade`) | `aura-conteudo` | 5 | US$ 0,41 | US$ 0,50 |
| p-cega | resolucao_cega | `valida-gabaritos` | 5 | US$ 0,06 | US$ 0,50 |
| p-rev | revisao_pedagogica | `revisor-pedagogico` | 5 | US$ 0,16 | US$ 0,50 |

Pior caso US$ 1,50; estimativa US$ 0,63. Sem `orq/AUTORIZADO` o orquestrador recusa a execução ("PENDÊNCIA: AUTORIZADO ausente"): é o gate do dono e foi mantido. Comando gerado: `claude -p --agent aura-conteudo --model claude-sonnet-5-5 …` (não executado).

## Bloqueios descobertos para um lote real (nova etapa E5c)
Sonda com `qc.estrutura` (validador do `ingest`), sobre um registro sintético de `medicina`:
- `medicina` com `categorias=["enade"]`, 4 ou 5 alternativas: **`materia_desconhecida:medicina`** (`tool/content/pipeline/qc.py` carrega só o `curriculum.json` de 82 matérias).
- `dir_penal` com `["enade"]`: **`categorias_invalidas`** (`qc.CATEGORIAS = ("enem","vestibular","concurso")`).
- Alternativas: `qc.estrutura` exige exatamente 4 (`alternativas_nao_4`), embora o banco aceite 4 ou 5.
- Tópicos: as 38 disciplinas novas não têm lista de tópicos em arquivo (só no catálogo do servidor); sem leitura nova de banco não dá para montar a matriz.
- O `prompt` de `classificacao` (`orquestrador.py`, linha ~224) ainda cita só enem/vestibular/concurso, e não existe tipo de tarefa para `revisor-enade` em `TIPOS`.
- `preserve_option_order` não existe no registro do pipeline (`SCHEMA.md` não é alterado neste turno).

## Veredito
- **E5b concluída para orquestração**: `aura-conteudo` entra na fila com os 3 parâmetros, a fila antiga continua legível e os `esp-*` seguem funcionando.
- **Piloto de lote real não foi feito**: o `ingest` rejeitaria medicina e ENADE. Falta a etapa **E5c** (estender `qc.py` para o catálogo de 120 e a categoria `enade`, aceitar 4 ou 5 alternativas, `preserve_option_order`, tópicos das 38 disciplinas e tipo de revisão ENADE).
- **E6 continua bloqueada** (precisa de E5c, de um piloto real e da autorização do dono).
