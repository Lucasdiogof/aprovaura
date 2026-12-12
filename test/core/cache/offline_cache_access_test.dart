import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/cache/offline_cache.dart';

void main() {
  late OfflineCache cache;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = OfflineCache(await SharedPreferences.getInstance());
  });

  Future<void> seed() async {
    final decks = cache.publicKey('questions.');
    final pages = cache.publicKey('qpages.');
    await cache.writeBounded('${decks}pt.n1.all.all', ['d'], prefix: decks);
    await cache.writeBounded('${pages}pt.n1.all.all.first', {
      'rows': <Object>[],
    }, prefix: pages);
    await cache.write(cache.publicKey('catalog.x'), ['keep']);
    await cache.writeBounded(
      cache.publicKey('theory.pt.sheet.funcoes.all'),
      {'body_md': 'texto premium'},
      prefix: cache.publicKey('theory.pt.sheet.'),
    );
    await cache.write(cache.userKey('u1', 'theory.flags'), ['mine']);
    await cache.write(cache.userKey('u1', 'progress'), ['mine']);
  }

  test(
    'clearProtectedContent drops saved decks and blocks, keeps the rest',
    () async {
      await seed();
      await cache.clearProtectedContent();
      expect(cache.keysWithPrefix(cache.publicKey('questions.')), isEmpty);
      expect(cache.keysWithPrefix(cache.publicKey('qpages.')), isEmpty);
      // texto das fichas Premium também não sobrevive à saída/perda de acesso
      expect(cache.keysWithPrefix(cache.publicKey('theory.')), isEmpty);
      expect(cache.read(cache.userKey('u1', 'theory.flags')), ['mine']);
      expect(cache.read(cache.publicKey('catalog.x')), ['keep']);
      expect(cache.read(cache.userKey('u1', 'progress')), ['mine']);
    },
  );

  test(
    'a new content version drops saved questions; the first one only records',
    () async {
      await seed();
      await cache.syncContentVersion(5); // first time: nothing dropped
      expect(cache.keysWithPrefix(cache.publicKey('qpages.')), isNotEmpty);
      await cache.syncContentVersion(5); // same version: kept
      expect(cache.keysWithPrefix(cache.publicKey('qpages.')), isNotEmpty);
      await cache.syncContentVersion(null); // unknown: kept
      expect(cache.keysWithPrefix(cache.publicKey('questions.')), isNotEmpty);
      await cache.syncContentVersion(6); // content changed (e.g. quarantine)
      expect(cache.keysWithPrefix(cache.publicKey('qpages.')), isEmpty);
      expect(cache.keysWithPrefix(cache.publicKey('questions.')), isEmpty);
      expect(cache.read(cache.publicKey('catalog.x')), ['keep']);
    },
  );

  test('the size limit counts UTF-8 bytes, not characters', () async {
    final prefix = cache.publicKey('qpages.');
    // 2,000 accented letters = 2,000 chars but ~4,000 bytes once stored.
    final accented = 'é' * 2000;
    for (var i = 0; i < 3; i++) {
      await cache.writeBounded(
        '${prefix}n$i',
        accented,
        prefix: prefix,
        maxBytes: 9000,
      );
    }
    // 3 x ~4,002 bytes > 9,000: the oldest goes (by characters all 3 would fit).
    expect(cache.keysWithPrefix(prefix).toSet(), {
      '${prefix}n1',
      '${prefix}n2',
    });
  });
}
