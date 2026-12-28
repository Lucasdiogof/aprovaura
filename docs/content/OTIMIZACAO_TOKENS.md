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

## 8. Origem do custo fixo (medido em 27/11, fase 2)
Baseline com a instrução "responda OK, sem ferramentas" (tokens do subagente, `metricas/consumo_agentes.jsonl`):

| tipo de agente | tokens com contexto vazio |
|---|---|
| `general-purpose` (todas as ferramentas, MCPs e skills da sessão) | **78.038** |
| `claude-token-agent` (7 ferramentas: Read, Grep, Glob, WebFetch, WebSearch, Write, Edit) | **29.123** |

Diferença ≈ **49 mil tokens por agente** = definições de ferramentas/MCPs/skills (e lista de ferramentas adiadas) que `general-purpose` herda e um agente com `tools:` restrito não herda. O restante (~29 mil) é o prompt de sistema do harness + CLAUDE.md global (6,7 KB ≈ 1,9 mil tokens); o projeto não tem CLAUDE.md. Os ~90 mil medidos antes = 78 mil de base + ~10–13 mil de arquivos que a tarefa lia (arquivo do agente, protocolo, schema).
Peso local de documentos (aprox. 3,6 bytes/token): PROTOCOLO_ESPECIALISTA 2,6 mil · SCHEMA 1,8 mil · `curriculum.json` **25 mil (não carregar: usar `ctx.py`, ~2 mil/matéria)** · dossiês 9,5 mil · cada `esp-*.md` ~1 mil. As 85 definições somam ~81 mil tokens, mas só a do agente chamado é lida.
**Decisão:** tarefas só de leitura/escrita (cega, revisão, teoria) passam a usar agente de ferramentas restritas (hoje `claude-token-agent`, sem Bash/MCP) e contexto montado por código (`ctx.py` → `CTX.txt`; worklist unificada `ITENS.jsonl`) em vez de ler matriz/estado inteiros. Tarefas que exigem Bash (autoria com `autocheck`, cálculo em Python, `leis-mcp`) continuam em `general-purpose`.
Resultados reais com agente restrito + tarefas agrupadas: teoria 4 matérias/24 itens = 65,5 mil tokens; resolução cega 112 q = 84,5 mil (**754 tokens/q** vs 2.975); revisão pedagógica 117 q = 130,4 mil (**1.115 tokens/q** vs 3.401). Ressalva de qualidade: no grupo de 117 o revisor aprovou 114 (97%), taxa acima da média histórica — amostra independente de conferência é recomendada; a cega sem Python faz contas à mão (divergências aparecem no ingest).

## 9. Tamanho de grupo (medido; amostras diferentes, não é experimento controlado)
| tarefa | itens por agente | tokens/item | observação de qualidade |
|---|---|---|---|
| cega, 1 tarefa/agente (antes) | ~33 | 2.975 | — |
| cega, 2 tarefas/agente | 36–44 | 2.365–2.912 | — |
| cega, agente restrito | 112 | 754 | 186/186 concordaram no ingest |
| cega, agente restrito | 131 | 815 | 131/131 concordaram, todas "alta": sinal fraco (reparos preservam gabarito) |
| revisão, 1 tarefa/agente (antes) | ~37 | 3.401 | — |
| revisão, agente restrito | 117 | 1.115 | 97% aprovadas (suspeita de leniência) |
| revisão, agente restrito, prompt crítico + texto literal da lei | 131 | 1.261 | 85% aprovadas, 10 fontes verificadas com texto lido |
Não se testou 150 itens nem se mediu perda de qualidade por tamanho: a diferença de aprovação (97% → 85%) veio mais do prompt (checklist crítico + texto literal do dispositivo) que do tamanho. Recomendação provisória: 100–130 itens por agente de ferramentas restritas, com lista de verificação explícita e amostra independente de conferência; acima disso o ganho marginal é pequeno (o custo fixo já é ~29 mil). Contexto de uma sessão de 130 itens chegou a ~165 mil tokens: limite prático antes de 150–200.

## 10. Geradores determinísticos v2 (ver `GERADORES_FAMILIAS.md`)
26 famílias (7 + 19), 2–3 formulações cada, custo marginal de tokens por questão = 0; custo de IA só na revisão por família (78 mil tokens) e na amostra (118 mil tokens/76 questões). Das 208 geradas: 106 promovidas a `publicavel` por família certificada + amostra aprovada; as demais aguardam correção/recertificação de 7 famílias.

