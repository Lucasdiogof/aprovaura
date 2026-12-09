import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/presentation/pages/finance_pages.dart';

class _Pt extends Cubit<AppLanguage> implements LocaleCubit {
  _Pt() : super(AppLanguage.portuguese);
  @override
  Future<void> setLanguage(AppLanguage l) async => emit(l);
}

class _Api implements PortalApi {
  final calls = <List<Object?>>[];
  Object? error;
  @override
  Future<void> reconcilePaymentTax(String p, String e, int c) async {
    calls.add([p, e, c]);
    if (error != null) throw error!;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  Future<_Api> open(WidgetTester tester, {Object? error}) async {
    final api = _Api()..error = error;
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => _Pt() as LocaleCubit,
        child: MaterialApp(
          home: Scaffold(
            body: PaymentTaxDialog(
              api: api,
              provider: 'mercadopago',
              externalId: '900',
              grossCents: 2990,
            ),
          ),
        ),
      ),
    );
    return api;
  }

  testWidgets(
    'sem valor padrão: vazio, negativo e acima do bruto não chamam o RPC',
    (tester) async {
      final api = await open(tester);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      for (final v in ['', '-1', '30,00']) {
        await tester.enterText(find.byType(TextField), v);
        await tester.tap(find.text('Continuar'));
        await tester.pump();
      }
      expect(api.calls, isEmpty);
    },
  );

  testWidgets('valor válido pede confirmação e envia centavos', (tester) async {
    final api = await open(tester);
    await tester.enterText(find.byType(TextField), '1,50');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(api.calls, [
      ['mercadopago', '900', 150],
    ]);
  });

  testWidgets('P0050 do servidor mostra a recusa específica', (tester) async {
    await open(tester, error: PortalException('P0050', 'x'));
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ainda é estimada'), findsOneWidget);
  });
}
