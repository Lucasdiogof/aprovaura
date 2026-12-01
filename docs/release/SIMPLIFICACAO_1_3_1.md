# 1.3.1 — simplificação (uma única categoria de usuário) — 01/12/2026

Decisão do dono: um cadastro, um login, uma experiência, um modelo Premium (R$ 19,90 / R$ 189,90, 72 h grátis, 3 correções de IA/dia, mesmo sistema de indicação). Sem telas por idade, sem cadastro assistido, sem autorização de responsável.

## Removido
- App: `lib/features/age/` (data de nascimento, pedido ao responsável, página `/responsavel`, Age Signals Play/Apple), aviso de IA por idade, estados de responsável no compartilhamento com professor (virou um único interruptor), gates `ageRequired`/`guardianRequired`, dependência `play:age-signals`, canal nativo (Android/iOS), `OtherDataTypes` do `PrivacyInfo.xcprivacy`.
- Edge Functions `guardian-authorization` e `guardian-consent-request` (apagadas em produção e no repositório) e os e-mails de responsável. Nenhum e-mail de responsável foi enviado a usuário real.
- Testes SQL/Flutter/scripts dessas funcionalidades.

## Mantido (inalterado)
Gate Premium (PT402), Apple, Google Play, Mercado Pago/Pix/cartão, portal de parceiros, perfil e troca de senha, financeiro/comissões/conciliação, IA de redação com 3/dia, **denúncia de correção** (+ tela admin `/partners/essay-reports`), segurança do backend, legais vigentes (2026-12-01).

## Banco (nada apagado)
Migrations 2027* continuam aplicadas. A migration corretiva `20270103000100_single_audience.sql` neutraliza o controle por idade: `_age_blocked` → null, `_share_eligible` → true, `essay_ai_gate` → ok para todos (Gemini segue fora: idade não é coletada). Tabelas `user_birth`, `age_policy`, `guardian_*` ficam vazias e sem uso. `age_policy.unknown_blocked_since` segue nulo.

## Obrigatório / observações
- Declarações das lojas **não foram alteradas** (Play: 13–15, 16–17, 18+; Apple 13+). Não se afirma que todos são adultos.
- Termos/Privacidade 2027-01-15 e documentos de menores/responsável/Age Signals são **rascunhos obsoletos**; não publicar. A versão legal ativa continua 2026-12-01.
- Risco aceito pelo dono: IA de redação para todos sem aferição de idade; Groq exige 18+ do *cliente* (o app), não do usuário final, e Zero Data Retention não foi confirmado (sem sessão no painel). Gemini continua desligado.
