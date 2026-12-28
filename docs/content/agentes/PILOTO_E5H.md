# E5h — piloto isolado de 5 questões de medicina/ENADE e migration do vínculo ENADE (28/12/2026)

## Piloto (lote `lote-9010`, resultado oculto)
**Como foi executado.** Não há `ANTHROPIC_API_KEY` no ambiente nem no cofre (e o ciclo de créditos promocionais do `orq/orcamento.json` expirou em 19/12/2026), então o modo API do orquestrador não podia rodar. Usei o **modo assinatura** que já existe no repositório (`assinatura.py`, subagentes desta sessão), numa fila **isolada** (`ORQ_DIR=tool/content/api/orq_e5h`), com teto de US$ 1,50. `orq/fila.json`, `orq/uso.jsonl` e `orq/AUTORIZADO` não foram tocados (teste confere).

**Custo real: US$ 0,00 de API** (`uso_assinatura.jsonl`: 3 tarefas, `custo_usd` 0). O consumo ficou na assinatura da sessão: os três subagentes usaram cerca de 124 mil tokens no total (autoria ≈ 45 mil, cega ≈ 37 mil, revisão ≈ 42 mil). Estimativa original do orquestrador para a API: US$ 0,63.

**Cadeia** (autor ≠ validador): `aura-conteudo` (autoria) → `ingest` → `dedupe` → `blind-export` → `valida-gabaritos` (resolução cega) → `ingest-resolution` → `revisor-enade` → `ingest-review` → relatório.

| Questão | Tópico | Alt. | Cega × gabarito | Revisor ENADE | Estado final |
|---|---|--:|---|---|---|
| 001 | Clínica médica | 5 | concorda | **ajustar** (explicação chama de "primária" a obstrução que a alternativa D descreve como "secundária") | rejeitada |
| 002 | Saúde coletiva e medicina preventiva | 5 | concorda | aprovado | `revisao_especializada_pendente` |
| 003 | Pediatria | 5 | concorda (dúvida de fonte) | **ajustar** (cita "recomendações vigentes" sem fonte oficial datada; explicação descreve a alternativa C de modo que não corresponde ao texto) | rejeitada |
| 004 | Ética e legislação médica | 4 | concorda | aprovado | `revisao_especializada_pendente` |
| 005 | Saúde mental e psiquiatria | 5 | concorda | aprovado | `revisao_especializada_pendente` |

- Estrutura: as 5 passam no `qc` (categoria só `enade`, tópicos dos 8 oficiais, 4 e 5 alternativas, `data_referencia`); `autocheck` sem alertas.
- **Nada é `publicavel` nem promovido**: as 3 aprovadas esperam **revisão humana de saúde (obrigatória)**; as 2 rejeitadas precisam de reescrita. `referencias` vazio nas 5 (não há fonte local de medicina).
- Observação de processo: o `ingest` bloqueou as 5 por "sandbox indisponível" (a imagem Docker `aura-verif` não existe, a mesma causa das 8 falhas de teste). Usei `AURA_SANDBOX=local`, que só dispensa o preflight; nenhuma das 5 tem código de verificação para executar.
- Artefatos: `tool/content/batches/lote-9010/**`, `tool/content/api/orq_e5h/**` (fila, uso, prompts e scripts dos agentes) e a linha de medicina/ENADE em `docs/content/COBERTURA.md` (regerada pelo relatório).

## Migration do vínculo ENADE dos 8 nós de medicina (NÃO aplicada)
- `supabase/migrations/20270121000100_e5h_medicina_nodes_enade.sql`: insere `(nó, 'enade')` em `catalog_node_categories` para os 8 ids lidos em produção; aditiva, idempotente (`on conflict do nothing`), só vincula nó existente de `medicina` raiz; nenhum nó, título ou questão muda.
- `supabase/rollbacks/20270121000100_e5h_medicina_nodes_enade.down.sql`: remove só o vínculo `enade` desses 8 nós (na leitura de 28/12 nenhum tinha `enade` antes).
- `tool/db/checkup_medicina_enade.sql`: checkup somente leitura. Esperado antes: `nós=8, com_enade=0, com_concurso=8`; depois: `8, 8, 8`; segunda consulta lista nós sem `enade` (vazia depois).
- Validada **num Postgres descartável local** (container próprio, já removido; schema mínimo das 3 tabelas): antes `8|0|8`; migration `INSERT 0 8`; depois `8|8|8`; reaplicar `INSERT 0 0` (idempotente); rollback `DELETE 8`; volta a `8|0|8`. Em produção: **nada aplicado**, nenhum `dry` rodado, nenhuma outra leitura.
- Para aplicar (decisão do dono): `tool/db/apply_migration.py dry|apply` (nunca `supabase db push`), com o checkup antes e depois.

## O que falta
1. Revisão humana (profissional/conselho de medicina) das 3 aprovadas; reescrita das 001 e 003 (nova rodada só com OK de gasto, que é de assinatura, sem API).
2. Decisão do dono sobre aplicar a migration do vínculo ENADE.
3. Promoção (`content_promote_batch`) só depois de 1; nada foi promovido.
4. E6 continua **bloqueada**; os 82 `esp-*` intactos.
