# Pendências de revisão humana (30/11/2026)

Nada abaixo conta como apto até um especialista humano aprovar. Nenhuma revisão foi simulada.

## 1. Aguardando revisão especializada: 896
| Matéria | n |
|---|---|
| afo | 81 |
| dir_eleitoral | 58 |
| dir_consumidor | 55 |
| dir_ambiental | 53 |
| direitos_humanos | 47 |
| dir_proc_civil | 46 |
| dir_penal | 40 |
| gestao_escolar | 37 |
| dir_previdenciario | 36 |
| legislacao_especifica | 36 |
| dir_trabalho | 35 |
| legislacao_educacional | 32 |
| dir_empresarial | 32 |
| educacao_inclusiva | 32 |
| dir_administrativo | 31 |
| saude_publica_sus | 31 |
| dir_constitucional | 30 |
| contabilidade_publica | 30 |
| dir_tributario | 28 |
| dir_proc_trabalho | 27 |
| dir_proc_penal | 23 |
| dir_internacional_publico | 23 |
| dir_civil | 20 |
| licitacoes_contratos | 18 |
| etica_servico_publico | 13 |
| redacao_oficial | 2 |

## 2. Publicáveis bloqueadas por fonte/qualidade: 483
Critério refinado em 30/11 (aprovado pelo dono): itens de cálculo, gramática, idiomas e conceito consolidado, sem referência normativa nem fato/atribuição/norma na nota, com parecer aprovado, bons distratores e explicação ≥4, dispensam fonte externa. As demais exigem verificação com fonte oficial.
| Tipo | n |
|---|---|
| fato/atribuição/norma na nota ou matéria factual | 376 |
| com referência normativa | 107 |

## 3. Em aberto (sem decisão): 91
| Matéria | n |
|---|---|
| contabilidade_publica | 40 |
| quimica | 20 |
| marketing | 11 |
| psicologia | 7 |
| dir_proc_trabalho | 5 |
| afo | 2 |
| contabilidade_custos | 2 |
| adm_geral | 1 |
| fisica | 1 |
| filosofia | 1 |
| politica_comparada | 1 |

## 4. Externos (aprovados só por IA, nenhum humano)
Lotes 01–03, 38 discursivas adaptadas, 26 transcrições KS2 corrigidas: exigem aprovação humana + liberação (`tool/content/liberacao`) + licença. ENEM: protocolo Inep pendente, nada baixado.

## 5. Atualização 01/12/2026: revisão por agentes
As 896 (seção 1) e 483 (seção 2) passaram pelo protocolo `revisao-agentes-v1` (R1 especialista + R2 cego + R3 nas divergências; sempre `revisor_tipo=agente_ia`, não é revisão humana). Aprovadas e promovidas: 1.241. Remanescentes: 102 `revisao_humana` (sem fonte local), 78 `reescrita`, 13 `rejeitada`. Detalhe: `REVISAO_AGENTES_2026-12-01.md` e `REVISAO_AGENTES_TABELAS.md`.

