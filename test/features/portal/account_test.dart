import 'package:aura/features/portal/data/portal_api.dart';
import 'package:aura/features/portal/presentation/widgets/account_menu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('iniciais do avatar', () {
    expect(portalInitials('maria souza lima', 'a@b.c'), 'ML');
    expect(portalInitials('  Ana ', null), 'A');
    expect(portalInitials('', 'zeca@x.com'), 'Z');
    expect(portalInitials(null, null), '?');
    expect(portalInitials('QA Perfil (TESTE)', null), 'QP');
  });

  test('erros de senha do GoTrue viram categorias', () {
    PasswordFailure k(String? code, {String? status}) => classifyPasswordError(
      AuthApiException('x', code: code, statusCode: status),
    );
    expect(
      k('invalid_credentials', status: '400'),
      PasswordFailure.wrongCurrent,
    );
    expect(k('weak_password', status: '422'), PasswordFailure.weak);
    expect(k('same_password', status: '422'), PasswordFailure.same);
    expect(
      k('over_request_rate_limit', status: '429'),
      PasswordFailure.rateLimited,
    );
    expect(k(null, status: '429'), PasswordFailure.rateLimited);
    expect(
      k('reauthentication_needed', status: '400'),
      PasswordFailure.unknown,
    );
    expect(
      classifyPasswordError(AuthRetryableFetchException(message: 'x')),
      PasswordFailure.network,
    );
  });
}
