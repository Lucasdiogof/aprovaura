# Resultado do lote R5 (estrutura: fusão, descarte, reclassificação, mapeamento)

Data: 2026-12-10. Executado pelo pipeline de `PIPELINE_RECUPERACAO.md` (etapa `ia_rodada_1`). Nada foi gravado no banco, nada foi publicado, nenhuma ficha foi marcada como aprovada; os seeds existentes (`theory_seed.json`, `theory_seed_final.json`, `theory_seed_publicavel.json`) não foram alterados.

Arquivos: `tool/content/learning/recuperacao/R5/` (63 JSON + 27 MD), `out/theory_seed_recuperado.json`, `out/rec_aposentadas.json`, colunas `resultado_*` em `expansao/lotes/R5.csv`, seção nova em `PAINEL.md`.

Validação: `validate_rec.py` 0 erros e 3 avisos (fichas cuja referência é só obra clássica não conferida nesta rodada: `L1-teo-007`, `didatica-T03`, `governanca_controle-T01`); `validate_rec.py --selftest` ok; `build_recovered_seed.py --check` idêntico (idempotente); `import_theory.py --input out/theory_seed_recuperado.json` 0 erros (224 fichas, 75 matérias).

## 1. Números

| | antes | depois |
|---|---:|---:|
| fichas no seed | 260 | **224** (−36) |
| fichas próprias das 39 do R5 | 39 | **3** (2 de redação mapeadas, 1 reclassificada como exemplo resolvido) |
| fundidas como seção em outra ficha | – | **33** |
| descartadas (duplicata; trecho útil levado ao alvo) | – | **3** |
| fichas sem `catalog_node_id` | 2 | **0** |
| alvos enriquecidos (receberam seções) | – | **24** (7 do R0, 17 do R4) |
| palavras nos 27 registros com conteúdo | 7.715 | **15.508** |
| fichas `ficha` com as 4 seções mínimas (ideia, exemplo, erros, resumo) entre as 26 recuperadas desse tipo | 0 | **26** |
| referências nos 27 registros | 58 (25 sem URL; 10 com meta-texto ou "conferir", em 8 registros; nenhuma com situação de verificação) | **62**: 30 verificadas, 16 parciais, 16 não verificadas (todas com nota; 0 com meta-texto) |
| `revisada_ia` publicáveis no seed final | 70 | 63 na base recuperada: os 7 alvos do R0 voltaram a `revisao_humana_pendente` |

Ação executada × planejada: 38 das 39 seguiram o plano. **1 mudou**: `L6-T-governanca_controle-compl-04` foi planejada como "Em resumo" da `governanca_controle-T01` (controle interno e externo), mas o texto é um resumo das **três linhas**, que já estão integralmente na `governanca_controle-T02`; fundi-lo criaria uma seção fora do tema. Foi **descartada** (duplicata), e a T01 ganhou um resumo próprio. Na mesma linha, `L6-T-gestao_pessoas-compl-04` (clima e cultura) não virou "Em resumo" de uma ficha sobre Maslow/Herzberg: virou a seção "Clima e cultura organizacional", porque o nó é "Comportamento organizacional e clima".

### Por matéria

| matéria | fichas antes | depois | fundidas | descartadas | reclass. | mapeadas | alvos enriquecidos |
|---|---:|---:|---:|---:|---:|---:|---:|
| adm_publica | 9 | 4 | 5 | 0 | 0 | 0 | 3 |
| arquitetura_computadores | 4 | 3 | 0 | 1 | 0 | 0 | 1 |
| artes | 9 | 7 | 2 | 0 | 0 | 0 | 2 |
| didatica | 9 | 3 | 6 | 0 | 0 | 0 | 3 |
| dir_consumidor | 9 | 4 | 5 | 0 | 0 | 0 | 3 |
| educacao_financeira | 10 | 9 | 1 | 0 | 0 | 0 | 1 |
| educacao_fisica | 9 | 8 | 1 | 0 | 0 | 0 | 1 |
| gestao_pessoas | 9 | 5 | 4 | 0 | 0 | 0 | 3 |
| gestao_projetos | 10 | 4 | 5 | 1 | 0 | 0 | 3 |
| governanca_controle | 10 | 6 | 3 | 1 | 0 | 0 | 3 |
| literatura | 9 | 8 | 1 | 0 | 0 | 0 | 1 |
| redacao | 3 | 3 | 0 | 0 | 0 | 2 | 0 |
| sistemas_operacionais | 4 | 4 | 0 | 0 | 1 | 0 | 0 |
| **total (13 matérias)** | **104** | **68** | **33** | **3** | **1** | **2** | **24** |

