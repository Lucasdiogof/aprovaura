# AprovaAura: roadmap geral

Atualizado em 29/11/2026 (nova ordem de prioridades). Página para ler no navegador (sem abrir Markdown): `python tool/qa/roadmap_html.py` e abrir http://127.0.0.1:8090 . Conteúdo/acervo tem roadmap próprio em `docs/content/ROADMAP_EXPANSAO.md`.

Legenda dos estados: **Concluído** (feito e homologado), **Em andamento**, **Pendente** (planejado, não iniciado), **Pausado** (decidido adiar, trabalho preservado), **Bloqueado** (depende de terceiro ou decisão do dono).

## Decisão de produto 11/12/2026: plataforma educacional completa (decisão do dono)
O AprovAura deixa de ser só banco de questões. O aluno deve poder aprender teoria, resolver questões e simulados, seguir trilhas, memorizar com flashcards, revisar por repetição espaçada, acompanhar progresso e dificuldades e estudar fórmulas e resumos, para ENEM, vestibulares e concursos, tudo integrado e **sem prejudicar quem só quer questões** (abas e recursos aparecem só conforme a disponibilidade real; Questões continua sendo a aba padrão).
- Divisão: a frente técnica (app, banco, importadores, validadores, testes) fica no repositório; a produção de conteúdo (fichas, flashcards, traduções, trilhas) vem de sessões Work/ChatGPT pelos contratos em `tool/content/learning/contratos/` e pelo pacote em `tool/content/learning/pacote/`.
- Estado e plano: `docs/learning/plataforma/` (arquitetura de flashcards e revisão espaçada, integração, auditoria de outros recursos, procedimento de implantação). Teoria e trilhas: branch `feat/learning-theory-and-trails` (migration `20270110000100` NÃO aplicada em produção; nada publicado).
- Regras que continuam: só `aprovada` por humano publica; `revisada_ia` não é revisão humana; migrations só com autorização; mesmo catálogo e mesmo gate (`content_access_ok()`) das questões.

## Em andamento: prioridade atual, expansão educacional (ordem definida em 29/11/2026)
1. **20 mil ou mais questões únicas e publicáveis**, sem contar duplicatas, versões antigas, rejeitadas nem traduções (números reais no painel abaixo).
2. Cobertura das **82 matérias** (16 existentes + 66 novas; inventário local `tool/content/curriculum/curriculum.json`; o "75" era o plano anterior, 16 + 59) e dos **617 tópicos curriculares**.
3. Expansão dos **geradores determinísticos** (famílias certificadas), usando só a assinatura Claude Max, sem API e sem custo extra.
4. **Teorias e trilhas** de aprendizagem.
5. **Traduções** PT/EN/ES (traduções não contam como questões novas).
6. Depois da expansão: integração dos novos conteúdos ao app e abas ENEM, Vestibulares e Concursos.
7. **Login com Google e Apple: obrigatório antes da homologação geral.**

Regras permanentes da expansão (29/11/2026):
- **Um especialista por matéria**, existente ou futura (78 matérias = 78 especialistas próprios + 10 transversais = 88 agentes; `esp-dir_financeiro` separado de `esp-afo`; agrupamento só com autorização expressa, ver `AGRUPAMENTOS_AUTORIZADOS`). Teste de integridade `tool/content/agents/test_agents.py` + `auditoria_agentes.py` cruza currículo, lotes, legado, geradores, app e planos. Matéria nova exige criar ou associar o agente. Mapa: `docs/content/agentes/MAPA_MATERIA_ESPECIALISTA.md`.
- **Embaralhamento determinístico por código** das alternativas (legado, autorais, geradas, recuperadas, traduzidas), sem tokens; posicionais sinalizadas; relatórios de distribuição e alertas em `docs/content/DISTRIBUICAO_GABARITOS.md`; testes de regressão no pipeline. Detalhes e plano do app: `docs/content/EMBARALHAMENTO.md`.
- **Preflight de fontes antes da autoria normativa** (`tool/content/fontes/`): cache SQLite local (hash, origem, data, versão, trechos por artigo/página), 53+ documentos oficiais; tarefa sem fonte vira `bloqueada_fonte` sem gastar tokens (`assinatura.py reservar/desbloquear`). Pendências de download manual: `python tool/content/fontes/fontes.py manual` (MCASP integral, Atlas da Violência 2025, página do Centro de Estudos do Planalto).
- **Viés de redação das alternativas**: auditoria `pipeline/vies_alternativas.py` (legado 58% correta+longa; absolutos só nos distratores); regras em `PROTOCOLO_ESPECIALISTA.md`; corrigir a causa nos templates, sem igualar comprimentos e sem recuperar todo o legado.
- **Resolução cega v2**: concordância só vale com evidência proporcional (análise por alternativa, cálculo reproduzível, dispositivo, dúvidas estruturadas) — `run.evidencia_ok`.
- **Pista de posto numérico nas famílias geradoras** (achado de 29/11): em 158 de 197 famílias a correta ocupa sempre (ou quase) o mesmo posto por valor entre as 4 alternativas (ex.: `juros_compostos` sempre o 3º menor). O embaralhamento não corrige isso. `geradores/posto_numerico.py` mede e passa a ser gate das famílias novas; reparo das legadas é frente própria (pool de distratores com erros que dão valores menores e maiores), priorizada pelo volume de questões geradas, com nova revisão e recertificação.

