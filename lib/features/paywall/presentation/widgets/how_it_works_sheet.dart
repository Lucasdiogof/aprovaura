import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/config/app_info.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/payments/domain/payments.dart';
import 'package:aura/features/payments/presentation/cubit/payments_cubit.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/shared/utils/external_link.dart';

/// Botão "i" do paywall e de Minha assinatura: abre o sheet "Como funciona".
class HowItWorksButton extends StatelessWidget {
  const HowItWorksButton({super.key, this.compact = false});

  /// Ícones mais juntos (ao lado do X do paywall).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    return IconButton(
      tooltip: t('Como funciona', 'How it works', 'Cómo funciona'),
      visualDensity: compact ? VisualDensity.compact : null,
      icon: const Icon(Icons.info_outline_rounded),
      onPressed: () => showHowItWorksSheet(context),
    );
  }
}

/// Preços por plano, do mesmo catálogo que o paywall exibe (Mercado Pago: valor
/// do servidor; lojas: preço real da loja). Vazio enquanto o catálogo não carregou.
Map<PayPlan, String> howItWorksPrices(
  PaymentsState s,
  PayProvider here,
  PortalStrings t,
) => here == PayProvider.mercadopago
    ? {
        for (final o in s.config.catalog)
          if (o.provider == PayProvider.mercadopago && o.priceCents != null)
            o.plan: t.money(o.priceCents!),
      }
    : {for (final p in s.plans) p.offer.plan: p.priceLabel};

Future<void> showHowItWorksSheet(BuildContext context) {
  var prices = const <PayPlan, String>{};
  try {
    final pay = context.read<PaymentsCubit>();
    prices = howItWorksPrices(
      pay.state,
      pay.provider,
      PortalStrings.read(context),
    );
  } catch (_) {
    // Fora de um PaymentsCubit: o texto simplesmente não cita valores.
  }
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.colors.surfaceElevated,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => HowItWorksSheet(prices: prices),
  );
}

class HowItWorksSheet extends StatelessWidget {
  const HowItWorksSheet({super.key, this.prices = const {}});

  final Map<PayPlan, String> prices;

  String _plansText(PortalStrings t) {
    final m = prices[PayPlan.monthly], a = prices[PayPlan.annual];
    final values = m != null && a != null
        ? t(
            'Mensal por $m e anual por $a',
            'Monthly for $m and annual for $a',
            'Mensual por $m y anual por $a',
          )
        : m != null
        ? t('Plano mensal por $m', 'Monthly plan for $m', 'Plan mensual por $m')
        : a != null
        ? t('Plano anual por $a', 'Annual plan for $a', 'Plan anual por $a')
        : t(
            'Há plano mensal e plano anual; os valores aparecem na tela de assinatura',
            'There are monthly and annual plans; prices are shown on the subscription screen',
            'Hay plan mensual y plan anual; los valores aparecen en la pantalla de suscripción',
          );
    return t(
      '$values (o preço final é o exibido na compra e pode variar conforme a loja e o país). O Premium libera questões e simulados, revisão de erros e favoritos, mapas, atualidades, trilhas, estatísticas e metas, com a mesma conta no Android, iOS e Web. A correção de redações está incluída no Premium, sujeita à disponibilidade do serviço de correção.',
      '$values (the final price is the one shown at purchase and may vary by store and country). Premium unlocks questions and mock exams, mistake review and favorites, maps, current affairs, tracks, stats and goals, with one account on Android, iOS and Web. Essay correction is included in Premium, subject to the availability of the correction service.',
      '$values (el precio final es el mostrado al comprar y puede variar según la tienda y el país). Premium habilita preguntas y simulacros, revisión de errores y favoritos, mapas, actualidades, rutas, estadísticas y metas, con la misma cuenta en Android, iOS y Web. La corrección de redacciones está incluida en Premium, sujeta a la disponibilidad del servicio de corrección.',
    );
  }

