# Resultado do grupo G2 (área Direito): lotes R1, R3 e R4

Data: 2026-12-10. Executado pelo pipeline de `PIPELINE_RECUPERACAO.md`, seguindo `tool/content/learning/recuperacao/BRIEF_AREA.md`. Etapas: `ia_rodada_1` (R1, R3) e `ia_rodada_2` (R4). Nada foi gravado no banco nem publicado, e nenhuma ficha foi aprovada. O build não foi rodado; seeds, CSVs, `lib/`, `supabase/`, `test/` e questões ficaram intactos.

**Revisão de IA não equivale a revisão humana.** As 47 fichas estão em `revisao_humana_pendente`, com `humana: false`, e todas são normativas. Nenhuma pode ser publicada sem revisor **jurídico** humano.

Arquivos (um `.md` e um `.json` por ficha):
- `tool/content/learning/recuperacao/R1/`: 2 fichas
- `tool/content/learning/recuperacao/R3/`: 4 fichas
- `tool/content/learning/recuperacao/R4/`: 41 fichas

As propostas estão na seção "G2" de `recuperacao/R4/_propostas.md`.

Validação:
- `validate_rec.py --selftest`: ok.
- `validate_rec.py R5 R1 R3 R4`: 161 registros, **0 erros**, 2 avisos. Um aviso é do G2: `dir_internacional_publico-T03` tem referência oficial da ONU (legal.un.org), que o validador não reconhece porque só aceita domínios gov.br. O outro é do R5 (`L1-teo-007`).

Trabalho dividido em 6 sub-agentes por matéria, sem dois escritores no mesmo arquivo. Fiz uma checagem direta por amostra: a EC 141/2026 foi conferida no Planalto.

## 1. Números

| | antes | depois |
|---|---:|---:|
| fichas do G2 | 47 (R1: 2, R3: 4, R4: 41) | 47, nenhuma aposentada |
| palavras (soma) | 14.399 | **32.157** |
| fichas `ficha` com as 4 seções mínimas | 3 (as 3 de consumidor do R5) | **35 de 35** |
| referências | sem situação; 3 fichas sem URL e 1 sem referência | **142**: 105 verificadas, 34 parciais, 3 não verificadas (todas com nota) |
| reclassificadas | – | 1: `dir_consumidor-compl-03`, de resumo para ficha (ganhou `expires_at` 2027-12-10) |
| estado | rascunho (6) e revisao_humana_pendente (41) | revisao_humana_pendente (47) |

Situação das referências: **verificada** quando o dispositivo foi lido na fonte oficial (Planalto, ONU, TSE ou página de repetitivos do STJ); **parcial** quando o documento foi confirmado mas o trecho não, ou quando só havia fonte secundária. A maioria das parciais é jurisprudência, porque os portais de jurisprudência do STF e do STJ devolveram 403. Também ficaram parciais os artigos de leis longas que o leitor corta: a CF compilada para no art. 222 e a CLT por volta do art. 682.

### Por ficha

Coluna de referências: verificadas/parciais/não verificadas.