Restrições: nada em produção, nada publicado, nenhum push, nenhuma chamada de API paga. Revisão humana especializada segue exigida (jurídico/contábil).

## Inventário do acervo (30/11/2026)
- Matérias: **16 existentes + 66 novas = 82**. Questões: **2.609 em produção** + **6.650 novas aptas** (último inventário) = **9.259 aptas**. Nenhuma importada; nada publicado; ENEM comercial aguarda Inep (protocolo 2026103072210).

## Privacidade: vínculo com professor x compartilhamento de desempenho (30/11/2026) — APLICADO em produção, aguardando homologação
- Migration `20261213000100` aplicada em 30/11 (backup das funções e snapshot de integridade em `C:\devura-backups61130_study_sharing`; vínculos, assinaturas, professores e comissões idênticos antes/depois).
- App: o aluno vê só o card "Professor indicador" (no Perfil, abaixo de Matérias em foco, enquanto não houver professor; depois só em Minha conta); a chave de compartilhamento foi REMOVIDA da interface (30/11); proteções ficam no backend. Professor vê só: rótulo pseudônimo, data do vínculo, situação da assinatura e comissões. Nome, usuário, e-mail e desempenho só com elegibilidade verificada + autorização do aluno. Autodeclaração de idade NÃO basta; idade desconhecida bloqueia.
- Elegibilidade só por `admin_set_sharing_eligibility` (auditado). Ninguém tem elegibilidade hoje: compartilhamento individual bloqueado para todos. Critério/método de verificação: **decisão pendente do dono/advogado** (sem documentos, data de nascimento nem serviço pago). Portal administrativo mantém os dados necessários (suporte, financeiro) com restrição e auditoria.
- Documento: `docs/PRIVACIDADE_COMPARTILHAMENTO_PROFESSOR.md`. Minutas legais sincronizadas (não publicadas).

## Login Google e Apple (30/11/2026) — implementado localmente, NÃO homologado
- **Apple ATIVADA (30/11):** provedor Apple ligado no Supabase de produção (Client IDs Services+Bundle; client secret JWT ES256 gerado do cofre, validado junto à Apple, expira em 29/04/2027 — renovar antes); botão Apple habilitado por padrão no app. **Deploy Web feito (30/11)** pelo workflow manual (build com Cadastro social, card Professor indicador, e-mails). Falta homologação real Apple (iOS nativo/Web), criar senha, recuperação e exclusão de conta com contas suas.
- **E-mails de autenticação padronizados (30/11, em produção):** 13 templates PT/EN/ES com logo, botões/código destacado, validade correta (1 hora = `mailer_otp_exp` 3600 s; antes diziam 6 horas), orientação "não fui eu" e rodapé. Cobrem confirmação, recuperação (e convite de professor), reautenticação (criar/alterar senha), magic link, convite, troca de e-mail e 7 notificações de segurança. Assunto sem código. Versionados em `supabase/templates/` (`build_templates.py` gera, `apply_templates.py` valida e envia). Remetente, SMTP Resend e segurança inalterados. As 7 notificações de segurança foram ATIVADAS em produção (30/11) com os templates personalizados; só as 7 flags mudaram (SMTP, remetente, idiomas e segurança intactos; backup em `C:\devura-backups61130_study_sharinguth_config_antes_notificacoes.json`). Pendente: observar o primeiro envio real de cada tipo (a documentação do Supabase não descreve gatilhos nem duplicidade; análise abaixo no relatório da sessão). Backup da configuração anterior em `C:\devura-backups61130_study_sharing`. Falta conferir o e-mail de reautenticação real (criar senha).
- **Homologado na Web em produção (30/11, conta Oblivion, leitura do banco):** cadastro Google concluído; nome e usuário persistidos; identidade Google verificada; 1 conta (sem duplicatas de conta ou usuário); aceite da política vigente (`privacy 2026-09-28`, origem signup); vínculo com a professora (`SAMPROF`, origem signup) com histórico registrado; cadastro social marcado como concluído. Sem teste grátis (modelo comercial desativado, como esperado).
- **Ainda NÃO homologado:** exibição de nome/usuário em Minha conta (conferir na tela), criar senha (conta sem senha, correto até criar), Google Android/iOS, portal, Apple (desativada).

