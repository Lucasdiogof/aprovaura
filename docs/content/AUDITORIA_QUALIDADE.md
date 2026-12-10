# Auditoria, regularização e qualidade do conteúdo — Frente 5 (10/12/2026)

Toda a verificação desta frente foi feita por **scripts determinísticos e agentes de IA** (consulta a PDFs oficiais, legislação e fontes públicas). **Não houve revisão humana.** Onde o parecer depende de interpretação pedagógica, jurídica ou de licença, isso está dito e fica para decisão do responsável.

## Indicadores

| Indicador | Antes | Depois | Pendentes |
|---|---:|---:|---:|
| Questões brutas | 16.436 | 16.652 | — |
| Questões serváveis | 16.343 | 16.577 | — |
| Ocultas | 93 | 75 | 75 (69 aposentadas por duplicidade; 6 irrecuperáveis) |
| Staging pendente | 266 | 10 | 10 (5 revisão especializada, 3 fonte, 2 gabarito) |
| Traduções obrigatórias pendentes | 100 | 0 | 0 |
| Tópicos estudáveis vazios | 22 | 22 | 22, todos mapas de Geografia (não são lacuna de questões) |
| Duplicatas exatas confirmadas | 2 | 0 | 0 |
| Questões com problema estrutural comprovado | 1 | 0 | 0 |
| Matérias com menos de 100 serváveis | 0 | 0 | 0 (82/82 ≥ 100; menor: 100) |

Brutas = 16.436 + 216 promovidas do staging. Serváveis = 16.343 + 216 + 20 reativadas − 2 duplicatas aposentadas. Gabaritos servíveis: A 24,4%, B 25,1%, C 25,0%, D 23,7%, E 1,8%; nenhuma matéria passa de 40% em uma posição.

## 1. Traduções (item 2)
- As 42 questões antigas sem tradução e as 58 `nao_traduzir` foram reavaliadas: **68 traduzidas** (EN e ES; 2 de química DOE/NSB só em ES porque o enunciado já é inglês) e **32 mantidas `nao_traduzir`**, cada uma com motivo específico (objeto da pergunta é a própria língua portuguesa: coesão, regência, colocação pronominal, grafia, pronomes de tratamento etc.). Reverteram-se 28 decisões antigas para traduzir (conteúdo normativo ou de fundamento que não depende do português).
- As 216 questões novas desta frente também foram traduzidas (95+97 traduzir, 26 `nao_traduzir` justificadas). Estado final: das 16.577 serváveis, 58 não têm EN+ES (56 `nao_traduzir` justificadas + 2 só ES). Nenhuma tradução obrigatória pendente.
- Leis, instituições e siglas brasileiras ficam em português com glosa curta (glossário). Recomenda-se revisão humana nas 7 questões de Redação revertidas, nas 21 de Redação Oficial e nos textos literários longos.

## 2. Ocultas (item 3)
Das 93: 67 eram duplicatas/quase duplicatas aposentadas em rodadas anteriores (mantidas) e 26 em quarentena/revisão, todas reavaliadas com fonte primária:
- **16 reativadas como estavam:** Plano Diretor da Reforma do Estado; Lei 14.133 art. 75 VIII; ADPF 347 (Inf. STF 1111); cloture (regra XXII do Senado, 3/5); Youngstown, Duncan v. Louisiana, NYT v. Sullivan, Tinker, Engel v. Vitale, Gideon, Adarand e Printz (textos no Cornell/LII); CTN art. 150; Pix (Reg. BCB, art. 3º XI); CET; **PNE 2026–2036: a Lei 15.388/2026 existe e a Meta 19.a do Anexo I diz 7,5% do PIB até o 7º ano e 10% ao final do decênio — gabarito C correto; a "divergência" da resolução cega era erro do revisor**.
- **4 corrigidas e reativadas:** NSB 2020 q8 e 2019 q20 (gabarito conferido na chave oficial; faltava explicação) e 2 de Matemática (explicação reforçada).
- **6 retiradas (continuam ocultas):** perguntas de Espanhol "No mesmo texto…" cujo texto de apoio não existe. Só voltam se o texto original for encontrado.
- Nenhuma questão foi apagada. Os 9 itens de Política Comparada e o item de Gestão Escolar (PNE) foram resolvidos como acima.
- Limites: STF e senate.gov devolveram 403 (usados Informativo, Senate Manual e Congressional Record); casos dos EUA lidos nos trechos do Cornell/LII, não nos acórdãos completos; vigência de CET/Pix confirmada no texto original, não em texto consolidado.

## 3. Staging (itens 4, 5, 6)
266 registros, nenhum apagado; o desfecho está em `content_question_staging.reject_reason` (prefixo `frente5`) e em `validation_state`.

