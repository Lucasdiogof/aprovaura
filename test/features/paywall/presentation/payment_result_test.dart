import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/paywall/presentation/payment_result.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';

late GlobalKey<NavigatorState> _key;
late GoRouter _router;
late PortalStrings _t;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pump(WidgetTester tester) async {
    resetPaymentResult();
    _key = GlobalKey<NavigatorState>();
    final locale = LocaleCubit();
    await locale.setLanguage(AppLanguage.portuguese);
    _t = PortalStrings(locale.state);
    _router = GoRouter(
      navigatorKey: _key,
      initialLocation: '/assinatura',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const Text('HOME')),
        GoRoute(path: '/assinatura', builder: (_, _) => const Text('PLANOS')),
      ],
    );
    await tester.pumpWidget(
      BlocProvider.value(
        value: locale,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: _router),
      ),
    );
  }

  Future<void> show(
    WidgetTester tester,
    PaymentResult r, {
    bool store = false,
  }) async {
    showPaymentResult(_router, r, _t, store: store, navigatorKey: _key);
    await tester.pumpAndSettle();
  }

  testWidgets('fecha o fluxo, vai à Home e abre o sheet de sucesso', (
    tester,
  ) async {
    await pump(tester);
    await show(tester, PaymentResult.success);
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('PLANOS'), findsNothing);
    expect(find.text('Premium ativado!'), findsOneWidget);
    expect(find.text('Continuar estudando'), findsOneWidget);
    await tester.tap(find.text('Continuar estudando'));
    await tester.pumpAndSettle();
  });

  testWidgets('pendente na loja tem Atualizar status e Restaurar compras', (
    tester,
  ) async {
    await pump(tester);
    await show(tester, PaymentResult.pending, store: true);
    expect(find.text('Pagamento aguardando confirmação'), findsOneWidget);
    expect(find.text('Atualizar status'), findsOneWidget);
    expect(find.text('Restaurar compras'), findsOneWidget);
  });

  testWidgets('pendente no cartão MP não oferece restaurar', (tester) async {
    await pump(tester);
    await show(tester, PaymentResult.pending);
    expect(find.text('Restaurar compras'), findsNothing);
  });

  testWidgets('erro: Tentar novamente reabre /assinatura sobre a Home', (
    tester,
  ) async {
    await pump(tester);
    await show(tester, PaymentResult.subscribeError);
    expect(
      find.text('Não foi possível concluir a contratação'),
      findsOneWidget,
    );
    expect(find.text('Fechar'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('PLANOS'), findsOneWidget);
  });

  testWidgets('erro: Fechar só dispensa o sheet e deixa a Home', (
    tester,
  ) async {
    await pump(tester);
    await show(tester, PaymentResult.noConnection);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('Sem conexão'), findsNothing);
  });

  testWidgets('não abre o mesmo sheet duas vezes', (tester) async {
    await pump(tester);
    showPaymentResult(_router, PaymentResult.conflict, _t, navigatorKey: _key);
    showPaymentResult(_router, PaymentResult.conflict, _t, navigatorKey: _key);
    await tester.pumpAndSettle();
    expect(find.text('Assinatura já vinculada'), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('Assinatura já vinculada'), findsNothing);
  });
}
