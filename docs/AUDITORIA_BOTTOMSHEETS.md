# Auditoria: telas comerciais pequenas -> bottom sheet, e loaders

## Convertidas nesta mudança (AppInfoBottomSheet, sem novo design)
- Paywall, variante "Pagamento aguardando confirmação" (sem cobrança Pix em tela): sheet info com "Atualizar status" (reabre se ainda pendente) e "Restaurar compras" (só lojas); fechar leva à Home, sem logout. Saíram: Minha assinatura, Política, Termos, Sair, Excluir conta.
- Paywall, "Premium ativado!": sheet de sucesso (novo `showSuccess`), "Continuar estudando" e fechar levam à Home.
- "Atualize o AprovaAura" (/atualizar): sheet NÃO dispensável (`showBlocking`: sem arrastar, sem toque fora, sem voltar), sem mascote, "Atualizar na loja"/"Recarregar" + "Sair / trocar de conta" (Perfil inalcançável nesse bloqueio: CONFIRMAR com o dono). Sem Política/Termos. Lógica de decisão (min_version) intocada.

## Candidatas (aguardam aprovação do dono)
| Arquivo | Estado | Conteúdo | Recomendação |
|---|---|---|---|
| access_gate_pages.dart ConnectionRequiredPage | conexão necessária (offline grant vencida) | título, texto, tentar de novo, rodapé de conta | sheet não dispensável (mesmo padrão de /atualizar); ainda traz Política/Termos no rodapé |
| paywall_page.dart variante unavailable | assinaturas indisponíveis | ícone, texto, "Tentar de novo" | sheet/dialog |
| paywall_page.dart PaywallCard Mercado Pago pendente | checkout aberto | botões abrir/verificar | manter página (fluxo ativo) |
| paywall_page.dart Pix pendente (PixPaymentPanel) | QR/copia e cola | conteúdo grande | manter página |
| paywall_page.dart planos (none/trialExpired/expired/voluntary/declined) | escolha de plano | rico | manter página |
| my_subscription_page.dart | estados | conteúdo rico | manter página |
| legal_acceptance_page.dart | reaceite | documentos + aceitar | manter página |
| mock_exam/privacy etc. | fora do escopo comercial | - | não analisado |

## Loaders de tela inteira
Já usam os brilhinhos (AppAuraLoader): AccessResolvingPage (access_gate_pages.dart) e agora PaywallLoading (paywall_common.dart, usado em carregar planos e ao ir a "Minha assinatura").
Ainda com CircularProgressIndicator (fora do fluxo comercial, NÃO alterados; aprovar troca):
- lib/features/auth/presentation/pages/invite_page.dart:142
- lib/features/legal/presentation/pages/privacy_page.dart:107
- lib/features/mock_exam/presentation/pages/mock_exam_result_page.dart:481 (verificar se é inline)
- lib/features/partners/presentation/widgets/partner_picker_sheet.dart:94 (dentro de sheet: inline)
- lib/features/portal/presentation/pages/account_pages.dart:301, :752
- lib/features/portal/presentation/pages/admin_pages.dart:1326
- lib/features/portal/presentation/pages/portal_gate.dart:220

## Atualizacao (decisoes finais do dono)
- Pix agora e bottom sheet compacto (carregando com brilhos, QR + codigo, expirado). Cartao Mercado Pago (checkout externo) segue inline.
- /conectar virou sheet nao dispensavel, sem mascote, so "Tentar novamente" e "Sair / trocar de conta"; sem Politica/Termos.
- Mantidas como pagina (varias secoes, selecao de plano, formularios, listas ou navegacao profunda): planos do paywall, Minha assinatura, aceite legal, portal, telas de conteudo. Criterio: converte o que cabe sem scroll, acao unica/binaria, sem navegar mais fundo.
- Novo "Como funciona" (botao i no paywall e em Minha assinatura), com Politica e Termos ao final.
- Loaders de tela inteira trocados por AppAuraLoader: invite_page, privacy_page, portal_gate, partner_picker_sheet. Mantidos: spinners em botao (portal) e anel de acerto do simulado (nao e loading).
