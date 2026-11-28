# Otimização de tokens na expansão do acervo (27/11/2026)

Escopo: assinatura Claude Max, sem API (histórico de US$ 49,4222 intacto). Nada publicado, nenhuma migration, nenhum push.

## 1. Diagnóstico medido
Cada subagente carrega um **custo fixo** de cerca de 90 mil tokens (instruções e ferramentas do harness), independente de quantas questões processa. Regressão linear sobre 11 agentes de cada fase (`tool/content/api/metricas/consumo_agentes.jsonl`):

| fase | custo fixo/agente | custo marginal | média observada |
|---|---|---|---|
| resolução cega | ~91 mil | ~190 tokens/questão | 2.975 tokens/questão |
| revisão pedagógica | ~88 mil | ~1.030 tokens/questão | 3.401 tokens/questão |

Conclusão: o desperdício dominante não é o texto das questões, é **quantos agentes são lançados**. Agrupar tarefas pequenas num único agente reduz o custo por questão sem mudar o conteúdo lido.

## 2. Medição do fluxo novo (amostras NÃO equivalentes: lotes e questões diferentes; indicam ordem de grandeza, não prova de ganho líquido)
`python tool/content/api/metricas/resumo.py`

| fase | antes (1 tarefa/agente) | depois (tarefas agrupadas) |
|---|---|---|
| recuperação | 10.782 tokens/questão (6 agentes, 63 q) | 4.122 (1 agente, 43 q) |
| resolução cega | 2.975 (11 agentes, 360 q) | 2.365 e 2.912 (2 agentes, 80 q) |
| revisão pedagógica | 3.401 (11 agentes, 408 q) | 2.173 (1 agente, 60 q) |
| verificação de fontes | 6.248 (6 agentes WebFetch, 102 q) | 2.945 (1 agente + leis-mcp local, 40 q) |

Não foram feitas projeções para lotes maiores. Qualidade (taxa de aprovação, explicações) segue medida pelo pipeline: recuperação do rc0006 aprovou 297 de 408 (73%) na 1ª passagem; o 2º passe está em validação.

## 3. O que passou para código (zero tokens)
- Triagem da autoria: `tool/content/pipeline/autocheck.py` (tamanho, absolutos, posição, enchimento, categoria, duplicatas internas).
- Validação, dedupe, estado, relatórios, filas e checkpoints: `run.py`, orquestrador, `assinatura.py`. Correção de campos herdados: `corrigir_origem.py` (origem, data_referencia).
- Legislação: `tool/content/legis/cache.py` consulta o leis-mcp (venv isolado, v0.3.0, acervo ctresb/leis @ c9f21b4) e grava evidência versionada por norma/artigo (texto, hash, vigência registrada, link oficial). 37 referências conferidas em 15 s na primeira consulta; as seguintes saem do cache. Nível de evidência: `espelho_versionado` (conversão automática do Planalto). Não é a fonte original, "sem revogação registrada" não confirma vigência, e a correspondência com a questão continua exigindo leitura. Revisão humana especializada segue obrigatória.
- Geração determinística: `tool/content/geradores/gerador.py` (7 famílias: juros compostos, desconto comercial, média ponderada, desvio padrão, velocidade média, molaridade, laço de repetição). O código calcula a resposta, monta distratores com erros típicos, grava `verificacao` e equilibra o gabarito. Piloto lote-0007: 28 geradas, 24 únicas após dedupe (o dedupe barrou 4 variações de narrativa repetida, o que limita famílias com um só enunciado). Cada família precisa de vários enunciados para escalar; revisão pedagógica incide sobre a família + amostra. Resolução cega por IA é dispensável (resposta calculada); dedupe, qc e revisão continuam.
- Importação de fontes externas: `tool/content/importadores/` com registro de licenças e portão (`importar.py` recusa qualquer fonte sem `uso_comercial_autorizado=true` e `autorizacao_ref`).

## 4. Licenças: nada importado
Pesquisa em `docs/content/pesquisa/FONTES_QUESTOES_LICENCAS.md` (não é parecer jurídico). Nenhuma fonte tem uso comercial autorizado com lastro sobre o enunciado original. BancoDeQuestoes é CC BY-NC-SA (inutilizável). O INEP declara CC BY-ND 3.0 BR (sem derivações), o que conflita com reduzir 5 alternativas para 4. Itens oficiais ficam como referência de estilo; reuso só após autorização da titular/parecer jurídico.

## 5. MCPs (`docs/content/pesquisa/MCPS_ENEM_LEGISLACAO.md`, `tool/content/mcp/README.md`)
Instalados em venv isolado, versões fixas: `leis-mcp==0.3.0` (4 ferramentas) e `enem-mcp==1.0.0` (12 ferramentas; só referência). Código lido: sem eval/exec/telemetria; rede limitada a hosts documentados. NÃO registrados no `.mcp.json` (cada ferramenta carregada em todo agente aumentaria o custo fixo); uso por CLI/script. Rejeitados: brlaw_mcp_server (evasão de bot), passoai.app (serviço de terceiro), br-eli-mcp (sem demanda).

## 6. Compatibilidade futura com provas oficiais (5 alternativas)
O schema atual exige 4 alternativas e `gabarito` 0–3. Para itens oficiais (ENEM/vestibulares) seria preciso, **sem implementar agora**: `alternativas` de 4 ou 5 (`n_alternativas`), `gabarito` 0–4, `gabarito_oficial` + `anulada`, `banca`, `prova`, `ano`, `numero`, `imagens[]`, `proveniencia`, `licenca`, `versao`, e caminho de validação próprio (integridade, anulação, ambiguidade e explicação, dispensando a cega quando o gabarito oficial é confiável). O staging do importador já preserva esses campos.

## 7. Efeito colateral útil
A triagem de tarefas agrupadas olhava só a 1ª área e pulava as demais; corrigido em `itens_elegiveis` (reabriu a cega/revisão do grupo g1 do rc0006b). Pendências equivalentes nos lotes 0002 e 0005 estão registradas no checkpoint.