- ~~Foco do app: só questões~~ **SUPERADO em 11/12/2026** (ver "Decisão de produto 11/12"). Expansão de questões encerrada (9.259 aptas).
- Implementado: "Continuar com Google/Apple" em Entrar e Criar conta (Android, iOS e Web; nativo Apple/iOS e Google/Android, OAuth PKCE nos demais), vinculação segura ao mesmo `user.id`, "Contas conectadas" em Minha conta, cancelamento sem travar, deep link `com.lucasdiogof.aprovaura://login-callback`, pt/en/es, tema claro/escuro. Compila em Web e Android (debug); iOS não compilável neste Windows.
- Segurança: migrations locais `20261211000100_social_login.sql` e `20261211000200_apple_signin_tokens.sql` (prova de e-mail do provedor, guarda anti pré-sequestro, trial por identidade estável com hash e retenção, inclusive "Ocultar meu e-mail"). Testadas só em Postgres local (41 asserções) — NÃO aplicadas em QA/produção.
- Concluído nesta rodada: nome pré-preenchido no onboarding; revogação do token Apple na exclusão (`apple-token-store` + `delete-account`, Deno 3 testes, não testado contra a Apple real); 5 falhas antigas da suíte corrigidas (fake de auth desatualizado; cards da grade de Práticas cortavam texto — altura recalculada e viewport de teste ajustado); suíte completa 1223 testes verdes.
- Credenciais externas já criadas e no cofre (sem valores no repositório): chave Apple Sign in, Services ID, cliente Google Web e 4 clientes Android (debug, upload, Play atual, Play anterior); `GOOGLE_WEB_CLIENT_ID` no `env.json` local. Falta o Supabase (provedores desligados).
- **Achado com GoTrue real (30/11):** autoconfirm tornava a prova `otp` falsa; corrigido e coberto por `real_gotrue_test.py` (12 verificações). QA = produção (um único projeto Supabase). Ver `docs/AUTH_SOCIAL_HOMOLOGACAO.md`.
- **Produção (30/11 noite):** confirmação de e-mail ligada, migrations de login social aplicadas, provas falsas revogadas, funções Apple implantadas, Private Email Relay concluído e **Google ATIVO** (Apple ainda desligada). Build local de homologação (Web 127.0.0.1:8099 e APK debug); testes reais do Google pendentes do dono. Ver `docs/AUTH_SOCIAL_HOMOLOGACAO.md` §10-11.
- **Cadastro social corrigido (30/11):** migration `20261211000300` APLICADA em produção (integridade idêntica antes/depois): conta só-Google/Apple nasce pendente e só conclui com nome, usuário e aceite dos termos (servidor + roteador + funções de pagamento). Mesmas regras do cadastro por e-mail (sem faixa etária nova). Minha conta simplificada: sem Contas conectadas; Professor (vincular uma vez, sem comissão retroativa); Segurança com Criar/Alterar senha (mesmo user.id). Allow manual linking DESLIGADO. Apple segue desativada. Ver `docs/AUTH_SOCIAL_HOMOLOGACAO.md` §12-13.
- Pendente do dono (histórico): configurar Supabase (QA primeiro; ver `docs/AUTH_SOCIAL.md` §9), autorizar migrations em QA/produção, decidir ligar confirmação de e-mail (avaliação em `docs/AUTH_SOCIAL.md` §5), agendar purge de hashes e atualizar política de privacidade, homologar nas 3 plataformas. Passo a passo, ordem segura e rollback em `docs/AUTH_SOCIAL.md`.

