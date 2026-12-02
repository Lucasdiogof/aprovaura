import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/router/app_router.dart';
import 'package:aura/features/access/domain/entities/access_status.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/payments/presentation/cubit/payments_cubit.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';

/// Desfecho final do fluxo de pagamento. O fluxo fecha, a Home fica atrás e o
/// resultado aparece como bottom sheet (não sobre o paywall esvaziado).
enum PaymentResult {
  success,
  pending,
  declined,
  subscribeError,
  restoreError,
  restoreEmpty,
  pricesUnavailable,
  notOffered,
  providerUnavailable,
  conflict,
  noConnection,
}

bool _open = false;

@visibleForTesting
void resetPaymentResult() => _open = false;

/// Vai para a Home e, depois do frame, abre o sheet do [result] sobre ela.
/// O conteúdo é estático: não depende do ciclo de vida da página de origem.
/// [store] = compra pela loja (só nela existe "Restaurar compras").
void showPaymentResult(
  GoRouter router,
  PaymentResult result,
  PortalStrings t, {
  bool store = false,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  if (_open) return; // reconstruções do build não duplicam o sheet
  _open = true;
  router.go('/home');
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final ctx = (navigatorKey ?? rootNavigatorKey).currentContext;
    if (ctx == null || !ctx.mounted) {
      _open = false;
      return;
    }
    final c = _copy(result, t);
    VoidCallback? after;
    void later(VoidCallback f) => after = f;
    String? primary = c.primary;
    VoidCallback? onPrimary;
    String? secondary = c.secondary;
    VoidCallback? onSecondary;
    switch (result) {
      case PaymentResult.success:
        break;
      case PaymentResult.pending:
        onPrimary = () => later(() => unawaited(_refresh(router, t, store)));
        if (store) {
          onSecondary = () => later(() => unawaited(_restore(router, t)));
        } else {
          secondary = null;
        }
      case PaymentResult.restoreEmpty:
        primary = null; // só "Entendi"
        secondary = null;
      default:
        onPrimary = () => later(() => unawaited(router.push('/assinatura')));
    }
    final show = switch (result) {
      PaymentResult.success => AppInfoBottomSheet.showSuccess,
      PaymentResult.pending ||
      PaymentResult.restoreEmpty => AppInfoBottomSheet.showInfo,
      _ => AppInfoBottomSheet.showError,
    };
    await show(
      ctx,
      title: c.title,
      description: c.body,
      primaryActionLabel: primary,
      onPrimaryAction: onPrimary,
      secondaryActionLabel: secondary,
      onSecondaryAction: onSecondary,
    );
    _open = false;
    after?.call();
  });
}

// Servidor confirma antes de liberar: só mostra sucesso se o acesso abriu de fato.
Future<void> _refresh(GoRouter router, PortalStrings t, bool store) async {
  final access = sl<AccessCubit>();
  final wasBlocked = access.gate == AccessGate.paywall;
  await access.refresh(force: true);
  if (wasBlocked && access.gate == AccessGate.open) {
    showPaymentResult(router, PaymentResult.success, t, store: store);
  }
}

Future<void> _restore(GoRouter router, PortalStrings t) async {
  final cubit = sl<PaymentsCubit>();
  final done = Completer<PaymentResult?>();
  final sub = cubit.stream.listen((s) {
    final r = switch (s.phase) {
      PayPhase.success => PaymentResult.success,
      PayPhase.failed => PaymentResult.restoreError,
      PayPhase.conflict => PaymentResult.conflict,
      PayPhase.pending => PaymentResult.pending,
      PayPhase.ready when s.restoreEmpty => PaymentResult.restoreEmpty,
      _ => null,
    };
    if (r != null && !done.isCompleted) done.complete(r);
  });
  unawaited(cubit.restore());
  final r = await done.future.timeout(
    const Duration(seconds: 30),
    onTimeout: () => null,
  );
  await sub.cancel();
  await cubit.close();
  if (r != null) showPaymentResult(router, r, t, store: true);
}

