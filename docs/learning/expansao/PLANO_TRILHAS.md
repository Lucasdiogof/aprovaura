# Plano de trilhas: as 14 existentes, uma por matéria e as multidisciplinares

Versão 1, de 2026-12-10. As fontes são:

- `INVENTARIO_TRILHAS.csv`, com as 14 trilhas existentes e suas 202 etapas;
- `tool/content/learning/expansao/trilhas_propostas.csv`, com 873 etapas propostas, uma linha por etapa: nó, questões, prática-alvo, fichas-alvo e minutos;
- `plano_numeros.json`, com os campos `trilhas_por_materia`, `trilhas_multi` e `cobertura_trilhas_existentes`.

Os scripts não tocam no banco nem em `trails/`. Para materializar uma trilha, ela entra em `trails/trails_spec.py`, `trails_meta.py` e `traducoes.py`, passa por `build.py` e precisa que `validate.py` termine sem erro.

**As etapas propostas são um esboço automático.** O script ordena as etapas por volume de questões e agrupa as unidades pequenas. A ordem pedagógica, os títulos das etapas e a troca de unidades estranhas ficam com o montador de trilhas e com a revisão humana. Exemplos de unidades estranhas que o algoritmo escolheu: "Goiás" em Humanas e "Profissões sob análise" em bancário.

## 1. Modelo de trilha

| elemento | regra |
|---|---|
| abertura | 1ª etapa `mixed` com o tópico de base e a ficha "Ideia central" da matéria |
| tópico (`mixed`) | lê 1–3 fichas e depois pratica. Prática-alvo: 15 questões se o nó tem ≥ 40 questões, 10 se tem ≥ 20, senão 8. O mínimo é 9 questões servíveis na subárvore; abaixo disso a etapa vira multi-nó (`learning_track_step_nodes`) |
| revisão (`review`) | a cada 4 tópicos, revisão espaçada dos tópicos anteriores, 12 min |
| avaliação (`assessment`) | final; 20 questões, ou 30 se a trilha tem ≥ 10 tópicos; 30–45 min; aprovação a partir de 70% |
| tempo | 8 min de leitura por ficha + 1,5 min por questão |
| tamanho | trilha de matéria: 6–14 tópicos (8–19 etapas, 2–10 h). Compacta: 2–3 tópicos (4–5 etapas, cerca de 2 h; depende da D4). Multidisciplinar: 7–16 tópicos (10–21 etapas, 4–10 h) |
| pré-requisito | campo textual da trilha, por exemplo "matematica-enem antes de fisica-enem"; não bloqueia o aluno |
| publicação | 100% das etapas de tópico com ficha `aprovada` (D3), questões suficientes e traduções en/es (checklist em PLANO_EXPANSAO §5) |

Como as trilhas propostas são montadas (`plano_dados.py`):

- entram as unidades editoriais da matéria;
- se a matéria tem mais de 14 unidades, ficam as 14 de maior volume, e o restante vai para uma 2ª trilha (Onda 7);
- unidades com menos de 9 questões são agrupadas em etapas multi-nó.

## 2. As 14 trilhas existentes

O quadro abaixo traz o estado atual e a situação depois da recuperação completa (R0–R5, ver RECUPERACAO_190.md). "Só prática" significa etapa sem nenhuma ficha em nenhum estado.

