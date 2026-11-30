# AprovaAura — estado consolidado (30/11/2026, noite — publicação 1.3.0+12)

Fonte única da verdade junto com `docs/ROADMAP.md`, `docs/AUTH_SOCIAL_HOMOLOGACAO.md`, `docs/release/` e a memória. Verificado por leitura em produção (projeto `cesuqfgrtcitatxvokez`; QA = produção, um banco só), somente leitura. Nada foi escrito em produção nesta consolidação.

## 0. Publicação da versão 1.3.0+12 (resumo)
- **Estratégia comercial (decidida):** a 1.3.0 vai às lojas com o modelo comercial DESLIGADO (`enforcement_enabled=false`; provedores de pagamento de produção `apple`/`google`/`mercadopago` `enabled=false`). App gratuito: nenhum paywall nem botão de compra. **Apple:** a primeira assinatura auto-renovável precisa ir junto com uma versão do app; a 1.3.0 vai SEM assinaturas, e a ativação no iOS exigirá uma versão seguinte (ex.: 1.3.1, mesmo código, novo build) com o grupo e `aprovaura_premium_monthly`/`aprovaura_premium_annual` anexados, conta de revisão com acesso ao paywall e Paid Apps Agreement. **Google:** produtos criados depois, sem nova versão (o app já tem Billing).
- **Compatibilidade:** migration `20261226000100_legacy_client_policy.sql` aplicada em produção; `commercial_config.legacy_client_policy='allow'`. O app 1.3.0+ envia `x-aura-client` nas chamadas REST; apps antigos (sem o cabeçalho, sem paywall) seguem com acesso quando o modelo for ligado. Passar a `'block'` (`admin_update_commercial_config({"legacy_client_policy":"block"})`) quando a base tiver migrado. Limite: cabeçalho declarativo; quem o omitir de propósito cai em `'allow'` durante a transição.
- **Build:** a cópia durável `C:\Users\lucas\aura-release\1.3.0+12\` (18:39) **não envia `x-aura-client`** (gerada antes do commit `98079ca`); não publicar. O AAB de `build/app/outputs/bundle/release/` (19:07) envia; assinatura/versionCode não conferidos. Rebuildar do commit final antes do envio (RELEASE_CANDIDATO §2).
- **Correção de redação por IA:** desligada (`essay_ai_providers` groq/cloudflare/google `enabled=false`); nenhum texto vai a provedor de IA. Declarações das lojas feitas com isso; ao ligar, revisar Data Safety, App Privacy, Política e notas (INFORMACOES_PRIVACIDADE §8).
- **Documentos legais:** vigente em produção só `privacy` `2026-09-28` (página "atualizada em 22/10/2026"); ela **não cobre login com Google/Apple** e ainda descreve a correção pelo Gemini. Termos: 404. Minutas 2026-12-01 (PT/EN/ES) corrigidas em 30/11 (sem "contas conectadas"; o que vem de cada provedor; como deixar de usar o provedor; preço anual Apple R$ 189,90) e com `[ENDEREÇO DO CONTROLADOR — PENDENTE]`; o gerador `tool/legal/build_site_pages.py` reconhece o marcador e bloqueia a publicação enquanto ele existir.
- **Screenshots:** só o acervo de 08/10 (54 `.webp` 590×1280); nenhum serve. Faltam as 8 telas × 3 idiomas × 3 tamanhos e o feature graphic (ROTEIRO_SCREENSHOTS §6).
- **Bloqueia o envio às lojas:** build correto; conta demo (senha só no console); homologar Apple real; formulários (Data Safety/App Privacy/classificação/público-alvo); screenshots. **Risco forte:** Política vigente sem login social (resolver publicando a minuta, que depende do endereço). Lista: PENDENCIAS_EXTERNAS (bloco 30/11).

## 1. Verificado em produção (leitura)
- **Acervo (30/11/2026; muda com as rodadas de conteúdo e tradução em andamento):** `questions` = 10.660; `servable_questions` = 10.578; quarentena (`question_quality_flags.estado='quarentena'`, distinct) = 22; aposentadas (`question_provenance.review_state='aposentada'`) = 60; matérias com questão servível = 82/82 (distinct `catalog_nodes.subject`); servíveis com tradução en e es = 3.970 (37,5%). A leitura antiga de 2.609 questões está superada.
- `commercial_config`: `enforcement_enabled=false`, `emergency_disable=false`, `email_verification_required=false`, `min_version_*` nulos, `legacy_client_policy='allow'`.
- `complete_social_signup` com `on conflict (id)` (upsert) no ar. Provedor Apple ATIVO no Supabase (botão Apple ligado por padrão no build), nunca testado com Apple real (0 identidades Apple); Google ativo (2 identidades reais). Manual linking DESLIGADO; não há "Contas conectadas" no app.
- `partners`: 1 registro (`SAMPROF`); recebimento por Pix/conta (migration `20261212000100`).
- `_student_shares(uuid)`: compartilhamento com professor separado do vínculo comercial e bloqueado até elegibilidade verificada (migration `20261213000100`; 0 elegíveis). Recurso indisponível na 1.3.0.
- `supabase_migrations.schema_migrations` não existe neste projeto (migrations via Management API): estado comprovado por objetos no banco.

## 2. Git
- Último commit de código relevante: `98079ca` (legacy_client_policy). Esta consolidação alterou só documentação (`docs/release/*`, `docs/legal/*`, `docs/ESTADO_CONSOLIDADO.md`), as páginas-rascunho geradas `docs/site-lucksrei/projects/aura/{privacy,terms}/index.html` e a regex do marcador em `tool/legal/build_site_pages.py`. Nada commitado.

## 3. Classificação
| Estado | Itens |
|---|---|
| Concluído e homologado | portão do servidor do cadastro social, Secure password change, manual linking desligado, `legacy_client_policy` aplicada |
| Implementado em produção, aguardando homologação | login Google (Web/Android), login Apple (provedor ativo, sem conta real), cadastro social, criar/alterar senha, recebimento do professor, Samara cadastrada |
| Pronto para envio, com pendências do dono | versão 1.3.0+12 gratuita (ver §0) |
| Parcialmente implementado | pagamentos Web/Apple/Google (funções no ar, ativação comercial não autorizada; iOS exige versão seguinte) |
| Pendente | traduções en/es (3.970 de 10.578), revisão humana de lotes, reconciliação financeira |
| Bloqueado | publicação dos documentos jurídicos revisados (endereço do controlador), verificação de marca Google, ENEM comercial (protocolo Inep 2026103072210) |
| Depende do dono/jurídico | endereço do controlador; idade mínima/menores; DMARC; regras "Premium para professor ativo"; prazos fiscais/guarda; método de verificação de elegibilidade |

## 4. Privacidade do compartilhamento com professor
Decisão do dono: vínculo comercial separado do compartilhamento de desempenho; desligado por padrão; idade desconhecida não é maioridade. Detalhes em `docs/PRIVACIDADE_COMPARTILHAMENTO_PROFESSOR.md`. Pendente: método de verificação (dono/advogado).

## 5. Registro de decisões do dono (não reabrir)
Sem faixa etária no cadastro; campo de professor sempre visível e opcional; vínculo tardio em Minha conta, sem troca livre e sem comissão retroativa; sem "Contas conectadas"; senha opcional para quem entra por Google/Apple; Apple ativa (homologação real pendente); 1.3.0 gratuita, sem assinaturas na Apple; recebimento do professor por Pix ou conta bancária; Premium único (R$ 19,90/mês; anual R$ 190,00, na App Store R$ 189,90; teste 72 h) para a ativação futura; correção de redação por IA desligada; foco do app em questões, alternativas, gabaritos e explicações.

## 6. Inconsistências conhecidas fora desta edição
- `docs/AUTH_SOCIAL.md` §1 ainda cita "Minha conta > Contas conectadas" (`linkIdentity`) e "Allow manual linking: ligar"; `docs/ROADMAP.md` (linha de implementação do login social) também cita "Contas conectadas". O código e a decisão do dono dizem o contrário.
- `docs/ROADMAP.md` "Atualização 01/12" tem números antigos (10.630 servidas, 23 quarentena, 8 aposentadas, 3.609 traduções).

## 7. Próximas tarefas (ordem do dono)
1 rebuild do AAB/IPA com `x-aura-client` · 2 conta demo · 3 homologar Apple real · 4 endereço do controlador e publicação da Política/Termos · 5 formulários das lojas e screenshots · 6 envio 1.3.0 · 7 corpus/traduções · 8 ativação comercial (Google sem nova versão; iOS via 1.3.1) · 9 `legacy_client_policy='block'` quando a base migrar.