| Resultado | Qtde |
|---|---:|
| Aprovada e publicada | 165 |
| Reclassificada e publicada | 51 |
| Duplicada (já existe idêntica em `questions`) | 18 |
| Rejeitada (gabarito discutível, alternativas ambíguas, fora da matriz de folhas) | 14 |
| Fora da matriz (normas municipais/estaduais não verificáveis) | 8 |
| Aguardando revisão especializada | 5 |
| Aguardando fonte | 3 |
| Aguardando gabarito | 2 |

- Duplicatas, rejeitadas e fora da matriz ficam `rejeitada` com o motivo; as demais seguem `revisao_especializada_pendente`.
- **FANS 2025 (item 5):** instituição = Faculdade de Nova Serrana/Fundação Educacional Fausto Pinto da Fonseca; certame = Certificação Ocupacional de Diretor e Vice-Diretor, Edital SEMEC 01/2025, Nova Serrana-MG, caderno único de 60 questões. Caderno, Gabarito Definitivo e decisão de recursos (05/05/2025, cancelou Q20, Q54 e Q60) baixados do site da FANS; os 22 gabaritos do staging coincidem. **12 publicadas**; Q23 e Q24 rejeitadas (item falho; PNE 2014–2024 superado); 8 fora da matriz (normas municipais/SEE-MG). A data exata do gabarito definitivo não consta no PDF (o staging dizia 06/05/2025). O site declara "direitos reservados".
- **ALEAM/FGV Redator:** 26 itens conferidos contra o gabarito definitivo; 18 publicadas em `portugues`, 8 rejeitadas por interpretação duvidosa; Q38 (Regimento Interno da ALEAM) aguarda revisão especializada.
- **PND 2025 Pedagogia/Letras/Ciências Sociais:** letras conferidas com a grade do INEP em todas. **Tipo 5 (reaplicação de 30/11/2025):** não se achou página oficial que o declare "definitivo"; o arquivo vigente não tem marca de preliminar e todos os itens coincidem com resolução pelo conteúdo. Foram publicados com a ressalva no `review_note`. Decisão do responsável: se exigir "definitivo" comprovado, retire os itens do tipo 5 (≈ 88).
- Itens corrigidos no processo: ENEM 2022 Q6 (staging corrompido, refeito do PV oficial); Q73 ALEAM ("ad atual" → "do").
- **Gestão Escolar PND (item 6):** as 3 questões de "aderência fraca" não puderam ser identificadas de forma única a partir do registro; as 13 PND hoje em Gestão Escolar foram relidas e todas pedem ação de gestão (participação de famílias/comunidade, articulação com autoridades, PPP, evasão, Ideb). Nenhuma foi movida.

## 4. Gabaritos PND/INEP/ENADE já publicados (item 7)
113 questões publicadas conferidas na prova e no gabarito oficial: **113 confere, 0 divergente, 0 anulada**. PND 2025: gabarito final pós-recurso (parecer 10/11 e gabaritos finais 11/11/2025); anuladas nos PDFs (Pedagogia Q45, Q52, Q59, Q77) não estão no banco. ENADE 2025/2022/2018: "Gabarito Definitivo" no cabeçalho (anuladas Administração 2025 Q19 e 2018 Q23, fora do banco). ENEM (31, Caderno Azul 1º dia): só existe gabarito oficial; busca de anulação superficial. Nada foi alterado. Não foram checados outros tipos de caderno do PND nem outros cadernos do ENEM.

## 5. Licenças e procedência (item 8) — pesquisa de leitura, sem parecer jurídico
| Fonte | Situação |
|---|---|
| Comvest/Unicamp | **Confirmada** autorização expressa de reprodução de questões anteriores com citação da fonte, parcial. Uso comercial e tradução não mencionados. |
| INEP (PND/ENADE/ENEM) | Portal em **CC BY-ND 3.0**: reprodução com atribuição; **traduções/adaptações são obras derivadas**, vedadas pela licença. Cobertura dos cadernos não declarada. |
| FGV (incl. OAB/CFC) | **Restrita/indeterminada**: Termos de Uso (16/01/2026) "não concede nenhuma outra licença"; editais sem cláusula de reuso. Maior volume do banco. |
| Cesgranrio, NC/UFPR, IFES, UFT, MPDFT, FACTO, Consulpam, CEPS/UFPA, IDECAN, Fundatec, Quadrix, Cebraspe, FANS | **Indeterminado** ("direitos reservados"; alguns sites não carregaram). |
| EPSO/UE | Provável CC BY 4.0 do portal da Comissão; aviso específico não localizado. |
| DOE/NCVEC/OpenStax | Domínio público/CC conforme o briefing; **não reverificado**. |
| Espelhos (QConcursos, estudegratis) | Dão o texto da banca, mas não licença; usados só para cotejo com o PDF oficial. |
| Textos de terceiros (literários, jornalísticos, imagens) | Nenhuma licença acima os cobre. |

