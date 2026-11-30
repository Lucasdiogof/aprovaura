# Integração do acervo novo ao banco de produção — 30/11/2026

Projeto `cesuqfgrtcitatxvokez` (produção = QA). Execução: `tool/content/integracao/` (`montar_acervo.py`, `importar.py`, `backup.py`). Nenhuma questão existente, tradução ou dado de usuário foi alterado.

## 1. Validação do inventário declarado

| Item declarado | Verificado | Resultado |
|---|---|---|
| 82 matérias (16 + 66) | `curriculum.json`: 16 existentes + 66 novas = 82 | confere no plano. **Com conteúdo apto: 55** (16 existentes + 39 novas). 27 novas têm 0 publicáveis (direito, AFO, contabilidade pública, ética, legislação, SUS, redação oficial etc.: todas aguardam revisão humana ou foram rejeitadas) |
| 2.609 questões em produção | `select count(*) from questions` | confere (2.609, 14 matérias no catálogo; `atualidades` e `redacao` não têm nós no catálogo) |
| 6.650 novas aptas | `pipeline/canonica.py` + minha reconstrução independente do conjunto | confere (6.650 ids únicos; 9.654 únicas = 6.650 publicáveis + 896 humana pendente + 1.519 rejeitadas + 106 em aberto + 483 bloqueadas) |
| 9.259 aptas no total | 2.609 + 6.650 | confere aritmeticamente. **Mas nem todas estão ativas no app** (ver seção 3) |

Checagens sobre as 6.650 (gates existentes + conferências extras): 6.650 com 4 alternativas, gabarito em 0–3, alternativas distintas, enunciados únicos; 0 duplicatas exatas ou quase-duplicatas (MinHash 0,7/0,75) contra as 2.609 do **banco vivo** e 0 entre si (limiar 0,9); 100% com resolução cega válida; origem só `autoral` (6.269) ou `autoral_baseada_em_referencias` (381), nenhuma oficial; tópico existe no currículo; categorias dentro da matriz de cada matéria; correta mais longa em 20% (legado: 62%). As 3.129 questões de famílias geradoras carregam a tag antiga `familia_status:nao_certificada`, mas todas as 170 famílias constam como `certificada` em `geradores/certificacao.json` (tag desatualizada, sem efeito). Observação: 7 questões de Redação citam "ENEM" apenas como critério de correção (competências), não reproduzem prova.

Divergência/aviso: o estado bruto dos lotes tem ciclo A→B→C→D no gabarito; por isso foi importada a **visão embaralhada determinística** (`embaralhar.aplicar`, a mesma do `export-sql`): gabarito importado A 25,7% / B 24,5% / C 24,6% / D 25,1% (n = 6.650); 3 questões dependentes de posição ficaram na ordem original.

## 2. Schema e compatibilidade (leitura)

- `questions.options text[]` não tem restrição de cardinalidade e `difficulty` aceita facil/medio/dificil; o acervo apto é 100% texto, 4 alternativas, sem imagem nem texto-base, portanto **cabe no schema atual sem migration adicional**. Certo/errado, 2 a 5 alternativas, imagens e textos compartilhados **não são suportados** (`COMPATIBILIDADE_APP_MULTI_ALTERNATIVAS.md`: modelo é texto + `options` + `correct_index` em banco, RPC e app) e não foram necessários porque nada disso foi importado. Itens oficiais do ENEM (aguardam o Inep, protocolo 2026103072210) continuam fora.
- Migration `20261209000100_content_classification.sql` revisada: aditiva, RLS ligado, staging/lotes/proveniência sem acesso de `anon`/`authenticated` (conferido em produção: `has_table_privilege` falso, funções de promoção só `service_role`). Testada antes no Postgres descartável `pgtest` (Docker, PG 17): migrations + snapshot de produção, aplicação da migration sobre banco populado, importação completa, reexecução idempotente, `content_unpromote_batch` + repromoção, e impressão digital das 2.609 antigas idêntica (md5 `4c8f57ff…`). Rollback existente (`supabase/rollbacks/20261209000100_content_classification.down.sql`) apenas remove estruturas novas.
- Cliente (leitura): `enum Subject` tem 16 valores; a grade de Praticar e o simulado iteram `Subject.values`. Matéria desconhecida não quebra (`Subject.fromKey` devolve null; estilo de fallback), mas **não aparece em nenhuma grade**. A Prática Rápida (`get_quick_practice_questions`) sorteia de todas as matérias do catálogo, sem filtro de categoria.

