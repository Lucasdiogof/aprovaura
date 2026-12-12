// Acessibilidade verificável SEM aparelho: rótulos, área de toque, fonte grande e redução de movimento.
// NÃO substitui um teste de VoiceOver no iPhone (ordem de leitura e fala real).
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/paywall/presentation/widgets/paywall_common.dart';
import 'package:aura/shared/widgets/aura_glow_button.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget host(
    Widget child, {
    double textScale = 1,
    bool reduceMotion = false,
  }) => BlocProvider(
    create: (_) => LocaleCubit(),
    child: MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: child,
      ),
    ),
  );

  Widget frame() => PaywallFrame(
    onClose: () {},
    particles: false,
    showMascot: false,
    bottom: AuraGlowButton(
      label: 'Assinar anual · R\$ 189,90',
      onPressed: () {},
    ),
    children: const [
      Text('Seja Premium'),
      SizedBox(height: 300, child: Text('planos')),
    ],
  );

  testWidgets(
    'X e botão de assinar têm rótulo e área de toque adequados (iOS 44x44)',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(frame()));
      await tester.pump(const Duration(milliseconds: 200));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      handle.dispose();
    },
  );

  testWidgets('fonte em 200% não estoura o layout', (tester) async {
    await tester.pumpWidget(host(frame(), textScale: 2.0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('redução de movimento: o botão com brilho não anima sem parar', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: Center(
            child: AuraGlowButton(label: 'Assinar', onPressed: () {}),
          ),
        ),
        reduceMotion: true,
      ),
    );
    // Se houvesse animação em loop, o pumpAndSettle estouraria o limite de tempo.
    await tester.pumpAndSettle();
  });
}