## 6. Atualização 01/12/2026 (rodada 2, protocolo `revisao-agentes-v2`)
Escopo: 205 questões (78 reescrita, 102 revisao_humana, 25 rejeitadas do lote 0022). R1 especialista com fontes web (cache em `tool/content/legis/cache/web/`, índice `indice.jsonl` com URL, data e sha256), R2 cego em todas as aprovadas, R3 em 1 divergência (tributario-004: resolveu a favor). Sempre `revisor_tipo=agente_ia`.
- Resultado: corrigida_aprovada 136, aprovada 23 (159 promovidas no lote `acervo-20261201-r006`), revisao_humana 36, rejeitada 9, reescrita 1. `questions` 10.501 -> 10.660; registro 1.640 decisões (1.435 v1 + 205 v2).
- Das 78 reescritas: 73 aprovadas após novos distratores, 5 seguem humanas (AFO-035 regra de ouro/ADI 2238, contab. pública-024 MCASP, FGC-007, governança TI-038, logística 027/028 Incoterms pago).
- Das 102 humanas: 71 aprovadas com texto literal de fonte (EUA/ONU 28, PNE atualizado 8, SV 22/56, CTN, etc.), 31 pendentes.
- Lote 0022: 15 de 25 reescritas e aprovadas; 9 de Ética Empresarial seguem rejeitadas (dependem de texto-base ausente, opinião, distratores caricatos) e 1 humana.
- Achados de vigência: o PNE (Lei 13.005/2014) foi prorrogado até 31/12/2025 e sucedido pela Lei 15.388/2026; os 8 itens foram reescritos sobre o plano vigente. CTN art. 151 e 150 §§5º-6º alterados pela LC 236/2026 (tributario-004/006 delimitados). CET: Res. CMN 3.517 revogada pela 4.881/2020. CF art. 198 alterado pela EC 140/2026.
- Ainda pendentes (46 itens fora de produção): Ética Empresarial 9 rejeitadas; Psicologia da Educação 8, Sociologia 4, Português (literatura) 4, Didática 3, Pedagogia 2 (sem texto literal de fonte reconhecida); Direitos Humanos 5 (DUDH só em tradução UNICEF / vigência normativa não confirmada); Redação Oficial 3 (Manual da Presidência atrás de captcha); Logística 2 (Incoterms ICC pago); demais 8 isolados (AFO, contab. pública, economia, criminologia, bancários, governança TI, +1 reescrita estat_econ-044).
- Amostra com correspondência de letras antes/depois do embaralhamento: `AMOSTRA_REVISAO_AGENTES_R2.md`.
- Reverter: `REVISAO_ST=tool/content/state/revisao_agentes_r2 REVISAO_PROTO=revisao-agentes-v2 REVISAO_LOTE0=6 python tool/content/integracao/revisao_agentes_promocao.py prod reverter` NÃO é seguro: o lote r006 é compartilhado com 1 questão residual de outra sessão (L2-humanas_ex-033). Reverter por id: `content_unpromote` das 159 questões de `state/revisao_agentes_r2/promocao.json` (ids determinísticos) e apagar `content_review_registry where protocolo='revisao-agentes-v2'`. Backup: `C:\dev\aura-backups\20261201_revisao_r2\` (MANIFESTO.json). Questões antigas e da rodada 1: md5 idêntico antes/depois.

### 6.1 Quarentena por evidência indireta (01/12/2026, após a rodada 2)
- 35 questões promovidas receberam flag `evidencia_indireta` (severidade média; migration `20261225000100`), 15 delas em **quarentena** (fora de `servable_questions`, sem apagar nada): tributario-004 (§§5º-6º do CTN lidos só pelo R1), politica_comparada-023 (Senate Manual 2024), criminologia-083 (ADPF 347 só em notícia do STF), conhecimentos_bancarios-014 (Pix só em inglês) e -017 (Res. CMN 4.881 sem confirmar alterações), adm_arq-017 (Plano Diretor fora do gov.br), gestao_lic-008 (ADI 6890 só ementa/tese) e 8 de Política Comparada lidas só na Constitution Annotated (035, 054, 056, 058, 059, 060, 061, 079; decisões primárias em supremecourt.gov/loc.gov deram 403/404). Os 20 restantes só têm flag aberta (APA Dictionary não oficial, SIPOC/BPMN, política pública, Citizens United por sinopse oficial). Lista com question_id: `tool/content/state/revisao_agentes_r2/flags_evidencia_indireta.json`. Sair da quarentena: mudar `estado` da flag.
- `antigas` 2.609 -> 2.608: a sessão de conciliação aposentou 1 questão antiga duplicada (`d4ace74e-8027-59b7-9746-20025ebc8857`, provenance `aposentada`, 20:08 UTC, antes do meu backup); ela deixou de contar como "sem provenance". Nenhuma questão foi apagada (comparação com o backup).
