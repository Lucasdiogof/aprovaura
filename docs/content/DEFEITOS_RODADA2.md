# Defeitos de conteúdo: rodada 2 (01/12/2026)

Correções em produção (projeto `cesuqfgrtcitatxvokez`) sem criar questões e sem mexer em ids, `correct_index`, ordem das alternativas, progresso, favoritos ou simulados. Cada lote é aplicado em blocos atômicos (uma instrução SQL por bloco), com compare-and-set (só altera se o valor atual é igual ao `antes` do plano) e log reversível em `public.editorial_revisao_log` (`revisor_tipo = 'agente_ia'`).

## Backup e invariantes
- Backup antes de qualquer escrita: `C:\dev\aura-backups\20261201_defeitos2_r2\` (`questions`, `translations`, `flags`, `provenance` em JSONL, cada um com `.sha256`; `uso.json` = uso por questão em progresso/favoritos/simulados). Gerado por `tool/content/qualidade/defeitos2_backup.py <dir>`.
- Snapshots: `snapshot_antes.json` e `snapshot_depois.json` (`editorial_aplicar.py snapshot`). Iguais: `q_key`, `q_n`, `gabarito_key`, `prog_key/prog_n` (375), `fav_key/fav_n` (2), `mock_n` (295), `cat_key`, `s_key`. Mudaram só `t_key/t_n` (7.618 → 8.018), por carga de traduções novas do agente de tradução que rodava em paralelo (L013/L014); nossas atualizações de tradução não mudam chaves.
- Planos aplicados ficam na mesma pasta (`plano_r2_*.jsonl`); `translations_alvo_antes.jsonl` guarda as traduções lidas imediatamente antes do lote de traduções.

## Lotes (rodada inteira)
| lote | tabela | linhas | o quê |
|---|---|---|---|
| `defeitos2_sobrescritos_20261201` (já aplicado antes) | questions | 407 | q2→q², fórmulas, íons, unidades em Unicode |
| `defeitos2_citacoes_20261201` (já aplicado antes) | questions | 32 | citação «…» truncada na explicação completada |
| `defeitos2_r2_explicacoes_20261201` | questions | 22 | explicação incoerente com as alternativas |
| `defeitos2_r2_alternativas_20261201` | questions | 1 | alternativa corrompida |
| `defeitos2_r2_aposentar_20261201` | question_provenance | 1.338 | quase duplicadas (52) e famílias repetitivas pelo enunciado (1.286) |
| `defeitos2_r2_aposentar2_20261201` | question_provenance | 276 | famílias-template "resulta de quem…" com dados no enunciado (SQL, fecho de DF, distância ponto-reta) |
| `defeitos2_r2_traducoes_20261201` | question_translations | 190 linhas (254 campos) | en/es das questões cujo pt mudou |

### Explicações (22)
- `4d5cc301` (lei de Hess): `ΔH(A) + 2 x ΔH(H₂)` (símbolos indefinidos) → `ΔH(CO₂) + 2 × ΔH(H₂O)`.
- 21 explicações citavam alternativas por posição ("a primeira alternativa", "o segundo título", "o último conjunto"). Em 15 a posição já não batia com a ordem gravada (embaralhamento): `0f697c3c`, `1001d722`, `4b7ef274`, `4bccab45`, `4f30d368`, `5155e1a1`, `5d6fbc95`, `6809ba22`, `6a4a2e78`, `a123a183`, `a508b5b6`, `cfd6e758`, `e03bfe89`, `ec187d5d`, `fea81261`. As outras 6 (`05acf654`, `18172e67`, `27f65714`, `cecd3817`, `cffff9fd`, `f8e1f825`) estavam certas por acaso ou ambíguas e quebrariam com o embaralhamento planejado no app. Todas passaram a citar o conteúdo da alternativa. Gabaritos intocados.
- Conferidos e já corretos no pt (corrigidos em rodadas anteriores): `3bd94a60`, `789fdb4d`, `ebe616f5`, `f189bc8a`, `f50dc22c`, `5d602af0` (o "n(D)+n(A)" não existe mais), `01d77711` (citação completada no lote `citacoes`), `4a9cf844`, `23f34c3f` (alternativas já equilibradas), `d1d704a5` (q²/p² no lote `sobrescritos`).
- Varreduras feitas (sem outros achados): letras de alternativa na explicação; citação «…» que não casa com nenhuma alternativa ou que chama a correta de errada; valor numérico da correta ausente da explicação (36 casos, todos escritos por extenso).

### Alternativas truncadas (1)
Detecção por código (fim em reticências, preposição/artigo/conjunção, vírgula ou hífen; parênteses/aspas desbalanceados): 121 candidatas conferidas uma a uma; 120 são legítimas (unidades "A", "Tengo que", "más difícil que", fórmulas, dízimas). Corrigida só `e5a46308` opção 3: "Mato Grosso e Para" → "Mato Grosso e Pará". As traduções já diziam "Pará".

### Aposentadas (1.614 = 1.338 + 276; nenhuma quarentena nova)
`review_state = 'aposentada'` e `review_note = 'defeitos2_r2: <motivo> (mantida <id>)'`; 16 questões legadas sem linha de proveniência ganharam uma (`origin = 'legado_nao_registrado'`). Nenhuma linha apagada: progresso, favoritos e simulados continuam legíveis. Nenhuma das aposentadas tinha uso de aluno. Critério de escolha da mantida: tem tradução > tem uso > explicação mais completa.
- **Quase duplicadas (52)**, grupos conferidos à mão (lista `DUPLICADAS` em `defeitos2_r2.py`). Filosofia: caverna de Platão (14b519bd, mantida 007c581e), Kant menoridade/sapere aude (08198099, a429bc30; mantida 784aaa69), Kant fórmula da humanidade (48ba8571) e promessa falsa (17538dcf), Locke tábula rasa (458ac5c7), Sartre (f3ac165a), Nietzsche (e8240f82). Demais: Weber, Goffman, Castells, mais-valia, Dalton, halogênios/alcalinos, Lenz (2), efeito halo (2), past perfect (2), BNCC, LDB, PPP, IDH, Cerrado, Itaipu, Belo Monte, entre outras.
- **Famílias repetitivas (1.286)**: variantes paramétricas do mesmo enunciado (iguais a menos de números/letras de conjunto) no mesmo tópico, as das explicações "X resulta de quem…". Teto de 5 variantes por família (intercalando dificuldades e gabaritos) e piso de 20 questões servíveis por tópico (se o teto derrubasse o tópico abaixo disso, ficam mais variantes). 137 famílias afetadas; exemplos (servíveis antes → mantidas): filhos por família 116 → 20, planilha 106 → 10, regressão 81 → 15, roteamento 74 → 12, paginação 70 → 8.
- **2ª passada, famílias-template "resulta de quem…" (276, lote `aposentar2`)**: o enunciado varia nos dados (linhas de tabela SQL, conjunto de dependências funcionais, equação da reta), então a 1ª passada não as agrupava. Chave = mesmo início de enunciado + mesma explicação a menos de números e dados entre ()[]{}''; mesmo teto (5) e piso (20). Banco de dados/SQL 145, Normalização 58, Geometria analítica 47, Estruturas de dados 16, outras 10. Plano e backup próprios em `C:\dev\aura-backups\20261201_defeitos2_r2\passo2\` (proveniência relida depois da 1ª passada).
- Questões aposentadas que já tinham tradução: 255 (206 + 49; as traduções ficam no banco). O lote L016 (ainda não traduzido) contém 6 aposentadas da 1ª passada: o agente de tradução pode pulá-las.

### Traduções (190 linhas en/es)
Escopo: toda questão alterada pelos lotes `defeitos2_*` com tradução (212 linhas lidas). Automático: a mesma conversão Unicode do pt (`padrao_editorial.sobrescritos` + pontuais por id, ex. q2→q² em `d1d704a5`) e citações truncadas `"…"` completadas com a alternativa traduzida (`01d77711`, `6ff9de4d`…). Manual: as 4 explicações reescritas nesta rodada que tinham tradução (`4d5cc301`, `5155e1a1`, `cffff9fd`, `ec187d5d`). Invariantes do `padrao_editorial` (números e texto canônico) conferidos. Reexecutar o plano dá 0 alterações (idempotente). Os lotes L013–L016 do agente de tradução já foram exportados do pt corrigido.

## Contagens finais
| | antes | depois |
|---|---|---|
| questões | 10.660 | 10.660 |
| servable_questions | 10.630 | 9.016 |
| em quarentena (questões) | 22 | 22 |
| aposentadas | 8 | 1.622 |
| matérias com questão servível | 82/82 | 82/82 |

Menores matérias servíveis: `redacao_oficial` 7, `etica_servico_publico` 11, `licitacoes_contratos` 16 (não afetadas pela rodada).

## Como reproduzir / reverter
```
cd tool/content/qualidade
python defeitos2_backup.py <dir>                      # backup JSONL + sha256
python editorial_aplicar.py snapshot <dir>/snapshot_antes.json
python defeitos2_r2.py explicacoes <dir>   ; python defeitos2_aplicar.py <dir>/plano_r2_explicacoes.jsonl  defeitos2_r2_explicacoes_20261201
python defeitos2_r2.py alternativas <dir>  ; python defeitos2_aplicar.py <dir>/plano_r2_alternativas.jsonl defeitos2_r2_alternativas_20261201
python defeitos2_r2.py aposentar_plano <dir>; python defeitos2_r2.py aposentar_aplicar <dir> defeitos2_r2_aposentar_20261201
python defeitos2_backup.py <dir2>; python defeitos2_r2.py aposentar_plano <dir2> explicacao; python defeitos2_r2.py aposentar_aplicar <dir2> defeitos2_r2_aposentar2_20261201 plano_r2_aposentar2.jsonl
python defeitos2_r2.py traducoes_plano <dir>          # aplicar: editorial_aplicar.aplicar_lote('question_translations', lote, itens, revisor='agente_ia')
```
Reverter (compare-and-set: só desfaz o que ainda está com o valor aplicado):
- textos (questions e question_translations): `python editorial_aplicar.py reverter <lote>` (para `defeitos2_r2_explicacoes_20261201`, `defeitos2_r2_alternativas_20261201`, `defeitos2_r2_traducoes_20261201` e os dois lotes anteriores);
- aposentadorias: `python defeitos2_r2.py aposentar_reverter defeitos2_r2_aposentar2_20261201` e depois `... aposentar_reverter defeitos2_r2_aposentar_20261201` (restaura `review_state/review_note/reviewed_at` anteriores e apaga as 16 linhas de proveniência criadas). Para reativar só algumas, `admin_review_questions(..., 'renovar' | 'vigente', ...)`.

## Ajuste de escopo (30/11/2026, sessão de release)
As aposentadorias por "família repetitiva" (1.286 do lote `defeitos2_r2_aposentar_20261201` + 276 do `defeitos2_r2_aposentar2_20261201` = 1.562) passavam do escopo pedido (quase duplicadas e famílias de Platão/Kant/Locke) e foram **revertidas** com `tool/content/qualidade/defeitos2_r2_reverter_familias.sql` (filtro `review_note like 'defeitos2_r2: familia_repetitiva%'`; log marcado com `revertido_em`). Ficaram aposentadas só as **52 quase duplicadas** (inclui as de Platão/Kant/Locke). Reduzir famílias paramétricas (ex.: "filhos por família", regressão, paginação, SQL) fica como decisão editorial do dono, numa rodada futura.
Contagens depois do ajuste: total 10.660; servíveis 10.578; aposentadas 60; quarentena 22; 82/82 matérias.
