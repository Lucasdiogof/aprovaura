# Resultado do grupo G3 (TI, Exatas, Naturezas): recuperação R0 (reabertas), R1, R3 e R4

Data: 2026-12-10. Brief: `tool/content/learning/recuperacao/BRIEF_AREA.md`. Base: `out/theory_seed_recuperado.json` (com o R5 aplicado). Nada foi gravado no banco nem nos seeds, nada foi commitado e o `build_recovered_seed.py` não foi rodado. **Nenhuma ficha foi aprovada; revisão por IA não equivale a revisão humana.**

## 1. Escopo

Nas áreas TI, Exatas e Naturezas, os lotes têm R1 = 3, R2 = 0, R3 = 2, R4 = 5 e R0 = 29. Das 29 do R0, só **1** foi reaberta pelo R5: `L1-teo-008`, que recebeu a `arquitetura_computadores-prod-T01`. As outras 28 continuam `revisada_ia` no seed final e ficam fora deste brief. Total tratado: **11 fichas**, todas com ação `recuperar`; não houve fusão nova.

## 2. Arquivos

- `tool/content/learning/recuperacao/R0/L1-teo-008.{json,md}`
- `tool/content/learning/recuperacao/R1/{L1-teo-002, L1-teo-004, L5-0005-computacao_nuvem-teoria-T02}.{json,md}`
- `tool/content/learning/recuperacao/R3/{L5-0005-arquitetura_computadores-prod-T02, -T03}.{json,md}`
- `tool/content/learning/recuperacao/R4/{L5-0005-ciencia_dados_ia-teoria-T03, L5-0005-governanca_ti-teoria-T01, -T02, -T03, L2-ti_basica-teo-03}.{json,md}`
- Propostas acrescentadas em `recuperacao/R0/_propostas.md`, `R1/_propostas.md` e `R4/_propostas.md`, na seção "G3".

## 3. Processo e validação

1. **Rodada 1 (autoria).** Reescrevi ou corrigi as fichas no padrão do plano (§3.3): ideia central, desenvolvimento, exemplo resolvido, erros comuns e "Em resumo". Fórmulas em LaTeX (§7). Referências conferidas por WebFetch e WebSearch nesta data.
2. **Contas.** Recalculei em Python todas as contas dos exemplos: tempo de CPU, Amdahl, pipeline, AMAT, divisão de endereço, vazão de barramento, tempo de disco, custo de polling, RAID e IEEE 754 (`-6,5 = C0D00000`).
3. **Rodada 2 (revisão independente).** Outra instância de agente, sem acesso ao meu raciocínio, recalculou as contas, conferiu o LaTeX (inclusive `\veebar` no parser do `flutter_math_fork 0.7.4`) e checou a LGPD, a IN 94, a Lei 14.133 e a IN 1/2019 na web. Não achou erro grave. Os 9 ajustes de severidade média ou baixa foram aplicados (lista na seção 6).
4. **`validate_rec.py`.** A checagem rodou sobre os 11 registros, com o R5 carregado por baixo: **0 erros e 0 avisos**. Nenhuma similaridade ≥ 0,3 com outra ficha. O `--selftest` passou. Rodar `validate_rec.py R1 R3 R4` sozinho mostra 25 erros, todos de alvos de fusão de outros grupos, porque as fundidas deles estão no R5; com o R5 junto, eles somem.

## 4. Números por ficha

Palavras contadas pelo `plain_words`. Referências no formato verificadas / parciais / não verificadas.

