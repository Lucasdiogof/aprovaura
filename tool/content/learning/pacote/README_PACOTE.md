# Pacote de trabalho de conteúdo (teoria, flashcards, traduções, trilhas)

`build_pacote.py` inventaria o que existe em arquivo e gera as lacunas em lotes não sobrepostos para sessões independentes. Python 3 stdlib; sem rede, sem banco, sem credenciais; não lê o conteúdo pedagógico das fichas (só conta, compara e aplica regex de texto-meta). Determinístico: a data fica só em `out/_meta.json`.

## Como rodar

```
python tool/content/learning/pacote/export_catalog_snapshot.py   # ANTES, manual: lê produção (SELECT); o build NÃO o chama
python tool/content/learning/pacote/build_pacote.py [--catalogo ARQ] [--saida DIR] [--base DIR] [--docs DIR|none] [--repo DIR|none] [--congelar-lotes]
python -m unittest test_build_pacote -v     # dentro de pacote/
```

Padrões: catálogo `out/catalogo_snapshot.json`, saída `out/`, base `tool/content/learning` (lê `recuperacao/`, `out/`, `trails/out/tracks_seed.json`), docs `docs/` (reconciliação).

## Fonte canônica das fichas

`out/theory_seed_recuperado.json` (260 originais − 37 aposentadas por fusão = 223, já com R0..R5 aplicadas) **+** fichas `acao: "nova"` de `recuperacao/R*/` ainda fora do recuperado (hoje R6: 27, corpo no `.md`). `rec_aposentadas.json` só redireciona etapas de trilha. `theory_seed.json` (260) e `theory_seed_final.json` (70) são históricos (só entram na reconciliação). O inventário lista os `source_id` presentes em mais de um arquivo R* (hoje 24, conflito R0×R5 documentado no pipeline).

## Definições (espelham `expansao/`)

- Áreas e `MIN_Q_ESTUDAVEL`: importados de `expansao/build_inventory.py`. Similaridade de título 0,85, `META` e faixas de fichas: de `plano_dados.py`.
- Tópico estudável (PLANO §3.1): folha com ≥ 1 questão (fora de "Questões complementares"), ou não-folha com ≥ 10 questões próprias, ou com ficha, **mais o pai de cada "Questões complementares"**, que dobra o depósito (como `plano_dados.unit_of`). O PLANO diz 895 contando os 23 depósitos como tópicos; aqui são dobrados (`questions_total` = próprias + depósito; `questions_total_proprio` e `nos_complementares` mostram a composição). `inventario.json` informa `questoes_fora_de_topicos` (agrupadores com < 10 questões próprias).
- Elegível para publicação: `review_state` em `revisada_ia`/`aprovada`, `requires_human_review=false`, sem `verificar_fonte`, ≥ `REFS_MIN` (1) referência com URL/ISBN. Não altera estados. Também é informado quantas têm < 2 referências (Gate 0 do PLANO).
- Trilha incompleta (D3): toda etapa `mixed` precisa de ficha `aprovada` **e** publicada; trilha sem etapas é incompleta. Trilha sem etapa `mixed` é "vacuamente completa" e listada à parte.
- Flashcards: estrutura inexistente (busca em `lib/` e `supabase/`; só `docs/ROADMAP.md` cita). Alvo de cards = `clamp(round(questões / 8), 5, 40)` (constantes `CARDS_K/MIN/MAX`): parâmetro de planejamento, não medição. `kinds_sugeridos` por matéria/área (constantes no topo).

## Prioridade

`priority_score` = questões do tópico (efetivas) × lacuna (1 = sem ficha / sem deck). Tercis (`PRIORIDADE_PCT`) entre as lacunas da frente: `alta` ≥ P67, `media` ≥ P33, `baixa`. O lote tem a soma dos scores e tercis próprios; o `INDICE_LOTES.json` vem ordenado por score do lote (maior primeiro).

## Lotes e IDs estáveis

- Universo do lote: todos os tópicos estudáveis (teoria) ou com questões (flashcards), em ordem canônica (área → matéria → ordem curricular). Cada matéria vira partes iguais de até `BATCH_MAX` (25) tópicos; matérias pequenas da mesma área se juntam até 25. O lote lista só as lacunas atuais dos seus membros (lote sem lacuna não é emitido; produzir uma ficha **não** muda o lote dos demais).
- `batch_id` = `<T|F>-<primeira matéria do lote>-<nn>`; `nn` = ordem do lote com aquele prefixo. Estável enquanto o catálogo não mudar.
- **Congelamento**: `--congelar-lotes` grava `work/lotes/_congelados.json` (membros de cada lote atual). Em execuções seguintes esses lotes mantêm id e membros; tópicos novos entram em lotes novos com `nn` seguinte. Rodar com `--congelar-lotes` ao distribuir os lotes. O script nunca apaga `_congelados.json`.

## Arquivos (`out/`)

| arquivo | conteúdo |
|---|---|
| `inventario.json`, `INVENTARIO.md` | números medidos, duplicadas, pendências, traduções, trilhas, flashcards e RECONCILIAÇÃO com docs antigos |
| `_meta.json` | data de geração e metadados do catálogo (único arquivo que muda a cada execução) |
| `work/topicos_sem_teoria.json` | um registro por tópico sem ficha (nó, caminho, questões, dificuldade, fichas relacionadas do nó/pai, prioridade, lote, `alvo_fichas`) |
| `work/materias_sem_teoria.json` | matérias sem nenhuma ficha (vazio hoje) |
| `work/cobertura_teoria.csv` | uma linha por tópico estudável com contagem de fichas por estado e lotes |
| `work/fichas_pendentes_revisao.json` | fichas não aprovadas+publicadas: motivos e o que falta (sem corpo) |
| `work/traducoes_pendentes.json` | fichas elegíveis a traduzir: faltam en/es (nenhuma ficha tem tradução) |
| `work/materias_sem_trilhas.json`, `work/trilhas_incompletas.json` | matérias sem trilha; por trilha, etapas `mixed` sem ficha aprovada, etapas só prática, sem questões e com questões insuficientes |
| `work/flashcards_pendentes.json` | um deck-alvo por tópico com questões (`alvo_cards`, `kinds_sugeridos`, `flashcards_existentes=0`) |
| `work/lotes/INDICE_LOTES.json`, `work/lotes/<frente>_<batch_id>.json` | distribuição e pacote de cada sessão (registros + instruções + contratos `schema_ficha_teorica.json`, `schema_flashcard.json`, `schema_traducao.json`, `schema_trilha.json` em `tool/content/learning/contratos/`) |

## Limites

- Lotes só de teoria/flashcards; traduções e trilhas são arquivos de lacuna, não lotes.
- `PLANO_EXPANSAO` agrupa tópicos pequenos em unidades editoriais (692); aqui a unidade é o tópico, e `alvo_fichas` usa as mesmas faixas do plano. A sessão pode fundir tópicos vizinhos do mesmo lote.
- Estados e publicação vêm dos arquivos; o que estiver só no banco de produção não é visto.
