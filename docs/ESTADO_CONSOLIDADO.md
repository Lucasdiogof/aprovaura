# AprovaAura — estado consolidado (30/11/2026)

Fonte única da verdade junto com `docs/ROADMAP.md`, `docs/AUTH_SOCIAL_HOMOLOGACAO.md` e a memória. Verificado por leitura em produção (projeto `cesuqfgrtcitatxvokez`; QA = produção, um banco só). Nada foi escrito em produção nesta consolidação.

## 1. Verificado em produção (leitura)
- `complete_social_signup` em produção **contém** `on conflict (id)` (upsert aplicado). A contradição entre sessões está resolvida: a correção está no ar.
- Conta Oblivion (`244f645a…`): cadastro social **pendente** (`completed_at` nulo), perfil vazio, 1 aceite legal preservado. No próximo login o app mostra "Complete seu cadastro" e o upsert grava nome/usuário.
- `partners`: 1 registro (código `SAMPROF`) — Samara cadastrada. Colunas de recebimento (`payout_method`, `pix_key`, `pix_key_type`) e tabela `partner_payout_accounts` existem: migration `20261212000100` está aplicada.
- `_student_shares(uuid)` em produção = `select true` (migration 20261208, decisão do dono de 27/11). **Confirmado: sempre compartilha** para todo aluno vinculado. Consumidores: `partner_list_students`, `partner_student_detail`, `partner_usage`. Há 1 vínculo e 1 declaração de idade (faixa não adulta) preservada no histórico.
- `questions` = 2.609 (confere). Matérias: o inventário local (`tool/content/curriculum/curriculum.json`) tem 16 existentes + 66 novas = **82**; o "75" do ROADMAP/ANALISE_ENUM é o plano anterior (16 + 59). A tabela de matérias em produção não foi localizada pelo nome; conciliar o ROADMAP para 82 depois.
- Usuários: 14. `supabase_migrations.schema_migrations` não existe neste projeto (migrations aplicadas via Management API): o estado é comprovado por objetos no banco, não por registro.

## 2. Git
- `main` em a612baa; worktree `integ/flutter-3.50.1-main` (65e9aba) sem commits à frente de `main` e limpo.
- Sem commit pendente de código. Modificados não commitados: 3 minutas `docs/legal/POLITICA_DE_PRIVACIDADE.*` (ajustes de transferência internacional/prazos; não substituem a revisão jurídica).

## 3. Classificação
| Estado | Itens |
|---|---|
| Concluído e homologado | portão do servidor do cadastro social (testes locais 43+22+22), Secure password change, manual linking desligado |
| Implementado em produção, aguardando homologação | login Google (Web/Android), cadastro social (nome, usuário, professor, aceites), criar/alterar senha, correção do upsert, método de recebimento do professor (Pix ou conta), Samara cadastrada |
| Implementado localmente | portal do professor com recebimento (commits fbb4661, 7caaefa), minutas legais PT/EN/ES, gerador das páginas do site |
| Parcialmente implementado | pagamentos Web/Apple/Google (functions no ar, ativação comercial não autorizada) |
| Pendente | integração do corpus novo (6.650 aptas, não importar), reorganização ENEM/Vestibulares/Concursos, reconciliação financeira |
| Bloqueado | Apple Sign In (desligado até concluir Google), verificação de marca Google (páginas /projects/aura, /privacy, /terms), ENEM comercial (protocolo Inep 2026103072210) |
| Depende do dono/jurídico | DMARC de lucksrei.com; texto sobre hash do id do provedor; regras "Premium para professor ativo"; política de privacidade x compartilhamento de menores (abaixo); prazos fiscais/guarda |

## 4. Divergência de privacidade — CORRIGIDA em produção (30/11)
Decisão do dono: separar vínculo comercial de compartilhamento de desempenho; desligado por padrão; idade desconhecida não é maioridade (a opção híbrida foi descartada). Detalhes, testes e alternativas de elegibilidade em `docs/PRIVACIDADE_COMPARTILHAMENTO_PROFESSOR.md`. Migration `20261213000100` aplicada (integridade idêntica; 0 elegíveis, ninguém compartilha). Autodeclaração não basta; elegibilidade só por `admin_set_sharing_eligibility`. App/portal rebuildados e minutas sincronizadas, **não publicados**. Pendente: método de verificação (dono/advogado).

## 5. Registro de decisões do dono (não reabrir)
Sem faixa etária no cadastro; campo de professor sempre visível e opcional; vínculo tardio em Minha conta, sem troca livre e sem comissão retroativa; sem "Contas conectadas"; senha opcional para quem entra por Google; Apple desligada; recebimento do professor por Pix ou conta bancária (titular pode ser outra pessoa); Premium único (R$ 19,90/mês, R$ 190,00/ano, teste 72h); correção de redação por IA desligada; foco do app em questões, alternativas, gabaritos e explicações.

## 6. Próximas tarefas (ordem do dono)
1 homologar Google + senha com a conta Oblivion (refazer cadastro) · 2 homologar professores/indicação/portal/repasses · 3 decidir privacidade (seção 4) e fechar documentos · 4 verificação de marca Google · 5 Apple · 6 Android/iOS/Web · 7 corpus autorizado · 8 organização ENEM/Vestibulares/Concursos · 9 homologação comercial · 10 publicação.
