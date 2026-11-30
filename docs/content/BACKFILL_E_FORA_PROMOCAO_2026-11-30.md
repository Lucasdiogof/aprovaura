# Backfill de categorias (2.609 antigas) e promoção das 107 fora do lote — 30/11/2026

Projeto `cesuqfgrtcitatxvokez` (produção = QA). Autorizado pelo dono (itens A e B). Scripts: `tool/content/integracao/backfill_categorias.py` e `fora_promocao.py`. Backup pré-operação (fora do repo): `C:\dev\aura-backups\20261130_backfill\` (JSONL + sha256 de `question_categories`, `question_provenance`, `content_batches`, `content_question_staging`, `catalog_node_categories`; impressão digital das 2.609 antigas).

## A. Backfill das 2.609 antigas
Método (sem IA paga): a classificação por agentes já registrada em `tool/content/registro/backfill_categorias.jsonl` (cada questão lida, não por matéria) **filtrada por regra determinística**: categoria só é aplicada se a matriz da matéria (`curriculum.json`: Português/Inglês/Matemática têm concurso; as demais disciplinas de ensino médio só ENEM/Vestibular) permitir.

Registro de confiança: nova tabela aditiva `question_category_classification` (migration `20261215000100_question_category_classification.sql`, rollback `supabase/rollbacks/20261215000100_*.down.sql`; RLS ligado, sem acesso de anon/authenticated): método, confiança, categorias propostas/aplicadas/descartadas, estado de revisão, motivo, lote `backfill-20261130`.

| Estado | Questões | O que foi feito |
|---|---|---|
| `auto` | 1.862 (alta 1.499, média 363) | categorias aplicadas em `question_categories` |
| `auto_com_pendencia` | 695 | aplicado só o que a matriz permite; a categoria fora da matriz (quase sempre `concurso` em Geografia 250, Biologia 122, História 84, Educ. Física 78…) **não** foi aplicada e está na fila |
| `pendente` | 52 (baixa 17, média 35) | **nada** aplicado (nada compatível com a matriz, ou confiança baixa; 41 são Geografia "só concurso"). Seguem sob o fallback transitório das RPCs (enem+vestibular, nunca concurso) |

Gravado: 4.203 vínculos em 2.557 questões, em lotes de 250 com transação; nenhuma linha de `questions` alterada. Fila para revisão humana: `tool/content/integracao/fila_revisao_categorias.json` (747 itens com id, matéria, propostas/aplicadas/descartadas, motivo).

Validação por amostragem (seed 20261130, 44 questões lidas por mim, não por humano): `auto` 22/22 coerentes; `auto_com_pendencia` 14/14 com o subconjunto aplicado coerente; `pendente` 8/8 corretamente retidas (7 são Geografia de cultura geral, p.ex. Torre de Pisa, Rio Jacuí, que podem merecer vestibular, a decidir na revisão). Classificação automática ≠ revisão humana; a fila é o ponto de decisão.

Reverter: `python backfill_categorias.py reverter` (apaga os vínculos do lote e os registros; as 52 pendentes nunca tiveram vínculo).

## B. As 107 questões fora da promoção (todas promovidas)
- **Atualidades 41** (lote `f001`): criados 5 nós raiz (`atualidades`: Organizações internacionais, Direitos e tecnologia, Integração regional, Meio ambiente e clima, Energia e sustentabilidade) com traduções en/es. Têm `reference_date` 27–29/11/2026 e `expires_at` 26–28/05/2027 em `question_provenance`: revisar/retirar até o vencimento.
- **Redação 40** (lote `f002`): criados 10 nós raiz (`redacao`) com traduções en/es.
- **26 ambíguas** (lote `a001`): resolvidas por critério objetivo de conteúdo (continente/país citado; sem nó do continente, nó "Mundo"): Fatoração (6) → Álgebra (fatoração polinomial, não de inteiros); Clima → Brasil > Clima (Serra do Mar, não Goiás); Bandeiras/Capitais/Cidades/Desertos/Mares → nó do continente/Brasil/Mundo. Criado o nó `Geografia > Mundo > Cidades` para as cidades globais (NY/Londres/Tóquio). Tópico original guardado em `provenance.topic_original` do staging.
- Todas entram com as categorias do pipeline (`question_categories`) e proveniência `autoral`/`autoral_baseada_em_referencias`.
- Reverter: `select content_unpromote_batch('acervo-20261130-a001'|'-f001'|'-f002')` (recusa se já houver histórico de usuário).

## C. Contagens reais (consulta direta, 30/11 após as operações)
| Item | Valor |
|---|---|
| `questions` | **4.965** = 2.609 antigas + 2.249 promovidas (p001–p009) + 107 (a001/f001/f002) |
| 2.609 antigas | intactas: 2.609 linhas, md5 de (id, nó, enunciado, alternativas, gabarito, explicação, dificuldade) `735462d2…` idêntico antes e depois |
| `catalog_nodes` | 611 (595 + 5 atualidades + 10 redação + 1 Mundo>Cidades); `catalog_node_translations` 1.222 |
| `question_categories` | 9.192 vínculos em 4.913 questões; `content_coverage`: enem 3.645, vestibular 4.492, concurso 1.055, total único 4.965, `sem_categoria` 52 (as pendentes) |
| `question_provenance` | 2.356 (as promovidas; antigas sem registro de origem) |
| `content_question_staging` | 6.650 linhas: 2.356 promovidas, 4.294 não promovidas (lotes n001–n009: 500×8 + 294) |
| `content_batches` | p001–p009, a001, f001, f002 `promovido`; n001–n009 `em_staging` |

Cobertura das 82 matérias (16 existentes + 66 novas):
- **Com questões em produção: 16** (as existentes; Atualidades 41 e Redação 40 passaram a ter). Por matéria: matemática 888, biologia 559, física 559, geografia 555, química 478, história 271, português 242, educação física 219, filosofia 206, literatura 198, sociologia 194, artes 188, inglês 177, espanhol 150, atualidades 41, redação 40.
- **Só em staging (não promovidas, aguardam UI): 39 matérias novas / 4.294 questões**: banco_dados 292, logica_programacao 239, matematica_financeira 223, estatistica 482, informatica 170, gestao_projetos 157, economia 156, contabilidade_geral 150, educacao_financeira 129, adm_publica 126, sistemas_operacionais 121, didatica 120, redes 110, auditoria 107, raciocinio_logico 104, gestao_pessoas 98, dir_financeiro 92, dir_militar 87, engenharia_software 87, pedagogia 87, adm_materiais 84, criminologia 84, governanca_ti 83, seguranca_informacao 73, ciencia_dados_ia 71, politicas_publicas 69, psicologia_educacao 68, conhecimentos_bancarios 67, adm_geral 65, governanca_controle 64, marketing 58, logistica 54, arquitetura_computadores 54, psicologia 52, gestao_processos_qualidade 47, computacao_nuvem 28, politica_comparada 26, arquivologia 25, contabilidade_custos 85.
- **0 questões em lugar nenhum: 27 matérias novas** (todo o Direito exceto dir_financeiro/dir_militar/criminologia, AFO, contabilidade pública, licitações, ética, legislação, direitos humanos, SUS, redação oficial, legislação educacional, educação inclusiva, gestão escolar, ética empresarial): aguardam revisão humana especializada ou foram rejeitadas.

## Riscos
1. **Redação**: o app trata Redação como tela de redação, não banco de questões (Praticar abre a tela de redação; simulado exclui). As 40 questões só aparecem onde o app sorteia por catálogo (Prática Rápida) e, se a UI nova listar matérias por categoria, pode surgir um card Redação. Reversível por `content_unpromote_batch('acervo-20261130-f002')`.
2. **Atualidades** envelhece (validade 6 meses, sem rotina de expiração no app).
3. 695 questões têm `concurso` descartado por regra: pode subestimar Concursos em Geografia/Biologia/História; a decisão é humana (fila).
4. As 52 pendentes ficam visíveis em ENEM/Vestibular pelo fallback transitório das RPCs; 41 delas eram só concurso na leitura automática.
5. `manifesto.json` e a nota de integração original continuam retratando o estado de antes (4.858); este documento é o estado atual.