| trilha | etapas (de tópico) | só prática | após R0–R5 | o que falta para ficar completa | onda |
|---|---|---:|---|---|---|
| `saude-sus-fundamentos` | 5 (3) | 0 | **completa** | nada além de revisar as 3 fichas do SUS (R4, normativas; conferir piso EC 86/LC 141/LC 200) | 0 |
| `administracao-publica-governanca` | 11 (8) | 0 | **completa** | aplicar as fusões do R5 (6 complementos viram seções) e promover os complementos do R3; "Integridade e compliance" tem só 16 questões | 1 |
| `gestao-projetos-e-pessoas` | 12 (9) | 0 | **completa** | R5 (4 fusões na `gestao_projetos-T02`, descartar `L2-gestao_lic-teo-03`) e R3 (complementos de gestão de pessoas); 4 etapas têm entre 15 e 19 questões | 1 |
| `economia-fundamentos` | 10 (7) | 0 | **completa** | R2 (complementos longos sem referência e `L2-estat_econ-teo-03`); "Conceitos básicos" tem 9 questões, o limite | 1 |
| `educacao-financeira-pessoal` | 9 (6) | 0 | **completa** | R2 e fundir `L1-teo-006` (R5); "Previdência e seguros" tem 9 questões e "Fraudes" tem 10 | 1 |
| `filosofia-enem` | 19 (14) | 6 | mínima (8/14) | 6 fichas: Pré-socráticos, Sócrates e sofistas, Aristóteles, Racionalismo, Empirismo, Escola de Frankfurt; todas as etapas têm de 11 a 16 questões | 4 |
| `sociologia-enem` | 20 (15) | 8 | 7/15 | 8 fichas: Senso comum e imaginação sociológica, Cultura e etnocentrismo, Trabalho e modos de produção, Classes, Desigualdade racial, Cidadania, Movimentos sociais, Globalização | 4 |
| `educacao-fundamentos-pedagogicos` | 19 (14) | 6 | mínima (8/14) | 6 fichas: Fundamentos históricos e filosóficos, Avaliação da aprendizagem, Currículo e BNCC, PPP, LDB (organização), ECA e direito à educação | 5 |
| `matematica-fundamentos` | 16 (12) | 11 | 1/12 | 11 fichas de base: números, operações, frações, decimais, potências, divisibilidade, razão/porcentagem, expressões, produtos notáveis, equações, inequações; 7 etapas têm de 11 a 13 questões. Para o ENEM falta geometria e probabilidade, que ficam com `matematica-enem` | 2 |
| `matematica-financeira` | 10 (7) | 5 | 2/7 | 5 fichas: porcentagem, juros simples, descontos, séries, SAC/Price; "SAC/Price" tem só 10 questões e "Séries" 13 | 2 |
| `ti-seguranca-redes-dados` | 14 (10) | 7 | 3/10 | 7 fichas: CID, ameaças, controle de acesso, riscos e incidentes, roteamento, SQL, normalização; a LGPD aparece repetida, então aplicar X1 | 5 |
| `direito-constitucional-fundamentos` | 6 (4) | 3 | 1/4 | 3 fichas (direitos fundamentais, organização político-administrativa, processo legislativo). **Estender** para 9 etapas e 6 tópicos: a trilha cobre só 40% das unidades da matéria (ver §3) | 5 |
| `direito-administrativo-fundamentos` | 10 (7) | 7 | 0/7 | 7 fichas: organização, atos, serviços públicos, agentes/8.112, improbidade, processo 9.784, controle. **Todas as etapas têm de 9 a 17 questões**: completar o banco de questões ou baixar a prática para 8 | 5 |
| `concursos-administrativos-geral` | 26 (21) | 13 | 8/21 | 13 etapas cuja ficha vem das trilhas de matéria (interpretação, crase, sequências, porcentagem, direitos fundamentais, organização administrativa, atos, agentes, licitação ×3, PPA/LDO/LOA, arquivologia). Fica completa quando as trilhas de matéria da Onda 5 estiverem completas | 5 |

Resumo: depois da recuperação, 5 trilhas ficam completas e 9 ainda precisam de **66 fichas novas**. Todas essas 66 já estão contadas nas ondas.

## 3. Trilhas por matéria (65 novas e 1 extensão)

Critério: uma matéria "tem trilha" quando ≥ 70% das suas unidades editoriais estão em alguma etapa de trilha existente. 16 matérias passam desse corte:

- adm_publica, didatica, economia, educacao_financeira, gestao_pessoas, gestao_projetos, governanca_controle, legislacao_educacional, pedagogia, psicologia_educacao, saude_publica_sus, seguranca_informacao, filosofia, sociologia, dir_administrativo e matematica_financeira;
- dir_administrativo e matematica_financeira ficam em 70% e 88%; as fichas que faltam nelas estão no §2.

As outras 66 matérias recebem uma trilha. No caso de `dir_constitucional`, é uma extensão da trilha existente, com o mesmo slug.

Colunas da tabela: E = etapas; T = tópicos; F = fichas-alvo; N = fichas novas; Q = questões servíveis; h = horas; fora = unidades que ficam para a 2ª trilha. O público é `concursos` em todas as trilhas `-fundamentos` e `enem/vestibular` em todas as `-enem`. Os objetivos seguem o padrão "dominar os N tópicos centrais de <matéria> cobrados em <público> e acertar ≥ 70% na avaliação final", a escrever por trilha em `trails_meta.py`. Pré-requisito indicado entre parênteses.