Nenhum estado de questão publicada foi alterado por falta de documentação. **Decisões do responsável:** (1) autorização da FGV; (2) confirmação da Comvest para tradução/uso comercial; (3) autorização do INEP para as versões EN/ES; (4) os itens com textos de terceiros. Registro de procedência continua com a licença padrão "Reutilização autorizada pelo responsável do AprovAura; licença específica da banca não verificada independentemente.".

## 6. Cobertura curricular (item 9)
998 nós: **894 tópicos estudáveis** (folhas) e 104 agrupadores. Nenhum agrupador sem questões na subárvore; 45 agrupadores/raízes têm questões diretas. **22 folhas sem questões, todas de Geografia** e todas tópicos de mapa (`region_count > 0`, quiz de regiões, não de questões). **74 folhas com 1–4 servíveis** (lista reproduzível por consulta em `catalog_nodes` × `servable_questions`; o script de inventário não está versionado). Nenhuma matéria ficou abaixo de 100.

## 7. Redação — 5 tópicos descobertos (item 10)
**0 questões aceitas.** Tópicos: Repertório sociocultural, Tema e fuga ao tema, Estrutura dissertativo-argumentativa, Competências do ENEM, Proposta de intervenção. Provas lidas sem item aderente: Legalle 2026 (Prefeitura de Portão-RS), INEP 2024 Letras-Português, IFES 2023, UFJF Português, PROFLETRAS UFRN 2024. Duas candidatas (Fundatec 2025, IF Sertão-PE EBTT Português, Q50 e Q58, estrutura do texto dissertativo-argumentativo) foram rejeitadas por **falta de gabarito definitivo** (Fundatec fora do ar; QConcursos 403): ficam aproveitáveis se o gabarito (concurso 02/2025, área 21) for obtido e não forem anuladas. Não verificados: Timbaúba-PE Professor II, outras edições PND/ENADE Letras, Vunesp, FCC, IBFC, Quadrix, Cesgranrio. A busca web não retornou provas objetivas sobre matriz do ENEM, competências ou proposta de intervenção. Os 100 temas de redação não foram tocados. Não se criaram questões autorais.

## 8. Auditoria automatizada das 16.577 serváveis (item 11)
Verificações: enunciado truncado/curto, alternativas vazias ou repetidas, gabarito fora de faixa, explicação ausente/contraditória, caracteres de controle, mesclagem de extrações, referência a imagem/texto, duplicatas (exatas e por similaridade), balanceamento de gabarito.
- **Corrigido:** 1 caractere de controle em Redação (`66328cac`, travessões de diálogo) → quebras de linha; **2 duplicatas exatas** (Biologia "AA" e Matemática "(a−b)²") aposentadas (não apagadas).
- **Falsos positivos conferidos:** 2 "alternativas repetidas" (unidades kHz/MHz que diferem só pela caixa: é a pergunta); 6 "alternativas no enunciado" e 4 "possível mesclagem" (tabelas e textos 1/2 legítimos); 1 "explicação contradiz gabarito" (Unicamp 2020 Geografia, coerente); 16 "referência a imagem" (tabelas inseridas no texto ou descrição da figura presente); ~30 "a seguir" sem texto ausente (opções presentes).
- **Quase duplicatas:** 39 grupos revisados; 7 são famílias paramétricas autorais (enunciado idêntico com números/funções diferentes e gabaritos diferentes), mantidas; os demais divergem em conteúdo.
- Heurística de pontuação final (2.193) não é defeito: ignorada. Balanceamento de gabarito: sem desvio.
- A revisão de mérito (pedagógica, jurídica, técnica) foi feita por agentes de IA com consulta a fontes; **sem revisão humana**.

## 9. Pendências reais (impedimentos)
- Licenças: decisões do responsável (item 5 acima).
- Gabarito "definitivo" do PND tipo 5: confirmar no portal do INEP (exige login).
- 10 registros do staging aguardando revisão especializada/fonte/gabarito: IFES Pedagogo Q21 e IFES Assistente Q25 (Lei 11.091/2005 alterada pelas Leis 15.141/2025 e 15.367/2026); ALEAM Cientista Político Q38; PND Ciências Sociais tipo 5 Q35 e Q69; Unoesc Educação Especial Q12, Q13 e Q26 (normas municipais/SC não obtidas); Pedagogia tipo 5 Q40 e Q77.
- Redação: os 5 tópicos exigem fonte nova (item 7).
- 6 questões de Espanhol seguem ocultas até se obter o texto original.
