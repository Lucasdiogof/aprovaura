
## G5 (Educação, Saúde, Segurança/Outros) — 2026-12-10

- **Precedência R4 × R5 (didática)**: `L6-0006-didatica-teoria-T01/T02/T03` têm versão em `R5/` (fusão, ia_rodada_1) e em `R4/` (ia_rodada_2 sobre a versão R5, mesma `acao: receber_fusao` e mesma `procedencia.fundidas`). `build_recovered_seed.py` e `validate_rec.py` carregam os lotes em ordem alfabética com `dict.update`, então hoje **o R5 sobrescreve o R4** e a revisão rodada 2 seria descartada. Proposta: o orquestrador fazer o R4 prevalecer para alvos reabertos pelo R5 (por exemplo, carregar R5 antes dos demais ou preferir `etapa = ia_rodada_2`). Isso vale também para os outros alvos do R5 revisados por outros grupos no R4.
- Nenhuma duplicidade nem nó errado nas demais fichas do G5. As fichas `gestao_escolar` T01 (gestão democrática/conselhos) e T02 (PPP) continuam separadas, sem texto em comum. O mesmo vale para `legislacao_especifica` T02 (LAI) e T03 (LGPD).

## G1 (Administracao/Contabilidade/Economia) — 2026-12-10

1. ORDEM DE CARGA: `build_recovered_seed.py` e `validate_rec.py` (sem argumento) carregam os lotes em ordem alfabética (R0..R5) com `recs.update`, então a versão do R5 SOBRESCREVE as rodadas 2 gravadas em R0/ e R4/ para os alvos do R5 (G1: adm_publica T01-T03, educacao_financeira T02, gestao_projetos T01-T03, gestao_pessoas T01-T03, governanca_controle T01-T03). O G1 validou com `validate_rec.py R5 R0 R2 R3 R4`. Antes do build, o orquestrador precisa dar precedência à rodada mais recente (ex.: carregar R5 primeiro) ou o seed recuperado sai com as versões antigas.
2. `L5-0005-conhecimentos_bancarios-teoria-T03`: o nó é "Prevenção à lavagem de dinheiro e ética" e o título trata só de PLD/FT; avaliar incluir ética no título ou no conteúdo.
3. `L2-contab_afo-teo-02`: título ajustado para cobrir receita e despesa (o nó é "Receita e despesa orçamentárias"; o texto antigo só tratava de despesa).

## G2 (Direito) — 2026-12-10

1. ORDEM DE CARGA (mesmo problema do item G1.1): `L6-0006-dir_consumidor-teoria-T01`, `-T02` e `-T03` têm rodada 2 em R4/ e a versão do R5 sobrescreve no build. As versões R4 mantêm `procedencia.fundidas` idêntico ao R5. O G2 validou com `validate_rec.py R5 R1 R3 R4`.
2. Fusão proposta (não executada), nó "Unidades de conservação e áreas protegidas": `L6-T-dir_ambiental-compl-01` (resumo) + `-compl-02` (exemplo) + `-compl-03` (erros) numa ficha só do nó (~1.250 palavras somadas: exige corte). O nó não tem ficha do tipo `ficha`.
3. Nó "Licenciamento ambiental": `-compl-04/05/06` somam ~1.390 palavras. Opções: manter separadas ou fundir 05 + 06 numa ficha completa e deixar 04 como resumo.
4. Nós "Sistema interamericano" (`L6-T-direitos_humanos-compl-01/02/03`) e "Sistema global (ONU)" (`-compl-04/05`) também não têm ficha `ficha`. Avaliar a mesma consolidação; o agente da matéria não viu necessidade.
5. Títulos ampliados para cobrir o nó: `L2-dir_privado_penal-teo-01` (iter criminis, tentativa, desistência e concurso de pessoas) e `L2-dir_privado_penal-teo-02` (flagrante, temporária e preventiva).
6. Fora do G2, mas afeta outras fichas: a EC 141/2026 (16/10/2026) mudou o art. 7º, XIII e XV da CF (40 h semanais com transição; dois dias de repouso). A LC 236/2026 alterou os arts. 151, 156 e 174 do CTN. A Lei 15.108/2025 alterou o art. 16, §2º da Lei 8.213. Questões e trilhas que falem em "44 horas", "parágrafo único do art. 174" ou no enteado/menor tutelado precisam de revisão.

## G3 (TI, Exatas, Naturezas) — 2026-12-10

- **LGPD em duas matérias (regra X1)**: `L2-ti_basica-teo-03` foi recortada para papéis, segurança (arts. 46-50) e incidentes (art. 48 + Resolução CD/ANPD nº 15/2024), com título novo "LGPD aplicada à TI: papéis, segurança e incidentes"; bases legais e direitos ficam com `L5-0005-legislacao_especifica-teoria-T03`. Proposta: quem recupera a legislação específica fazer a remissão inversa e não repetir incidentes/segurança.
- **ANPD**: o texto compilado da LGPD no Planalto registra a Lei 15.352/2026, que muda a natureza/nome da ANPD (art. 55-A). Fichas que descrevem a ANPD só como "autarquia de natureza especial" (Lei 14.460/2022) devem ser reconferidas.