### Onda 1: compactas, com toda a teoria existente (11 trilhas, 0 fichas novas)

| slug | E/T | F | Q | h |
|---|---|---:|---:|---:|
| `adm-materiais-fundamentos` | 5/3 | 3 | 100 | 2,1 |
| `arquitetura-computadores-fundamentos` | 5/3 | 3 | 100 | 1,9 |
| `ciencia-dados-ia-fundamentos` | 5/3 | 3 | 102 | 2,0 |
| `computacao-nuvem-fundamentos` | 4/2 | 3 | 115 | 1,9 |
| `dir-internacional-publico-fundamentos` | 4/2 | 3 | 100 | 1,7 |
| `educacao-inclusiva-fundamentos` | 4/2 | 2 | 108 | 1,7 |
| `gestao-escolar-fundamentos` | 4/2 | 3 | 110 | 1,7 |
| `gestao-processos-qualidade-fundamentos` | 5/3 | 3 | 100 | 2,0 |
| `governanca-ti-fundamentos` | 5/3 | 3 | 100 | 1,9 |
| `logistica-fundamentos` | 5/3 | 3 | 100 | 1,9 |
| `politicas-publicas-fundamentos` | 5/3 | 3 | 101 | 1,9 |

Todas têm menos de 6 etapas e dependem da D4 (formato compacto, ou rever o mínimo do `validate.py`). Alternativa, se a D4 for "não": juntar em trilhas de área, por exemplo "TI: infraestrutura" (arquitetura + nuvem + governança de TI) e "Gestão: operações" (materiais + logística + processos).

### Onda 2: Exatas e Natureza

| slug | E/T | F | N | Q | h | fora | pré-req. |
|---|---|---:|---:|---:|---:|---:|---|
| `matematica-enem` | 19/14 | 24 | 22 | 961 | 10,1 | 16 | `matematica-fundamentos` |
| `fisica-enem` | 19/14 | 28 | 27 | 1.699 | 10,5 | 4 | `matematica-enem` |
| `quimica-enem` | 19/14 | 21 | 20 | 779 | 8,8 | 2 | — |
| `biologia-enem` | 19/14 | 21 | 21 | 885 | 9,2 | 7 | — |
| `estatistica-fundamentos` | 10/7 | 12 | 9 | 483 | 4,6 | 0 | `matematica-fundamentos` |

### Onda 3: Linguagens e Humanas

| slug | E/T | F | N | Q | h | fora |
|---|---|---:|---:|---:|---:|---:|
| `geografia-enem` | 19/14 | 20 | 19 | 866 | 8,8 | 13 |
| `historia-enem` | 19/14 | 14 | 13 | 257 | 6,5 | 4 |
| `portugues-enem` | 19/14 | 15 | 15 | 262 | 6,6 | 4 |
| `redacao-enem` | 10/7 | 10 | 7 | 138 | 3,9 | 0 |
| `literatura-enem` | 19/14 | 14 | 11 | 164 | 6,2 | 8 |
| `ingles-enem` | 19/14 | 17 | 16 | 302 | 6,9 | 1 |
| `espanhol-enem` | 19/14 | 16 | 15 | 166 | 6,5 | 2 |

### Onda 4: ENEM complementar

| slug | E/T | F | N | Q | h | fora |
|---|---|---:|---:|---:|---:|---:|
| `artes-enem` | 19/14 | 14 | 12 | 140 | 6,2 | 6 |
| `educacao-fisica-enem` | 19/14 | 14 | 11 | 169 | 6,3 | 6 |
| `atualidades-enem` | 7/5 | 5 | 4 | 116 | 2,5 | 0 |
| `politica-comparada-fundamentos` | 11/8 | 10 | 10 | 112 | 3,9 | 0 |

`atualidades-enem` tem prazo de validade de 180 dias: a trilha precisa de responsável por renovar as fichas, ou deve ser aposentada.

### Onda 5: concursos (núcleo) e educação (17 trilhas)

