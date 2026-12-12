# ENTREGAS PARA O CHATGPT (e sessões Work)

Gerado em 11/12/2026 a partir do catálogo de produção (somente leitura) e dos arquivos reais do repositório. Regenerar: `python tool/content/learning/pacote/export_catalog_snapshot.py` e depois `python tool/content/learning/pacote/build_pacote.py`.

## 1. O que encaminhar (ZIP `aprovaura_pacote_conteudo.zip`)
Só contratos e inventários: sem credenciais, sem dados de usuários, sem corpo de ficha existente.
- `contratos/` → `schema_ficha_teorica.json`, `schema_traducao.json`, `schema_trilha.json`, `schema_flashcard.json`, `schema_referencia.json`, `schema_envelope_lote.json`, `README_CONTRATOS.md` (campos, ids, estados, versionamento), `exemplos/` (sintéticos, marcados `EXEMPLO_SINTETICO`), `validate_batch.py` (validador local para a sessão autoconferir antes de devolver).
- `pacote/out/work/` → `topicos_sem_teoria.json`, `cobertura_teoria.csv`, `fichas_pendentes_revisao.json`, `traducoes_pendentes.json`, `materias_sem_trilhas.json`, `trilhas_incompletas.json`, `flashcards_pendentes.json`, `lotes/INDICE_LOTES.json` e um arquivo por lote.
- `INVENTARIO.md`, `README_PACOTE.md`.

## 2. Quais conteúdos produzir e quantidade (medido em 11/12/2026)
| Frente | Escopo | Tamanho | Lotes |
|---|---|---|---|
| Teoria (fichas) | 669 de 893 tópicos estudáveis sem ficha (11.106 questões nesses tópicos) | 1 ficha por tópico, no mínimo; prioridade por questões | 44 lotes `T-<matéria>-NN` |
| Revisão das fichas existentes | 250 fichas: 112 `revisada_ia`, 113 revisão humana pendente, 25 rascunho; 187 com pendência editorial, 44 com `verificar_fonte` aberto, 25 com referência sem URL | revisão humana (dono) + correção de referências | lista em `fichas_pendentes_revisao.json` |
| Traduções en/es das fichas | 47 fichas elegíveis × 2 idiomas (hoje 0 traduzidas) | 94 traduções; depois o restante conforme aprovação | `traducoes_pendentes.json` |
| Trilhas | 53 matérias sem trilha; 13 das 14 trilhas incompletas (71 etapas `mixed` sem ficha aprovada; 66 só prática) | conteúdo pedagógico das etapas | `materias_sem_trilhas.json`, `trilhas_incompletas.json` |
| Flashcards | estrutura inexistente; alvo paramétrico ≈ 4.884 cards (regra `clamp(round(questões/8),5,40)` por tópico, só referência) | 45 lotes `F-<matéria>-NN` | `flashcards_pendentes.json` |
Observação: o app ainda não tem flashcards; produzir cartas só após a aprovação da arquitetura (`ARQUITETURA_FLASHCARDS_E_REVISAO.md`) ou aceitando que ficarão em arquivo até lá.

## 3. Regras obrigatórias
- **Ids reais do catálogo**: todo registro usa `catalog_node_id` (UUID) do lote; nunca inventar nó. Matéria deve coincidir com a do nó.
- Ficha nova: id `^[A-Z][A-Z0-9]{0,7}-[a-z0-9_]+-[0-9]{4}$` (ex.: `N7-matematica-0001`); flashcard: `FC-<matéria>-<node8>-<nnnn>`; tradução usa o id da fonte + `locale` + `source_version`.
- **Estados permitidos em lote novo**: `rascunho` ou `revisada_ia`, com `requires_human_review` explícito. **Proibido** `aprovada`, `published=true`, `reviewed_by_human=true` (só o fluxo humano seta). IA não é revisão humana.
- Referências com URL https; sem texto interno (TODO, "conferir antes", ids internos, nomes de arquivos de trabalho); Markdown restrito (`##`/`###`, tabelas GFM, listas) e LaTeX `$...$`.
- Alternativas de questões (se forem tocadas): texto comum começa com maiúscula (validado permanentemente); gabaritos não mudam.
- Não repetir conteúdo existente (o validador compara com os seeds atuais).

## 4. Organização e devolução
- Uma sessão por lote (os lotes não se sobrepõem; ids de lote estáveis). Quando distribuir, rodar `build_pacote.py --congelar-lotes` para não renumerar.
- Devolver **um arquivo por lote** no envelope `{contract_version, batch_id, frente, produced_by, produced_at, records[]}` (JSON ou JSONL), nome `<batch_id>.json`.
- Autoconferência: `python validate_batch.py <arquivo> --relatorio-dir -` (exit 0 = sem erros). Erros trazem arquivo, registro, campo, código e motivo.
- Ao receber: o validador roda de novo aqui; `batch_to_seed.py` gera seeds determinísticos; importação em staging só com autorização; publicação só após aprovação humana.

## 5. Pendências que dependem do dono/ChatGPT
1. 24 `source_id` aparecem em mais de um arquivo `R*` (conflito R0×R5): decidir qual versão vale.
2. 9 pares de fichas com mesmo nó e tipo (duplicadas): decidir qual fica.
3. Aprovação humana das fichas elegíveis (47 pelas regras do projeto).

---

## Atualização de 12/12/2026 (ZIP regenerado)

O ZIP agora é autossuficiente: `contratos/validate_batch.py` roda **sem o repositório**, usando `contratos/dados/` (catálogo real, fichas existentes com texto completo, trilhas existentes). Rode a partir da raiz do ZIP:

```
python contratos/validate_batch.py SEU_LOTE.json
```

Correções no pacote:
- `categories` de cada tópico vêm das questões reais (`categories_questoes` traz as contagens por categoria; `categories_catalogo` guarda o valor antigo). Nenhuma categoria foi inventada.
- `subject_title` preenchido em todos os registros.
- Os 89 lotes estão **congelados** (`pacote/work/lotes/_congelados.json`): nunca renumerar; tópicos novos entram em lotes novos.
- `pacote/complementar/`: `fichas_existentes.jsonl` (250 fichas com texto original, referências, versões e hash), `conflitos_source_id.json` (24 ids com todas as variantes), `duplicidades_pares.json` (9 pares com os dois registros completos), `MANIFESTO.json`.

Contrato: `reference_date` agora é opcional (obrigatório se houver `expires_at`); `references[]` aceita `isbn` e `verificacao` (data, método, situação, nota, evidência).
Traduções avulsas de fichas existentes: `source_version` entre 1 e a versão vigente da ficha.
