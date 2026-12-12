# Recuperação das 190 fichas fora do seed final (e do R0 = 70 do seed final)

Data: 2026-12-10. Base: `tool/content/learning/out/theory_seed.json` (260 fichas), `theory_seed_final.json` (70), `review/*.json`, `INVENTARIO_FICHAS.csv`.
Gerado/conferido por `tool/content/learning/expansao/plano_dados.py` (lotes em `tool/content/learning/expansao/lotes/R0..R5.csv`, uma linha por ficha com ação, alvo de fusão, flags, trilhas e perfil do revisor). Nada foi alterado no seed, no banco ou no app.

## 1. Resumo

| grupo de origem (FICHAS_RETENCAO.md) | fichas | vai para |
|---|---:|---|
| rascunho | 94 | R1 6 · R2 21 · R3 32 · R5 35 |
| revisão humana pendente | 89 | R4 87 · R5 2 |
| retida por referências | 6 | R2 5 · R5 1 |
| retida na revisão IA | 1 | R5 1 (fundida como seção, com o ajuste jurídico) |
| **total fora do seed final** | **190** | |
| seed final (publicável, sem revisão humana) | 70 | R0 70 |

| lote | nome | fichas | sobrevivem como ficha própria | perfil de revisão dominante |
|---|---|---:|---:|---|
| R0 | Seed final: revisão humana | 70 | 70 | TI 17, Adm/Cont/Eco 15, Humanas 14 |
| R4 | Paridade de revisão (IA r2 + bibliografia) e revisão humana | 87 | 87 | **jurídico 68** |
| R1 | Ajustes pontuais do parecer IA | 6 | 6 | jurídico 3, TI 2 |
| R2 | Completar referências e revisão IA | 26 | 26 | Adm/Cont/Eco 12, Linguagens 8 |
| R5 | Estrutura: fusão, descarte, reclassificação, mapeamento | 39 | 3 | (os alvos são revisados no lote do alvo) |
| R3 | Reescrever/expandir fichas curtas | 32 | 32 | Adm/Cont/Eco 15, Linguagens 6 |
| **total** | | **260** | **224** | |

36 fichas deixam de existir como ficha própria: 31 complementos curtos viram **seção** da ficha do mesmo nó, 3 são fundidas em outra ficha e 2 são descartadas (conteúdo aproveitável migrado). Nenhum conteúdo correto é jogado fora; o que sai é a duplicação.

**Ordem de execução ≠ ordem de desbloqueio.** O R5 (barato, só IA) roda **antes** da revisão humana de R0/R4, porque 25 fichas de R0/R4 (8 + 17) recebem conteúdo fundido; revisar antes seria revisar duas vezes.

## 2. O que a leitura das fichas mostrou (amostragem)

Li **54 das 190** fichas por inteiro (título, corpo, referências e pareceres), mais as 5 fichas do seed final com que elas colidem, e rodei varredura automática nas 260 (meta-texto, referências só de banca, referência sem URL, fórmula em texto plano, normatividade, `verificar_fonte`).

Amostra lida: R5 (19): `L5-0005-arquitetura_computadores-prod-T01`, `L5-0005-computacao_nuvem-teoria-T02`, `L2-estat_econ-teo-03`, `L1-teo-006`, `L6-0006-educacao_financeira-teoria-T02`, `L5-0005-educacao_inclusiva-teoria-T01/T02`, `L5-0005-gestao_escolar-teoria-T01/T02`, `L2-gestao_lic-teo-02/03`, `L6-T-gestao_projetos-compl-01/02`, `L6-0006-governanca_controle-teoria-T02`, `L5-0005-legislacao_especifica-teoria-T02/T03`, `L1-teo-007`, `L5-0005-redacao-prod-T01/T02`; ajustes/curtas/retidas (13): `L6-T-dir_consumidor-compl-01`, `L5-0005-dir_proc_trabalho-teoria-T03`, `L6-T-direitos_humanos-compl-06`, `L1-teo-002`, `L1-teo-004`, `L5-0005-adm_materiais-prod-T02`, `L5-0005-contabilidade_custos-prod-T03`, `L5-0005-gestao_processos_qualidade-prod-T03`, `L5-0005-dir_eleitoral-prod-T02`, `L2-humanas_ex-teo-02`, `L6-T-literatura-compl-02`, `L5-0005-logistica-teoria-T01/T03`; sem referência (12): `L6-T-artes-compl-01`, `L6-T-didatica-compl-05`, `L6-T-economia-compl-02`, `L6-T-educacao_financeira-compl-02`, `L6-T-educacao_fisica-compl-05`, `L6-T-filosofia-compl-03`, `L6-T-gestao_pessoas-compl-04`, `L6-T-governanca_controle-compl-04`, `L6-T-literatura-compl-01`, `L6-T-sociologia-compl-06`, `L6-T-adm_publica-compl-02`, `L6-T-dir_consumidor-compl-04`; revisão humana (10): `L6-0006-dir_ambiental-teoria-T02`, `L6-T-dir_ambiental-compl-04`, `L5-0005-conhecimentos_bancarios-teoria-T01`, `L2-dir_demais-teo-02`, `L2-dir_privado_penal-teo-01`, `L6-0006-artes-teoria-T03`, `L5-0005-saude_publica_sus-teoria-T03`, `L2-educ_redoficial-teo-03`, `L6-0006-gestao_projetos-teoria-T03`, `L2-ti_basica-teo-03`.