| lote | ficha | matéria | palavras antes → depois | refs antes | refs depois | estado | revisor humano |
|---|---|---|---:|---|---|---|---|
| R0 | `L1-teo-008` | arquitetura_computadores | 619 → 688 | 3 (1/2/0) | 1/2/0 | revisao_humana_pendente | TI |
| R1 | `L1-teo-002` | raciocinio_logico | 329 → 728 | 1, só banca | 1/1/0 | revisada_ia | Exatas |
| R1 | `L1-teo-004` | informatica | 316 → 729 | 1, genérica | 2/1/0 | revisada_ia | TI |
| R1 | `L5-0005-computacao_nuvem-teoria-T02` | computacao_nuvem | 216 → 746 | 1, sem URL | 1/1/0 | revisada_ia | TI |
| R3 | `L5-0005-arquitetura_computadores-prod-T02` | arquitetura_computadores | 66 → 731 | 1, só banca | 0/2/0 | revisada_ia | TI |
| R3 | `L5-0005-arquitetura_computadores-prod-T03` | arquitetura_computadores | 68 → 758 | 1, só banca | 0/3/0 | revisada_ia | TI |
| R4 | `L5-0005-ciencia_dados_ia-teoria-T03` | ciencia_dados_ia | 267 → 924 | 4, sem URL | 2/3/0 | revisao_humana_pendente | TI + jurídico (LGPD) |
| R4 | `L5-0005-governanca_ti-teoria-T01` | governanca_ti | 201 → 764 | 2, sem URL | 2/1/0 | revisao_humana_pendente | TI |
| R4 | `L5-0005-governanca_ti-teoria-T02` | governanca_ti | 255 → 807 | 2, sem URL | 0/2/1 | revisao_humana_pendente | TI |
| R4 | `L5-0005-governanca_ti-teoria-T03` | governanca_ti | 218 → 880 | 2, sem URL | 2/0/0 | revisao_humana_pendente | **jurídico** (licitações) + TI |
| R4 | `L2-ti_basica-teo-03` | seguranca_informacao | 281 → 937 | 1 | 1/1/0 | revisao_humana_pendente | **jurídico** (LGPD) + TI |
| | **total** | | **2.836 → 8.692** | 19 | **13/17/1** | 5 revisada_ia; 6 revisao_humana_pendente | |

Totais por lote:

| lote | fichas | estado |
|---|---:|---|
| R0 | 1 | revisao_humana_pendente |
| R1 | 3 | revisada_ia |
| R3 | 2 | revisada_ia |
| R4 | 5 | revisao_humana_pendente |

Antes, 8 das 11 fichas não tinham nenhuma URL ou só tinham programa de banca. Agora todas têm referência primária ou didática identificável. A única não verificada é a ISO/IEC 20000-1, uma norma paga citada só pelo título.

## 5. Erros de conteúdo encontrados e corrigidos

1. **`governanca_ti-T03`.** Três erros, todos conferidos no gov.br e no Planalto:
   - A ficha chamava o documento inicial de "Documento de Oficialização da Demanda (DOD)". Na IN SGD/ME 94/2022 o nome é **Documento de Formalização da Demanda (DFD)**; DOD era o termo da IN 1/2019.
   - Falava em "vedação de indicar marca". Pela Lei 14.133, art. 41, I, a indicação é excepcional e exige justificativa, mas não é proibida.
   - Tratava o "Projeto Básico" como alternativa ao TR. Na Lei 14.133, art. 6º, XXV, o projeto básico é documento de obras e serviços de engenharia.
   - Também acrescentei: vigência desde 1º/2/2023 (art. 45), revogação da IN 1/2019 com regra de transição (arts. 44 e 45), vedações do art. 5º, VIII, IX e XIII, e a composição da equipe (art. 29).
2. **`L1-teo-002`** (parecer IA). O erro comum 5 dava precedência fixa de ∧ e ∨ sobre → e ↔. Foi reescrito: a negação vem primeiro e não há convenção universal entre ∧ e ∨ (Rosen, por exemplo, dá prioridade a ∧). A recomendação passou a ser usar parênteses.
3. **`L1-teo-004`** (parecer IA). Tirei a categoria `enem`. O phishing passou a ser descrito como engenharia social com identidade falsa (autenticidade) cujo alvo é a confidencialidade, alinhado à cobrança das bancas. A referência genérica foi trocada por NIST SP 800-12 Rev. 1, glossário do CSRC e Cartilha do CERT.br.
4. **`computacao_nuvem-T02`** (parecer IA "tópico não combina"). O nó é "serviço **e** implantação", então mantive tópico e nó e deixei o recorte explícito, com uma tabela que cruza os dois eixos. As definições foram conferidas no PDF do NIST SP 800-145. A `L1-teo-005`, do R0, simplifica a nuvem híbrida como "pública + privada"; registrei proposta para corrigi-la.
5. **`ciencia_dados_ia-T03`.** Cumpri a pendência do parecer citando a LGPD, arts. 20 e 13, §4º, além dos arts. 6º, 7º e 12. A frase genérica "normas em evolução devem ser conferidas" virou situação datada do PL 2338/2023 e do Regulamento (UE) 2024/1689.
6. **`governanca_ti-T01` e `-T02`.** Respondi aos `verificar_fonte`.
   - Fontes de 2026 mostram versões novas que a ficha não mencionava: **COBIT 7**, lançado pela ISACA em 19/11/2026 e lido no comunicado oficial, e **ITIL Versão 5**, lançado pela PeopleCert em 2026 e conhecido só por fontes secundárias.
   - As duas fichas ensinam COBIT 2019 e ITIL 4, que é o que os editais cobram, e avisam do lançamento novo.
   - Na T02, uma lista em linha corrida com marcadores quebrados foi refeita.