## Encerramento da etapa de expansão (30/11/2026)

- **Meta revista:** 10 mil deixou de ser obrigatória; etapa encerrada com **9.259 aptas** (2.609 produção + 6.650 novas publicáveis). Publicadas em produção: 0.
- ~~**Escopo do app:** apenas questões~~ **SUPERADO em 11/12/2026** pela decisão de produto abaixo.
- **Gate de fontes refinado** (aprovado pelo dono): cálculo/gramática/idiomas/conceito consolidado dispensam fonte externa se objetivamente verificáveis; normativas, fatos específicos e atribuições continuam bloqueadas (476 bloqueadas de fonte; 483 no total).
- **Reparos:** 9 rótulos de dificuldade corrigidos por Python e reativados. Demais "ajustar" e 91 em aberto ficam pendentes (custo/benefício).
- **Pendências humanas:** `docs/content/PENDENCIAS_REVISAO_HUMANA.md` (896 aguardando especialista, bloqueadas, externos, ENEM). Caminho: `docs/content/CAMINHO_10MIL.md`.
- Preservados: 82 matérias/especialistas, acervos externos, preparação ENEM. Sem novos lotes, geradores, auditorias gerais ou lotes externos. Próxima etapa a definir pelo dono.

## Rodada de qualidade (iniciada em 30/11/2026; prioridade vigente)
Decisão do dono: **pausar autoria e novas famílias geradoras; não abrir lote-0022**; especialistas atuam como revisores/curadores; qualidade > volume; externos são frente principal; meta de 20 mil continua, sem geração em massa até concluir esta rodada.
- **Contagem após bloqueios:** 8.663 (fim do lote-0019) +822 (0020) +248 (0021) = 9.733 → −589 bloqueadas por qualidade = **9.144 aptas** (45,7%). Bloqueio sem apagar: `tool/content/state/qualidade_bloqueios.json` (gerado por `qualidade/gerar_bloqueios.py`; lido por `pipeline/canonica.py`). Motivos: 562 com referência obrigatória não verificada, 20 com cega invalidada, 7 com erro/artificial/descarte na auditoria.
- **Cega com justificativa automática:** só a de marketing (49 justificativas, 32 itens; padrão "(alternativa N: …)"); nenhum outro lote tem o padrão. Itens afetados bloqueados até nova resolução cega real. Limite: outros preenchimentos automáticos com forma diferente não seriam detectados por esse padrão.
- **Auditoria geral (amostra estratificada, seed fixa; 328 itens somando a anterior):** ver `docs/content/PAINEL_QUALIDADE.md` e `tool/content/state/auditoria_geral/`. Padrões: legado de produção fraco (~50% com problema em 100 itens; correta mais longa em 67%; 18/18 "difícil" inflados), geradores com explicação-modelo e moldes repetidos (famílias suspeitas listadas em `resumo_B.md`), autorais recentes com distratores caricatos/absolutos e rótulo de dificuldade inflado. Sem erro factual confirmado (sem conferência em fonte oficial). Taxas NÃO extrapoláveis.
- **Triagem mecânica do legado (produção intocada):** `qualidade/triagem_legado.py` → `state/legado_triagem.json` (334 itens com ≥2 sinais de forma).
- **Reparos:** 312 itens "ajustar" (0019: 88, 0020: 104, 0021: 120): só 15 são puramente cosméticos; ~230 têm distratores/pistas e ~100 têm problema de conteúdo. Decisão: reparar só o que não equivale a escrever questão nova; descartar o resto. NÃO feito ainda. `concurso_pena`: nenhum item publicável da família (recertificação pendente só bloqueia uso futuro). Arquivologia (47), ética empresarial e sociologia retidas: pendentes.
- **Externo:** KS2: 26 transcrições corrigidas contra os PDFs oficiais (hash conferido) em `externo/staging/ks2_corrigido.jsonl` (6 usam `<u>`: confirmar renderizador); lote 01 (97) e lote 02 em curadoria com descarte prévio por relevância.
- **ENEM:** preparação local; controle de liberação em `tool/content/liberacao/`; protocolo Inep pendente ≠ autorização; perfis de extração/cruzamento ainda não feitos.
- **Teorias/trilhas:** pacote adicional do ChatGPT Work a caminho; pipeline existente a preparar para receber (não duplicar).

