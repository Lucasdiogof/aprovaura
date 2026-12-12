# Lote T-fisica-02 — produção de teoria (Física)

Lote de produção do pacote `pacote/out/work/lotes/teoria_T-fisica-02.json` (18 nós, alvo de 27 textos teóricos), devolvido no envelope do contrato 1.1.0.

- Lote: `lotes/T-fisica-02.json` (um registro `ficha` por texto; `source_id` `TF02-fisica-NNNN`, de 0001 a 0027).
- Manifesto acumulado: `MANIFESTO_T-fisica-02.json` (planejado × produzido, rodada, palavras, pendências por registro).
- Idioma: só pt-BR. Traduções en/es ficam para a frente de tradução.
- Estado editorial: `review_state = rascunho`, `requires_human_review = true`, `published = false`. Nada aprovado nem publicado.

## Situação: NÃO importável ainda

Todos os 18 nós deste lote vêm com `categories: []` em `pacote/out/catalogo_snapshot.json` e no próprio lote do pacote. O schema exige ao menos uma categoria. Para não inventar metadado, os registros saem com `categories: []`; o validador acusa `LIMITE_VIOLADO` em `$.categories` (um erro por registro). Esse é o único erro esperado.

Reconciliação: quando o pacote for regenerado com as categorias dos nós, basta preencher `categories` pelos `catalog_node_id` (preservados) e validar de novo.

Para exercitar as demais regras do validador (texto, Markdown, LaTeX, similaridade com o lote e com o conteúdo existente), cada rodada também foi validada numa cópia temporária com uma categoria sentinela, fora do repositório. Essa cópia não é o lote e não deve ser importada.

## Como validar

```
cd tool/content/learning/contratos
python validate_batch.py ../producao/teoria/lotes/T-fisica-02.json --catalogo ../pacote/out/catalogo_snapshot.json --relatorio-dir -
```

## Referências

Cada texto cita 2 a 4 fontes com URL https: seções do livro aberto OpenStax College Physics 2e (cada URL aberta e título da seção conferido em 2026-12-12), Matriz de Referência do ENEM (INEP), Quadro Geral de Unidades do Inmetro, apostila de radioatividade da CNEN e artigo de revisão da revista Medicina (USP Ribeirão Preto). Fontes localizadas por busca mas não lidas na íntegra estão com `verified = parcial` e o motivo em `verificacao`.

## Pendências

1. `categories` de todos os registros (depende do pacote atualizado).
2. Revisão humana de conteúdo (obrigatória antes de qualquer aprovação).
3. INEP: o PDF da Matriz foi localizado por busca, mas o servidor recusou a leitura automatizada; conferir o link.
