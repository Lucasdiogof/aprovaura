import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';

void main() {
  testWidgets('carregando mostra brilhos com o texto curto e recusa toque', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppButton(
            label: 'Assinar',
            loadingLabel: 'Processando…',
            isLoading: true,
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    expect(find.text('Processando…'), findsOneWidget);
    expect(find.text('Assinar'), findsNothing);
    expect(find.byType(AppAuraLoader), findsOneWidget);
    await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
    expect(taps, 0);
  });

  testWidgets('loader grande cresce em tela grande, com limite', (
    tester,
  ) async {
    Future<double> sizeAt(Size s) async {
      tester.view.physicalSize = s;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Center(child: AppAuraLoader.large()),
        ),
      );
      return tester.getSize(find.byType(SizedBox).last).width;
    }

    expect(await sizeAt(const Size(390, 844)), 52);
    expect(await sizeAt(const Size(1200, 1600)), closeTo(52 * 1.8, 0.01));
    addTearDown(tester.view.reset);
  });
}
