# Padrão editorial do acervo (pt-BR, en, es)

Corrige na ORIGEM (banco e pipeline); a interface não capitaliza nada sozinha. Implementação: `tool/content/pipeline/padrao_editorial.py` (v`editorial-1`, determinística, zero rede/custo).
Nunca altera significado, gabarito (`correct_index`), ordem/quantidade das alternativas, dificuldade, ids nem números.

## Regras (iguais em pt-BR, en e es, salvo indicação)

| Regra (id) | O que faz | Exceções preservadas |
|---|---|---|
| `caractere_invisivel`, `nbsp_espaco`, `espaco_duplo`, `espaco_borda` | remove zero-width, troca NBSP/espaços finos por espaço, colapsa espaços duplos, apara bordas | — |
| `espaco_antes_pontuacao` | remove espaço antes de `, ; . ? !` | linhas de comando (`\|`, crase), reticências |
| `maiuscula_alternativa` | inicial MAIÚSCULA nas alternativas **independentes** (enunciado fecha com `?`, `.` ou `!`). Com enunciado terminado em `:` só se ≥75% já são maiúsculas (corrige a retardatária). Tudo-ou-nada por questão | completam o enunciado (termina em `:`, sem pontuação, lacuna `___`, reticências); código/comandos, símbolos (`=`, `²`, `√`…), unidades, variáveis de 1 letra, camelCase/`mRNA`/`pH`, letras gregas, URLs, números |
| `ponto_final_frase` / `ponto_final_removido` | UMA regra por questão: frases completas (≥5 palavras, inicial maiúscula, verbo reconhecido) terminam todas em ponto; em conjunto misto com fragmentos, retira o ponto | números, nomes, siglas, abreviações (`etc.`, `a.C.`), alternativas que terminam em `? ! ; , :` ou reticências (conjunto fica intacto) |
| `multiplicacao_x` | `12 x 4` → `12 × 4` (entre número/`)` e número/`(`) | variável `x` entre letras |
| `menos_tipografico` | hífen espaçado de subtração `10 - 4` → `10 − 4` (convenção do app: `−`, 1.053 usos contra 112) | intervalos de anos, hífen em palavras/prosa |
| `percentual_es` | es: `90 %` → `90%` (convenção do app) | — |
| `ortografia_pontual` | lista fechada e revisada à mão em `PONTUAIS` (id + palavra inteira, só pt) | — |

**Ortografia/acentuação não tem corretor automático**: o acervo contém erros de grafia INTENCIONAIS (questões de ortografia: `exeção`, `Album, tambem, cafe`, `heróico`) e trechos em en/es dentro de enunciados pt. A varredura foi feita com os dicionários Hunspell do LibreOffice (`pt_BR`, `en_US`, `es_ES`, via `spylls`) + revisão manual dos candidatos; só entraram em `PONTUAIS` os erros reais (`metropole`, `ingremes`, `eletroeletronicos`, `Helio Gracie`, `Uruacu`, `centróide(s)`, `cobrida`). Siglas/nomes próprios: auditoria por lista (ONU, IBGE, STF, STJ, TSE, LGPD, FGTS, INSS, IPCA, PIB, CF/88…) não achou grafias erradas; `Enem`, `Selic`, `Copom`, `Unesco` foram mantidos (formas aceitas). Para nova correção ortográfica, acrescente `(prefixo_do_id, antigo, novo)` a `PONTUAIS` após conferir o contexto (estrangeirismo? distrator intencional?).

Não padronizado de propósito (decisão, não esquecimento): aspas retas vs. curvas (4.260 retas × 110 curvas, sem prejuízo de leitura); alternativas lowercase que completam enunciado terminado em `:` (1.900+ questões, legítimas); ponto final em completações; capitalização depois de ponto em explicações (2 casos, ambíguos com comandos de shell).

## Pipeline (novas questões)

