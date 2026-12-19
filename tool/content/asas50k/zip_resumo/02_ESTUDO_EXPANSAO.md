# AprovAura — Mapa de expansão de questões e disciplinas
Data: 18/12/2026 | auditoria somente leitura do Supabase de produção (aura).

## Diagnóstico
- 29.258 servíveis, 29.717 brutas, 82 disciplinas distintas; 29.258 com explicação não vazia. 742 para 30 mil.
- 36 abaixo de 200, 55 abaixo de 300, 72 abaixo de 500. Faltam 1.728, 6.284 e 19.488 respectivamente para cada piso.
- 10.594 servíveis sem banca informada, 10.585 sem instituição informada (não necessariamente sem origem); auditar proveniência legado e evitar duplicatas antes de importar. FGV 6.712 registros com esse rótulo, INEP 3.314, NSB 1.873, Selecon 1.379, CESGRANRIO 858, NCVEC 642; variantes de grafia não consolidadas. Não presumir que todas são questões oficiais.
- Gaps de tópicos finais (<10 questões): Geografia 90/118, Biologia 21/71, Direito Financeiro 18/19, Criminologia 15/16, Direito Militar 11/15, Química 11/41, Espanhol 10/20. A contagem considera questões diretamente associadas ao nó final. Não confundir volume da disciplina com cobertura.

## Inventário completo das disciplinas existentes
| Código | Servíveis | Gap 200 | Gap 300 | Gap 500 |
|---|---:|---:|---:|---:|
| dir_eleitoral | 102 | 98 | 198 | 398 |
| dir_militar | 109 | 91 | 191 | 391 |
| criminologia | 110 | 90 | 190 | 390 |
| dir_internacional_publico | 112 | 88 | 188 | 388 |
| dir_proc_trabalho | 117 | 83 | 183 | 383 |
| politica_comparada | 118 | 82 | 182 | 382 |
| gestao_escolar | 123 | 77 | 177 | 377 |
| redacao_oficial | 124 | 76 | 176 | 376 |
| logistica | 128 | 72 | 172 | 372 |
| dir_consumidor | 131 | 69 | 169 | 369 |
| etica_servico_publico | 131 | 69 | 169 | 369 |
| psicologia_educacao | 133 | 67 | 167 | 367 |
| etica_empresarial | 135 | 65 | 165 | 365 |
| dir_empresarial | 136 | 64 | 164 | 364 |
| educacao_financeira | 136 | 64 | 164 | 364 |
| contabilidade_custos | 141 | 59 | 159 | 359 |
| dir_financeiro | 145 | 55 | 155 | 355 |
| computacao_nuvem | 149 | 51 | 151 | 351 |
| redacao | 153 | 47 | 147 | 347 |
| governanca_ti | 157 | 43 | 143 | 343 |
| arquitetura_computadores | 159 | 41 | 141 | 341 |
| governanca_controle | 159 | 41 | 141 | 341 |
| conhecimentos_bancarios | 165 | 35 | 135 | 335 |
| educacao_inclusiva | 171 | 29 | 129 | 329 |
| dir_proc_penal | 172 | 28 | 128 | 328 |
| adm_materiais | 173 | 27 | 127 | 327 |
| dir_previdenciario | 175 | 25 | 125 | 325 |
| auditoria | 177 | 23 | 123 | 323 |
| contabilidade_publica | 178 | 22 | 122 | 322 |
| direitos_humanos | 179 | 21 | 121 | 321 |
| atualidades | 192 | 8 | 108 | 308 |
| legislacao_educacional | 194 | 6 | 106 | 306 |
| gestao_processos_qualidade | 196 | 4 | 104 | 304 |
| dir_trabalho | 197 | 3 | 103 | 303 |
| dir_tributario | 197 | 3 | 103 | 303 |
| espanhol | 198 | 2 | 102 | 302 |
| dir_penal | 202 | 0 | 98 | 298 |
| dir_ambiental | 209 | 0 | 91 | 291 |
| raciocinio_logico | 215 | 0 | 85 | 285 |
| politicas_publicas | 225 | 0 | 75 | 275 |
| adm_publica | 226 | 0 | 74 | 274 |
| pedagogia | 229 | 0 | 71 | 271 |
| psicologia | 229 | 0 | 71 | 271 |
| dir_civil | 234 | 0 | 66 | 266 |
| ciencia_dados_ia | 236 | 0 | 64 | 264 |
| licitacoes_contratos | 243 | 0 | 57 | 257 |
| marketing | 248 | 0 | 52 | 252 |
| sistemas_operacionais | 250 | 0 | 50 | 250 |
| dir_proc_civil | 269 | 0 | 31 | 231 |
| didatica | 282 | 0 | 18 | 218 |
| artes | 283 | 0 | 17 | 217 |
| saude_publica_sus | 287 | 0 | 13 | 213 |
| matematica_financeira | 291 | 0 | 9 | 209 |
| gestao_projetos | 292 | 0 | 8 | 208 |
| arquivologia | 294 | 0 | 6 | 206 |
| economia | 304 | 0 | 0 | 196 |
| engenharia_software | 316 | 0 | 0 | 184 |
| afo | 319 | 0 | 0 | 181 |
| gestao_pessoas | 319 | 0 | 0 | 181 |
| informatica | 334 | 0 | 0 | 166 |
| seguranca_informacao | 335 | 0 | 0 | 165 |
| logica_programacao | 338 | 0 | 0 | 162 |
| ingles | 349 | 0 | 0 | 151 |
| educacao_fisica | 351 | 0 | 0 | 149 |
| redes | 353 | 0 | 0 | 147 |
| dir_constitucional | 361 | 0 | 0 | 139 |
| legislacao_especifica | 389 | 0 | 0 | 111 |
| dir_administrativo | 392 | 0 | 0 | 108 |
| literatura | 430 | 0 | 0 | 70 |
| banco_dados | 434 | 0 | 0 | 66 |
| adm_geral | 486 | 0 | 0 | 14 |
| filosofia | 486 | 0 | 0 | 14 |
| contabilidade_geral | 542 | 0 | 0 | 0 |
| estatistica | 614 | 0 | 0 | 0 |
| sociologia | 615 | 0 | 0 | 0 |
| historia | 982 | 0 | 0 | 0 |
| portugues | 1093 | 0 | 0 | 0 |
| quimica | 1278 | 0 | 0 | 0 |
| geografia | 1545 | 0 | 0 | 0 |
| biologia | 1737 | 0 | 0 | 0 |
| matematica | 2119 | 0 | 0 | 0 |
| fisica | 2221 | 0 | 0 | 0 |