({String title, String body, String? primary, String? secondary}) _copy(
  PaymentResult r,
  PortalStrings t,
) {
  final retry = t('Tentar novamente', 'Try again', 'Intentar de nuevo');
  final close = t('Fechar', 'Close', 'Cerrar');
  ({String title, String body, String? primary, String? secondary}) err(
    String title,
    String body,
  ) => (title: title, body: body, primary: retry, secondary: close);
  return switch (r) {
    PaymentResult.success => (
      title: t('Premium ativado!', 'Premium activated!', '¡Premium activado!'),
      body: t(
        'Pagamento confirmado. Seu acesso completo já está liberado e todo o seu progresso segue exatamente de onde você parou.',
        'Payment confirmed. Your full access is unlocked and all your progress is right where you left it.',
        'Pago confirmado. Tu acceso completo ya está habilitado y todo tu progreso sigue justo donde lo dejaste.',
      ),
      primary: t('Continuar estudando', 'Keep studying', 'Seguir estudiando'),
      secondary: null,
    ),
    PaymentResult.pending => (
      title: t(
        'Pagamento aguardando confirmação',
        'Payment awaiting confirmation',
        'Pago pendiente de confirmación',
      ),
      body: t(
        'Ainda estamos aguardando a confirmação do pagamento. Não é preciso pagar de novo: o acesso é liberado assim que for confirmado.',
        'We are still waiting for the payment to be confirmed. There is no need to pay again: access is released as soon as it is confirmed.',
        'Aún esperamos la confirmación del pago. No hace falta pagar de nuevo: el acceso se libera en cuanto se confirme.',
      ),
      primary: t('Atualizar status', 'Refresh status', 'Actualizar estado'),
      secondary: t(
        'Restaurar compras',
        'Restore purchases',
        'Restaurar compras',
      ),
    ),
    PaymentResult.restoreEmpty => (
      title: t(
        'Nenhuma compra encontrada',
        'No purchases found',
        'Ninguna compra encontrada',
      ),
      body: t(
        'Nenhuma compra encontrada para restaurar nesta conta da loja.',
        'No purchases found to restore on this store account.',
        'No se encontraron compras para restaurar en esta cuenta de la tienda.',
      ),
      primary: null,
      secondary: null,
    ),
    PaymentResult.declined => err(
      t(
        'O pagamento não foi concluído',
        'The payment was not completed',
        'El pago no se completó',
      ),
      t(
        'Você pode tentar novamente ou escolher outro método disponível. Nenhum acesso é liberado sem a confirmação do pagamento.',
        'You can try again or choose another available method. No access is released without payment confirmation.',
        'Puedes intentarlo de nuevo o elegir otro método disponible. No se libera ningún acceso sin la confirmación del pago.',
      ),
    ),
    PaymentResult.subscribeError => err(
      t(
        'Não foi possível concluir a contratação',
        'Could not complete the subscription',
        'No se pudo completar la contratación',
      ),
      t(
        'Ocorreu um erro ao contratar. Tente de novo em instantes; se o valor aparecer cobrado, use "Restaurar compras". Nenhum acesso é liberado sem a confirmação.',
        'An error occurred while subscribing. Try again shortly; if you see a charge, use "Restore purchases". No access is released without confirmation.',
        'Ocurrió un error al contratar. Inténtalo de nuevo en unos instantes; si ves un cobro, usa "Restaurar compras". No se libera acceso sin la confirmación.',
      ),
    ),
    PaymentResult.restoreError => err(
      t(
        'Não foi possível restaurar',
        'Could not restore purchases',
        'No se pudo restaurar',
      ),
      t(
        'Não conseguimos consultar suas compras agora. Confira se está na mesma conta da loja e tente de novo. Nada foi cobrado.',
        'We could not check your purchases right now. Make sure you are on the same store account and try again. Nothing was charged.',
        'No pudimos consultar tus compras ahora. Comprueba que estás en la misma cuenta de la tienda e inténtalo de nuevo. No se cobró nada.',
      ),
    ),
    PaymentResult.pricesUnavailable => err(
      t(
        'Não foi possível carregar os preços',
        'Could not load the prices',
        'No se pudieron cargar los precios',
      ),
      t(
        'A loja não retornou os planos agora. Verifique sua conexão e sua conta da loja e tente de novo. Nada foi cobrado.',
        'The store did not return the plans right now. Check your connection and store account and try again. Nothing was charged.',
        'La tienda no devolvió los planes ahora. Revisa tu conexión y tu cuenta de la tienda e inténtalo de nuevo. No se cobró nada.',
      ),
    ),
    PaymentResult.notOffered => err(
      t(
        'Assinaturas ainda não disponíveis',
        'Subscriptions not available yet',
        'Suscripciones aún no disponibles',
      ),
      t(
        'A assinatura Premium ainda não está aberta neste aplicativo. Nada foi cobrado e o seu acesso e o seu progresso continuam como estão.',
        'Premium subscriptions are not open in this app yet. Nothing was charged and your access and progress stay as they are.',
        'La suscripción Premium aún no está abierta en esta aplicación. No se cobró nada y tu acceso y tu progreso siguen como están.',
      ),
    ),
    PaymentResult.providerUnavailable => err(
      t(
        'Assinatura indisponível no momento',
        'Subscription unavailable right now',
        'Suscripción no disponible por ahora',
      ),
      t(
        'Não conseguimos carregar as opções de assinatura agora. Tente de novo em alguns minutos. Nenhuma cobrança foi feita.',
        'We could not load the subscription options right now. Try again in a few minutes. No charge was made.',
        'No pudimos cargar las opciones de suscripción ahora. Inténtalo de nuevo en unos minutos. No se hizo ningún cobro.',
      ),
    ),
    PaymentResult.conflict => err(
      t(
        'Assinatura já vinculada',
        'Subscription already linked',
        'Suscripción ya vinculada',
      ),
      t(
        'Esta assinatura já está associada a outra conta Aprovaura. Entre nessa conta ou fale com o suporte.',
        'This subscription is already linked to another Aprovaura account. Sign in to that account or contact support.',
        'Esta suscripción ya está asociada a otra cuenta de Aprovaura. Entra en esa cuenta o contacta con soporte.',
      ),
    ),
    PaymentResult.noConnection => err(
      t('Sem conexão', 'No connection', 'Sin conexión'),
      t(
        'Sem conexão. Verifique sua internet e tente de novo.',
        'No connection. Check your internet and try again.',
        'Sin conexión. Revisa tu internet e inténtalo de nuevo.',
      ),
    ),
  };
}