O que vi:

1. **Nenhuma das 183 fichas em rascunho/revisão humana passou pela revisão IA rodada 2 nem pela verificação bibliográfica com web.** `review/out_*.json` e `review/refs_out_*.json` cobrem só as 77 elegíveis da época (as 70 do seed final + as 7 retidas). O inventário as classifica como "pronta p/ revisão humana" (R4, 86 fichas): **é prematuro**. Mandá-las direto ao humano exigiria que o humano fizesse o trabalho que a IA faz bem (conferir artigo, URL, edição).
2. **As 89 de revisão humana são o melhor material recuperável**: fichas de 127 a 645 palavras (mediana 248), referências primárias (Planalto, LC, decretos, tratados) com artigo citado. Problemas concretos: 41 têm `verificar_fonte` aberto (ex.: Lei 15.190/2025 "Lei Geral do Licenciamento" em `L6-T-dir_ambiental-compl-04` — vigência e vetos; piso da União na saúde após EC 86/95 e LC 200 em `saude_publica_sus-T03`; Lei 4.595 art. 2º x 3º em `conhecimentos_bancarios-T01`); 25 sem URL em nenhuma referência; **9 com meta-texto visível ao aluno** ("REVISÃO HUMANA NECESSÁRIA" dentro da referência de `artes-T02/T03` e `educacao_fisica-T01..T03`; "conferir antes de aprovar" em `didatica-T02`; "Progressão: fácil → médio → difícil" em `direitos_humanos-compl-01/03/05`). 68 das 87 são normativas → revisor jurídico.
3. **Rascunhos "prod" do lote 0005 (17 fichas, 46-119 palavras)** são esqueletos telegráficos: uma frase por conceito, uma única referência genérica ("conteúdos programáticos de bancas", URL do Cebraspe), fórmulas em texto plano (`LEC = raiz(2·D·S/H)`). O conteúdo está certo mas não ensina; servem de roteiro, não de ficha → **reescrever** (R3), não "expandir um pouco".
4. **Complementos do lote 0006 (`L6-T-*-compl-*`) têm dois níveis**: (a) longos e bons (economia e educação financeira, 400-670 palavras, contas conferíveis: câmbio real, valor futuro de aportes, dinâmica da dívida) que só não têm referência → R2; (b) curtos (64-181 palavras) que repetem a ficha do mesmo nó em forma de lista ("Clima e cultura: resumo", "Três linhas de defesa: resumo", "Erros comuns: métodos de ensino") → como ficha separada são **fragmentação artificial**; como seção "Em resumo"/"Erros comuns"/"Exemplo resolvido" da ficha-mãe, completam exatamente o que falta nela (a ficha típica do seed não tem seção de erros nem exemplo). 31 viram seção (R5); 15 que estão em nó **sem** ficha-mãe são promovidos a ficha do nó (R3).
5. **Retidas por referência (6)**: o conteúdo está correto (biomas, oferta e demanda, cadeia de suprimentos, armazenagem, Fernando Pessoa); a única referência era programa de banca/matriz do INEP ou a própria obra literária. Basta referência didática verificável (R2), exceto `L2-gestao_lic-teo-03`, que é duplicata (R5).
6. **Pareceres "ajustar" (L1-teo-002/004/006/007, computação em nuvem T02, educação inclusiva T02, dir. proc. trabalho T03, direitos humanos compl-06)**: problemas pontuais e já descritos pela IA (precedência de ∧/∨ não universal; phishing não ataca só confidencialidade; "AEE nunca substitutivo" absoluto demais; art. 880 da CLT com redação antiga; seção "Conexões" expondo ids internos). Correção de minutos por ficha.
7. **Fórmulas**: 12 das 190 e 3 do seed final têm fórmula em texto plano fora de `$...$` (ex.: `Ec = m v^2 / 2` em `L2-natureza_ex-teo-02`, `n = m / M` em química, `CPI = EV / AC` em gestão de projetos). O conversor de `build_theory_seed.py` só converte fórmulas em **negrito** e só em 10 matérias (`MATH_SUBJECTS`); TI, gestão e ciência de dados ficam de fora.
8. **Seed final (R0)** também não está "pronto": 20 das 70 sem URL em nenhuma referência, 18 com menos de 200 palavras, mediana 238 palavras (1-2 min de leitura), 25 com seção de exemplo e 47 com seção de erros.