## Pausa em 30/11/2026 (retomar quando o dono pedir)
Nova ordem (30/11): 1) consolidar lotes 0020/0021; 2) testes, falhas e revisões; 3) integrar acervos externos v1/v2; 4) auditar qualidade autoral; 5) integração técnica do ENEM (somente local, bloqueada); 6) teorias, trilhas, traduções; 7) autoria nova só para lacunas relevantes. Sem novos lotes de autoria.
- **Lote-0020:** gates feitos (822 publicáveis, 157 rejeitadas, 21 em revisão). Itens "ajustar" viraram rejeitados; reparo pendente.
- **Lote-0021 (consolidado em 30/11):** 4 matérias no pipeline (marketing, psicologia, política comparada, filosofia): cegas e revisões independentes feitas; gates rodados: 248 publicáveis, 132 rejeitadas (inclui ~120 "ajustar" ainda sem reparo), 20 em revisão. Ética empresarial e sociologia RETIDAS em `autoria_retidas/` (auditoria); literatura/inglês/estatística/espanhol adiados. Ressalvas: cega de marketing teve 49 justificativas completadas automaticamente; fatos dos EUA/CF/88/atribuições de autores sem conferência em fonte; tudo exige revisão humana.
- **Auditoria autoral:** `docs/content/AUDITORIA_QUALIDADE_AUTORAL_2026-11-30.md` (68% aprováveis; 41% óbvios/ridículos no 0021; absolutos nos distratores; rótulo difícil inflado; lotes de gerador com pouca variedade).
- **Externo:** 11.294 coletadas; lote 01 (97 obj.): 66 aprovadas IA, 31 retidas; custo ~4 mil tokens/aprovada; nenhuma aprovação humana; nada publicável. Controle central de liberação em `tool/content/liberacao/` (tudo bloqueado).
- **ENEM:** pacote preparatório conferido (40 hashes), protocolo Inep 2026103072210 aguardando (NÃO é autorização); só metadados; nada baixado. Mapeamento do app em `docs/content/COMPATIBILIDADE_APP_MULTI_ALTERNATIVAS.md` (33–40 dias úteis; RLS aberta em `questions`). Falta: perfis de extração, correção das 26 transcrições KS2 do v2, decisões do dono (dependências Flutter, bucket).
- **Pendências:** reparos dos ajustar (0019/0020), 47 de Arquivologia, recertificar `concurso_pena`, `sus_indicadores` (RIPSA), teorias/trilhas/traduções, famílias de arredondamento.

## Concluído

### Parceria com professores: homologada ponta a ponta no QA local (29/11/2026)
Teste automatizado `tool/qa/e2e_parceria.py`: **66 verificações, 0 falha** (JWTs reais, funções locais, e-mails no Mailpit, dados fictícios, nenhum pagamento real). Conferido também no navegador (portal do professor, portal admin, link de indicação).

| Área | Homologado |
|---|---|
| Administração | cadastro de professor pela função, nome de usuário obrigatório e único, comissão padrão de 50%, link/código exclusivo, ativar/desativar/reativar, dados do professor |
| Professor | e-mail de convite com botão (sem código, validade de 6 horas), tela de criar senha, login no portal, acesso Premium como parceiro ativo (sem teste de 3 dias), link de indicação, lista de alunos, estatísticas, histórico de comissões e repasses |
| Aluno | link `/?ref=CÓDIGO` com professor pré-selecionado, cadastro com indicação automática, escolha manual do professor, cadastro sem indicação, teste gratuito de 72 horas, vínculo correto, respostas registradas |
| Financeiro (simulado) | mensal R$ 19,90 (comissão R$ 8,45) e anual R$ 190,00 (comissão R$ 80,75) sobre o líquido, comissão registrada uma vez, repasse manual com chave de idempotência, repasse acima do saldo recusado, expiração fecha o acesso, desativar o professor não apaga comissões |
| Segurança | professor não vê aluno de outro parceiro, não acessa nada administrativo, aluno não acessa financeiro, tabelas financeiras e Pix só por RPC autorizada, aluno não registra pagamento, estatísticas só de quem consentiu (adultos), e-mail do aluno não aparece ao professor |

Correção feita nesta homologação: o link de indicação `/?ref=CÓDIGO` abria "Page Not Found" na web; agora cai no login com o professor já selecionado.

