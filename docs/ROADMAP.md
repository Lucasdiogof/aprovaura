# AprovaAura: roadmap geral

Atualizado em 29/11/2026. Página para ler no navegador (sem abrir Markdown): `python tool/qa/roadmap_html.py` e abrir http://127.0.0.1:8090 . Conteúdo/acervo tem roadmap próprio em `docs/content/ROADMAP_EXPANSAO.md`.

Legenda dos estados: **Concluído** (feito e homologado), **Em andamento**, **Pendente** (planejado, não iniciado), **Bloqueado** (depende de terceiro ou decisão do dono).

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

## Em andamento
- **Homologação manual** no QA: parceria concluída (acima); faltam o ensaio com a professora real em produção e o fluxo de aluno pelo app instalado.
- **Acervo de questões** (sessão própria): lotes, famílias geradoras, teorias e tradução EN/ES.

## Pendente
- F1: login com Google e Apple, e pergunta de indicação por professor no primeiro acesso.
- F2: chave Pix única, sem seletor de tipo, e opção de conta bancária no cadastro do professor (precisa de migration).
- Links de app/universal links para o botão do e-mail de convite (hoje abre só o site).
- Professor já indicado como aluno e depois promovido a parceiro mantém o vínculo antigo.
- Cron de conciliação (`pg_cron`/`pg_net`): agendar só na ativação.
- Compartilhamento de estatísticas para alunos menores de idade: hoje sempre bloqueado; decidir se haverá consentimento do responsável.

## Bloqueado (depende do dono ou de terceiro)
- Endereço do responsável, idade mínima e revisão jurídica dos Termos e da política de menores.
- Mercado Pago de produção e um Pix real de valor mínimo.
- Apple: nova versão com assinaturas enviada à revisão. Google Play: base plans e compra de teste com segunda conta.
- Lojas: conta de revisão, Data Safety, App Privacy, classificação etária, screenshots, envio das versões.
- Correção por IA: parecer jurídico e confirmação do plano da Cloudflare antes de ligar.
- Decisão final de ativação: monetização, e-mail obrigatório e versão mínima.

Lista detalhada das ações do dono: `docs/qa/PENDENCIAS_DO_DONO.md`. Desligado de propósito até a decisão: monetização, confirmação obrigatória de e-mail, provedores de pagamento, correção por IA, deploy automático (`docs/release/PLANO_ATIVACAO_COMERCIAL.md`).
