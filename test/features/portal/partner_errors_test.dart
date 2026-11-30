import 'package:flutter_test/flutter_test.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/l10n/portal_strings.dart';
import 'package:aura/features/portal/presentation/widgets/portal_widgets.dart';

void main() {
  const t = PortalStrings(AppLanguage.portuguese);
  String msg(String code) => errorText(t, PortalException(code, code));

  test('cadastro de professor: cada motivo tem mensagem própria', () {
    final generic = msg('algo_desconhecido');
    for (final c in [
      'invalid_code',
      'P0057',
      'code_in_use',
      'already_partner',
      'invalid_pix',
      'invalid_bank',
      'invalid_holder_doc',
      'rejected',
    ]) {
      expect(msg(c), isNot(generic), reason: c);
    }
    expect(msg('invalid_code'), contains('4 a 12'));
  });
}