| ficha | lote | matéria | tipo | ação | palavras | refs |
|---|---|---|---|---|---|---|
| `L5-0005-dir_proc_trabalho-teoria-T03` | R1 | dir_proc_trabalho | ficha | recuperar | 181 → 876 | 1/1/0 |
| `L6-T-direitos_humanos-compl-06` | R1 | direitos_humanos | erros_comuns | recuperar | 407 → 506 | 6/1/0 |
| `L6-T-dir_consumidor-compl-03` | R3 | dir_consumidor | resumo→ficha | reclassificar | 103 → 926 | 1/1/0 |
| `L5-0005-dir_eleitoral-prod-T01` | R3 | dir_eleitoral | ficha | recuperar | 94 → 835 | 2/0/0 |
| `L5-0005-dir_eleitoral-prod-T02` | R3 | dir_eleitoral | ficha | recuperar | 105 → 873 | 3/1/0 |
| `L5-0005-dir_eleitoral-prod-T03` | R3 | dir_eleitoral | ficha | recuperar | 119 → 795 | 1/1/1 |
| `L2-dir_publico-teo-03` | R4 | dir_administrativo | ficha | recuperar | 298 → 780 | 3/0/0 |
| `L6-0006-dir_ambiental-teoria-T01` | R4 | dir_ambiental | ficha | recuperar | 319 → 700 | 1/1/0 |
| `L6-0006-dir_ambiental-teoria-T02` | R4 | dir_ambiental | ficha | recuperar | 326 → 671 | 1/0/0 |
| `L6-0006-dir_ambiental-teoria-T03` | R4 | dir_ambiental | ficha | recuperar | 287 → 731 | 3/4/0 |
| `L6-T-dir_ambiental-compl-01` | R4 | dir_ambiental | resumo | recuperar | 645 → 413 | 2/2/0 |
| `L6-T-dir_ambiental-compl-02` | R4 | dir_ambiental | exemplo_resolvido | recuperar | 376 → 441 | 1/1/0 |
| `L6-T-dir_ambiental-compl-03` | R4 | dir_ambiental | erros_comuns | recuperar | 340 → 394 | 1/1/1 |
| `L6-T-dir_ambiental-compl-04` | R4 | dir_ambiental | resumo | recuperar | 586 → 477 | 5/2/0 |
| `L6-T-dir_ambiental-compl-05` | R4 | dir_ambiental | exemplo_resolvido | recuperar | 405 → 482 | 3/1/0 |
| `L6-T-dir_ambiental-compl-06` | R4 | dir_ambiental | erros_comuns | recuperar | 341 → 430 | 4/1/0 |
| `L2-dir_privado_penal-teo-03` | R4 | dir_civil | ficha | recuperar | 218 → 898 | 1/0/0 |
| `L2-dir_publico-teo-01` | R4 | dir_constitucional | ficha | recuperar | 299 → 780 | 1/1/0 |
| `L2-dir_publico-teo-02` | R4 | dir_constitucional | ficha | recuperar | 326 → 922 | 3/3/0 |
| `L6-0006-dir_consumidor-teoria-T01` | R4 | dir_consumidor | ficha | recuperar (base R5) | 655 → 706 | 2/1/0 |
| `L6-0006-dir_consumidor-teoria-T02` | R4 | dir_consumidor | ficha | recuperar (base R5) | 678 → 757 | 1/0/0 |
| `L6-0006-dir_consumidor-teoria-T03` | R4 | dir_consumidor | ficha | recuperar (base R5) | 747 → 835 | 2/1/0 |
| `L5-0005-dir_empresarial-teoria-T01` | R4 | dir_empresarial | ficha | recuperar | 236 → 844 | 1/0/0 |
| `L5-0005-dir_empresarial-teoria-T02` | R4 | dir_empresarial | ficha | recuperar | 173 → 809 | 2/0/0 |
| `L5-0005-dir_empresarial-teoria-T03` | R4 | dir_empresarial | ficha | recuperar | 176 → 820 | 3/1/0 |
| `L5-0005-dir_internacional_publico-teoria-T01` | R4 | dir_internacional_publico | ficha | recuperar | 254 → 747 | 2/0/0 |
| `L5-0005-dir_internacional_publico-teoria-T02` | R4 | dir_internacional_publico | ficha | recuperar | 222 → 687 | 4/1/0 |
| `L5-0005-dir_internacional_publico-teoria-T03` | R4 | dir_internacional_publico | ficha | recuperar | 179 → 705 | 1/0/0 |
| `L2-dir_privado_penal-teo-01` | R4 | dir_penal | ficha | recuperar | 255 → 809 | 1/0/0 |
| `L5-0005-dir_previdenciario-teoria-T01` | R4 | dir_previdenciario | ficha | recuperar | 189 → 597 | 1/0/0 |
| `L5-0005-dir_previdenciario-teoria-T02` | R4 | dir_previdenciario | ficha | recuperar | 190 → 758 | 2/0/0 |
| `L5-0005-dir_previdenciario-teoria-T03` | R4 | dir_previdenciario | ficha | recuperar | 236 → 814 | 3/0/0 |
| `L2-dir_demais-teo-03` | R4 | dir_proc_civil | ficha | recuperar | 234 → 756 | 2/0/1 |
| `L2-dir_privado_penal-teo-02` | R4 | dir_proc_penal | ficha | recuperar | 231 → 837 | 3/1/0 |
| `L5-0005-dir_proc_trabalho-teoria-T01` | R4 | dir_proc_trabalho | ficha | recuperar | 174 → 800 | 0/1/0 |
| `L5-0005-dir_proc_trabalho-teoria-T02` | R4 | dir_proc_trabalho | ficha | recuperar | 183 → 716 | 0/2/0 |
| `L2-dir_demais-teo-02` | R4 | dir_trabalho | ficha | recuperar | 270 → 841 | 4/0/0 |
| `L2-dir_demais-teo-01` | R4 | dir_tributario | ficha | recuperar | 276 → 862 | 5/0/0 |
| `L6-0006-direitos_humanos-teoria-T01` | R4 | direitos_humanos | ficha | recuperar | 277 → 656 | 1/1/0 |
| `L6-0006-direitos_humanos-teoria-T02` | R4 | direitos_humanos | ficha | recuperar | 278 → 698 | 2/0/0 |
| `L6-0006-direitos_humanos-teoria-T03` | R4 | direitos_humanos | ficha | recuperar | 183 → 731 | 4/1/0 |
| `L6-T-direitos_humanos-compl-01` | R4 | direitos_humanos | resumo | recuperar | 588 → 411 | 2/0/0 |
| `L6-T-direitos_humanos-compl-02` | R4 | direitos_humanos | exemplo_resolvido | recuperar | 471 → 474 | 2/0/0 |
| `L6-T-direitos_humanos-compl-03` | R4 | direitos_humanos | erros_comuns | recuperar | 322 → 367 | 4/0/0 |
| `L6-T-direitos_humanos-compl-04` | R4 | direitos_humanos | resumo | recuperar | 394 → 352 | 2/1/0 |
| `L6-T-direitos_humanos-compl-05` | R4 | direitos_humanos | exemplo_resolvido | recuperar | 323 → 384 | 4/1/0 |
| `L2-gestao_lic-teo-01` | R4 | licitacoes_contratos | ficha | recuperar | 230 → 454 | 2/0/0 |