## 38 disciplinas candidatas (120 no total)
Ausentes como códigos de disciplina no snapshot; podem parcialmente existir como subtópicos. Validar taxonomia e evitar recategorizar/duplicar questões já existentes. Relações internacionais aparece como tópico de política comparada, seguros em educação financeira; segurança do trabalho em direito do trabalho, com escopo diferente de engenharia.
### Saúde (10)
Medicina; Enfermagem; Fisioterapia; Odontologia; Farmácia; Nutrição; Biomedicina; Terapia Ocupacional; Fonoaudiologia; Radiologia.
Fontes prioritárias: ENARE, ENADE, EBSERH, Revalida, concursos hospitalares.

### Engenharias (8)
Engenharia Civil; Engenharia Elétrica; Engenharia Mecânica; Engenharia de Produção; Engenharia de Segurança do Trabalho; Engenharia Ambiental; Engenharia Química; Arquitetura e Urbanismo.
Fontes prioritárias: ENADE, EBSERH administrativa, Petrobras/transpetro, órgãos de infraestrutura.

### Agro e meio ambiente (6)
Agronomia; Medicina Veterinária; Zootecnia; Engenharia Florestal; Geologia; Gestão Ambiental.
Fontes prioritárias: ENADE, concursos MAPA, IBAMA, ICMBio, Embrapa, SGB, órgãos estaduais.

### Serviços e humanidades (6)
Serviço Social; Biblioteconomia; Comunicação Social; Relações Internacionais; Comércio Exterior; Secretariado.
Fontes prioritárias: ENADE, concursos de universidades, CNU, tribunais, órgãos públicos.

### Especialidades (8)
Direito Notarial e Registral; Direito Agrário; Direito Econômico; Direito Digital; Legislação de Trânsito; Perícia Criminal; Turismo e Hotelaria; Conhecimentos de Seguros.
Fontes prioritárias: Concursos de cartórios, procuradorias, DETRAN, perícia, CNU, ENADE e seleções do setor.