### Correções ao caminho de recuperação do inventário

55 fichas mudam de lote em relação a `INVENTARIO_FICHAS.csv` (`lote_inventario` x `lote` nos CSVs):

| mudança | fichas | motivo |
|---|---:|---|
| R2 → R5 | 29 | complementos curtos sem referência num nó que já tem ficha-mãe: fundir como seção em vez de procurar referência para um texto que vai deixar de existir |
| R2 → R3 | 17 | complementos curtos em nó **sem** ficha-mãe: promover/expandir a ficha do nó |
| R5 → R4 | 3 | `L5-0005-gestao_escolar-teoria-T02` (PPP x gestão democrática), `L5-0005-legislacao_especifica-teoria-T03` (LGPD x LAI) e `L6-0006-governanca_controle-teoria-T02` são temas distintos no mesmo nó ou o alvo correto da fusão; seguem para paridade + revisão |
| R5 → R1 | 2 | `L5-0005-computacao_nuvem-teoria-T02` (modelos de implantação; o nó é "serviço **e** implantação") e `L5-0005-educacao_inclusiva-teoria-T02` (LDB x LBI): manter separadas e só aplicar o parecer |
| R5 → R2 | 1 | `L2-estat_econ-teo-03` (oferta/demanda/equilíbrio) complementa a T01 (elasticidade): manter e referenciar |
| R4 → R5 | 2 | `L6-T-adm_publica-compl-03` (resumo de 109 palavras → seção da T02) e `L2-gestao_lic-teo-02` (fundir na `governanca_controle-T02`, levando o art. 169 da Lei 14.133) |
| R1 → R5 | 1 | `L6-T-dir_consumidor-compl-01` (retida IA) vira seção "Exemplo resolvido" da `dir_consumidor-T01`, aplicando antes o ajuste jurídico (finalismo/finalismo aprofundado do STJ) |

Além disso: **R4 inteiro muda de natureza** (de "pronta p/ revisão humana" para "paridade IA + bibliografia, depois humana") e a direção de uma fusão foi invertida (`governanca_controle-T02` sobrevive; `L2-gestao_lic-teo-02` é absorvida), porque a regra automática escolhia a sobrevivente por ordem alfabética do `source_id`.

## 3. Lotes

Esforço: "agente" = sessão de agente de IA (sem custo humano); "humano" = horas de revisor, premissas em `PLANO_EXPANSAO.md` §9 (não normativa 12-15 min/ficha; normativa 20-25 min; re-revisão de alvo de fusão 8-10 min).

### R5 — Estrutura (39 fichas; executar primeiro)