Os resumos (compl-01, compl-04) encolheram de propósito: estavam acima da faixa do tipo (80–500 palavras) e tinham seções duplicadas e meta-texto.

## 2. Erros de conteúdo e de vigência encontrados (corrigidos nas versões recuperadas)

**Lei mudou depois da ficha (os achados mais graves):**
1. **Jornada (`L2-dir_demais-teo-02`).** A EC 141, de 16/10/2026, alterou o art. 7º, XIII da CF para 8 h diárias e 40 h semanais. A transição é de 42 h a partir de dois meses da publicação e de 40 h um ano depois. O inciso XV passou a garantir dois dias de repouso. Conferi no Planalto. A ficha antiga ensinava 44 h.
2. **Crédito tributário (`L2-dir_demais-teo-01`).** A LC 236, de 4/9/2026, alterou o CTN:
   - art. 151: novos incisos VII a X (arbitragem, transação, mediação, seguro-garantia/fiança) e novo §2º;
   - art. 156: novos incisos XII e XIII;
   - art. 174: o parágrafo único virou §1º, com incisos I a IX, e há um §3º novo.
3. **Dependentes do RGPS (`dir_previdenciario-T02`).** A Lei 15.108/2025 alterou o art. 16, §2º da Lei 8.213. O menor sob guarda judicial entrou, e passou a ser exigido que o equiparado não tenha condições de se sustentar. A ficha estava desatualizada.
4. **Custeio (`dir_previdenciario-T03`).** Entrou a CBS no art. 195, V (EC 132/2023), com a transição do ADCT: arts. 125 e 126.
5. **Licitações (`L2-gestao_lic-teo-01`).** Os valores de 2026 da dispensa vêm do Decreto 12.807/2025, que revogou o Decreto 12.343/2024: art. 75, I = R\$ 130.984,20; II = R\$ 65.492,11. Também entrou a atualização anual do art. 182.
6. **Licenciamento (`dir_ambiental-compl-04/05/06`).**
   - Entrou a Lei 15.190/2025, Lei Geral do Licenciamento, com vigência de 180 dias pelo art. 67.
   - Os dispositivos promulgados após a derrubada de vetos saíram no DOU de 8/12/2025.
   - A LAE entrou pela Lei 15.300/2025 (conversão da MP 1.308).
   - A Lei 15.190 não revogou o art. 10 da Lei 6.938.
   - Não existe licença tácita (art. 47, §3º).
