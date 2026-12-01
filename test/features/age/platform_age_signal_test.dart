import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/features/age/data/platform_age_signal.dart';
import 'package:aura/features/age/domain/age_repository.dart';
import 'package:aura/features/age/domain/age_status.dart';
import 'package:aura/features/age/presentation/age_cubit.dart';

class _Repo implements AgeRepository {
  DateTime? saved;
  @override
  Future<AgeError?> setBirthDate(DateTime date) async {
    saved = date;
    return null;
  }

  @override
  Future<AgeError?> requestGuardian({required String email, required bool wantShare, required String lang}) async => null;
}

class _Signals implements PlatformAgeSignalSource {
  _Signals(this.signal);
  PlatformAgeSignal? signal;
  int reads = 0;
  @override
  Future<PlatformAgeSignal?> read() async {
    reads++;
    return signal;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2027, 2, 1);

  test('fromMap: só "shared" com faixa vira sinal; o resto é ausência', () {
    expect(PlatformAgeSignal.fromMap({'status': 'shared', 'lower': 13, 'upper': 15}), const PlatformAgeSignal(lower: 13, upper: 15));
    expect(PlatformAgeSignal.fromMap({'status': 'shared', 'lower': 18, 'upper': null}), const PlatformAgeSignal(lower: 18));
    expect(PlatformAgeSignal.fromMap({'status': 'not_shared'}), isNull);
    expect(PlatformAgeSignal.fromMap({'status': 'unavailable'}), isNull);
    expect(PlatformAgeSignal.fromMap({'status': 'shared'}), isNull);
    expect(PlatformAgeSignal.fromMap(null), isNull);
  });

  test('conflito só quando o declarado é MAIS VELHO que a faixa da loja', () {
    const teen = PlatformAgeSignal(lower: 13, upper: 15);
    expect(declaredOlderThanSignal(DateTime(2000, 1, 1), teen, now), isTrue);
    expect(declaredOlderThanSignal(DateTime(2012, 6, 1), teen, now), isFalse); // 14
    expect(declaredOlderThanSignal(DateTime(2018, 1, 1), teen, now), isFalse); // mais novo: conservador
    expect(declaredOlderThanSignal(DateTime(2000, 1, 1), const PlatformAgeSignal(lower: 18), now), isFalse);
  });

  group('MethodChannelAgeSignalSource', () {
    const ch = MethodChannel('test/age_signals');
    setUp(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ch, null));

    test('plataforma sem suporte: null sem chamar o canal', () async {
      var called = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ch, (_) async {
        called = true;
        return null;
      });
      expect(await const MethodChannelAgeSignalSource(channel: ch, supported: false).read(), isNull);
      expect(called, isFalse);
    });

    test('lê o mapa nativo e trata erro como indisponível', () async {
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(ch, (_) async => {'status': 'shared', 'lower': 16, 'upper': 17});
      const src = MethodChannelAgeSignalSource(channel: ch, supported: true);
      expect(await src.read(), const PlatformAgeSignal(lower: 16, upper: 17));
      messenger.setMockMethodCallHandler(ch, (_) async => throw PlatformException(code: 'x'));
      expect(await src.read(), isNull);
    });
  });

  group('AgeCubit com sinal da loja', () {
    test('declarou mais velho que a loja: avisa uma vez, a segunda confirmação salva', () async {
      final repo = _Repo();
      final sig = _Signals(const PlatformAgeSignal(lower: 13, upper: 15));
      final c = AgeCubit(repo, onChanged: () async {}, signals: sig, now: () => now);
      await c.saveBirthDate(DateTime(1990, 1, 1));
      expect(c.state.error, AgeError.platformMismatch);
      expect(repo.saved, isNull);
      await c.saveBirthDate(DateTime(1990, 1, 1));
      expect(repo.saved, DateTime(1990, 1, 1));
      expect(c.state.error, isNull);
      await c.close();
    });

    test('data diferente depois do aviso é avaliada de novo', () async {
      final repo = _Repo();
      final c = AgeCubit(repo, onChanged: () async {}, signals: _Signals(const PlatformAgeSignal(lower: 13, upper: 15)), now: () => now);
      await c.saveBirthDate(DateTime(1990, 1, 1));
      await c.saveBirthDate(DateTime(2012, 6, 1)); // coerente com 13-15
      expect(repo.saved, DateTime(2012, 6, 1));
      await c.close();
    });

    test('sem sinal (não compartilhado/indisponível) salva direto; declarar-se mais novo salva', () async {
      final repo = _Repo();
      final sig = _Signals(null);
      final c = AgeCubit(repo, onChanged: () async {}, signals: sig, now: () => now);
      await c.saveBirthDate(DateTime(1990, 1, 1));
      expect(repo.saved, DateTime(1990, 1, 1));
      sig.signal = const PlatformAgeSignal(lower: 18);
      await c.saveBirthDate(DateTime(2015, 1, 1));
      expect(repo.saved, DateTime(2015, 1, 1));
      await c.close();
    });
  });
}