- **Critério:** decisão estrutural lida ficha a ficha (8, dicionário `STRUCT` em `plano_dados.py`) + regra de fusão: complemento (`resumo`/`erros_comuns` < 160 palavras, `exemplo_resolvido` < 140) num nó que tem ficha do tipo `ficha` sobrevivente (31).
- **Fichas:** `tool/content/learning/expansao/lotes/R5.csv` — 34 fundir (31 como seção + 3 em outra ficha), 2 descartar, 2 mapear nó, 1 reclassificar.
- **Ação por ficha:**
  - Seção: copiar o conteúdo útil para a ficha-alvo sob `## Em resumo`, `## Erros comuns` ou `## Exemplo resolvido`, sem repetir o que a mãe já diz; aposentar o `source_id` do complemento (não reimportar). Alvos: 25 fichas (ex.: `L6-0006-gestao_projetos-teoria-T02` recebe 4; `didatica-T01..T03`, `dir_consumidor-T01/T02`, `adm_publica-T01/T02`, `gestao_pessoas-T01`, `governanca_controle-T02` recebem 2 cada).
  - `L5-0005-arquitetura_computadores-prod-T01`: descartar; levar IEEE 754 como seção nova de `L1-teo-008`.
  - `L2-gestao_lic-teo-03`: descartar (coberto por `gestao_projetos-T02`, 475 palavras); o exemplo A-E vai para "Exemplos resolvidos" da T02, junto com `L6-T-gestao_projetos-compl-01/02`.
  - `L1-teo-006` → `L6-0006-educacao_financeira-teoria-T02` (levar os cálculos conferidos 1,157625 e 1,796); `L2-gestao_lic-teo-02` → `L6-0006-governanca_controle-teoria-T02` (art. 169 da Lei 14.133/2021).
  - `L1-teo-007`: reclassificar como `exemplo_resolvido` de escalonamento (FCFS/SJF/RR com tempos médios), aplicando o parecer (nível intermediário, ressalva do SJF, sem "memória" no título).
  - `L5-0005-redacao-prod-T01/T02`: mapear em `Redação > Competências do ENEM` (645dfc70) e `Redação > Proposta de intervenção` (bf8d06ff); reescrever no padrão (seguem o roteiro do R3).
- **Agentes/roteiro:** 1 agente "fusor" por área (gestão/adm, educação, direito do consumidor), entrada = R5.csv + corpo do alvo; saída = nova versão do alvo em JSONL de lote novo (`tool/content/batches/lote-0007/autoria/`), com `supersedes` listando os `source_id` absorvidos.
- **Validação:** lint (estrutura, meta-texto, LaTeX); similaridade < 0,85 entre seções; contagem de palavras do alvo na faixa; alvo volta para IA r2 no lote do alvo (R0/R4).
- **Esforço:** agente ~1 sessão por área (3 sessões); humano 0 h neste lote (absorvido na revisão do alvo, +~4 h somadas em R0/R4).
- **Dependências:** nenhuma; bloqueia R0 e R4 para 25 alvos.
- **Desbloqueia:** +3 fichas próprias (2 nós: as duas da redação), 0 etapas novas de trilha; o ganho real é qualidade dos alvos (exemplo + erros comuns) e −36 fichas fragmentadas.

### R0 — Seed final: revisão humana (70 fichas)

- **Critério:** as 70 de `theory_seed_final.json` (`revisada_ia`, referências verificadas).
- **Fichas:** `lotes/R0.csv`.
- **Ação:** (1) IA: URL/ISBN nas 20 sem URL; LaTeX nas 3 com fórmula em texto plano; incorporar as fusões do R5 (8 alvos); (2) humano: checklist de ficha (§5 do plano); (3) marcar `enriquecer_v2` nas 18 com < 200 palavras (publicam como v1 se passarem no mínimo).
- **Agentes:** 1 agente de referências (web) + 1 de lint; revisores humanos por área (TI 17, Adm/Cont/Eco 15, Humanas 14, Exatas 9, Linguagens 7, Educação 4, Natureza 3, jurídico 1).
- **Validação:** checklist humano assinado (`admin_set_theory_review`, revisor + data); preview no harness `tool/learning_preview`.
- **Esforço:** agente 1-2 sessões; humano ~14-16 h.
- **Dependências:** R5 nos 8 alvos; migration aplicada e fluxo de aprovação disponível para gravar `aprovada` (bloqueado por autorização, PENDENCIAS.md).
- **Desbloqueia:** 70 fichas aprovadas em 36 matérias e 65 nós estudáveis; 31 de 137 etapas de tópico das trilhas com teoria; **0 trilhas** publicáveis (nenhuma chega a 50% sozinha).

### R4 — Paridade de revisão e revisão humana (87 fichas)