7. **SNUC (`dir_ambiental-compl-01/03`).** O piso de 0,5% da compensação (art. 36, §1º) foi declarado inconstitucional na ADI 3.378. O §3º tem a redação da Lei 15.190.
8. **Inelegibilidades (`dir_eleitoral-prod-T02`).** A LC 219/2025 mudou o termo inicial da contagem e criou o teto de 12 anos. Foi tratada de forma conservadora, sem detalhar alínea por alínea.
9. **Protocolo Facultativo do PIDCP (`direitos_humanos-compl-04/05`).** Foi promulgado pelo Decreto 11.777/2023. A ficha dizia que não havia comunicação individual contra o Brasil ao Comitê; hoje ela existe.
10. **Sociedades (`dir_empresarial-T02`).** A EIRELI acabou: Lei 14.195/2021, art. 41, e art. 980-A revogado pela Lei 14.382/2022. Entrou a limitada unipessoal (art. 1.052, §§1º e 2º).
11. **Dano em dobro (`dir_consumidor-T03`).** Entrou o Tema 929 do STJ (REsp 1.963.770/CE, julgado em 15/09/2026), lido na página oficial de repetitivos. A modulação não foi afirmada.

**Erros de conteúdo das fichas antigas:**
- Execução trabalhista (art. 880 da CLT): "nomear bens à penhora" não está na citação. O texto vigente é "pagar em 48 h ou garantir a execução, sob pena de penhora" (Lei 11.457/2007). A nomeação de bens fica no art. 882. A 2ª referência apontava a URL da CLT para a Lei 6.830/1980; foi corrigida.
- Audiência trabalhista (art. 844, §2º): o reclamante ausente paga custas "ainda que beneficiário da justiça gratuita". Isso faltava; a ADI 5.766 foi citada como parcial.
- Consumidor:
  - excludentes misturadas: "não colocou no mercado" vale só para produto (art. 12, §3º); para serviço vale o art. 14, §3º;
  - no art. 42, "devedor" foi trocado por "consumidor inadimplente";
  - o ônus da prova do art. 38 não é "em regra" do anunciante: a lei não traz exceção.
- Prescrição: a ficha não trazia a exceção do art. 208 (a decadência não corre contra o absolutamente incapaz). Agora registra que o art. 194 foi revogado.
- Títulos de crédito:
  - a subsidiariedade do Código Civil é do art. 903, não do art. 887;
  - a vedação do aval parcial (art. 897, parágrafo único) não vale para a LUG (art. 30) nem para a Lei do Cheque (art. 29).
- Prazos processuais: o exemplo ignorava o art. 224, §2º (publicação no DJe). Entrou o art. 1.003, §6º (Lei 14.939/2024).
- Direito internacional:
  - a ficha dizia que o tratado prevalece sobre o costume; agora fala em especialidade e posterioridade;
  - o indivíduo não aciona a Corte IDH: peticiona à Comissão (art. 44 da CADH), e só Estados e a Comissão levam casos à Corte (art. 61).
- Propaganda eleitoral: "após 15 de agosto" foi explicitado como "a partir de 16 de agosto" (Lei 9.504, art. 36).
- Meta-texto removido: seção "Conexões" com ids internos, "Progressão", erro 7 que repetia o erro 1 e erro 2 espantalho (`direitos_humanos-compl-06`, conforme o parecer R1; também compl-01, 03 e 05); seções de "Escopo" e "Progressão" na área ambiental.
- Cobertura do nó:
  - as fichas de penal e de processo penal falavam só de tentativa e de preventiva; agora cobrem iter criminis e concurso de pessoas, e flagrante, temporária e cautelares diversas (art. 319); os títulos foram ampliados;
  - o art. 225 da CF ganhou o §1º, III e o §7º (EC 96/2017).

## 3. Pendências para revisor humano (perfil: jurídico)

Todas as fichas têm a pendência geral de conferir a vigência e a redação dos dispositivos citados. Pontos específicos (o detalhe está em `revisao.pendencias` de cada JSON):

