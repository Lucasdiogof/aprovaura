# 04 — Segurança dos dados (Data safety), campo a campo

> Versão 1.3.0 comercial. Base: `docs/release/MATRIZ_DADOS_PRIVACIDADE.md`, `docs/release/CHECKLIST_GOOGLE_PLAY_CONSOLE.md` §6, `pubspec.yaml` (sem SDK de analytics, crash, anúncios ou Firebase; só `in_app_purchase`, `google_sign_in`, Supabase) e `AndroidManifest.xml` (INTERNET; BILLING vem do plugin). Rótulos do formulário podem mudar: seguir o sentido. Mudanças em relação ao que está publicado (1.2.0): ver 08.
> Regra: dado enviado ao servidor (Supabase) = **coletado**. Provedores que tratam em nome do app (Supabase, Cloudflare, Resend, Groq/Cloudflare Workers AI, Google Play, Mercado Pago na web) não são "compartilhamento" na definição do Play, desde que não usem o dado para fins próprios. [CONFIRMAR com jurídico o enquadramento dos provedores de IA: o texto da redação sai do Supabase para eles.]

## A. Visão geral
| Pergunta | Resposta | Justificativa |
|---|---|---|
| O app coleta ou compartilha algum dos tipos de dados exigidos? | **Sim** | Conta, estudo, redações, compras |
| Todos os dados coletados são criptografados em trânsito? | **Sim** | HTTPS/TLS com Supabase, Cloudflare, provedores. [CONFIRMAR ausência de tráfego em claro no AAB final] |
| Oferece forma de os usuários solicitarem exclusão dos dados? | **Sim** | No app: Perfil > Excluir minha conta; web: https://lucksrei.com/projects/aura/data-deletion/ |
| URL de exclusão de conta | https://lucksrei.com/projects/aura/data-deletion/ | Página deve citar "AprovaAura / Lucksrei" como na ficha [CONFIRMAR] |
| Política de Privacidade | https://lucksrei.com/projects/aura/privacy/ | Versão nova só após publicar (07 e 09) |
| Segue a Política para Famílias? | Não se aplica | Público-alvo: todas as idades; ver GOOGLE_PLAY_DECLARACOES.md (Famílias: ver §1 lá) |
| Validação independente de segurança (MASA)? | Não | — |

## B. Tipos de dados (para cada tipo: Coletado / Compartilhado / Efêmero / Obrigatório ou opcional / Finalidades)
| Categoria > tipo | Coletado | Compart. | Efêmero | Obrig./opcional | Finalidades | Justificativa (código/matriz) |
|---|---|---|---|---|---|---|
| Informações pessoais > **Nome** | Sim | Não | Não | Obrigatório | Funcionalidade; Gerenciamento de conta | Nome do cadastro ou do Google/Apple (`profiles`, `auth.identities`) |
| Informações pessoais > **Endereço de e-mail** | Sim | Não | Não | Obrigatório | Funcionalidade; Gerenciamento de conta; Prevenção de fraude e segurança; Comunicações do desenvolvedor | Login, confirmação por código, recuperação e avisos de segurança (Resend). Sem marketing [CONFIRMAR] |
| Informações pessoais > **IDs de usuário** | Sim | Não | Não | Obrigatório | Funcionalidade; Gerenciamento de conta; Prevenção de fraude | UUID da conta; `sub` do Google/Apple; hash do `sub` e do e-mail (teste único) |
| Informações pessoais > **Outras informações** | Sim | Não | Não | Obrigatório (usuário) / opcional (professor, ano do exame) | Funcionalidade; Personalização | Nome de usuário, objetivo, ano do exame, código/vínculo de professor |
| Informações financeiras > **Histórico de compras** | Sim | Não | Não | Opcional | Funcionalidade; Gerenciamento de conta | Plano, ids de transação/pedido, datas (`payments`, `entitlements`). **Sem cartão** |
| Informações financeiras > Informações de pagamento do usuário / cartão / saldo | **Não** | — | — | — | — | Google Play cobra; o app não vê cartão. Mercado Pago só na Web (não neste app) |
| Atividade no app > **Interações com o app** | Sim | Não | Não | Obrigatório | Funcionalidade; Personalização; Análise (métricas internas) | Respostas, progresso, XP, streak, favoritos, simulados; `user_activity` (última atividade, plataforma; sem geolocalização) |
| Atividade no app > **Outro conteúdo gerado pelo usuário** | Sim | Não (ver nota IA) | Não | Opcional | Funcionalidade | Texto das redações e correções (`essay_*`) |
| Atividade no app > Histórico de pesquisa / Apps instalados | Não | — | — | — | — | — |
| Fotos e vídeos, Áudio, Arquivos, Agenda, Contatos, Mensagens, Localização, Saúde | **Não** | — | — | — | — | Sem permissões/APIs correspondentes (manifest: só INTERNET, BILLING, ACCESS_NETWORK_STATE, USE_BIOMETRIC/FINGERPRINT do `flutter_secure_storage`, sem uso) |
| Informações e desempenho do app (falhas, diagnósticos) | **Não** | — | — | — | — | Nenhum SDK de crash/analytics |
| Dispositivo ou outros IDs | **Não** | — | — | — | — | Sem GAID/ANDROID_ID próprios; plataforma apenas como texto em `user_activity` |

