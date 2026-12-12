# Pipeline de recuperação das fichas

Data: 2026-12-10. Primeiro lote executado: R5 (resultado em `RESULTADO_R5.md`). Plano dos lotes: `RECUPERACAO_190.md`.

O pipeline transforma uma ficha do seed (`tool/content/learning/out/theory_seed.json`, com `theory_seed_final.json` por cima) numa versão recuperada, registrando **o que mudou, por quê, com que fontes e em que etapa de revisão está**. Ele não altera nenhum arquivo existente do seed, não grava no banco e nunca marca uma ficha como aprovada.

```
recuperacao/<lote>/<source_id>.json  (+ <source_id>.md)   ← agente de área escreve
        │  validate_rec.py   (bloqueia em erro)
        ▼
build_recovered_seed.py  →  out/theory_seed_recuperado.json + out/rec_aposentadas.json
        │  import_theory.validate (modo validação, sem gravar)
        ▼
lotes/<lote>.csv (colunas resultado_*)  →  painel.py  →  PAINEL.md
```

Tudo em `tool/content/learning/recuperacao/`. Comandos (a partir de `tool/content/learning`):

```
python recuperacao/validate_rec.py --selftest     # as checagens disparam?
python recuperacao/validate_rec.py [R5 R0 ...]    # valida os lotes (todos, sem argumento)
python recuperacao/build_recovered_seed.py        # gera o seed recuperado
python recuperacao/build_recovered_seed.py --check  # idempotência: compara sem escrever
python import_theory.py --input out/theory_seed_recuperado.json
python expansao/painel.py
```

## 1. Formato por ficha

Um arquivo `recuperacao/<lote>/<source_id>.json` para **toda** ficha tocada pelo lote: as do CSV do lote e os alvos que recebem conteúdo. O corpo vai num `.md` ao lado (mais fácil de revisar e de dar diff do que markdown escapado em JSON); o build o incorpora ao seed.

```json
{
 "schema": "rec/1",
 "lote": "R5",
 "source_id": "L6-0006-dir_consumidor-teoria-T01",
 "acao": "receber_fusao",
 "alvo": null,
 "motivo": "por que esta ação",
 "secao_destino": "Exemplo resolvido",          // só em fundir/descartar
 "aproveitado": "o que foi levado ao alvo",      // só em fundir/descartar
 "descartado": "o que não foi levado e por quê", // só em fundir/descartar
 "ficha": {                                      // null em fundir/descartar
   "body_md_arquivo": "L6-0006-dir_consumidor-teoria-T01.md",
   "title": "...", "kind": "...", "level": "...", "catalog_node_id": "...", "node_title": "...",
   "expires_at": "...", "expiry_policy": "norma",   // só os campos que mudam
   "references": [
     {"source": "...", "citation": "...", "url": "https://...", "isbn": "...",
      "verificacao": {"data": "2026-12-10", "situacao": "verificada", "metodo": "webfetch",
                      "evidencia": ["https://..."], "nota": "..."}}
   ]
 },
 "procedencia": {"origem": "<source_id>", "base": "theory_seed_final.json | theory_seed.json",
                 "fundidas": ["<source_id absorvidos>"], "mudancas": ["..."],
                 "etapa": "ia_rodada_1 | ia_rodada_2 | humana", "autor": "..."},
 "revisao": {"estado": "rascunho | revisada_ia | revisao_humana_pendente | aposentada",
             "humana": false, "humana_por": null, "humana_em": null, "pendencias": ["..."]},
 "log": [{"data": "2026-12-10", "etapa": "ia_rodada_1", "evento": "..."}]
}
```

### Ações

| ação | quando | efeito no seed recuperado |
|---|---|---|
| `fundir` | complemento curto ou ficha duplicada do mesmo nó; o conteúdo útil vira seção do alvo | sai do seed; entra em `rec_aposentadas.json` com o alvo |
| `descartar` | duplicata sem conteúdo novo, ou só com um trecho que o alvo já absorveu | idem; `aproveitado` diz o que foi levado |
| `receber_fusao` | ficha-mãe que recebe seções de fundidas e é corrigida | substituída pela versão recuperada |
| `recuperar` | correção/reescrita sem fusão (R1–R4) | substituída |
| `reclassificar` | muda `kind`/`level`/título | substituída, mesmo `source_id` |
| `mapear` | ficha sem `catalog_node_id` ganha nó | substituída, com o nó |

Regras de coerência (checadas): toda `fundir`/`descartar` tem `alvo` existente, e o alvo a lista em `procedencia.fundidas`; toda fundida listada aponta de volta para o alvo. O `source_id` e o `slug` de quem continua nunca mudam.

### Estado de revisão e procedência

- `ia_rodada_1`: autoria/correção por agente (este pipeline). `ia_rodada_2`: revisão independente por outro agente (roteiro `review/in_* → out_*` e `refs_in_* → refs_out_*`). `humana`: revisor humano.
- Estado de toda ficha recuperada: no máximo `revisao_humana_pendente`. O validador **rejeita** `aprovada` e rejeita `humana: true` sem `humana_por`/`humana_em`; revisão de IA nunca conta como humana. A aprovação continua sendo feita só pelo fluxo humano (`admin_set_theory_review`).
- Alvo que recebe conteúdo novo perde o estado anterior (inclusive `revisada_ia` do seed final) e volta para `revisao_humana_pendente`, com `requires_human_review = true` e as pendências (`ia_rodada_2` no lote do alvo, revisão jurídica quando normativa).

