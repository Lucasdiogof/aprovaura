# Resultado G5: Educação, Saúde, Segurança/Outros (lotes R1 e R4)

Data: 2026-12-10. Pipeline de `PIPELINE_RECUPERACAO.md`. Nada foi gravado no banco nem publicado. Nenhum seed, CSV, `lib/`, `supabase/` ou `test/` foi alterado, e nada foi commitado. O build (`build_recovered_seed.py`) **não** foi rodado; ele fica com o orquestrador. Todas as fichas estão em `revisao_humana_pendente`, com `humana: false`, e o registro de cada uma diz que a revisão feita por IA não equivale a revisão humana.

**Validação:** rodei `validate_rec.check` só sobre as 16 fichas do G5, com o R5 carregado e as versões do G5 por cima. Resultado: **0 erros e 0 avisos**. O script ficou fora do repositório.

## Escopo

| lote | fichas | observação |
|---|---:|---|
| R1 | 1 | `educacao_inclusiva-T02` (aplicar o parecer da IA) |
| R4 | 15 | revisão IA rodada 2 + verificação bibliográfica pela web |
| R0 | 0 | As 4 fichas de Educação do R0 (`L2-educ_redoficial-teo-01` e `psicologia_educacao-T01..T03`) **não** foram reabertas pelo R5, que só reabriu os 7 alvos de outras matérias. Ficaram fora do escopo, sem alteração. |
| R2, R3 | 0 | nenhuma ficha das áreas do G5 |


## Números por ficha

| lote | ficha | matéria | palavras antes → depois | refs verif./parcial/não | estado | revisor humano |
|---|---|---|---|---|---|---|
| R1 | educacao_inclusiva-T02 | educacao_inclusiva | 159 → 924 | 4/2/0 | revisao_humana_pendente | jurídico (leg. educacional) + educação especial |
| R4 | educacao_inclusiva-T01 | educacao_inclusiva | 191 → 809 | 1/0/0 | revisao_humana_pendente | jurídico + educação especial |
| R4 | educacao_inclusiva-T03 | educacao_inclusiva | 196 → 817 | 4/1/0 | revisao_humana_pendente | jurídico + educação especial |
| R4 | gestao_escolar-T01 | gestao_escolar | 174 → 788 | 3/1/0 | revisao_humana_pendente | jurídico + gestão educacional |
| R4 | gestao_escolar-T02 | gestao_escolar | 171 → 853 | 2/0/0 | revisao_humana_pendente | jurídico + gestão educacional |
| R4 | gestao_escolar-T03 | gestao_escolar | 164 → 872 | 5/0/0 | revisao_humana_pendente | jurídico + financiamento educacional |
| R4 | L2-educ_redoficial-teo-02 | legislacao_educacional | 267 → 768 | 4/0/0 | revisao_humana_pendente | jurídico (constitucional/educacional) |
| R4 | didatica-T01 | didatica | 660 (R5) → 962 | 2/1/0 | revisao_humana_pendente | educação/pedagogia + jurídico (LDB) |
| R4 | didatica-T02 | didatica | 514 (R5) → 719 | 2/1/0 | revisao_humana_pendente | educação/pedagogia |
| R4 | didatica-T03 | didatica | 609 (R5) → 855 | 1/4/0 | revisao_humana_pendente | educação/pedagogia (psicologia da educação) |
| R4 | legislacao_especifica-T01 | legislacao_especifica | 148 → 934 | 1/1/0 | revisao_humana_pendente | jurídico (dir. administrativo) |
| R4 | legislacao_especifica-T02 | legislacao_especifica | 127 → 808 | 1/0/0 | revisao_humana_pendente | jurídico (acesso à informação) |
| R4 | legislacao_especifica-T03 | legislacao_especifica | 148 → 920 | 2/0/0 | revisao_humana_pendente | jurídico (proteção de dados) |
| R4 | saude_publica_sus-T01 | saude_publica_sus | 280 → 965 | 4/0/0 | revisao_humana_pendente | jurídico (dir. sanitário) + saúde coletiva |
| R4 | saude_publica_sus-T02 | saude_publica_sus | 220 → 959 | 5/0/0 | revisao_humana_pendente | jurídico (dir. sanitário) + saúde coletiva |
| R4 | saude_publica_sus-T03 | saude_publica_sus | 252 → 893 | 4/0/0 | revisao_humana_pendente | jurídico (dir. sanitário) + saúde coletiva |
| | **total (16)** | 7 matérias | **4.280 → 13.846** | **45/11/0** | 16 pendentes | |

Para as três de didática, a base foi a versão do R5 (fusão). As demais partiram de `theory_seed_recuperado.json`.

**Estrutura:** as 16 fichas têm as quatro seções mínimas (ideia central, exemplo resolvido, erros comuns e resumo).