- `qc.estrutura` chama `padrao_editorial.avaliar(q)`: devolve avisos `editorial:<regra>`. Com `AURA_EDITORIAL_ESTRITO=1` as regras objetivas (espaços, caixa inicial, ponto final) viram ERRO (rejeição). **Exceção permanente:** `maiuscula_alternativa` é sempre ERRO (inicial minúscula em alternativa de texto comum rejeita o lote, também na tradução e na importação que passam por `qc.estrutura`; as exceções da tabela acima continuam passando). As demais regras: padrão = aviso, para não quebrar lotes em andamento; vire `ESTRITO=1` quando a geração em curso acabar.
- Antes de validar um lote: `python tool/content/pipeline/padrao_editorial.py normalizar entrada.jsonl saida.jsonl` (formato do pipeline: `enunciado/alternativas/explicacao/idioma`).
- Texto equivalente está nas instruções dos agentes especialistas (`tool/content/agents/gen_agents.py`, seção "Padrão editorial"; regenerar com `python tool/content/agents/gen_agents.py`).
- Testes: `python -m unittest discover -s tool/content/pipeline -p "test_padrao_editorial.py"`.

## Acervo: como rodar

```bash
python tool/content/qualidade/editorial_dryrun.py <dir_backup>          # lê *.jsonl, gera plano.jsonl, amostra_diff.txt e imprime contagens por regra; violações de invariante vão para violacoes.jsonl e NÃO entram no plano
python tool/content/qualidade/editorial_aplicar.py snapshot <out.json>  # md5 de gabaritos/ids/ordem/dificuldade e contagens de progresso/favoritos/simulados
python tool/content/qualidade/editorial_aplicar.py aplicar <dir_backup> <lote> [50]
python tool/content/qualidade/editorial_aplicar.py reverter <lote>
```

`aplicar`: um `UPDATE` em lugar por lote de 50 (instrução única com CTE: grava `public.editorial_revisao_log` e atualiza, atômico), compare-and-set (só altera se o texto atual for o `antes` do plano; reexecutar é seguro). Tabelas: `questions`, `question_translations` (en/es), `content_question_staging` (ainda é conferido pelo mesmo plano para linhas novas). Credencial: cofre (`supabase.aprovaura.production.pat`), nunca impressa.
Invariantes checados antes de aplicar (`padrao_editorial.invariantes`): mesmo nº de alternativas, nenhuma vazia/duplicada, números idênticos, texto idêntico a menos de caixa/espaço/ponto/`×`/`−`.

## Como reverter (lote `editorial_20261201`)

`python tool/content/qualidade/editorial_aplicar.py reverter editorial_20261201` restaura `antes` do log por campo (só onde o valor atual ainda é o `depois`; marca `revertido_em`). Teste real feito: aplicar+reverter devolveu `questions` byte a byte (sha256 igual ao backup). Backup completo: `C:\dev\aura-backups\20261201_editorial\` (`questions`, `question_translations`, `content_question_staging` em JSONL + `.sha256`; `snapshot_antes/depois.json`; `plano.jsonl`; `pos/` = re-dump pós-aplicação).

## Sobrescritos e subscritos (rodada defeitos2, 01/12)

Convenção do app: texto plano Unicode (`²`, `³`, `⁻¹²`, `₂`, `H₂O`, `Ca²⁺`); não há renderizador LaTeX. `sobrescritos()` em `padrao_editorial.py` converte, de forma idempotente e fora de trechos com crase: `m/s2`, `kg/m3` (unidade_expoente); `10^-3`, `(1+i)^n`, `2^5` (expoente_circunflexo; só dígitos ou `n`); `a_n`, `a_1`, `log_10` (indice_sublinha, tudo-ou-nada por campo); fórmulas e íons químicos (`H2O`, `CO2`, `Fe2+`, `[OH-]`); orbitais (`3p5`). Não toca: células/rótulos (`A1`, `B2`, `Q1`, `P1`, `C1`..`C5`, `F2`), `COP28`, `H1N1`, `PS5`, subtração (`10-3`). Variáveis ambíguas (`v2`, `q1`, `T2`) só por id em `SOBRESC_PONTUAIS`. Letras de expoente raras (`^k`, `^t`) ficam como estão (fonte).
Rodada defeitos2: `tool/content/qualidade/defeitos2_plano.py` (sobrescritos, citacoes, edicoes) e `defeitos2_aplicar.py` (lote atômico, compare-and-set, `revisor_tipo='agente_ia'`). Reverter: `python editorial_aplicar.py reverter <lote>` (lotes `defeitos2_sobrescritos_20261201`, `defeitos2_citacoes_20261201`, `defeitos2_edicoes_20261201`); flags/aposentadorias: SQL em `C:\devura-backups61201_defeitos2\` (`reverter_aposentar_defeitos2.sql`; flags: restaurar de `flags.jsonl`).