### Situação de cada referência

| situação | significa |
|---|---|
| `verificada` | conferida nesta data por web (`webfetch`, `websearch`, `http_status`) ou na rodada de referências (`rodada_refs_...`), com URL, ISBN ou evidência |
| `parcial` | obra/documento confirmados, mas não o trecho/edição/capítulo, ou só por fonte secundária |
| `nao_verificada` | não conferida nesta rodada (motivo em `nota`) |
| `nao_verificavel` | não há como conferir (fonte inacessível, sem identificação) |

Nunca inventar URL, ISBN, edição ou número de processo: o que não foi conferido fica `nao_verificada` com nota.

## 2. Checklist de qualidade

Automático (`validate_rec.py`; **erro** bloqueia o build, *aviso* vai para o relatório):

| item | como é checado |
|---|---|
| estrutura mínima de `ficha` | títulos `##` com ideia central/objetivo/contexto, exemplo resolvido, erros comuns, em resumo (**erro**) |
| estrutura de `exemplo_resolvido` | exemplo, erros comuns, resumo ou dica de prova (**erro**) |
| LaTeX válido | `$...$`/`$$...$$` fechados (respeitando `\$`), chaves e `\left/\right` balanceados, fórmula sem quebra de parágrafo (**erro**); fórmula em texto plano fora de `$` (*aviso*); moeda sempre `R\$` (**erro**) |
| referências | ao menos uma; `source` e `citation`; URL `https`; `verificacao` com data e situação válidas; `verificada` exige URL/ISBN/evidência (**erro**); nenhuma verificada (*aviso*) |
| legislação com vigência | corpo normativo (lei, decreto, artigo) exige `expires_at` (**erro**) e referência oficial com URL (*aviso*); o build renova `expires_at` = última conferência + 365 dias |
| meta-texto e termos suspeitos | regex do `import_theory.py` + "não verificado", "conferir antes", "a confirmar", "a identificar", ids internos (`L1-...`), "Progressão:", `TODO` (**erro**) |
| tamanho | faixa por tipo: ficha 250–1300 palavras, exemplo 150–900 (*aviso*) |
| duplicidade | linhas repetidas no corpo (**erro**); similaridade de 5-gramas com outra ficha que continua no seed ≥ 0,5 (**erro**) e ≥ 0,3 (*aviso*), ignorando as fundidas |
| estado | nunca `aprovada`; nunca revisão humana sem revisor (**erro**) |

Manual (agente na rodada 1; revisor na rodada 2 e humano):

- linguagem didática: frase curta, termo técnico definido na primeira vez, exemplo antes da exceção;
- exemplos resolvidos com **raciocínio** (não só a resposta) e contas conferidas;
- sem cópia literal de fontes: parafrasear; citação literal só de dispositivo legal curto; não reproduzir exemplos de cartilhas, provas ou livros;
- legislação: artigo e redação vigente conferidos no Planalto na data da `verificacao`; jurisprudência só com número, órgão e data, e `parcial` se só houver fonte secundária;
- o alvo não repete o que já dizia: a seção fundida traz o que faltava (exemplo, erro, resumo);
- conteúdo que não pertence ao nó não entra só porque estava na fundida (registrar em `descartado`).

## 3. Como um agente de área executa um lote

1. Ler `lotes/<lote>.csv` (ação, alvo, flags), o registro do seed (`validate_rec.base_seed()`) e os pareceres (`review/out_*`, `refs_out_*`, `FICHAS_RETENCAO.md`).
2. Decidir por ficha; se a ação planejada não fizer sentido ao ler o conteúdo, mudar e registrar o motivo (o CSV mostra "plano previa ...").
3. Escrever `<source_id>.md` e `<source_id>.json`; verificar as referências pela web e registrar a situação de cada uma.
4. `validate_rec.py <lote>` até zerar erros; `build_recovered_seed.py`; `build_recovered_seed.py --check`; `import_theory.py --input out/theory_seed_recuperado.json`.
5. Gravar as colunas `resultado_*` no CSV do lote (sem apagar linhas) e rodar `painel.py`.
6. Escrever `RESULTADO_<lote>.md` com números, lista por ficha, achados e riscos.

Escritores em paralelo: um agente por lote/área, cada um só no seu `recuperacao/<lote>/`; o build lê todos os lotes, então roda **depois** de todos validarem. `plano_dados.py --lotes` regrava os CSV dos lotes e **apaga** as colunas `resultado_*`: não rodar com `--lotes` sem guardar o resultado.

## 4. Saídas

- `out/theory_seed_recuperado.json`: seed completo (as 260 menos as aposentadas), com as recuperadas no lugar; cada recuperada traz o bloco `recovery` (lote, ação, arquivo, procedência, revisão, `supersedes`). Não substitui `theory_seed_final.json` nem `theory_seed_publicavel.json`: quem grava no banco continua lendo esses.
- `out/rec_aposentadas.json`: `source_id` aposentado → alvo, para redirecionar etapas de trilha (`trails/build.py`) e não reimportar.