- **Direito constitucional e ambiental:**
  - art. 225 da CF não lido no Planalto (página truncada); decidir se entra o §1º, VIII (EC 123/2022);
  - Súmulas 618/623/629 do STJ, Tema 999 do STF e RE 548.181 estão parciais;
  - data exata de vigência da Lei 15.190/2025 e das partes promulgadas após a derrubada de vetos;
  - ADIs contra as Leis 15.190 e 15.300;
  - redação exata da ADI 4.757;
  - na ADI 3.378, verificar se a expressão "o percentual" também caiu;
  - abstrativização (Rcl 4.335; ADIs 3.406/3.470) escrita como tese controvertida; SV 10 só por fonte secundária.
- **Eleitoral:** cada alínea da LC 64 após a LC 219/2025 e seu art. 26-E; ADI sobre a LC 219 (número só por fonte secundária); §11 do art. 14 da CF; revogação do art. 81 da Lei 9.504.
- **Trabalho e processo do trabalho:**
  - aplicação da transição da EC 141 (art. 67 da CLT, 12x36);
  - arts. 775 ss. da CLT conferidos só pelas leis alteradoras (a CLT compilada é cortada pelo leitor), por isso T01 e T02 têm 0 verificadas;
  - data da ADI 5.766.
- **Tributário e previdenciário:**
  - LC 236/2026: a lei publicada marca como vetado o caput do §1º do art. 174, mas a compilação o mostra com incisos; conferir no DOU;
  - precedente do STF sobre o art. 195, §7º (provável Tema 32, não conferido);
  - art. 77, §2º, V, "c" da Lei 8.213.
- **Penal e processo:**
  - art. 313, V e VI do CPP (Leis 15.358/2026 e 15.487/2026) e art. 310 (videoconferência) só vistos no compilado; a ficha diz "entre outras" e "24 horas";
  - ADIs 6.581/6.582;
  - art. 1.003, §5º do CPC não lido (`nao_verificada`).
- **Civil, empresarial e consumidor:**
  - art. 206, §6º do CC (lei recente) ficou fora do corpo; conferir a lei que deu redação ao art. 206-A;
  - LUG art. 30 só por fonte secundária (o PDF do Planalto deu 404);
  - ementas do REsp 476.428/SC e do EAREsp 676.608/RS e modulação do Tema 929;
  - texto oficial da Súmula 359 do STJ.
- **Direitos humanos:**
  - ECA art. 4º com redação das Leis 15.240/2025 e 15.512/2026;
  - Lei 9.455/1997, art. 1º, III (Lei 15.410/2026), a confirmar no DOU;
  - RE 466.343 / SV 25 e texto da DUDH só por fonte secundária;
  - art. 7.7 da CADH não relido.
- **Internacional público:** reservas do Brasil aos arts. 25 e 66 da CVDT (Decreto 7.030/2009); "não há hierarquia entre as fontes" e "os artigos da CDI refletem o costume" são afirmações doutrinárias; Convenção de Montevidéu só parcial.

## 4. Riscos

- **Ordem de carga no build (bloqueante para o consumidor).** `build_recovered_seed.py` carrega os lotes em ordem alfabética, então R5 sobrescreve R4. Sem ajuste, as rodadas 2 de `dir_consumidor-T01/T02/T03` somem do seed recuperado. É o mesmo problema que o G1 registrou. Proposta no `_propostas.md`.
- **Leis de 2025–2026 com efeito fora do G2.** A EC 141/2026 (jornada), a LC 236/2026 (CTN) e a Lei 15.108/2025 (dependentes) desatualizam questões, trilhas e o Aurudo que falem em 44 h, no parágrafo único do art. 174 ou no art. 16, §2º antigo. Não mexi nisso: está fora do escopo.
- **Valores e normas com prazo.** Os valores de dispensa mudam todo 1º de janeiro. O `expires_at` normativo (365 dias da última conferência) pega isso só em parte: reconferir as fichas de licitações e de previdenciário (CBS) em jan/2027.
- **Jurisprudência.** STF e STJ bloqueiam leitura automatizada; quase toda a jurisprudência está `parcial`.
- **Sem checagem de cópia externa.** O validador mede só a similaridade interna. Os textos foram escritos por paráfrase, e os exemplos são autorais.
- **Fusões não executadas.** Os nós de UC, licenciamento, sistema interamericano e sistema global seguem só com resumo, exemplo e erros, sem ficha `ficha`. Ver `_propostas.md`.