- **Critério:** estado `revisao_humana`, sem decisão estrutural.
- **Fichas:** `lotes/R4.csv` — 76 fichas, 4 resumos, 4 exemplos, 3 erros comuns; 39 matérias (dir. ambiental 9, direitos humanos 8, e 3 cada em 15 matérias); 68 normativas; 41 com `verificar_fonte`; 25 sem URL; 9 com meta-texto.
- **Ação por ficha:** (1) remover meta-texto (9); (2) revisão IA r2 com o mesmo roteiro de `review/in_*.json → out_*.json` (decisão aprovar/corrigir/reter); (3) verificação bibliográfica com web (`refs_in_* → refs_out_*`, veredito por referência, resolver cada item de `verificar_fonte` com artigo e redação vigente, registrar `reference_date` da conferência); (4) `merge_reviews.py` + `apply_refs.py`; (5) revisão humana — jurídica nas 68 normativas, com conferência de vigência no Planalto. As 2 "manter separada" (`gestao_escolar-T02`, `legislacao_especifica-T03`) ganham título que deixe o recorte explícito.
- **Agentes/roteiro:** sublotes por área para paralelizar sem colisão: R4-DIR-a (dir. ambiental, direitos humanos, dir. consumidor: 20), R4-DIR-b (demais direitos, previdenciário, empresarial, internacional, processual: 20), R4-ADM-PUB (adm. pública, governança, licitações, AFO, contab. pública, ética, arquivologia, legislação específica/educacional, redação oficial: 20), R4-EDU-SAUDE (didática, gestão escolar, educação inclusiva, SUS: 12), R4-OUTROS (artes, educação física, TI, bancários, auditoria, economia, ed. financeira, gestão de projetos: 15). Cada sublote: revisor IA → verificador bibliográfico → lint → fila humana.
- **Validação:** `decisao != reter`, `ficha_ok = true`, zero `verificar_fonte` sem resposta, zero meta-texto, URL https em toda referência normativa; amostra de 10% re-verificada por auditor IA independente; humano assina.
- **Esforço:** agente ~5 sessões de revisão + 5 de bibliografia; humano ~32 h (68 × 22 min + 19 × 12 min) + ~3 h de re-revisão dos 17 alvos de fusão.
- **Dependências:** R5 (17 alvos estão aqui); revisor jurídico disponível; migration.
- **Desbloqueia (sobre R0):** +87 fichas, **+77 nós estudáveis**, matérias com ficha publicável 36 → **69**; etapas de trilha com teoria 31 → 52; trilhas: `saude-sus-fundamentos` fica **completa** e `educacao-fundamentos-pedagogicos` atinge o critério mínimo.

### R1 — Ajustes pontuais do parecer IA (6 fichas)

- **Critério:** parecer "ajustar", sem decisão estrutural.
- **Fichas:** `lotes/R1.csv` — `L1-teo-002` (raciocínio lógico), `L1-teo-004` (informática), `L5-0005-computacao_nuvem-teoria-T02`, `L5-0005-dir_proc_trabalho-teoria-T03`, `L5-0005-educacao_inclusiva-teoria-T02`, `L6-T-direitos_humanos-compl-06`.
- **Ação:** aplicar exatamente os problemas listados no CSV (ex.: art. 880 da CLT na redação vigente; tirar "nunca substitutivo"; tirar categoria `enem` da L1-teo-004; seção "Conexões" e "Progressão" fora; erro 7 que repete o 1); trocar referência genérica por publicação concreta (NIST SP 800-145 com URL; manual de lógica com edição); IA r2 + bibliografia; humano.
- **Esforço:** agente 1 sessão; humano ~2 h.
- **Dependências:** nenhuma.
- **Desbloqueia:** +6 fichas, +5 nós, 0 etapas de trilha (nenhuma está mapeada em trilha).

### R2 — Completar referências e revisão IA (26 fichas)

- **Critério:** sem referência ou só referência fraca, conteúdo suficiente (complementos ≥ 160/140 palavras ou fichas ≥ 150) e sem decisão estrutural.
- **Fichas:** `lotes/R2.csv` — 11 exemplos resolvidos, 6 erros comuns, 5 resumos, 4 fichas; economia (6) e educação financeira (6) são metade do lote; 5 retidas por referência (`L2-estat_econ-teo-03`, `L2-humanas_ex-teo-02`, `L6-T-literatura-compl-02`, `L5-0005-logistica-teoria-T01/T03`).
- **Ação:** referência didática ou primária verificável por afirmação central (ex.: manual de micro/macroeconomia com edição e capítulo; BCB "Cidadania Financeira"; IBGE biomas; edição crítica/obra de Pessoa em domínio público + manual de literatura); LaTeX nas 6 com fórmula em texto plano; recalcular os exemplos numéricos (script de conferência); IA r2 + bibliografia; humano.
- **Agentes:** 2 agentes (Economia/Finanças; Linguagens/Humanas/Logística).
- **Esforço:** agente 2-3 sessões; humano ~6-7 h.
- **Dependências:** nenhuma.
- **Desbloqueia:** +26 fichas, +21 nós; etapas de trilha 52 → 61; `economia-fundamentos` e `educacao-financeira-pessoal` ficam **completas**.