| slug | E/T | F | N | Q | h |
|---|---|---:|---:|---:|---:|
| `direito-constitucional-fundamentos` (extensão 6 → 9 etapas) | 9/6 | 10 | 8 | 100 | 3,5 |
| `raciocinio-logico-fundamentos` | 7/5 | 8 | 5 | 104 | 3,0 |
| `informatica-fundamentos` | 5/3 | 8 | 6 | 172 | 2,6 |
| `banco-dados-fundamentos` | 5/3 | 9 | 8 | 293 | 2,9 |
| `logica-programacao-fundamentos` | 6/4 | 7 | 6 | 239 | 3,2 |
| `redes-fundamentos` | 5/3 | 6 | 5 | 110 | 2,3 |
| `engenharia-software-fundamentos` | 7/5 | 5 | 2 | 102 | 2,6 |
| `sistemas-operacionais-fundamentos` | 6/4 | 5 | 1 | 144 | 2,4 |
| `contabilidade-geral-fundamentos` | 7/5 | 6 | 5 | 161 | 2,9 |
| `contabilidade-publica-fundamentos` | 6/4 | 5 | 4 | 100 | 2,4 |
| `afo-fundamentos` | 7/5 | 7 | 6 | 100 | 2,9 |
| `licitacoes-contratos-fundamentos` | 7/5 | 6 | 5 | 101 | 2,6 |
| `adm-geral-fundamentos` | 9/6 | 6 | 5 | 101 | 3,0 |
| `arquivologia-fundamentos` | 5/3 | 3 | 2 | 100 | 2,1 |
| `etica-servico-publico-fundamentos` | 5/3 | 3 | 2 | 101 | 2,1 |
| `redacao-oficial-fundamentos` | 4/2 | 3 | 2 | 106 | 1,7 |
| `conhecimentos-bancarios-fundamentos` | 6/4 | 4 | 1 | 102 | 2,2 |

### Onda 6: carreiras e demais (22 trilhas)

| slug | E/T | F | N | h | | slug | E/T | F | N | h |
|---|---|---:|---:|---:|---|---|---|---:|---:|---:|
| `dir-civil-fundamentos` | 10/7 | 8 | 7 | 3,4 | | `dir-ambiental-fundamentos` | 7/5 | 5 | 2 | 2,5 |
| `dir-penal-fundamentos` | 9/6 | 8 | 7 | 3,2 | | `dir-consumidor-fundamentos` | 6/4 | 4 | 1 | 2,2 |
| `dir-proc-civil-fundamentos` | 9/6 | 8 | 7 | 3,3 | | `dir-eleitoral-fundamentos` | 7/5 | 5 | 2 | 2,6 |
| `dir-proc-penal-fundamentos` | 9/6 | 7 | 6 | 3,1 | | `dir-empresarial-fundamentos` | 7/5 | 5 | 2 | 2,5 |
| `dir-trabalho-fundamentos` | 9/6 | 7 | 6 | 3,1 | | `dir-previdenciario-fundamentos` | 7/5 | 5 | 2 | 2,4 |
| `dir-proc-trabalho-fundamentos` | 9/6 | 6 | 3 | 3,0 | | `direitos-humanos-fundamentos` | 6/4 | 5 | 2 | 2,5 |
| `dir-tributario-fundamentos` | 9/6 | 7 | 6 | 3,1 | | `legislacao-especifica-fundamentos` | 5/3 | 4 | 2 | 2,2 |
| `dir-financeiro-fundamentos` | 12/9 | 19 | 19 | 5,2 | | `auditoria-fundamentos` | 7/5 | 5 | 2 | 2,5 |
| `dir-militar-fundamentos` | 11/8 | 15 | 15 | 4,5 | | `contabilidade-custos-fundamentos` | 6/4 | 4 | 1 | 2,4 |
| `criminologia-fundamentos` | 11/8 | 16 | 16 | 4,6 | | `marketing-fundamentos` | 10/7 | 12 | 12 | 4,0 |
| `etica-empresarial-fundamentos` | 9/6 | 9 | 9 | 3,5 | | `psicologia-fundamentos` | 11/8 | 12 | 12 | 4,2 |

Observações:

- As trilhas de criminologia, dir. financeiro, dir. militar, marketing, psicologia e ética empresarial partem do zero. Cada uma tem cerca de 100 questões espalhadas por 15–20 nós pequenos, por isso aparecem 12–19 fichas para só 100 questões.
- **Recomendação:** antes de escrever essas fichas, aplicar a fusão F1 mais agressiva, com 1 ficha por grupo de cerca de 25 questões. Isso reduz para 5–8 fichas por matéria (cerca de 50 fichas a menos na Onda 6). A redução não está descontada nos totais, porque depende de olhar o catálogo dessas matérias nó a nó.