## 3. O que entrou em produção (estado real)

| Item | Antes | Depois |
|---|---|---|
| `questions` | 2.609 | **4.858** (+2.249; todas únicas, 0 prompts duplicados) |
| `catalog_nodes` | 572 | 595 (+23 folhas "Questões complementares", com traduções en/es) |
| `question_categories` | (tabela inexistente) | 4.751 vínculos em 2.249 questões novas (ENEM 1.979, Vestibulares 2.197, Concursos 575; contagem por questão única) |
| `question_provenance` | — | 2.249 (origem `autoral`) |
| `content_question_staging` | — | 6.569 linhas `publicavel` (2.249 promovidas + 4.320 invisíveis ao app) |
| `content_batches` | — | 9 `promovido` (p001–p009) + 10 `em_staging` (a001, n001–n009) |
| 2.609 questões antigas | md5 `4c8f57ff…` | idêntico; traduções 5.218 idem; progresso (375, md5 `481bbce2…`), favoritos (2), itens de simulado (295), reportes (0) idênticos |
| `content_coverage.sem_categoria` | — | 2.609 (todas as antigas) |

Matérias já existentes no catálogo (14) receberam 2.249 questões, em lotes de 250 com conferência após o primeiro lote e ao final; 1.903 nos tópicos de folha homônimos já existentes e 346 em uma folha nova "Questões complementares" criada sob o tópico que já tinha subtópicos (questões nunca ficam em nó que tenha filhos). Ordem (`order_index`) continua a numeração de cada folha, embaralhada por hash.

## 4. O que ficou de fora e por quê

1. **4.294 questões de 39 matérias novas: em staging, NÃO promovidas.** Motivo: o app não consegue listar matérias fora do `enum Subject` e a Prática Rápida passaria a sortear majoritariamente essas matérias (de concurso) para todos os usuários, sem filtro de categoria. Promoção é uma chamada por lote, depois de existirem nós de catálogo e suporte do app: `content_promote_batch('acervo-20261130-nNNN', <mapa tópico→nó>)`. É reversível enquanto não houver histórico de usuário.
2. **26 questões** (geografia: Bandeiras, Capitais, Cidades, Clima, Desertos, Mares; matemática: Fatoração) cujo título de tópico existe em vários ramos do catálogo: em staging (lote `a001`) até alguém decidir o nó. Lista em `tool/content/integracao/fora_da_promocao.json`.
3. **41 de Atualidades** (precisam mapear para dossiê; não há nós) e **40 de Redação** (matéria sem catálogo de questões no app): fora, listadas no mesmo arquivo.
4. **Não considerados aptos**: 896 aguardando revisão humana especializada, 1.519 rejeitadas, 106 em aberto, 483 bloqueadas por qualidade, 21 duplicadas entre si, 780 retiradas por família modificada. Nada disso foi gravado em staging.
5. **ENEM oficial**: não importado (aguarda Inep).
6. **Backfill de categorias das 2.609 antigas** (`registro/backfill_categorias.jsonl`, classificação por IA): **não aplicado** (a própria documentação pede decisão do dono; classificação por IA não é revisão humana). Reaplicável de forma aditiva.
7. **Traduções en/es das questões novas**: não existem. Nas RPCs atuais o app devolve o texto em português quando falta tradução; usuários en/es verão essas 2.249 em pt-BR misturadas às traduzidas.
8. **Embaralhamento no cliente** (por tentativa) segue não implementado; as 2.249 novas foram embaralhadas no banco (determinístico), as antigas não foram tocadas.

## 5. Reverter

- Lote promovido sem histórico de usuário: `select content_unpromote_batch('acervo-20261130-pNNN')` (remove só as questões do lote; recusa se houver progresso/favorito/simulado/reporte, caso em que se reverte por desativação). Folhas "Questões complementares" ficam vazias (remover por `id` determinístico se desejado).
- Estruturas novas: `supabase/rollbacks/20261209000100_content_classification.down.sql` (perde categorias, proveniência e staging; não toca em `questions`).
- Backup pré-operação (fora do repositório): `C:\dev\aura-backups\20261130_acervo\` (JSONL + sha256 de `catalog_nodes`, `catalog_node_translations`, `questions`, `question_translations`; tabelas de usuário só contagem e impressão digital).
