import 'package:aura/features/portal/presentation/pages/portal_gate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('professor só abre as próprias telas do portal', () {
    for (final ok in const [
      '/partners',
      '/partners/students',
      '/partners/students/abc',
      '/partners/stats',
      '/partners/finance',
      '/partners/referrals',
      '/partners/me',
      '/partners/profile',
      '/partners/password',
    ]) {
      expect(partnerMayOpen(ok), isTrue, reason: ok);
    }
    for (final no in const [
      '/partners/users',
      '/partners/users/abc',
      '/partners/teachers',
      '/partners/teachers/abc',
      '/partners/requests',
      '/partners/subscriptions',
      '/partners/audit',
      '/partners/settings',
      '/partners/integrations',
      '/partners/essay-ai',
      '/partners/finance/payments/abc',
      '/partners/finance/teachers/abc',
    ]) {
      expect(partnerMayOpen(no), isFalse, reason: no);
    }
  });
}
