# Piloto E5 — `aura-conteudo` × `esp-*` (28/12/2026)

Método: comparação objetiva e determinística, só com dados do repositório (sem leitura de banco, sem rodar agentes de IA, sem gerar questão). Fontes: `.claude/agents/esp-*.md`, `.claude/agents/aura-conteudo.md`, `tool/content/curriculum/disciplinas.json`, `categorias_snapshot.json` (foto de produção de 28/12/2026), `python tool/content/agents/ctx.py <disciplina> --categoria <c>`.

## Resultado por disciplina

| Item | `dir_penal` (normativo) | `fisica` (cálculo) | `medicina` (nova) |
|---|---|---|---|
| Agente `esp-*` existe | sim | sim | **não** |
| Categorias que o `esp-*` declara | só `concurso` | só `enem`, `vestibular` | — |
| Categorias reais (servidor) | `concurso` 830, `enade` 8 | `enem` 525, `vestibular` 1.312, `concurso` 1.120, `enade` 15 | `concurso` 1.187, `enade` 248 |
| `ctx.py` com `--categoria` | ok em `concurso` e `enade` | ok nas 4 | ok em `concurso` e `enade`; `enem` recusado |
| Cuidados e módulo | `normativo`, texto do `esp-*` (migrado) | `calculo`, texto do `esp-*` (migrado) | `factual`, **perfil da área saúde (provisório)** |
| Regras de 4/5 alternativas, ENADE e ordem fixa | `esp-*` não cita (0 menções a ENADE, 5 alternativas, `preserve_option_order`) | idem | — |
| Mesmas regras com `aura-conteudo` | via `docs/content/categorias/<c>.md` | idem | idem |
| Cobertura mostrada pelo `ctx.py` | lotes de Nov/2026 + (para existentes) inventário legado | idem (226 questões legadas, defasado) | só o vínculo por categoria (sem lote nem inventário) |

## Achados objetivos

1. **75 dos 82 `esp-*` declaram categorias diferentes do servidor**: 72 não têm ENADE e nenhum declara categoria que o banco não tenha. `aura-conteudo` lê as categorias do `disciplinas.json`, então não repete o erro.
2. **`medicina` (248 vínculos ENADE, 1.187 de concurso) só é atendida pelo `aura-conteudo`**; o mesmo vale para as outras 37 disciplinas novas.
3. **Tamanho**: `aura-conteudo` tem ~3,5 KB contra ~7 KB de cada `esp-*`; a especialização vem do dado, não do arquivo.
4. **Lacunas do `aura-conteudo`** (não existem nos `esp-*` só por serem inline):
   - Os `esp-*` trazem inline a lista de "defeitos que nunca entrega" e o resumo do padrão editorial; o `aura-conteudo` só aponta `docs/content/PADRAO_EDITORIAL.md` e o validador `qualidade_conteudo.py`. Aceitável (o detector é automático), mas é menos explícito.
   - O `ctx.py` ainda mostra cobertura por lote e inventário defasados (Nov/2026) e **não filtra por categoria**; a única cobertura por categoria é a foto de vínculos.
   - Cuidados das 38 disciplinas novas são genéricos por área.

## Bloqueios que a E6 ainda precisa resolver (o plano original não os previa)

- **Orquestrador**: `tool/content/api/orquestrador.py` (linhas 39-47) monta o agente como `esp-{slug}` para produção, teoria, trilha, reparo, recuperação e teoria complementar; `tool/content/api/assinatura.py` (linhas 51 e 72) só trata como autoria tarefa cujo agente começa por `esp-`; `tool/content/api/estimativa_grupos.py` menciona `esp-*`.
- **Fila**: `tool/content/api/orq/fila.json` tem 309 tarefas com `"agente": "esp-…"`, e `auditoria_agentes.py` falha se a tarefa apontar agente inexistente.
- **Mapa e testes**: `tool/content/agents/mapa_materia_agente.json`, `auditoria_agentes.py`, `test_agents.py` e `INDICE_AGENTES.md`.

## Veredito

**E5 aprovada na parte de dados e roteamento; E6 NÃO está apta a destravar na próxima rodada.** Antes dela é preciso uma etapa nova (E5b): adaptar `orquestrador.py`, `assinatura.py` e a `fila.json` para aceitar `aura-conteudo` como autor (com `disciplina` como parâmetro), com testes (`tool/content/api/test_orquestrador.py`, `test_assinatura.py`). Também falta um piloto com produção real (um lote pequeno de `medicina`/ENADE em arquivos, resolvido por `valida-gabaritos` e `revisor-enade`), que não foi feito aqui. E6 continua dependendo da autorização do dono.