Nenhuma matéria perdeu cobertura de nó: toda ficha aposentada está num nó que continua com ficha (o alvo).

## 2. Erros de conteúdo e de forma encontrados nas fichas existentes

Corrigidos nas versões recuperadas (as originais ficam intactas no seed antigo):

1. **Meta-texto visível ao aluno nas referências**: "REVISÃO HUMANA NECESSÁRIA" (`artes-T02`, `educacao_fisica-T01`), "não verificado nesta autoria" (`didatica-T02`, `didatica-T03`), "conferir antes de aprovar" / "conferir texto" (`adm_publica-T01`, `didatica-T02`, `didatica-T03`), "conferir a cartilha do participante do ano" (`redacao-prod-T01/T02`). O `import_theory.py` não pega esses casos porque só olha o corpo e o título.
2. **Lei Anticorrupção (`governanca_controle-T03`)**: a ficha não citava artigo algum e dizia que o regulamento era "a identificar". Conferido no Planalto: arts. 1º a 3º, 5º, 6º (multa de 0,1% a 20% do faturamento bruto), 7º, VIII, 16 e 19; o regulamento vigente é o **Decreto 11.129/2022**, que **revogou o Decreto 8.420/2015** (programa de integridade nos arts. 56 e 57). Os efeitos da leniência foram reescritos conforme o art. 16, §2º (isenção da publicação extraordinária e da proibição de incentivos, redução da multa em até 2/3).
3. **Linhas de defesa (`governanca_controle-T02` + `L2-gestao_lic-teo-02`)**: as duas fichas usavam "três linhas" com composições diferentes sem avisar. No modelo do IIA a auditoria externa fica **fora** das linhas; no art. 169 da Lei 14.133/2021 (conferido) o **tribunal de contas é terceira linha**. A versão recuperada explicita o contraste, que é pegadinha de prova. O IIA renomeou o modelo em 2020 ("Three Lines Model").
4. **Exemplo de consumidor retido (`L6-T-dir_consumidor-compl-01`)**: aplicado o ajuste jurídico da retenção (teoria finalista como regra no STJ, finalismo mitigado com vulnerabilidade demonstrada para a pessoa jurídica). O "em geral" sem base foi trocado por um exemplo que mostra quando a resposta depende do caso.
5. **Fato x vício (`dir_consumidor-T02`)**: a ficha não dizia que, no fato do produto, o comerciante só responde nas hipóteses do art. 13, enquanto no vício (art. 18) a responsabilidade é solidária; nem tratava dos arts. 14, §4º (profissional liberal, culpa), 17 (vítima equiparada) e das excludentes. Acrescentados, todos conferidos no texto compilado do CDC.
6. **Devolução em dobro (`dir_consumidor-T03`)**: o `verificar_fonte` pedia a jurisprudência atual. Incluída a tese do EAREsp 676.608/RS (Corte Especial, 2020: independe de má-fé; basta contrariar a boa-fé objetiva) como `parcial` (fonte secundária; a modulação de efeitos é controversa nas fontes).
7. **Fórmulas em texto plano**: `M = C·(1 + i)^n` (`educacao_financeira-T02`), `CPI = EV / AC`, `EAC = BAC / CPI`, `(O + 4M + P) / 6` (`gestao_projetos-T02`, `L2-gestao_lic-teo-03`) e superscritos Unicode (`2ⁿ⁻¹`, `1101₂`) em `L1-teo-008` viraram LaTeX.
8. **`L1-teo-006`**: o título de seção prometia "taxa nominal x taxa efetiva" e não explicava (parecer IA "ajustar"). Na fusão a seção foi substituída por CET + CDC art. 52 (informação prévia obrigatória no crédito, que respondia ao `verificar_fonte` da T02); os cálculos 1,157625 e 1,796 foram reconferidos.
9. **`L1-teo-007`**: nível "avançado" para conteúdo intermediário, título com "memória" sem tratar de memória e SJF "ótimo" sem a condição de chegadas simultâneas: corrigidos; acrescentado o Round Robin (quantum 2) com tempos de espera e de retorno, que o título prometia e o texto não calculava.
10. **Redação**: as duas fichas eram esqueletos (89 e 84 palavras) sem nó. Reescritas a partir da **cartilha do participante de 2026** (PDF do Inep lido): nomes oficiais das cinco competências, seis níveis por competência, situações de nota zero e os elementos da proposta (agente, ação, meio, finalidade, detalhamento).
11. **Referências só de banca** (página inicial do Cebraspe) em `gestao_projetos-T03`, `L2-gestao_lic-teo-03`, `L1-teo-007` e `arquitetura_computadores-prod-T01`: trocadas pelo Guia do Scrum 2020 e pelo Manifesto Ágil (conferidos), manuais de SO e IEEE 754-2019.
12. **Leis sem URL** (`adm_publica-T02/T03`): Leis 9.637/1998, 9.790/1999, 12.527/2011, 13.460/2017 e 14.129/2021 ganharam URL do Planalto, conferida.

