import 'package:aura/features/auth/presentation/pages/social_signup_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('suggestUsernameBase', () {
    final valid = RegExp(r'^[A-Za-z0-9._]{3,20}$');

    test(
      'nome do provedor vira usuário válido (sem acento, espaço ou símbolo)',
      () {
        expect(suggestUsernameBase('Oblivion Gaming'), 'oblivion.gaming');
        expect(suggestUsernameBase('João da Conceição!'), 'joao.da.conceica');
      },
    );

    test(
      'sempre cabe no padrão do servidor, mesmo com seed curta, vazia ou longa',
      () {
        for (final s in [
          '',
          'a',
          'Zé',
          '😀😀',
          'x' * 80,
          'og.obliviongaming.oficial@gmail.com'.split('@').first,
        ]) {
          final u = suggestUsernameBase(s);
          expect(valid.hasMatch(u), isTrue, reason: '"$s" -> "$u"');
          expect(u.length <= 16, isTrue);
        }
      },
    );
  });
}