## Fontes verificadas para descoberta e pesquisa
| Fonte | URL | Utilidade |
|---|---|---|
| INEP ENEM | https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/enem/provas-e-gabaritos | 1998–2026; verificar regular, PPL e reaplicações; deduplicar cores. |
| INEP ENADE | https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/enade/provas-e-gabaritos | 2004–2026, edições disponíveis; componente específico para novas disciplinas. |
| ENADE 2023 | https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/enade/provas-e-gabaritos/2023 | Agronomia, arquitetura, biomedicina, enfermagem. |
| ENARE 2024 multi | https://mapa-vagas-enare-ebserh.conhecimento.fgv.br/provas-gabaritos-multiuni.html | Residências profissionais; provas e gabaritos definitivos. |
| ENARE 2024 médica | https://mapa-vagas-enare-ebserh.conhecimento.fgv.br/provas-gabaritos-medica.html | Medicina/ especialidades. |
| ENARE 2026 | https://enare2026.conhecimento.fgv.br/provas/ | 136 grupos de provas exibidos; checar disponibilidade de gabarito final. |
| EBSERH 2024 | https://conhecimento.fgv.br/concursos/ebserh24 | Médica, assistencial e administrativa. |
| Revalida | https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/revalida/provas-e-gabaritos | Medicina. |
| PND | https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/prova-nacional-docente/provas-e-gabaritos | Licenciaturas, educação inclusiva, pedagogia, didática, gestão. |
| Encceja | https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/encceja/provas-e-gabaritos | Provas onde disponíveis e gabaritos. |
| PCI Concursos | https://www.pciconcursos.com.br/provas/ | Índice por profissão, órgão, banca, ano; localizar PDFs oficiais. |
| FGV | https://conhecimento.fgv.br/concursos | Concursos, OAB, áreas especializadas; cruzar provas anteriores. |
| CESPE/Cebraspe | https://cdn.cebraspe.org.br/concursos/_antigos/ | Arquivo antigo; filtrar somente múltipla escolha 4/5 alternativas. |
| Vunesp | https://www.vunesp.com.br/ | Concursos e vestibulares, provas/gabaritos por certame. |
| FCC | https://www.concursosfcc.com.br/index.html | Tribunais, fiscal, administração; gabaritos por concurso. |
| CNU | https://www.gov.br/gestao/pt-br/concursonacional/caderno-de-provas-e-gabaritos | Cadernos e gabaritos finais. |
| CFC | https://cfc.org.br/registro/exame-de-suficiencia/ | Contabilidade e auditoria. |
| FUVEST | https://www.fuvest.br/acervo-vestibular/ | 1977–2026 no índice; checar anos faltantes. |
| UERJ | https://sistema.vestibular.uerj.br/portal_vestibular_uerj/busca_rapida/provas_e_gabaritos.html | Acervo histórico desde 1997. |
| ITA | https://vestibular.ita.br/provas.htm | Vestibular; questões objetivas. |
| Escola Naval | https://www.marinha.mil.br/sspm/node/95 | Provas/gabaritos 2020–2026. |
| AcheProvas | https://www.acheprovas.com.br/sobre | Índice secundário e links. |
| Garra | https://garraprevestibular.com.br/vestibulares/provas/ | 489 arquivos anunciados (provas e gabaritos); UFRGS UFSC UFPR UDESC etc. |
| Qconcursos | https://www.qconcursos.com/questoes-de-concursos/provas.php | Descoberta de provas; não replicar banco/comentários proprietários. |
| TEC Concursos | https://www.tecconcursos.com.br/blog/noticias/4-milhoes-questoes-cadastradas-no-tec/ | Benchmark: 4 milhões (07/2026). |
| Gran Questões | https://questoes.grancursosonline.com.br/ | Benchmark: 3 milhões e 125 mil provas anunciadas. |

## Roadmap proposto
1. Asas de Águia: fechar 30k sem sacrificar cobertura.
2. Alcançar 120 disciplinas, mínimo 100 questões servíveis por cada nova; +3.800 líquidas a partir do snapshot.
3. Elevar antigas a 300 (+6.284 desde o snapshot), cobrindo subtópicos finos. Piso 300 antigas + 100 nas novas = 39.342 se os incrementos forem disjuntos.
4. Piso 500 existentes e 100 novas: 52.546 servíveis; para 100 mil, expandir disciplinas e pisos conforme demanda e disponibilidade.
5. Distribuir agentes por acervo e por disciplina. Rodadas 300, dedup global antes de publicar; quantidade publicada líquida é a métrica, não PDF baixado. Não repetir prova por cores, versões, ordem ou formação geral compartilhada.

## Instruções para Claude/Work
- Reconsultar produção e inventário GitHub atual; descobrir arquivos/batches anteriores. Usar apenas leitura até confirmar planos de publicação já autorizados.
- Criar manifesto de provas com órgão, banca, cargo, ano, URL oficial de caderno e gabarito definitivo, licença/termos e status de uso; só importar conteúdo com base de reutilização verificada. Disponibilidade pública não significa permissão comercial. Não copiar comentários proprietários, apostilas pagas ou bases comerciais. Usá-las como índice e localizar fonte autorizada; quando necessário, pedir autorização/licença.
- Questões oficiais reais, múltipla escolha de 4/5 alternativas, uma correta, excluindo anuladas, formatos certo/errado e discursivas. Não converter certo/errado. Não fabricar enunciado ou gabarito. Explicações individuais originais validadas, com lei/data quando aplicável. Manter figuras, textos associados e fórmulas quando indispensáveis e licenciados; reter os itens incompletos.
- Dedup por identidade oficial e hash de enunciado + alternativas normalizadas, correspondência com opções reordenadas; confrontar legado, lotes e traduções. Tratar legislação histórica ou desatualizada em separado, não apresentar como vigente.
- Criar disciplinas/tópicos conforme catálogo, categorias, visibilidade no app e traduções PT/EN/ES conforme arquitetura; validar interface e consultas. Não criar categoria vazia sem um lote piloto.
- Publicar apenas após revisão, em lotes idempotentes, com backup/rollback, checks e contagem real de servable_questions. Relatar números antes/depois por matéria, novas matérias, rejeitadas, motivo, fontes e prioridades da rodada seguinte.
- Propostas de disciplinas e metas são recomendações; não foram feitas alterações em produção; permissões/licenças dos acervos não foram auditadas individualmente.