### App do aluno
- Cadastro, login, recuperação de senha por código, onboarding, perfil e exclusão de conta, em português, inglês e espanhol, tema claro e escuro.
- Estudo: Praticar (matérias, tópicos, questões), prática rápida, simulado, revisar erros, favoritos, progresso, XP e sequência de dias.
- Resposta salva localmente e reenviada em segundo plano, sem mensagem de erro.
- Praticar: descrições completas, cards do mesmo tamanho, adaptados a fontes grandes.
- Redação com correção por IA multi-provedor (Groq e Cloudflare, com fallback): homologada tecnicamente, **desligada**.

### Plataforma
- Supabase de produção com RLS, Edge Functions, auditoria de segurança, templates de e-mail, SMTP.
- Web em aprovaura.lucksrei.com. QA local com Supabase, Mailpit e build web.
- Pagamentos: Mercado Pago (cartão recorrente, webhook) homologado em sandbox; Apple StoreKit e Google Play homologados em teste; conciliação, comissões e estorno com testes de banco.

## Pausado (retomar em outro dia; nada foi descartado)
- **Homologação comercial e testes manuais do portal de parceiros.** A homologação automatizada (66 verificações) e as correções feitas ficam preservadas; faltam o ensaio com a professora real em produção e o fluxo de aluno pelo app instalado.

## Pendente
- **F1: login com Google e Apple (obrigatório antes da homologação geral)** e pergunta de indicação por professor no primeiro acesso.
- Integração dos novos conteúdos ao app e abas ENEM, Vestibulares e Concursos (depois da expansão), **incluindo o embaralhamento das alternativas no app**: ordem sorteada por tentativa, estável durante a tentativa/simulado e offline, resposta registrada pelo id estável da alternativa, feedback e explicação na ordem exibida (plano em `docs/content/EMBARALHAMENTO.md`; precisa de migration e testes).
- F2 (APLICADO em produção em 30/11/2026, autorizado pelo dono): método de recebimento do professor = Pix (só a chave; tipo detectado no servidor) ou conta bancária (banco, agência, conta+dígito, tipo, titular e CPF/CNPJ do titular, que pode ser outra pessoa). Migration `20261212000100_partner_payout_method.sql` aplicada, Edge Function `admin-provision-partner` implantada; a assinatura antiga de `admin_promote_partner` ficou como adaptador (sem janela de incompatibilidade). Backup prévio em `C:/Users/lucas/backups/aura-2026-11-30-pre-payout`. Falta: homologação do portal pelo dono (cadastro com Pix e com conta, edição, mensagens de erro, vínculo do aluno) com build local; Web/portal publicados NÃO foram atualizados.
- Páginas legais do site (preparadas em 30/11/2026, NÃO publicadas): minutas `docs/legal` atualizadas com login Google/Apple, senha, recuperação e revogação do token Apple; páginas geradas por `python tool/legal/build_site_pages.py` em `docs/site-lucksrei/projects/aura/{privacy,terms}` (pt/en/es). Bloqueio de publicação: `--check` falha enquanto houver `[PENDENTE-...]` (endereço, prazos fiscal e de aceites, transferência internacional, menores, parecer de IA).
- Cadastro social: `complete_social_signup` com upsert aplicado em produção (migration `20261212000200_social_signup_profile_upsert.sql`; a 0300 voltou ao texto original já aplicado). Cadastro da conta de teste da Oblivion reaberto (mesmo user.id, aceites legais e auditoria preservados); falta o dono refazer o cadastro e conferir nome/usuário.
- Links de app/universal links para o botão do e-mail de convite (hoje abre só o site).
- Professor já indicado como aluno e depois promovido a parceiro mantém o vínculo antigo.
- Cron de conciliação (`pg_cron`/`pg_net`): agendar só na ativação.
- Compartilhamento de estatísticas para alunos menores de idade: liberado em 01/12 (migration 20261229) mediante autorização aplicável (`guardian_consent` verificado); falta o fluxo de coleta da autorização do responsável e parecer jurídico.