## 11. Por que os 75 agentes `esp-*` não aparecem, e agente restrito com execução local
> Nota E6 (28/12/2026): os `esp-*` foram aposentados; vale o mesmo raciocínio para o `aura-conteudo` (8 ferramentas, Bash incluso). O texto abaixo é o registro da medição da época.
- Os `esp-*` (8 ferramentas, inclusive Bash) vivem em `aura/.claude/agents`. O Claude Code só carrega agentes de projeto se o diretório de **início da sessão** for `aura`; esta sessão começou na pasta pai (`AndroidStudioProjects`), por isso só aparecem os tipos globais (`claude-token-agent` etc.). Não se alterou configuração global nem se reiniciou a sessão.
- Efeito prático: o especialista é emulado por **protocolo + contexto por matéria** no prompt (arquivos `orq/tmp/REGRAS_*.md` e worklists), sobre o `claude-token-agent` (7 ferramentas, ~29 mil tokens fixos contra ~78 mil do general-purpose).
- Agente restrito + uma ferramenta de execução local: o conjunto de ferramentas de um tipo de agente é fixo na sua definição (frontmatter); não há parâmetro de chamada que adicione só o Bash a outro tipo. A opção suportada é criar/ajustar um agente de projeto com `tools: Read, Grep, Glob, Write, Edit, Bash` (os `esp-*` já fazem isso). **Não medido**: exigiria iniciar a sessão em `aura`; o custo esperado é o do restrito mais a definição do Bash (pequena). Fica como teste da próxima sessão iniciada em `aura`. Enquanto isso, a execução local (autocheck, dedupe, validações) roda **no orquestrador**, sem custo de agente.

## 12. Certificação por família: hash abrangente e auditoria
O hash da certificação cobre a função da família, seu registro (matéria/tópico/categorias), `montar`, `gerar` e os formatadores (BR/N/RS). Qualquer mudança nesses invalida a certificação (`certificar.py auditar` retira as promovidas; `migrar` só reescreve o hash de famílias cujo código da função não mudou). Tags das 106 promovidas migradas ao esquema novo; auditoria: nenhuma questão a retirar.

## 13. Grupos adaptativos (diretriz)
Tamanho por tarefa, não fixo: ~60–100 itens para jurídicas/contábeis com texto literal de lei; até ~130 para questões curtas e de cálculo; menos de 60 quando há fontes extensas. 130 itens chegaram a ~165 mil tokens na sessão (perto do limite), portanto 130 não é teto-alvo. Não há experimento controlado: comparar tamanhos exige amostras equivalentes; a aprovação alta isolada não é evidência de qualidade (usar também prompt crítico, texto literal e amostragem por família).


## 14. Ciclo 28/11: geradores em escala (medido)
- Revisão independente por GRUPOS de 6–9 famílias × 6 amostras (≈50–85 mil tokens por agente restrito): 112 famílias certificáveis em ≈1,0 M tokens de agentes (consumo por tarefa em `api/metricas/consumo_agentes.jsonl`; tarefas sem medição constam como "desconhecido").
- Lote gerado por família certificada = 0 tokens de autoria; custo de IA = 1 revisão de amostra por família (1–2 itens do próprio lote) + correções de família. Lote-0008: 804 promovidas; lote-0009: 549 promovidas (o dedupe semântico rejeita quase-duplicatas; capacidade das famílias de baixa variação já esgotada).
- Contagem canônica agora separa `rejeitadas_por_duplicidade_semantica` (quase-duplicatas geradas; NÃO são questões únicas) das rejeitadas pedagógicas.
- Lição: capacidade por família é o gargalo, não o custo de revisão. Próximo ganho = ampliar faixas/abordagens das famílias com <30 variações (ver `GERADORES_FAMILIAS.md`), não gerar mais lotes das mesmas.
- Sessões futuras: iniciar no diretório `aura` para que os agentes `esp-*` carreguem (sessão atual não reiniciada).

## 15. Ciclo 29/11 (3 frentes) — consumo registrado e métricas
Tokens de subagentes (medidos pelos relatórios; contexto principal não medido): **≈1,65 M** em seis grupos de tarefas (ver `api/metricas/consumo_agentes.jsonl`). Reaproveitamento: validação local (`validar_reauditoria.py`, `fichas_corrigidas.py`, `validar_trilhas.py`) em vez de narrativa dos agentes; traduções feitas por **esqueleto** (88 segmentos → 175 itens EN/ES renderizados sem novos tokens; custo marginal por item adicional ≈ 0 enquanto o esqueleto estiver na memória). Revisão cega por família ≈ 0,8–1,0 k tokens por questão revisada; promoção de uma família certificada com amostra aprovada libera dezenas a centenas de questões. Tokens por questão única publicável deste ciclo: indeterminado até o fechamento do lote-0011 (publicáveis do ciclo: 300 do lote-0010 + as do lote-0011 quando promovidas). Falhas de infraestrutura (Docker) não geram retrabalho de tokens: itens ficam em `bloqueado_infra` e são retomados.
