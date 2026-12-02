# Matriz de dados e privacidade (AprovAura)

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA sem limite diário, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

> Data-base: 24/11/2026; **revisada em 30/11/2026** para a versão 1.3.0+12 (login social, IA de redação desligada, compartilhamento com professor indisponível). Base: migrations de `supabase/migrations/` (0100 a 20261201000200), `supabase/functions/`, `FATOS_ETAPA09.md` e `PREMIUM_PARTNERS.md`. Rascunho técnico para o RIPD e para advogado: NÃO é parecer jurídico.
> Legenda: **V** = verificado no código/migration; **NV** = não verificado (precisa conferir antes de afirmar publicamente); **[PENDENTE-DONO]** = decisão do dono/jurídico. Bases legais abaixo são PROPOSTAS (LGPD art. 7º/14) a validar com advogado, não afirmações finais.
> Controlador: Lucas Diogo Franca (marca Lucksrei), CNPJ 54.868.173/0001-55, endereço Rua CB-5, nº 77, Residencial Cléa Borges, CEP 74884-702, Goiânia/GO, Brasil; encarregado: o próprio controlador, via marketing@lucksrei.com (dispensa a confirmar com advogado).

## Operadores e destinos
| Operador | Papel | Dados | País/região |
|---|---|---|---|
| Supabase | Banco, Auth, Edge Functions, Storage | Todos os dados da conta e de uso (abaixo) | São Paulo (sa-east-1), segundo a Política; subprocessadores NV |
| Google, Apple (login) | Provedores de identidade (escopos Google `openid email profile`; Apple `email` + `fullName`) | Devolvem nome, e-mail, identificador estável (`sub`); Google também a URL da foto; Apple pode dar e-mail oculto e só entrega o nome na 1ª autorização. Apple recebe a revogação do token na exclusão (V: `lib/features/auth/data/social_sign_in.dart`, `docs/AUTH_SOCIAL.md` §4) | Fora do Brasil |
| Cloudflare | Hospedagem web/Worker, entrega | Registros de acesso (IP, requisição) | NV |
| Groq / Cloudflare Workers AI (Google Gemini preservado, desligado) | Avaliação de redações | Tema, textos de apoio, texto da redação, critérios — SEM identificadores (V). Planos gratuitos; **desligado na 1.3.0** (`essay_ai_providers` todos `enabled=false`, relido em 30/11): nenhum dado de redação sai. Sem retenção por padrão segundo a documentação (Groq: logs até 30 dias) | Fora do Brasil possível; ver `IA_CORRECAO_MULTIPROVEDOR.md` |
| Resend | E-mail transacional (configurado em 24/11, remetente no-reply@lucksrei.com, chave só de envio) | E-mail do usuário, código de confirmação | NV |
| Apple / Google Play | Cobrança in-app | O app não vê cartão; recebe ids de transação (V) | — |
| Mercado Pago | Cobrança web | Sem PAN/CVV no app (V); `external_reference` opaco | — |

## Matriz
Colunas: Dado | Finalidade | Base legal (proposta) | Operador | Retenção | Exclusão | Menores. Verificação entre parênteses.

