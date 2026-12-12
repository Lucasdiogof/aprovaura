import 'dart:async';
import 'package:aura/features/flashcards/data/flashcard_lease_lock.dart';
import 'package:flutter_test/flutter_test.dart';

class _Mem implements LeaseStorage {
  final m = <String, String>{};
  @override
  String? read(String k) => m[k];
  @override
  void write(String k, String v) => m[k] = v;
  @override
  void remove(String k) => m.remove(k);
}

void main() {
  test('duas abas sem Web Locks: nenhuma atualizacao perdida', () async {
    final s = _Mem();
    var counter = 0; // estado compartilhado lido/escrito com latência
    Future<void> tab(String id) async {
      for (var i = 0; i < 15; i++) {
        await withLeaseLock<void>(
          s,
          'j',
          () async {
            final v = counter;
            await Future<void>.delayed(const Duration(milliseconds: 2));
            counter = v + 1;
          },
          tabId: id,
          settle: const Duration(milliseconds: 5),
        );
      }
    }

    await Future.wait([tab('A'), tab('B'), tab('C')]);
    expect(counter, 45);
    expect(s.m, isEmpty, reason: 'lease liberado');
  });

  test('lease de aba morta expira e e retomado', () async {
    final s = _Mem()..write('aura-lease:j', 'dead|1');
    var ran = false;
    await withLeaseLock<void>(
      s,
      'j',
      () async => ran = true,
      settle: Duration.zero,
    );
    expect(ran, isTrue);
  });

  test('sem conseguir o lease LANCA, nunca executa sem exclusao', () async {
    final s = _Mem()
      ..write(
        'aura-lease:j',
        'other|${DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch}',
      );
    var ran = false;
    await expectLater(
      withLeaseLock<void>(
        s,
        'j',
        () async => ran = true,
        wait: const Duration(milliseconds: 80),
      ),
      throwsA(isA<StateError>()),
    );
    expect(ran, isFalse);
  });

  test('erro da acao libera o lease', () async {
    final s = _Mem();
    await expectLater(
      withLeaseLock<void>(
        s,
        'j',
        () async => throw StateError('x'),
        settle: Duration.zero,
      ),
      throwsStateError,
    );
    expect(s.m, isEmpty);
  });
}