Encontrados e **não** corrigidos (fora do escopo ou sem fonte conferida):

- Datas do Modernismo (exposição de Anita 1917, manifestos 1924 e 1928, *Abaporu* 1928) continuam sem fonte primária; as datas da Semana (13, 15 e 17/02/1922) foram confirmadas só por fontes institucionais secundárias.
- `governanca_controle-T01` e partes de `adm_publica-T01/T02` citam a CF compilada sem reconferir os incisos nesta rodada (registrado `nao_verificada`).
- Obras clássicas (Vigotski, Freire, Anderson e Krathwohl, Silberschatz, Tanenbaum) seguem sem edição/ISBN conferidos; ISBNs de Libâneo e Gombrich divergem entre catálogos (registrado `parcial`).
- `theory_seed_final.json` ainda contém as versões antigas dos 7 alvos do R0; quem importar dele (o `apply_to_db.py` lê esse arquivo por padrão) grava a versão sem as fusões.

## 3. Lista por ficha (as 39 do R5)

| # | ficha | matéria | tipo | ação executada | alvo / nó | seção | resultado |
|---|---|---|---|---|---|---|---|
| 1 | `L6-T-adm_publica-compl-01` | adm_publica | exemplo_resolvido | fundir | `L6-0006-adm_publica-teoria-T01` | Exemplo resolvido | aposentada; 2 situações ampliadas para 3 com o raciocínio |
| 2 | `L6-T-adm_publica-compl-02` | adm_publica | exemplo_resolvido | fundir | `L6-0006-adm_publica-teoria-T03` | Exemplo resolvido | aposentada; 2 situações + 1 nova (transparência passiva); erros 1-2 em 'Erros comuns' |
| 3 | `L6-T-adm_publica-compl-03` | adm_publica | resumo | fundir | `L6-0006-adm_publica-teoria-T02` | Em resumo | aposentada; Nova Gestão Pública, publicização, dica de prova |
| 4 | `L6-T-adm_publica-compl-05` | adm_publica | erros_comuns | fundir | `L6-0006-adm_publica-teoria-T01` | Erros comuns | aposentada; erros 1-5 (fundidos aos 3 da mãe, sem repetição) |
| 5 | `L6-T-adm_publica-compl-06` | adm_publica | erros_comuns | fundir | `L6-0006-adm_publica-teoria-T02` | Erros comuns | aposentada; erros 1-5 |
| 6 | `L5-0005-arquitetura_computadores-prod-T01` | arquitetura_computadores | ficha | descartar | `L1-teo-008` | IEEE 754 (seção nova) | aposentada; IEEE 754 simples (1/8/23, viés 127) e regra de overflow por sinal |
| 7 | `L6-T-artes-compl-03` | artes | resumo | fundir | `L6-0006-artes-teoria-T02` | Em resumo | aposentada; mecenato, religiosidade mantida, erros comuns (2) |
| 8 | `L6-T-artes-compl-06` | artes | erros_comuns | fundir | `L6-0006-artes-teoria-T01` | Erros comuns | aposentada; erros 1-4 e estratégia (no exemplo) |
| 9 | `L6-T-didatica-compl-01` | didatica | exemplo_resolvido | fundir | `L6-0006-didatica-teoria-T01` | Exemplo resolvido | aposentada; 2 situações de alinhamento objetivo-avaliação, com raciocínio |
| 10 | `L6-T-didatica-compl-02` | didatica | exemplo_resolvido | fundir | `L6-0006-didatica-teoria-T02` | Exemplo resolvido | aposentada; 2 exemplos (proporção; conceito novo) |
| 11 | `L6-T-didatica-compl-03` | didatica | resumo | fundir | `L6-0006-didatica-teoria-T01` | Em resumo | aposentada; instrumentos de avaliação, critérios conhecidos, pergunta-chave |
| 12 | `L6-T-didatica-compl-04` | didatica | resumo | fundir | `L6-0006-didatica-teoria-T03` | Em resumo | aposentada; Piaget e educação bancária (Freire) |
| 13 | `L6-T-didatica-compl-05` | didatica | erros_comuns | fundir | `L6-0006-didatica-teoria-T02` | Erros comuns | aposentada; erros 1, 2 e 4 |
| 14 | `L6-T-didatica-compl-06` | didatica | erros_comuns | fundir | `L6-0006-didatica-teoria-T03` | Erros comuns | aposentada; erros 1-3 |
| 15 | `L6-T-dir_consumidor-compl-01` | dir_consumidor | exemplo_resolvido | fundir | `L6-0006-dir_consumidor-teoria-T01` | Exemplo resolvido | aposentada; 2 exemplos + 1 novo (finalismo mitigado); erros 1-2 |
| 16 | `L6-T-dir_consumidor-compl-02` | dir_consumidor | exemplo_resolvido | fundir | `L6-0006-dir_consumidor-teoria-T02` | Exemplo resolvido | aposentada; geladeira (vício) e liquidificador (fato), + vítima equiparada |
| 17 | `L6-T-dir_consumidor-compl-04` | dir_consumidor | resumo | fundir | `L6-0006-dir_consumidor-teoria-T03` | Em resumo | aposentada; conhecimento prévio (art. 46), interpretação favorável (art. 47), nulidade parcial (art. 51 §2º) |
| 18 | `L6-T-dir_consumidor-compl-05` | dir_consumidor | erros_comuns | fundir | `L6-0006-dir_consumidor-teoria-T01` | Erros comuns | aposentada; erros 1-5 |
| 19 | `L6-T-dir_consumidor-compl-06` | dir_consumidor | erros_comuns | fundir | `L6-0006-dir_consumidor-teoria-T02` | Erros comuns | aposentada; erros 1-5 com artigos (13, 12 §3º, 14 §§3º-4º, 17) |
| 20 | `L1-teo-006` | educacao_financeira | ficha | fundir | `L6-0006-educacao_financeira-teoria-T02` | Exemplos resolvidos / Erros comuns | aposentada; cálculos 1,05^3 e 1,05^12, comparação de ofertas, boas práticas e erros comuns |
| 21 | `L6-T-educacao_fisica-compl-03` | educacao_fisica | resumo | fundir | `L6-0006-educacao_fisica-teoria-T01` | Em resumo | aposentada; subdivisões de força e velocidade; dica de prova |
| 22 | `L6-T-gestao_pessoas-compl-01` | gestao_pessoas | exemplo_resolvido | fundir | `L6-0006-gestao_pessoas-teoria-T01` | Exemplo resolvido | aposentada; halo e recência + tendência central e similaridade |
| 23 | `L6-T-gestao_pessoas-compl-03` | gestao_pessoas | resumo | fundir | `L6-0006-gestao_pessoas-teoria-T02` | Em resumo | aposentada; dica de prova (lacuna atual x futuro) |
| 24 | `L6-T-gestao_pessoas-compl-04` | gestao_pessoas | resumo | fundir | `L6-0006-gestao_pessoas-teoria-T03` | Clima e cultura organizacional | aposentada; cultura x clima, fatores e efeitos; teorias de processo |
| 25 | `L6-T-gestao_pessoas-compl-06` | gestao_pessoas | erros_comuns | fundir | `L6-0006-gestao_pessoas-teoria-T01` | Erros comuns | aposentada; erros 1-5 |
| 26 | `L2-gestao_lic-teo-03` | gestao_projetos | ficha | descartar | `L6-0006-gestao_projetos-teoria-T02` | Exemplos resolvidos | aposentada; exemplo A-E (17 dias, folga 3), fórmula PERT |
| 27 | `L6-T-gestao_projetos-compl-01` | gestao_projetos | exemplo_resolvido | fundir | `L6-0006-gestao_projetos-teoria-T02` | Exemplos resolvidos | aposentada; exemplo 2 (projeto adiantado e barato) |
| 28 | `L6-T-gestao_projetos-compl-02` | gestao_projetos | exemplo_resolvido | fundir | `L6-0006-gestao_projetos-teoria-T02` | Exemplos resolvidos | aposentada; erros 1-2 |
| 29 | `L6-T-gestao_projetos-compl-03` | gestao_projetos | resumo | fundir | `L6-0006-gestao_projetos-teoria-T03` | Em resumo | aposentada; dica de prova; itens do Scrum no resumo |
| 30 | `L6-T-gestao_projetos-compl-05` | gestao_projetos | erros_comuns | fundir | `L6-0006-gestao_projetos-teoria-T01` | Erros comuns | aposentada; programa/portfólio, ciclo de vida do produto, partes interessadas além de cliente e equipe |
| 31 | `L6-T-gestao_projetos-compl-06` | gestao_projetos | erros_comuns | fundir | `L6-0006-gestao_projetos-teoria-T02` | Erros comuns | aposentada; erros 1-5 |
| 32 | `L2-gestao_lic-teo-02` | governanca_controle | ficha | fundir | `L6-0006-governanca_controle-teoria-T02` | Linhas de defesa nas contratações públicas | aposentada; art. 169 da Lei 14.133/2021, tabela de respostas a riscos, exemplo 'evitar' |
| 33 | `L6-T-governanca_controle-compl-01` | governanca_controle | exemplo_resolvido | fundir | `L6-0006-governanca_controle-teoria-T02` | Exemplo resolvido | aposentada; 2 exemplos (evitar, aceitar) |
| 34 | `L6-T-governanca_controle-compl-04` | governanca_controle | resumo | descartar | `L6-0006-governanca_controle-teoria-T01` | (nenhuma) | aposentada; nada (conteúdo já presente na governanca_controle-T02) |
| 35 | `L6-T-governanca_controle-compl-05` | governanca_controle | erros_comuns | fundir | `L6-0006-governanca_controle-teoria-T03` | Erros comuns | aposentada; erros 1-5 e eixos prevenção/detecção/resposta/monitoramento |
| 36 | `L6-T-literatura-compl-06` | literatura | erros_comuns | fundir | `L6-0006-literatura-teoria-T02` | Erros comuns | aposentada; erros 2-4 e estratégia |
| 37 | `L5-0005-redacao-prod-T01` | redacao | ficha | mapear | nó Redação > Competências do ENEM (`645dfc70`) | - | ficha, 697 palavras, revisao_humana_pendente |
| 38 | `L5-0005-redacao-prod-T02` | redacao | ficha | mapear | nó Redação > Proposta de intervenção (`bf8d06ff`) | - | ficha, 523 palavras, revisao_humana_pendente |
| 39 | `L1-teo-007` | sistemas_operacionais | ficha | reclassificar | `L5-0005-sistemas_operacionais-teoria-T02` | - | exemplo_resolvido, 508 palavras, revisao_humana_pendente |