**Vigência:** as 14 fichas normativas têm `expires_at`, que o build recalcula como a data da conferência mais 365 dias. As normas foram conferidas no Planalto e na BVS/MS em 10/12/2026.

## Erros de conteúdo encontrados e corrigidos

1. **Decreto 7.611/2011 está revogado.** Foi revogado pelo Decreto 12.686/2025 (art. 23), de 20/10/2025, que institui a Política Nacional de Educação Especial Inclusiva e já foi alterado pelo Decreto 12.773/2025. A `educacao_inclusiva-T03` o usava como base vigente do AEE; a base passou para os arts. 5º, 8º, 9º, 11 §7º e 12 do Decreto 12.686/2025. Nenhuma outra ficha do seed cita o 7.611.
2. **Frase "AEE nunca substitutivo" (`educacao_inclusiva-T02`, parecer R1).** A ficha atribuía à LDB essa frase absoluta. Agora o texto separa duas coisas:
   - o AEE não substitui a classe comum (Decreto 12.686/2025, art. 8º; Política Nacional de 2008);
   - a LDB admite classe, escola ou serviço especializado como exceção, ligada às condições do aluno (art. 58, §2º).

   Outras correções na mesma ficha:
   - o art. 58, §3º tem a redação da Lei 13.632/2018, e não da Lei 12.796/2013;
   - a Lei 14.191/2021 não alterou os arts. 58 e 59: ela criou o art. 60-A (educação bilíngue de surdos);
   - o Decreto 10.502/2020 foi suspenso na ADI 6590 e revogado pelo Decreto 11.370/2023.
3. **Plano de AEE (`educacao_inclusiva-T03`).** O dispositivo correto da LBI é o art. 28, VII, e não os incisos V e VI.
4. **LDB art. 14 desatualizado (`gestao_escolar-T01`).** A Lei 14.644/2023 mudou três pontos:
   - as normas de gestão democrática passaram a ser definidas por lei de cada ente;
   - o inciso II agora fala de Conselhos Escolares e Fóruns dos Conselhos Escolares;
   - foram incluídos os §§1º a 3º.
5. **PNE vencido (`gestao_escolar-T01` e `-T03`).** As fichas citavam as Metas 19 e 20 da Lei 13.005/2014. Esse PNE foi prorrogado até 31/12/2025 pela Lei 14.934/2024. O PNE vigente é a **Lei 15.388/2026**, de 14/04/2026.
6. **Fundeb (`gestao_escolar-T03`).** Foi detalhada a complementação mínima da União de 23%: 10% VAAF, 10,5% VAAT e 2,5% VAAR. O cronograma vai de 12% em 2021 até 23% em 2026, ano em que o patamar final foi atingido. Também foram incluídos:
   - a regra dos 70% para remuneração, que exclui a parcela VAAR;
   - os 15% do VAAT para despesas de capital;
   - a EC 135/2024, que trata do tempo integral;
   - os arts. 70 e 71 da LDB completos.
7. **Lei 8.112 (`legislacao_especifica-T01`).** Três correções:
   - o prazo prescricional começa quando a **autoridade competente** toma conhecimento do fato;
   - a interrupção dura no máximo 140 dias, e depois o prazo recomeça (Súmula 635/STJ, registrada como `parcial`);
   - entraram o §2º do art. 142 (infração que também é crime segue a lei penal) e o §4º.
8. **LAI (`legislacao_especifica-T02`).** Três correções:
   - o art. 10, §3º foi formulado com precisão: o órgão não pode exigir os motivos do pedido de informação de interesse público;
   - o art. 31, §1º, I fala em "até" 100 anos, e esse prazo não é um grau de sigilo;
   - entraram o art. 15, parágrafo único, o art. 16 e o art. 12 (gratuidade, na redação da Lei 14.129/2021).
9. **ANPD (`legislacao_especifica-T03`).** A natureza jurídica estava desatualizada: pela **Lei 15.352/2026**, conversão da MP 1.317/2025, a ANPD virou Agência Nacional de Proteção de Dados, autarquia de natureza especial vinculada ao MJSP. Também foram corrigidos:
   - a lista de dados sensíveis do art. 5º, II, que estava incompleta;
   - a falta dos arts. 11 e 23, que foram incluídos.
