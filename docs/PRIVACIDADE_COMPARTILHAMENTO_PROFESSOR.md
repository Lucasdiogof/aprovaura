# Vínculo com professor x compartilhamento de desempenho (30/11/2026)

Estado: **preparado localmente, NÃO aplicado em produção.** Migration `20261213000100_study_sharing_eligibility.sql` (rollback em `supabase/rollbacks/`), testes `supabase/tests/local/test_study_sharing.sql` (28 verificações), app e minutas atualizados.

## Regras implementadas
- Comissão, vínculo e indicadores comerciais agregados **não** dependem do compartilhamento (nada neles foi tocado).
- Compartilhamento **desligado por padrão**. Para ligar: o próprio aluno, em Minha conta → Professor, declara "tenho 18 anos ou mais" (sem data de nascimento, sem documento) e autoriza. Revogar a qualquer momento não desfaz o vínculo.
- `_student_shares` = último consentimento concedido **E** declaração de maioridade. **Idade desconhecida = não elegível** (inclusive com consentimento antigo "concedido").
- Quem se declarou menor não ativa nem volta a "adulto" sozinho (`set_my_age_band` recusa, P0054; só via análise do suporte). Declarar-se menor encerra compartilhamento ativo (já existia).
- Sem autorização o professor vê, por vínculo: rótulo pseudônimo ("Aluno A1B2C3"), data do vínculo e situação comercial (assinante/teste/expirado/cortesia, plano). Não vê nome, usuário, data de criação da conta, estatísticas nem e-mail. Nenhuma função do portal devolve e-mail, credencial ou pagamento do aluno.
- Cadastro continua sem faixa etária; indicação opcional; vínculo tardio inalterado.

## Superfícies que dependem de `_student_shares` (investigadas)
`partner_list_students` (lista; agora mascara nome/usuário/criação), `partner_student_detail` (detalhe; mascara e zera estatísticas), `partner_usage` (agregado educacional, só consentidos, coorte mínima 5). Sem views, exportações CSV ou policies RLS que a usem (`_csv_payouts` é de repasses, sem dados de aluno). O portal do **administrador** (`teachers_pages.dart`, funções `admin_*`) é de outro papel (dono da plataforma) e não foi alterado; revisar se o dono quer o mesmo mascaramento ali.

## Efeito na produção (leitura de 30/11)
0 consentimentos concedidos hoje; 1 vínculo (aluno sem declaração de idade). Aplicar a migration não altera comissões nem vínculos, e deixa de expor o aluno vinculado ao professor.

## Alternativas de elegibilidade (para discutirmos; nada contratado)
| Opção | Custo | Prós | Contras |
|---|---|---|---|
| A. Autodeclaração "18+" no momento de autorizar (**implementada**) | zero | proporcional, sem dado novo, sem atrito no cadastro | não é verificação; risco residual de falsa declaração (mitigado: só o próprio aluno, auditável, revogável, menor declarado não volta) |
| B. Sinais de idade das plataformas (Apple Declared Age Range, Google Play Age Signals) | zero | mais confiável no app nativo, sem dado nosso | só Android/iOS; Web fica na opção A; depende de disponibilidade da API |
| C. Consentimento de responsável para menores (e-mail do responsável com confirmação) | baixo (e-mail) | abriria o recurso a adolescentes | fluxo novo, validade jurídica a confirmar com advogado |
| D. Verificação por terceiros (documento, selfie, cartão) | pago | mais forte | exige documentos/dados sensíveis; fora do que você quer hoje |
Recomendação: A agora; avaliar B para o app nativo; C só com parecer jurídico. D não.

## Decisões suas pendentes
1. Autorizar aplicar a migration em produção (e publicar app/portal/minutas juntos).
2. Manter o rótulo pseudônimo + situação comercial por vínculo, ou mostrar só agregados (sem lista por aluno).
3. Mascarar também o portal do administrador.
4. Revisão jurídica das minutas (LGPD art. 14, ECA Digital Lei 15.211/2025, orientações da ANPD); itens `[PENDENTE-DONO]` nas minutas seguem abertos.
