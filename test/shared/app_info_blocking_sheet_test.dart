import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/paywall/presentation/widgets/paywall_common.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget host(Widget child) => BlocProvider(
    create: (_) => LocaleCubit(),
    child: MaterialApp(theme: AppTheme.light, home: child),
  );

  testWidgets('sheet bloqueante não fecha por toque fora nem pela ação', (
    tester,
  ) async {
    var acted = 0;
    late BuildContext ctx;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    unawaited(
      AppInfoBottomSheet.showBlocking(
        ctx,
        title: 'Atualize',
        description: 'texto',
        primaryActionLabel: 'Atualizar na loja',
        onPrimaryAction: () => acted++,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Atualize'), findsOneWidget);
    await tester.tap(find.text('Atualizar na loja'));
    await tester.pumpAndSettle();
    expect(acted, 1);
    expect(find.text('Atualize'), findsOneWidget);
  });

  testWidgets('showSuccess: o botão fecha o sheet e chama a ação', (
    tester,
  ) async {
    var acted = 0;
    late BuildContext ctx;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    unawaited(
      AppInfoBottomSheet.showSuccess(
        ctx,
        title: 'Premium ativado!',
        description: 'ok',
        primaryActionLabel: 'Continuar estudando',
        onPrimaryAction: () => acted++,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar estudando'));
    await tester.pumpAndSettle();
    expect(acted, 1);
    expect(find.text('Premium ativado!'), findsNothing);
  });

  testWidgets('PaywallLoading usa o loader dos brilhinhos', (tester) async {
    await tester.pumpWidget(host(const PaywallLoading()));
    expect(find.byType(AppAuraLoader), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