| Dado | Finalidade | Base legal (proposta) | Operador | Retenção | Exclusão | Menores |
|---|---|---|---|---|---|---|
| E-mail, senha (hash), id de conta (`auth.users`) (V) | Autenticação e conta | Execução de contrato / procedimentos preliminares | Supabase | Enquanto a conta existir | Exclusão de conta (`delete-account`) apaga a conta (V) | Idade não perguntada no cadastro; idade mínima [PENDENTE-DONO] |
| Identidades Google/Apple (`auth.identities`: `sub`, e-mail, nome; Google: URL da foto) (V) | Login social; associação automática ao mesmo e-mail comprovado (sem conectar/desconectar manual; manual linking desligado) | Contrato | Supabase Auth | Enquanto a conta existir | Apagadas com a conta (V) | — |
| Token de renovação Apple cifrado (`apple_signin_tokens`) (V) | Revogar na exclusão (5.1.1(v)) | Contrato | Supabase | Até a exclusão | Revogado na Apple e apagado (cascata) (V) | — |
| Hash salgado do `sub` do provedor (`trial_identity_grants`, sem user_id/e-mail) (V) | Impedir reuso do teste | Legítimo interesse | Supabase | 24 meses (`purge_trial_identity_grants`, agendamento NV) | Sobrevive à exclusão (sem vínculo) | — |
| Perfil: nome, username, preferências, idioma (V) | Operação do app | Contrato | Supabase | Enquanto a conta existir | Apagado na exclusão (V, via cascata; escopo exato NV) | Idem |
| Faixa etária (`user_age_declarations`: under_13, 13_15, 16_17, adult; sem data de nascimento) (V) | Histórico; **não é mais perguntada no cadastro** (1 declaração preservada em produção) | Obrigação legal / melhor interesse (ECA Digital, LGPD art. 14) | Supabase | Enquanto a conta existir | Na exclusão (NV tabela/cascata) | Autodeclaração não basta: compartilhamento exige elegibilidade verificada (`admin_set_sharing_eligibility`) |
| Prova de e-mail (`email_verifications`: origem, data) (V) | Segurança, trial, papéis | Legítimo interesse / contrato | Supabase | Enquanto a conta existir | Na exclusão (NV) | — |
| `trial_grants` (hash do e-mail normalizado) (V) | Impedir novo teste por pessoa | Legítimo interesse (antifraude) | Supabase | **Sobrevive à exclusão da conta** (sem FK) — decisão a validar [PENDENTE-DONO] | Não apagado com a conta | Idem; informar no texto de privacidade |
| Progresso de estudo, respostas, XP, streak, favoritos, simulados (V) | Funcionalidade principal | Contrato | Supabase | Enquanto a conta existir | Apagado na exclusão (NV por tabela) | Dados do menor sujeitos ao melhor interesse |
| Redações (texto) e correções (V) | Histórico do próprio usuário; correção por IA **desligada na 1.3.0** | Contrato | Supabase (ao ligar a IA: Groq/Cloudflare Workers AI, sem identificadores; Gemini desligado) | Enquanto a conta existir; nos provedores de IA, quando ligados: Groq até 30 dias de logs, Cloudflare sem retenção (documentação, 26/11) | Apagado no banco | Nada é enviado a IA hoje; religar exige parecer sobre adolescentes e atualização da Política/Data Safety/App Privacy |
| `user_activity` (última atividade, plataforma, sem geolocalização; gravado por `touch_activity` no máximo a cada 10 min) (V) | Suporte e métricas do portal | Legítimo interesse | Supabase | Enquanto a conta existir | Na exclusão (NV) | — |
| Aceites de documentos (`legal_acceptances`: versão, origem, data) (V) | Prova de aceite | Obrigação legal / exercício de direitos | Supabase | NV (imutável por desenho; tratamento na exclusão a validar) | NV | — |
| Consentimento de compartilhamento (`study_sharing_consents`, histórico imutável) (V) | Dar a professor vinculado estatísticas de desempenho (**recurso indisponível na 1.3.0**; 0 elegíveis) | Consentimento (revogável) | Supabase | Histórico preservado como registro | NV na exclusão | Exige elegibilidade verificada; idade desconhecida não vale como maioridade (V, migration `20261213000100`) |
| Vínculo com professor (`partner_links`, `partner_link_history`) (V) | Programa de parceria e comissão | Execução de contrato (comercial) | Supabase | Preservado como história contábil | Na exclusão do aluno: NV (histórico pode permanecer sem identificação) | Modelo para menores [PENDENTE-DONO] |
| Estatísticas mostradas ao professor (V) | Acompanhamento do aluno | Consentimento | Supabase | Não armazenadas à parte (derivadas) | Revogar bloqueia na hora; comissões ficam | Agregados só com ≥ 5 alunos que compartilham (V) |
| Entitlements e eventos (`entitlements`, `entitlement_events`, `payment_events`) (V) | Acesso Premium | Contrato | Supabase | Histórico imutável; payload bruto não guardado em eventos (V) | NV | Pagamento por menor: [PENDENTE-DONO] |
| Pagamentos (`payments`): valores, ids de transação, datas; sem cartão (V) | Cobrança, comissão, contabilidade | Obrigação legal/fiscal; contrato | Supabase; Apple/Google/MP | Retenção fiscal geralmente 5 anos [INCERTO — contador]; `payments.raw` minimizado ao excluir a conta, `user_id` vira referência opaca (V §19.7) | Valores/datas ficam (obrigação contábil) | — |
| Token de compra opaco (`purchase_account_tokens`) (V) | Associar compra à conta | Contrato | Supabase | Enquanto a conta existir | NV | — |
| Parceiros: nome de divulgação, código, chave Pix, percentual (V) | Pagar comissão | Contrato | Supabase | Chave Pix apagada na anonimização da parceria (V §19.7) | Parceria encerrada e anonimizada ("Professor removido"); razão preservado | — (professores adultos; confirmar) |
| Razão de comissão, repasses (V) | Contabilidade | Obrigação legal | Supabase | Preservado (5 anos [INCERTO]) | Não apagado | — |
| Auditoria admin (`admin_audit_log`) (V) | Segurança e prestação de contas | Legítimo interesse / obrigação | Supabase | Append-only; sem segredos (`_scrub`) | Não editável | — |
| Despesas e importações de relatório financeiro (V) | Gestão financeira | Legítimo interesse | Supabase | Preservado | — | — |
| Registros de acesso (IP, user-agent) (NV) | Segurança; Marco Civil art. 15 (6 meses) | Obrigação legal | Cloudflare; Supabase | NV (6 meses mínimo, a confirmar onde ficam) | NV | — |
| E-mails transacionais (destinatário, conteúdo do código) (NV) | Confirmação/recuperação | Contrato | Resend | NV (prazo de logs do Resend) | NV | — |
| Armazenamento local (SharedPreferences: `intro_seen_v1`, confirmação pendente, `pending_referral_code`, último instante visto, autorização offline) (V) | Funcionamento/offline | Contrato | Dispositivo | Até limpar dados/desinstalar | Usuário | Não concede Premium |
| Conteúdo/Storage/Realtime (NV) | — | — | Supabase | — | — | Conferir no painel que não há buckets/realtime com dado pessoal |

## Lacunas a fechar antes do lançamento
1. Tabela por tabela, confirmar o que a Edge Function `delete-account` e as cascatas removem (NV acima) e produzir lista final para a Política e para o Data safety/App Privacy.
2. Região e retenção reais em Supabase, Cloudflare e Resend (NV).
3. Decidir retenção do `trial_grants` após exclusão e declarar na Política [PENDENTE-DONO].
4. Gemini: integração mantida, envio suspenso; só reativar com solução compatível com termos do provedor e com adolescentes (decisão do dono 24/11; sem provedores pagos; IA só para redação, 3/dia, sem chatbot).
5. Idade mínima, base legal professor/menores, RIPD, revisão de advogado [PENDENTE-DONO].
6. Retenção fiscal: confirmar com contador [INCERTO].
