# 06 — Acesso e conta de revisão (App access)

> Nenhuma senha neste repositório. Onde precisar: `senha: informar no Console`. Substitui, para a 1.3.0 comercial, as seções "gratuito" de `docs/release/INSTRUCOES_REVISORES.md`.

## 0. Antes de enviar [DONO + agente]
1. Conta de revisão **sem admin**, e-mail **confirmado**, cadastro completo, objetivo escolhido, algum histórico. Sem vínculo de parceiro.
2. **Premium por cortesia** (`admin_grant_premium`, sem comissão) para que o revisor veja o app liberado; a cortesia deve durar além da revisão (ex.: 90 dias) [CONFIRMAR prazo]. Para mostrar o fluxo de teste de 72 h, o revisor cria conta nova (item 3 abaixo).
3. Servidor: ativação coordenada de `enforcement_enabled` conforme 09; se estiver desligado na revisão, o paywall não aparece. Decidir com o coordenador a ordem (PLANO_ATIVACAO_COMERCIAL) [CONFIRMAR].
4. Colar e-mail e senha só no campo seguro do Play Console (App access). Senha: informar no Console.

## 1. Texto para o campo "Instruções de acesso" (inglês, colar)
```text
AprovAura is a study app with practice questions for Brazilian exams (ENEM, college entrance exams, civil service exams), for all ages (children, teenagers and adults). Interface: Portuguese, English, Spanish; questions are in Portuguese.

DEMO ACCOUNT (full Premium access, no ad or purchase needed):
E-mail: [informar no Console]
Password: informar no Console
Open the app > "Entrar" (Sign in) > enter e-mail and password > Sign in. The account is confirmed and complete; the app opens on Home. If an intro appears, tap continue.

PREMIUM / SUBSCRIPTION: The demo account already has Premium (courtesy). The subscription screen is under Profile > "Minha assinatura" (My subscription). Purchases use Google Play Billing: Monthly and Annual plans of product aprovaura_premium. Use License tester accounts to test purchases; do not enter real payment data.

72-HOUR TRIAL: create a NEW account (Create account > name, username, e-mail, password, accept Terms and Privacy Policy). The app asks for a 6-digit code sent by e-mail; after confirming, the account gets 72 hours of Premium with no card and no automatic charge. After 72 hours the paywall appears. (The demo account avoids needing a real inbox.)

AI ESSAY FEEDBACK: Practice > Essay > pick a theme > write at least the minimum text > submit for correction. Returns an estimated score and comments per competency; no daily limit (subject to service availability and abuse protections: minimum interval between submissions, one correction at a time). Requires Premium or an active trial. The essay text is sent to AI providers without identifying data.

GOOGLE SIGN-IN: "Continuar com Google" uses the device account picker; a new Google account goes through "Complete seu cadastro" (name, username, accept terms).

ACCOUNT DELETION: Profile > scroll to the bottom > "Excluir minha conta" > confirm. Web: https://lucksrei.com/projects/aura/data-deletion/

No ads, no tracking SDKs. Support: marketing@lucksrei.com
```

## 2. Roteiro do revisor (em português, para o dono conferir antes)
| Fluxo | Passos |
|---|---|
| Entrar | Entrar > e-mail e senha da conta de revisão (senha: informar no Console) |
| Acessar Premium | Conta de revisão já tem Premium por cortesia; Perfil > Minha assinatura mostra "Premium como benefício administrativo/cortesia" e a data |
| Teste de 72 h | Criar conta nova > confirmar o e-mail com o código de 6 dígitos > Minha assinatura mostra teste com data de término (72 h após a confirmação). Sem cartão |
| Paywall | Conta sem Premium (teste expirado, ou conta antiga criada antes do `launch_marker`): tela de assinatura com Mensal e Anual, "Restaurar compras" e link para gerenciar assinatura |
| Compra | Só com License tester: escolher plano > diálogo do Google Play (cartão de teste) > Premium liberado após o servidor validar. Mercado Pago/Pix não aparece no Android |
| Redação com IA | Praticar > Redação > escolher tema > escrever > enviar; nota e comentários; sem limite diário; proteções contra abuso (intervalo mínimo entre envios, uma correção por vez) |
| Programa de professores | Cadastro ou Minha conta: campo opcional de código de professor (não muda o preço). Portal de professores é web (https://aprovaura.lucksrei.com/partners) e exige convite; não faz parte do app Android |
| Exclusão de conta | Perfil > fim da página > Excluir minha conta |
| Política e Termos | Perfil > Política de Privacidade; URLs em 05 |

## 3. Observações para a revisão
- Para ver o paywall e o teste, o servidor precisa estar com o modelo comercial LIGADO; do contrário a revisão verá app liberado sem cobrança. Ordem de ativação em 09 / PLANO_ATIVACAO_COMERCIAL.
- Contas de revisão não aparecem em relatórios de comissão (cortesia sem comissão).
- Manter a conta ativa durante toda a revisão e o teste de pré-lançamento; o pre-launch report usa a mesma conta (informar no campo seguro).