**Nota IA (redação):** o texto da redação, tema e critérios são enviados à Edge Function `evaluate-essay` e dela a Groq / Cloudflare Workers AI, **sem identificadores** (sem nome, e-mail, id). Resposta proposta: **Não compartilhado** (provedor agindo em nome do app, sem uso próprio; Groq: logs até 30 dias; Cloudflare: sem retenção/treino, segundo documentação de 26/11) [CONFIRMAR: termos do plano gratuito vigente e provedor efetivamente ligado na ativação]. Alternativa conservadora, se o jurídico preferir: marcar **Outro conteúdo gerado pelo usuário = Compartilhado**, finalidade Funcionalidade. Gemini permanece desligado (termos do plano gratuito exigem 18+ e usam o conteúdo para melhorar produtos).

## C. Compartilhamento (campo "Dados compartilhados")
Resposta: **nenhum tipo marcado como compartilhado**.
- Professor parceiro: vê só indicadores comerciais pseudônimos (rótulo, plano, situação); não é dado pessoal identificável e não sai do app para terceiro. Compartilhamento de desempenho individual: **indisponível/ bloqueado** nesta versão [CONFIRMAR]; se ligar, rever (compartilhamento por ação do usuário).
- Apple/Google (login): enviam dados ao app; não recebem dados novos do app, exceto a revogação do token Apple.
- Divulgação legal: apenas se exigida por lei.

## D. Práticas de segurança
| Pergunta | Resposta |
|---|---|
| Criptografia em trânsito | Sim |
| Exclusão pelo usuário | Sim (app + URL) |
| Compromisso com Play Families | Não se aplica |
| Retenção declarada | Dados financeiros anonimizados e mantidos por obrigação fiscal [CONFIRMAR prazo com contador]; registros de acesso 6 meses (Marco Civil art. 15); hash antifraude do teste (24 meses, sem vínculo com a conta) |

## E. Itens específicos para o Play
- **Exclusão de conta**: "Account deletion" = sim, caminho no app + URL. Informar retenção legal (financeiro anonimizado; logs 6 meses; `trial_grants` por hash).
- **Dados de pagamento do cliente**: nenhum no app.
- **Programa de parceiros**: não coleta dados extras do aluno; o parceiro (professor) tem cadastro próprio (nome de divulgação, código, chave Pix) tratado só no portal web pelo administrador; não é o app Android.
- **Login Google/Apple**: declarar IDs e e-mail/nome como acima; token Apple (cifrado) existe só para revogar na exclusão.
- **Análise**: não há SDK; `user_activity` é métrica interna (declarada como Interações com o app, finalidade Análise).
- **Anúncios**: nenhum; marcar "não contém anúncios".