  // Só afirma o que o app/servidor implementam hoje.
  List<(String, String)> _faq(PortalStrings t) => [
    (
      t(
        'Como funciona o período gratuito?',
        'How does the free period work?',
        '¿Cómo funciona el período gratuito?',
      ),
      t(
        'Quem cria uma conta nova tem 72 horas de acesso completo, sem cobrança. Ao fim, o conteúdo pede uma assinatura; seu histórico e seu progresso ficam guardados.',
        'New accounts get 72 hours of full access, at no charge. When it ends, the content asks for a subscription; your history and progress stay saved.',
        'Las cuentas nuevas tienen 72 horas de acceso completo, sin cobro. Al terminar, el contenido pide una suscripción; tu historial y tu progreso quedan guardados.',
      ),
    ),
    (
      t(
        'Quais são os planos?',
        'What are the plans?',
        '¿Cuáles son los planes?',
      ),
      _plansText(t),
    ),
    (
      t(
        'Qual a diferença entre loja, cartão e Pix?',
        'What is the difference between store, card and Pix?',
        '¿Cuál es la diferencia entre tienda, tarjeta y Pix?',
      ),
      t(
        'Na loja (App Store ou Google Play) a assinatura renova sozinha e a cobrança é da sua conta da loja. No cartão (Mercado Pago, na Web) também renova sozinha. O Pix é avulso: vale pelo período comprado e não renova; para continuar, é preciso comprar de novo.',
        'In the store (App Store or Google Play) the subscription renews by itself and is billed to your store account. By card (Mercado Pago, on the Web) it also renews by itself. Pix is one-time: it lasts the period you bought and does not renew; to continue you buy again.',
        'En la tienda (App Store o Google Play) la suscripción se renueva sola y se cobra en tu cuenta de la tienda. Con tarjeta (Mercado Pago, en la Web) también se renueva sola. El Pix es único: vale por el período comprado y no se renueva; para continuar hay que comprar de nuevo.',
      ),
    ),
    (
      t('Como cancelo?', 'How do I cancel?', '¿Cómo cancelo?'),
      t(
        'Loja: cancele na própria loja (App Store ou Google Play). Cartão do Mercado Pago: toque em "Cancelar renovação" em Minha assinatura (no app ou na Web). Pix: não há o que cancelar, ele não renova. Depois de cancelar, o acesso vale até o fim do período já pago.',
        'Store: cancel in the store itself (App Store or Google Play). Mercado Pago card: tap "Cancel renewal" in My subscription (in the app or on the Web). Pix: nothing to cancel, it does not renew. After cancelling, access lasts until the end of the paid period.',
        'Tienda: cancela en la propia tienda (App Store o Google Play). Tarjeta de Mercado Pago: toca "Cancelar renovación" en Mi suscripción (en la app o en la Web). Pix: no hay nada que cancelar, no se renueva. Tras cancelar, el acceso vale hasta el fin del período pagado.',
      ),
    ),
    (
      t(
        'Como restauro minhas compras?',
        'How do I restore my purchases?',
        '¿Cómo restauro mis compras?',
      ),
      t(
        'No app, toque em "Restaurar compras" na tela de assinatura, usando a mesma conta da loja da compra. Compras feitas na Web aparecem ao entrar com a mesma conta do AprovAura.',
        'In the app, tap "Restore purchases" on the subscription screen, using the same store account as the purchase. Purchases made on the Web show up when you sign in with the same AprovAura account.',
        'En la app, toca "Restaurar compras" en la pantalla de suscripción, con la misma cuenta de la tienda de la compra. Las compras hechas en la Web aparecen al entrar con la misma cuenta de AprovAura.',
      ),
    ),
    (
      t('E o reembolso?', 'What about refunds?', '¿Y el reembolso?'),
      t(
        'Segue as regras de quem cobrou: App Store, Google Play ou Mercado Pago. Solicite pelo canal deles; o AprovAura não consegue reembolsar pela loja.',
        'It follows the rules of whoever billed you: App Store, Google Play or Mercado Pago. Request it through their channel; AprovAura cannot refund on the stores\' behalf.',
        'Sigue las reglas de quien cobró: App Store, Google Play o Mercado Pago. Solicítalo por su canal; AprovAura no puede reembolsar por la tienda.',
      ),
    ),
    (
      t(
        'E meus dados e privacidade?',
        'What about my data and privacy?',
        '¿Y mis datos y privacidad?',
      ),
      t(
        'Os dados de pagamento ficam com a loja ou o Mercado Pago; o AprovAura só recebe a confirmação de que o acesso está ativo. Veja a política abaixo para saber como tratamos seus dados.',
        'Payment data stays with the store or Mercado Pago; AprovAura only receives confirmation that access is active. See the policy below for how we handle your data.',
        'Los datos de pago quedan con la tienda o Mercado Pago; AprovAura solo recibe la confirmación de que el acceso está activo. Consulta la política abajo para saber cómo tratamos tus datos.',
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = PortalStrings.watch(context);
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final config = sl<AuthRepository>().publicConfig();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          children: [
            Text(
              t('Como funciona', 'How it works', 'Cómo funciona'),
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            for (final (q, a) in _faq(t)) ...[
              Text(
                q,
                style: text.titleSmall?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                a,
                style: text.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
            ],
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () =>
                      openExternalLink(context, AppInfo.privacyPolicyUrl),
                  child: Text(
                    t(
                      'Política de privacidade',
                      'Privacy policy',
                      'Política de privacidad',
                    ),
                  ),
                ),
                FutureBuilder(
                  future: config,
                  builder: (context, snap) {
                    final terms = snap.data?.legal.where(
                      (d) => d.kind == 'terms',
                    );
                    if (terms == null || terms.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return TextButton(
                      onPressed: () =>
                          openExternalLink(context, terms.first.url),
                      child: Text(
                        t('Termos de uso', 'Terms of use', 'Términos de uso'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
