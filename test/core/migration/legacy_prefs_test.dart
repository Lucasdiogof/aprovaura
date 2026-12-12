import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Migração: dados locais de versões antigas (chaves removidas, como as das
/// matérias em foco, e valores inesperados) não podem derrubar o app novo.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'chaves legadas desconhecidas e valores inválidos são ignorados',
    () async {
      SharedPreferences.setMockInitialValues({
        'interested_subjects': <String>['Matemática', 'Física'],
        'preferred_subjects': 'Matemática',
        'theme_mode': 'valor-que-nao-existe',
        'app_language': 'klingon',
      });
      final theme = ThemeCubit();
      final locale = LocaleCubit();
      await pumpEventQueue();
      expect(theme.state, ThemeMode.system);
      expect(locale.state, isNotNull);
      await theme.close();
      await locale.close();
    },
  );

  test('chaves legadas não interferem nos valores válidos atuais', () async {
    SharedPreferences.setMockInitialValues({
      'interested_subjects': <String>['Química'],
      'theme_mode': 'dark',
    });
    final theme = ThemeCubit();
    await pumpEventQueue();
    expect(theme.state, ThemeMode.dark);
    await theme.close();
  });
}