10. **SUS, princípios (`saude_publica_sus-T01`).** A lista do art. 7º da Lei 8.080 estava incompleta: faltavam os incisos XIV a XVI, incluídos por leis de 2017 a 2025. A ficha agora explica que a classificação em princípios "doutrinários" e "organizativos" é doutrinária, não está na lei.
11. **SUS, atenção básica (`saude_publica_sus-T02`).** A ficha não tratava de atenção básica, que é metade do nó. Entrou a PNAB: Portaria 2.436/2017, hoje no Anexo XXII da Portaria de Consolidação nº 2/2017; não houve nova PNAB publicada até 12/2026. Os §§1º e 3º do art. 6º da Lei 8.080 foram completados.
12. **SUS, financiamento (`saude_publica_sus-T03`).** Duas correções:
   - Faltava o piso da União, que em 2026 é de 15% da RCL. A regra vem do art. 198, §2º, I da CF (EC 86/2015). Ela ficou suspensa pelo teto do ADCT (art. 110), e esse teto foi revogado pela EC 126/2022 a partir da LC 200/2023.
   - A ficha dizia que o DF aplica só 12%. Na verdade aplica 12% sobre a base estadual e 15% sobre a municipal (LC 141, arts. 6º a 8º).

    Também foi completada a parte da Lei 8.142/1990.
13. **Didática (rodada 2 sobre o R5).** Correções por ficha:
    - **T01:** o art. 24 da LDB vale só para a educação básica; a taxonomia de Bloom revista ganhou a troca entre "avaliar" e "criar" e a dimensão do conhecimento.
    - **T02:** saiu uma menção à BNCC fora do tema; a "retomada espaçada" passou a se apoiar em evidência (Dunlosky et al., 2013).
    - **T03:** Piaget tinha sido classificado como sociointeracionista e agora aparece como construtivista; entrou Wood, Bruner e Ross (1976) como fonte do termo "andaime". Antes a ficha tinha 0 referências verificadas; agora tem 1 verificada e 4 parciais.

## Pendências para o revisor humano

Em todas as fichas, revisão humana completa. Fora isso:

- **Jurídico, legislação educacional:**
  - conferir no portal do STF o desfecho da ADI 6590;
  - achar a fonte oficial da Política Nacional de 2008, porque só encontrei cópias de terceiros;
  - verificar se a Resolução CNE/CEB 4/2009 ainda vale depois do Decreto 12.686/2025;
  - avaliar se a ADI 5357 deve entrar;
  - confirmar no DOU o art. 4º, X da Lei 15.388/2026; a leitura do Anexo ficou parcial;
  - verificar se há regulamentação posterior à Lei 14.644/2023;
  - avaliar a LC 227/2026, que põe o IBS na cesta do Fundeb e não foi tratada na ficha.
- **Jurídico, administrativo e proteção de dados:**
  - conferir a Súmula 635/STJ na fonte oficial (o portal SCON recusou o acesso);
  - incorporar ou não o Decreto 7.724/2012 e os arts. 8º-A e 8º-B da LAI (Lei 15.141/2025);
  - confirmar a redação do art. 55-A da LGPD e a regulamentação posterior à Lei 15.352/2026.
- **Jurídico, sanitário, + saúde coletiva:**
  - confirmar que, desde a LC 200/2023, vale integralmente o piso de 15% da RCL;
  - decidir como tratar o art. 5º da LC 141, que segue no texto compilado sem nota de revogação, embora superado pela EC 86;
  - acompanhar a nova PNAB e a troca do Nasf-AB pelas equipes eMulti;
  - acompanhar a LC 235/2026 e o PLP 299/2026, que mexem na base do piso federal.
- **Educação/pedagogia:** fixar edição e ISBN na fonte primária de Vigotski, Piaget, Freire e Libâneo, hoje registrados como `parcial`.

## Propostas (não aplicadas)

As propostas estão registradas em `recuperacao/R1/_propostas.md` e `recuperacao/R4/_propostas.md`.

- **Nó da `educacao_inclusiva-T02`.** A ficha trata da LDB, mas está no nó "Política nacional e LBI". Proposta: mover para um nó de educação especial na LDB ou renomear o nó atual.
- **Precedência R4 × R5 no build.** `validate_rec.py` e `build_recovered_seed.py` carregam os lotes em ordem alfabética, então o `R5/` sobrescreve o `R4/`. Com isso, a rodada 2 de `didatica-T01/T02/T03` seria descartada. O mesmo vale para os demais alvos do R5 revisados no R4 por outros grupos. O orquestrador precisa ajustar isso.

## Riscos

- **Normas muito recentes.** As que mais podem mudar de novo são:
  - Decreto 12.686/2025 e o Decreto 12.773/2025, que o alterou;
  - Lei 15.352/2026 (ANPD);
  - Lei 15.388/2026 (PNE);
  - LC 227/2026 (IBS no Fundeb e na base de saúde).
- **Conferência por WebFetch.** O WebFetch entrega o texto do Planalto resumido por um modelo auxiliar. As citações literais curtas de dispositivos não foram comparadas com o DOU.
- **Precedência no build.** Sem o ajuste de precedência R4 × R5, o build usa as versões R5 de didática.
- **Fichas fora do escopo.** As 4 fichas de Educação do R0 seguem com as versões antigas, que têm menos de 260 palavras e referências sem URL.
