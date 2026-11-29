# AprovaAura: roadmap geral

Atualizado em 29/11/2026. Resumo do app como um todo; o detalhe de cada frente fica nos documentos citados. Conteúdo/acervo tem roadmap próprio em `docs/content/ROADMAP_EXPANSAO.md`.

## Concluído
**App do aluno**
- Cadastro, login, recuperação de senha por código, onboarding, perfil e exclusão de conta, em português, inglês e espanhol, tema claro e escuro.
- Estudo: Praticar (matérias, tópicos, questões), prática rápida, simulado, revisar erros, favoritos, progresso, XP e sequência de dias.
- Redação com correção por IA multi-provedor (Groq e Cloudflare, com fallback). Homologada tecnicamente, **desligada**.
- Resposta salva localmente e reenviada em segundo plano, sem mensagem de erro para o aluno.
- Praticar: descrições completas, cards do mesmo tamanho, adaptados a fontes grandes (29/11).
- Cabeçalho com seta de voltar alinhada ao título.
- Tela de assinatura "ainda não disponível" com texto claro.

**Professores parceiros**
- Portal do professor e administrativo (web): indicados, comissões, financeiro, configurações, IA.
- Cadastro de professor pelo admin com nome de usuário; e-mail com botão que abre a tela de criar senha e já entra logado (link vale 6 horas).
- Professor parceiro não pode ser indicado por outro professor.
- Atalho no app para o portal, para quem é parceiro ou admin.

**Pagamentos e financeiro**
- Mercado Pago (cartão recorrente, webhook, isolamento) homologado em sandbox; Apple StoreKit e Google Play homologados em teste.
- Conciliação financeira, comissões e estorno com testes de banco.

**Plataforma**
- Supabase em produção com RLS, Edge Functions publicadas, auditoria de segurança, templates de e-mail e SMTP.
- Web publicada em aprovaura.lucksrei.com; QA local com Supabase, e-mails de teste e build web.

## Em andamento
- **Homologação manual** (24 passos) no QA local: Praticar, matérias, tópicos e questões conferidos; falta o fluxo do professor novo do zero, link de indicação, cadastro de aluno indicado, Premium e comissões.
- **Acervo de questões** (sessão própria): lotes, famílias geradoras, teorias e tradução EN/ES. Ver `docs/content/`.

## Pendente
**Depende do dono** (lista completa em `docs/qa/PENDENCIAS_DO_DONO.md`)
- Endereço do responsável, idade mínima e revisão jurídica dos Termos e da política de menores.
- Mercado Pago de produção e um Pix real de valor mínimo.
- Apple: nova versão com assinaturas enviada à revisão. Google Play: base plans e compra de teste com segunda conta.
- Lojas: conta de revisão, Data Safety, App Privacy, classificação etária, screenshots, envio das versões.
- Decisão final de ativação: monetização, e-mail obrigatório e versão mínima.

**Produto (depois da homologação manual, sem autorização para começar)**
- F1: login com Google e Apple; pergunta de indicação por professor no primeiro acesso.
- F2: chave Pix única, sem seletor de tipo, e opção de conta bancária no cadastro do professor (precisa de migration).
- Links de app/universal links para o botão do e-mail de convite (hoje abre só o site).
- Confirmação de e-mail obrigatória e provedores de pagamento: preparados, desligados.
- Professor já indicado como aluno e depois promovido a parceiro mantém o vínculo antigo.
- Cron de conciliação (`pg_cron`/`pg_net`): agendar só na ativação.
- Correção por IA: ligar provedores só depois do parecer jurídico e da confirmação do plano da Cloudflare.

## Não ativado de propósito
Monetização (`enforcement_enabled`), confirmação obrigatória de e-mail, provedores de pagamento, correção por IA e deploy automático seguem desligados até a decisão de ativação (`docs/release/PLANO_ATIVACAO_COMERCIAL.md`).