Totais (`plano_numeros.json`): 66 trilhas (65 novas e 1 extensão), 609 etapas, 564 fichas-alvo (446 novas, já contadas nas ondas), cerca de 242 h de estudo.

## 4. Trilhas multidisciplinares (16)

Princípio: uma trilha multidisciplinar **reaproveita** fichas das trilhas de matéria e não cria ficha própria. Ela só é montada quando todas as matérias que a compõem estão na sua onda. A seleção abaixo pega as k unidades de maior volume por matéria. A ordem final, a alternância entre matérias e o encaixe das revisões ficam com o montador.

Colunas: E/T = etapas e tópicos; F = fichas usadas; Q = questões servíveis nas unidades; h = horas; onda = a última onda de que a trilha depende.

### ENEM

| slug | público | matérias | E/T | F | Q | h | onda |
|---|---|---|---|---:|---:|---:|---|
| `enem-ciencias-natureza` | ENEM, área CN | física, química, biologia | 16/12 | 29 | 1.866 | 9,8 | 2 |
| `enem-matematica` | ENEM, área MT | matemática, estatística, mat. financeira | 16/12 | 24 | 1.092 | 9,2 | 2 |
| `enem-ciencias-humanas` | ENEM, área CH | história, geografia, filosofia, sociologia | 16/12 | 17 | 673 | 7,1 | 4 |
| `enem-linguagens` | ENEM, área LC | português, literatura, inglês/espanhol, artes, ed. física | 16/12 | 14 | 369 | 6,1 | 4 |
| `enem-redacao` | ENEM, redação | redação, português | 12/9 | 13 | 200 | 4,8 | 3 |

Objetivos:

- **CN:** resolver as questões de maior frequência (mecânica, eletricidade, ondulatória, estequiometria, soluções, ecologia, fisiologia) com leitura de gráficos e unidades.
- **MT:** proporcionalidade, funções, geometria, estatística descritiva e juros.
- **CH:** Brasil República, Idade Moderna e Contemporânea, geografia física e humana, autores clássicos de filosofia e sociologia.
- **LC:** interpretação de texto, gramática em uso, movimentos literários, língua estrangeira instrumental.
- **Redação:** as 5 competências, repertório, proposta de intervenção, norma culta.

Ajustes manuais necessários:

- **CH:** trocar "Goiás" e "África > Relevo" por "Brasil > Urbanização/Agropecuária" e "Geopolítica".
- **LC:** escolher **uma** língua estrangeira por aluno. A proposta são duas variantes da etapa, ou uma etapa opcional.
- **Redação:** tirar "Redação para concursos".

### Vestibulares

| slug | público | matérias | E/T | F | Q | h | onda |
|---|---|---|---|---:|---:|---:|---|
| `vestibular-tradicional-exatas` | Fuvest, Unicamp, Unesp e similares (discursivas) | matemática, física, química | 16/12 | 29 | 1.845 | 9,8 | 2 |
| `vestibular-tradicional-humanas` | idem | história, geografia, literatura, português | 17/13 | 18 | 636 | 7,3 | 3 |
| `vestibular-federal-seriado` | UFG, UnB, PAS e similares (revisão geral) | mat., fís., quí., bio., hist., geo. | 17/13 | 29 | 1.889 | 10,1 | 3 |

Incertezas:

- O catálogo não distingue estilo de prova (discursiva ou objetiva) e não tem as listas de leituras obrigatórias, que mudam por ano e por instituição.
- As trilhas de vestibular, portanto, são de **conteúdo** e não de banca.
- Uma etapa "Leituras obrigatórias <ano>" depende de fichas de obra que hoje não existem. Há fonte oficial (edital), mas a validade é anual.

### Concursos