## 4. Alvos que receberam conteúdo (voltam para revisão)

Todos em `revisao_humana_pendente`, `requires_human_review = true`, com pendência de IA rodada 2 no lote do alvo e revisão humana do conteúdo fundido. Mudanças detalhadas em `procedencia.mudancas` de cada JSON.

| alvo | lote do alvo | base | palavras antes → depois | fundidas | refs (verif./parcial/não verif.) | pendências |
|---|---|---|---|---|---|---|
| `L1-teo-008` | R0 | seed final | 354 → 619 | 1 | 1/2/0 | - |
| `L6-0006-adm_publica-teoria-T01` | R4 | seed | 275 → 592 | 2 | 0/1/1 | - |
| `L6-0006-adm_publica-teoria-T02` | R4 | seed | 293 → 577 | 2 | 2/1/1 | - |
| `L6-0006-adm_publica-teoria-T03` | R4 | seed | 224 → 472 | 1 | 3/0/2 | - |
| `L6-0006-artes-teoria-T01` | R4 | seed | 270 → 482 | 1 | 0/2/1 | datas 1917, 1924 e 1928 sem fonte primária conferida |
| `L6-0006-artes-teoria-T02` | R4 | seed | 214 → 412 | 1 | 0/1/1 | - |
| `L6-0006-didatica-teoria-T01` | R4 | seed | 460 → 660 | 2 | 1/1/1 | - |
| `L6-0006-didatica-teoria-T02` | R4 | seed | 382 → 514 | 2 | 0/1/1 | - |
| `L6-0006-didatica-teoria-T03` | R4 | seed | 380 → 609 | 2 | 0/0/3 | - |
| `L6-0006-dir_consumidor-teoria-T01` | R4 | seed | 289 → 655 | 2 | 1/1/1 | revisão jurídica humana (conteúdo normativo); conferir ementa oficial do REsp 476.428/SC |
| `L6-0006-dir_consumidor-teoria-T02` | R4 | seed | 278 → 678 | 2 | 1/0/0 | revisão jurídica humana (conteúdo normativo) |
| `L6-0006-dir_consumidor-teoria-T03` | R4 | seed | 292 → 747 | 1 | 1/1/0 | revisão jurídica humana (conteúdo normativo); conferir ementa oficial e modulação do EAREsp 676.608 (Tema 929) |
| `L6-0006-educacao_financeira-teoria-T02` | R4 | seed | 259 → 434 | 1 | 2/0/0 | - |
| `L6-0006-educacao_fisica-teoria-T01` | R4 | seed | 257 → 438 | 1 | 0/1/1 | princípios do treinamento (da compl-03) não incorporados: outro tópico |
| `L6-0006-gestao_pessoas-teoria-T01` | R0 | seed final | 225 → 502 | 2 | 0/1/0 | - |
| `L6-0006-gestao_pessoas-teoria-T02` | R0 | seed final | 200 → 449 | 1 | 1/1/0 | - |
| `L6-0006-gestao_pessoas-teoria-T03` | R0 | seed final | 222 → 535 | 1 | 2/1/0 | clima/cultura sem referência específica (Chiavenato citado como obra geral) |
| `L6-0006-gestao_projetos-teoria-T01` | R0 | seed final | 382 → 737 | 1 | 2/0/0 | - |
| `L6-0006-gestao_projetos-teoria-T02` | R0 | seed final | 475 → 653 | 4 | 2/0/0 | - |
| `L6-0006-gestao_projetos-teoria-T03` | R4 | seed | 394 → 626 | 1 | 2/0/0 | - |
| `L6-0006-governanca_controle-teoria-T01` | R4 | seed | 264 → 518 | 1 | 0/0/1 | revisão jurídica humana (conteúdo normativo); CF arts. 70, 71 e 74 não reabertos nesta rodada |
| `L6-0006-governanca_controle-teoria-T02` | R4 | seed | 255 → 709 | 2 | 4/0/0 | revisão jurídica humana (conteúdo normativo) |
| `L6-0006-governanca_controle-teoria-T03` | R4 | seed | 248 → 678 | 1 | 3/0/0 | revisão jurídica humana (conteúdo normativo) |
| `L6-0006-literatura-teoria-T02` | R0 | seed final | 296 → 484 | 1 | 0/1/0 | - |

