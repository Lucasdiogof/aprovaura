import 'package:aura/features/payments/data/payments_repository_impl.dart';
import 'package:aura/features/payments/presentation/cubit/payments_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('estado: pixUnavailable persiste ao mudar de fase e entra no ==', () {
    const base = PaymentsState();
    final s = base.copyWith(phase: PayPhase.ready, pixUnavailable: true);
    expect(s.pixUnavailable, isTrue);
    expect(s.copyWith(phase: PayPhase.loading).pixUnavailable, isTrue);
    expect(s == base, isFalse);
  });

  test('PixUnavailableFailure é distinta de falha genérica', () {
    expect(const PixUnavailableFailure().message, 'pix_unavailable');
  });
}