| slug | público | matérias | E/T | F | Q | h | onda |
|---|---|---|---|---:|---:|---:|---|
| `concurso-tribunais-tecnico` | técnico e analista judiciário (TRT, TRF, TJ) | português, constitucional, administrativo, civil, proc. civil, RLM, legislação específica | 20/15 | 19 | 410 | 7,9 | 6 |
| `concurso-policial` | PF, PRF, PC, PM | português, penal, proc. penal, constitucional, DH, criminologia, legislação, informática | 21/16 | 24 | 551 | 8,9 | 6 |
| `concurso-fiscal-controle` | Receita, TCs, CGU, fiscos estaduais | tributário, contab. geral e pública, AFO, auditoria, dir. financeiro, governança | 20/15 | 21 | 433 | 8,4 | 6 |
| `concurso-bancario` | BB, CEF, BNB | conhec. bancários, mat. financeira, português, informática, marketing, ética empresarial | 19/14 | 24 | 574 | 8,7 | 6 |
| `concurso-ti` | analista e técnico de TI | BD, redes, eng. software, programação, segurança, governança de TI, SO | 19/14 | 25 | 818 | 9,0 | 5 |
| `concurso-educacao-professor` | professor e pedagogo (redes estaduais e municipais) | didática, pedagogia, leg. educacional, psicologia da educação, inclusiva, gestão escolar | 15/11 | 14 | 617 | 6,8 | 5 |
| `concurso-saude-sus` | base comum dos concursos da saúde | SUS, português, ética, legislação | 10/7 | 9 | 286 | 4,3 | 6 |
| `concurso-militar-carreiras` | carreiras militares (direito militar) | dir. militar, constitucional, português, penal | 14/10 | 15 | 215 | 5,4 | 6 |

Os objetivos seguem o edital-tipo de cada carreira. Antes de publicar, conferir a lista de matérias com 2 editais recentes da carreira, registrados como referência de cobrança e não como fonte de conteúdo.

Ajustes manuais necessários:

- **Bancário:** trocar "Profissões sob análise (finanças)" por "Ética e conduta no SFN". Hoje há 2 etapas de juros, e uma pode sair.
- **Policial:** acrescentar Lei de Drogas, Estatuto do Desarmamento e abuso de autoridade, que entram por legislação específica e dependem de fichas na Onda 6.
- **Saúde:** é curta (7 tópicos). Juntar com `saude-sus-fundamentos` ou mantê-la como "base comum", conforme decisão do dono.
- **Militar:** depende de fichas de dir. militar que hoje não existem (15 novas).

### Ordem de montagem e totais

As multidisciplinares saem na ordem das ondas:

1. Onda 2: `enem-ciencias-natureza`, `enem-matematica`, `vestibular-tradicional-exatas`.
2. Onda 3: `enem-redacao`, `vestibular-tradicional-humanas`, `vestibular-federal-seriado`.
3. Onda 4: `enem-ciencias-humanas`, `enem-linguagens`.
4. Onda 5: `concurso-ti`, `concurso-educacao-professor`.
5. Onda 6: as outras seis de concurso.

Totais: 16 trilhas, 264 etapas, 324 fichas usadas (todas vindas das trilhas de matéria; nenhuma ficha extra), cerca de 127 h de estudo.

## 5. Esforço das trilhas

| item | qtd | humano |
|---|---:|---:|
| completar as 9 existentes que ainda não fecham | 9 | revisão já contada nas fichas, mais 9 × 30 min ≈ 4,5 h |
| trilhas de matéria (65 novas e 1 extensão) | 66 | × 40 min ≈ 44 h |
| multidisciplinares | 16 | × 45 min ≈ 12 h |
| traduções en/es (título, descrição, objetivos, etapas) | 82 | agente; amostra humana de 20%, cerca de 4 h |

Agente montador: cerca de 10 trilhas por sessão, incluindo especificação, metadados, traduções e o ciclo de `build.py` e `validate.py`.

## 6. Pendências que dependem do dono

- **D3:** publicar só trilhas completas.
- **D4:** formato compacto (4–5 etapas) para 18 trilhas de matéria pequena, ou fundi-las em trilhas de área.
- Catálogo: subdividir "Eletricidade" (555 questões numa única folha) e "Conteúdos avançados". Hoje as duas são unidades genéricas em `fisica-enem` e `enem-matematica`.
- Questões: 74 etapas das trilhas existentes têm menos de 20 questões servíveis (todas as 7 de `direito-administrativo-fundamentos`, 14 de `filosofia-enem`, 12 de `sociologia-enem`). Ou se completa o banco, ou a prática-alvo fica em 8.
- 2ª trilha das matérias grandes (geografia 13 unidades fora, matemática 16, literatura 8, biologia 7, artes e ed. física 6 cada): fica para a Onda 7.