## 5. Riscos

- **Dupla revisão evitada só se a ordem for respeitada**: os 24 alvos têm conteúdo novo e não passaram pela IA rodada 2. Os 7 do R0 deixaram de ser "publicáveis sem revisão humana" na base recuperada; o R0 e o R4 devem usar `theory_seed_recuperado.json` (ou os arquivos de `recuperacao/R5/`) como entrada, não as versões antigas.
- **Seed final defasado**: `theory_seed_final.json`/`theory_seed_publicavel.json` não foram tocados (regra deste lote) e mantêm as versões antigas dos 7 alvos do R0; `theory_seed_publicavel.json` (77) ainda lista 2 fichas agora aposentadas (`L2-gestao_lic-teo-03` e `L6-T-dir_consumidor-compl-01`, ambas retidas, fora do seed final). Antes de qualquer importação, regenerar o seed final a partir do recuperado.
- **Trilhas**: 26 das 39 fichas do R5 aparecem em etapas de trilha. `out/rec_aposentadas.json` dá o redirecionamento (aposentada → alvo); `trails/build.py` ainda não o lê.
- **`plano_dados.py --lotes`** regrava `lotes/R5.csv` e apaga as colunas `resultado_*`.
- **Conteúdo jurídico** (6 alvos: dir. consumidor T01-T03, governança T01-T03) depende de revisão jurídica humana; jurisprudência citada só com fonte secundária (REsp 476.428/SC, EAREsp 676.608/RS) está marcada `parcial`.
- **Redação**: as regras são da cartilha de 2026; a cada edição do ENEM a ficha precisa ser reconferida (não há `expires_at` porque não é norma legal; está nas pendências).
- **Sem checagem automática de cópia contra fontes externas**: o validador mede só similaridade interna. Os textos foram escritos por paráfrase; exemplos são autorais (o da proposta de intervenção vem do próprio esqueleto anterior, não da cartilha).

## 6. O que sobra para os próximos lotes

- **R0 (7 alvos) e R4 (17 alvos)**: IA rodada 2 sobre a versão recuperada (não sobre a antiga), depois revisão humana. Pendências por alvo na tabela da seção 4 e no campo `revisao.pendencias` de cada JSON.
- **R3**: a ficha do nó "Princípios do treinamento" deve absorver o trecho de `L6-T-educacao_fisica-compl-03` que não entrou (sobrecarga, especificidade, individualidade biológica, reversibilidade, continuidade).
- **Referências**: reconferir os incisos da CF (arts. 37, 70, 71, 74) no texto compilado; edições/ISBN das obras clássicas; fonte primária das datas do Modernismo; ementa oficial dos dois julgados do STJ.
- **Integração**: atualizar `trails/build.py` para ler `rec_aposentadas.json` e regenerar o seed final a partir do recuperado quando o R0 for revisado (fora do escopo deste agente: `apply_to_db.py`/`import_theory.py` estão com outro agente).
