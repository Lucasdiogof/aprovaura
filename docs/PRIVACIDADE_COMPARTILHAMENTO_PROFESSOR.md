# Vínculo com professor x compartilhamento de desempenho (30/11/2026)

> **ATUALIZAÇÃO 01/12/2026 (decisão definitiva do dono):** o AprovaAura é para TODAS as idades; o acompanhamento por professor vale para qualquer idade mediante as autorizações aplicáveis (consentimento do aluno + elegibilidade verificada; para menores, `guardian_consent` = autorização do responsável). Migration `20261229000100_study_sharing_authorized_all_ages.sql` reverte a restrição "somente adultos". Trechos abaixo sobre "18+/somente adultos" são histórico.

Estado: **migration aplicada em produção em 30/11/2026** (rollback em `supabase/rollbacks/`); app e portal rebuildados localmente, **não publicados**; minutas sincronizadas, **não publicadas**. Testes: `supabase/tests/local/test_study_sharing.sql` (SQL) e `test/features/partners/study_share_tile_test.dart` (interface).

## Regras em vigor (migration aplicada em produção em 30/11/2026)
- Comissão, vínculo e indicadores comerciais agregados **não** dependem do compartilhamento.
- Compartilhamento **desligado por padrão**; revogável a qualquer momento sem desfazer o vínculo.
- `_student_shares` = último consentimento concedido **E** elegibilidade verificada (`study_sharing_eligibility`, criada só por `admin_set_sharing_eligibility`, com auditoria) **E** sem declaração de menor (salvo método `guardian_consent`). **Autodeclaração de idade não basta; idade desconhecida = bloqueado.** Hoje ninguém tem elegibilidade: nenhum dado individual é compartilhado.
- `set_study_sharing(true)` recusa (P0051) sem elegibilidade verificada ou para menor declarado. Quem se declarou menor não volta a "adulto" sozinho (P0054).
- Sem autorização o professor vê: rótulo pseudônimo, data do vínculo, situação da assinatura e comissões. Nunca nome, usuário, e-mail, desempenho, credenciais ou pagamento do aluno. Tabelas de consentimento/elegibilidade/declaração e `_student_shares` não são acessíveis ao professor (verificado em produção, inclusive RPCs em transação revertida).
- Cadastro sem faixa etária, sem data de nascimento, sem documento, sem serviço pago.

## Superfícies que dependem de `_student_shares` (investigadas)
`partner_list_students` (lista; agora mascara nome/usuário/criação), `partner_student_detail` (detalhe; mascara e zera estatísticas), `partner_usage` (agregado educacional, só consentidos, coorte mínima 5). Sem views, exportações CSV ou policies RLS que a usem (`_csv_payouts` é de repasses, sem dados de aluno). O portal do **administrador** (`admin_*`) NÃO recebeu o mascaramento, por decisão do dono (30/11): mantém os dados necessários a administração, suporte e financeiro, com acesso restrito a admin, minimização e auditoria (`admin_audit_log`).

## Resultado da aplicação (30/11)
Integridade idêntica antes/depois (partner_links, partners, entitlements, comissões, repasses, pagamentos, consentimentos, declarações, histórico). 0 elegíveis, 0 compartilham.

## Alternativas de elegibilidade (para discutirmos; nada contratado)
| Opção | Custo | Prós | Contras |
|---|---|---|---|
| A. Autodeclaração "18+" | zero | sem atrito | descartada como critério único (30/11); superada em 01/12: elegibilidade por autorização, sem exigir maioridade |
| B. Sinais de idade das plataformas (Apple Declared Age Range, Google Play Age Signals) | zero | mais confiável no app nativo, sem dado nosso | só Android/iOS; a Web ficaria sem método; depende de disponibilidade da API |
| C. Consentimento de responsável para menores (e-mail do responsável com confirmação) | baixo (e-mail) | abriria o recurso a adolescentes | fluxo novo, validade jurídica a confirmar com advogado |
| D. Verificação por terceiros (documento, selfie, cartão) | pago | mais forte | exige documentos/dados sensíveis; fora do que você quer hoje |
Elegibilidade hoje só por revisão do administrador (`admin_set_sharing_eligibility`). Próximo passo: escolher o método (B para o app nativo, C com parecer jurídico) — D fora do escopo.

## Decisões pendentes
1. Método de verificação de elegibilidade (B/C ou outro) e parecer jurídico (LGPD art. 14, ECA Digital, ANPD).
2. Publicar as minutas/app/portal juntos quando você autorizar.