- **Ouvir a pergunta (acessibilidade)** — IMPLEMENTADO em 14/12/2026 (commit local), falta validar no aparelho/emulador (voz real, TalkBack, iOS). Decisão do dono: voz nativa via `flutter_tts` 4.2.5, sem custo, sem backend. Botão de alto-falante na linha de progresso da questão (componente compartilhado `MultipleChoiceView`: Praticar, Trilhas, Revisão de erros, Favoritos, catálogo, dossiê; e no Simulado), gratuito e sem limite. Lê enunciado e alternativas na ordem exibida, nunca gabarito/explicação; para ao trocar de questão, responder, sair/cobrir a tela, ir para segundo plano ou iniciar outra leitura (uma voz por vez). Código: `lib/core/tts/` (normalizador `speech_text_normalizer.dart` pt/en/es: Markdown, HTML, LaTeX, potências, raízes, frações, símbolos, unidades, abreviações jurídicas, URLs; `speech_controller.dart`; `flutter_tts_engine.dart`), `lib/shared/widgets/speak_question_button.dart`; Android ganhou `<queries>` TTS_SERVICE. Limitações: o idioma lido é o do app (a questão não informa se veio em fallback para português); na Web o botão fica oculto; qualidade da voz depende do aparelho; letras das alternativas ("Alternativa A") podem soar diferentes por voz; leituras de LaTeX aninhado são preservadas, não interpretadas. Rota B (áudio em nuvem) segue OPCIONAL, só com demanda.

## Bloqueado (depende do dono ou de terceiro)
- Endereço do responsável, idade mínima e revisão jurídica dos Termos e da política de menores.
- Mercado Pago de produção e um Pix real de valor mínimo.
- Apple: nova versão com assinaturas enviada à revisão. Google Play: base plans e compra de teste com segunda conta.
- Lojas: conta de revisão, Data Safety, App Privacy, classificação etária, screenshots, envio das versões.
- Correção por IA: parecer jurídico e confirmação do plano da Cloudflare antes de ligar.
- Decisão final de ativação: monetização, e-mail obrigatório e versão mínima.

Lista detalhada das ações do dono: `docs/qa/PENDENCIAS_DO_DONO.md`. Desligado de propósito até a decisão: monetização, confirmação obrigatória de e-mail, provedores de pagamento, correção por IA, deploy automático (`docs/release/PLANO_ATIVACAO_COMERCIAL.md`).

## Acervo e objetivos (01/12/2026)
- **Produção:** 10.500 questões (todas servíveis), 82/82 matérias com questão, 993 nós. Cobertura: ENEM 4.572, Vestibulares 5.271, Concursos 6.730 (uma questão pode estar em várias categorias; progresso único por questão).
- **App:** 3 cards de objetivo (borda iluminada), sem "Todas"/chips; matérias dirigidas por dados com nome/descrição/ícone/cor nas 82 (pt/en/es), contagem de questões; sem "matérias em foco" (ordem: estudo recente → específicas do objetivo → contagem); Simulados, Revisão de erros, Favoritos, Perfil e progresso respeitam o objetivo. Deploy Web 01/12.
- **Qualidade:** padrão editorial aplicado (~600 linhas; reversível), auditoria (flags em `question_quality_flags`, 0 gabaritos errados na amostra de 1.055), validade/revisão de Atualidades (view `servable_questions`, RPCs admin; vencem em 26–28/05/2027), revisão por agentes (NÃO humana) das 896+483: 1.241 promovidas.
- **Pendências:** 102 revisão humana + 78 reescrita + lote-0022 (8 ética publicáveis, 51 aguardando) ; traduções en/es das questões novas; amostra para conferência em docs/content/AMOSTRA_REVISAO_AGENTES.md; backfill (7 pendentes) ; legais aguardam endereço do controlador; Apple provider ativo mas não homologado.

## Atualização 01/12 (noite)
- Produção: 10.660 questões (10.630 servidas; 23 em quarentena, 8 aposentadas), 82/82 matérias. Revisão por agentes (NÃO humana) rodadas 1–2; evidência indireta sinalizada/quarentenada; explicações reescritas (1.597) e 170 com letras corrigidas; 11 nós de Geografia corrigidos; conciliação da amostra com mapa de letras.
- Traduções en/es: 3.609 de 10.660 (33,9%), explicações atualizadas; restam ~7.050 (Geometria, Mecânica, Química, História, Literatura, concursos); Português/línguas = não traduzir.
- Homologação técnica: Flutter 1.225 OK; SQL local, Deno, pipeline OK; APK debug/release OK. Prontidão comercial: NO-GO (ver docs/PRONTIDAO_LANCAMENTO.md). Pendências do dono: endereço do controlador, Google/Apple/Play/Mercado Pago, DMARC.