### R3 — Reescrever/expandir (32 fichas)

- **Critério:** ficha < 120 palavras (15) ou complemento curto em nó sem ficha-mãe (17, a promover).
- **Fichas:** `lotes/R3.csv` — adm. materiais 3, contab. custos 3, gestão de processos 3, dir. eleitoral 3, arquitetura 2, redação 1 (+2 do R5), e complementos de sociologia 3, filosofia 2, gestão de pessoas 2, governança 2, artes 2, literatura 2, adm. pública 1, dir. consumidor 1, educação física 1, gestão de projetos 1.
- **Ação:** escrever a ficha completa do nó (padrão §4 do plano) usando o rascunho só como roteiro; absorver complementos curtos do mesmo nó; referências primárias/didáticas (o esqueleto só tinha "programa de banca"); LaTeX (LEC, ponto de equilíbrio, CPI); IA r2 + bibliografia; humano (4 normativas: dir. eleitoral e dir. consumidor).
- **Esforço:** agente ~3 sessões de autoria + 1 de revisão; humano ~8 h.
- **Dependências:** nenhuma (pode rodar em paralelo a R4).
- **Desbloqueia:** +32 fichas, **+31 nós**, matérias com ficha publicável 71 → 75; etapas 61 → 71; `administracao-publica-governanca` e `gestao-projetos-e-pessoas` ficam **completas**; `filosofia-enem` atinge o mínimo.

## 4. Desbloqueio cumulativo (supondo aprovação humana de tudo)

| depois de | fichas próprias | nós estudáveis com ficha | matérias com ficha publicável | etapas de tópico com teoria (de 137) | trilhas critério mínimo | trilhas completas |
|---|---:|---:|---:|---:|---:|---:|
| R0 | 70 | 65 | 36 | 31 | 0 | 0 |
| + R4 | 157 | 142 | 69 | 52 | 2 | 1 (`saude-sus-fundamentos`) |
| + R1 | 163 | 145 | 69 | 52 | 2 | 1 |
| + R2 | 189 | 165 | 70 | 61 | 4 | 3 (+ `economia-fundamentos`, `educacao-financeira-pessoal`) |
| + R5 | 192 | 167 | 71 | 61 | 4 | 3 |
| + R3 | **224** | **198** | **75** | **71** | 7 | 5 (+ `administracao-publica-governanca`, `gestao-projetos-e-pessoas`) |

Critério mínimo = toda etapa `mixed` com ficha + ≥ 50% das etapas de tópico com teoria. Completa = 100%. Mesmo recuperando tudo, **9 das 14 trilhas continuam incompletas** (66 etapas "só prática" não têm ficha em nenhum estado) e **7 matérias continuam sem ficha** (criminologia, dir. financeiro, dir. militar, ética empresarial, marketing, política comparada, psicologia) — por isso a Onda 1 do plano inclui 7 fichas-âncora novas.

Esforço total da recuperação: agentes ~25 sessões; humano **~65-70 h** (dos quais ~35 h jurídicas). Incerteza: a taxa de reprovação na revisão humana é desconhecida (nenhuma ficha foi revisada por humano ainda); com 10-15% de devolução, somar ~8-10 h.

## 5. Riscos específicos da recuperação

- Revisar alvos antes de fundir (dupla revisão): mitigado pela ordem R5 → R0/R4.
- Fichas jurídicas com data de referência 2026-11-27: se a revisão humana passar de 2027-05, refazer a conferência de vigência (o `expires_at` de 365 dias não cobre mudança legislativa no meio do caminho).
- `source_id` aposentados ainda mapeados em trilhas (26 dos 39 do R5 aparecem em etapas): reexecutar `trails/build.py` com o inventário atualizado depois do R5; o `plano_dados.py` já redireciona etapa → ficha-alvo no cálculo de desbloqueio.
- Similaridade não verificada contra fontes externas: nenhuma das 54 lidas parece cópia (texto telegráfico/autoral), mas não houve checagem de plágio; ver política de cópia no plano.
