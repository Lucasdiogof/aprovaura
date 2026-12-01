# Relatório de finalização comercial — 01/12/2026

## Estado por plataforma
- **Apple:** versão 1.3.0 (build 12) + assinaturas mensal/anual + grupo enviados para revisão (confirmação "4 itens enviados"). Anual R$ 189,90 e mensal R$ 19,90 no Brasil confirmados no App Store Connect. Provedor Apple habilitado em produção no backend; sandbox mantido ligado só até a revisão (conta demo em `payment_test_users`). Privacidade do app: "Histórico de compras" adicionado. Contratos, banco e impostos ativos.
- **Google Play:** anual BR alterado para R$ 189,90 (novos assinantes), mensal R$ 19,90. Segurança dos dados atualizada (Histórico de compras coletado; conteúdo de redação coletado e compartilhado com provedores de IA) e enviada para revisão. Demais declarações constam como concluídas (última edição 20/10) e NÃO foram reabertas.
- **Mercado Pago:** aplicação exclusiva do AprovaAura (7949818330766439); token, segredo do webhook e collector de produção no Supabase; provedor DESLIGADO. Homologação só SIMULADA (24 asserts, banco real, API stubada). Nenhum pagamento real de sandbox: credenciais de teste do vendedor retornam 401/403.
- **Web / Payhip / Portal de parceiros:** preços do catálogo em 18990/1990. Payhip preservado. Portal de parceiros auditado por SQL/código (escopo por professor, comissão idempotente).

## Segurança (auditoria + correções)
Aplicado (migration `20261228000100_security_hardening.sql`): menores nunca compartilham dados com professor; entitlement sandbox só vale para test users (testado com rollback); entitlement de loja sem fim de período rejeitado; grants redundantes removidos. Auth: OTP 900s; endereço local removido do allow list. Não aplicado: HIBP (exige plano pago), captcha, `legacy_client_policy='block'` (decisão de produto: hoje o paywall de servidor é contornável por clientes sem cabeçalho `x-aura-client`).

## Pendências do dono
Ver mensagem final da sessão.
