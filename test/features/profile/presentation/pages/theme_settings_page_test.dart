import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:aura/features/profile/presentation/widgets/theme_toggle_card.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group(ThemeSettingsPage, () {
    testWidgets('shows the system option and the light/dark toggle', (
      tester,
    ) async {
      await tester.pumpApp(
        const ThemeSettingsPage(),
        providers: [BlocProvider<ThemeCubit>(create: (_) => ThemeCubit())],
      );
      await tester.pumpAndSettle();

      expect(find.text('Automático'), findsOneWidget);
      expect(find.byType(ThemeToggleCard), findsOneWidget);
    });

    testWidgets('tapping the toggle switches the theme mode', (tester) async {
      final cubit = ThemeCubit();
      await cubit.setMode(ThemeMode.light);
      await tester.pumpApp(
        const ThemeSettingsPage(),
        providers: [BlocProvider<ThemeCubit>.value(value: cubit)],
      );
      await tester.pumpAndSettle();

      expect(find.text('Claro'), findsOneWidget);

      await tester.tap(find.byType(ThemeToggleCard));
      await tester.pumpAndSettle();

      expect(cubit.state, ThemeMode.dark);
      expect(find.text('Escuro'), findsOneWidget);
    });
  });
}