7. **`L2-ti_basica-teo-03`.** Apliquei a regra X1 do plano: a LGPD aparece também em `legislacao_especifica-T03`.
   - A ficha passou a cobrir papéis, segurança (arts. 46 a 50) e incidentes (art. 48, §§1º e 2º, e Resolução CD/ANPD nº 15/2024, com prazo de três dias úteis).
   - O título mudou para "LGPD aplicada à TI: papéis, segurança e incidentes". O `source_id` e o slug continuam os mesmos.
8. **R3 (arquitetura T02 e T03).** Eram esqueletos de 66 e 68 palavras e foram reescritos como unidades completas. As fórmulas em texto plano viraram LaTeX: tempo de CPU, Amdahl, ciclos de pipeline, AMAT e latência rotacional.
9. **`L1-teo-008`** (R0, rodada 2). As contas conferem e não há erro de conteúdo. Acrescentei a seção "Como cai na prova".

## 6. Ajustes da revisão independente (rodada 2)

Todos aplicados:

1. Phishing x confidencialidade: o item 5 dos erros comuns foi reescrito.
2. Pseudonimização, na ética de IA: passou a seguir a redação do art. 13, §4º, com a ressalva de que a leitura "segue sendo dado pessoal" vem da doutrina.
3. Situação do PL 2338/2023 e dos prazos europeus: datada.
4. COBIT 7: o texto diz que os objetivos foram "atualizados", e não "mantidos".
5. Removida a afirmação sobre a mudança da ISO/IEC 38500:2024, que não estava confirmada.
6. ITIL Versão 5 reduzido ao que tem fonte.
7. Na IN 94: gestor e equipe de fiscalização conforme o art. 29; vedação de especificação restritiva atribuída ao art. 13; pregão com art. 6º, XIII e XLI.
8. LGPD: os artigos de segurança foram uniformizados como arts. 46 a 50.

## 7. Pendências para o revisor humano

- **Jurídico.**
  - `governanca_ti-T03`: vigência e eventuais alterações da IN SGD/ME 94/2022 no DOU.
  - `L2-ti_basica-teo-03`: texto integral da Resolução CD/ANPD nº 15/2024, lida só por busca, e vigência da LGPD.
  - `ciencia_dados_ia-T03`: trechos da LGPD.
  - As três têm `expires_at` = 2027-12-10.
- **TI.**
  - Conferir os capítulos de Patterson e Hennessy e de Tanenbaum, que estão como parciais (obra e ISBN conferidos, capítulo não).
  - Conferir o ITIL 4 no livro oficial.
  - Ver se o COBIT 7 mudou a contagem de 40 objetivos em 5 domínios do COBIT 2019.
  - Conferir a edição vigente da ISO/IEC 20000-1.
- **Exatas.** Conferir no exemplar do Rosen (8. ed.) a tabela de precedência citada.

## 8. Riscos

- **O build descarta a rodada 2 do `L1-teo-008`.** O `build_recovered_seed.py` e o `validate_rec.py` juntam os lotes em ordem alfabética com `dict.update`, então `R5/L1-teo-008.json` sobrescreve `R0/L1-teo-008.json`. O orquestrador precisa decidir: remover a versão do R5 ou dar prioridade à etapa mais nova. O problema atinge todos os alvos do R5 reabertos em R0 e R4 por outros grupos (detalhes em `R0/_propostas.md`).
- **Versões novas de frameworks.** COBIT 7 (nov/2026), ITIL Versão 5 (2026) e o rascunho de atualização do NIST AI RMF (dez/2026) mudam rápido. As fichas ensinam as versões cobradas nos editais atuais e citam as novas com data, mas precisam ser reconferidas em 2027.
- **Mudanças na ANPD.** O texto compilado da LGPD registra a Lei 15.352/2026, que mudou nome e natureza da ANPD. As fichas deste grupo só dizem "autoridade nacional (ANPD)"; fichas de outros grupos podem estar defasadas.
- **Parser não executado.** Não rodei o parse real do LaTeX com o `flutter_math_fork` em teste Dart. Os comandos usados existem no parser, conferidos no código-fonte.
- **Estado `revisada_ia` nas 5 fichas não normativas de R1 e R3.** Elas passaram por autoria e por revisão independente de outro agente, mas isso não é revisão humana; o campo `revisao.pendencias` de cada uma registra isso.
- **Colunas `resultado_*`.** Não gravei nos CSVs dos lotes nem rodei o `painel.py`: os CSVs são compartilhados com os outros grupos, e o brief limita a escrita aos arquivos do grupo.
