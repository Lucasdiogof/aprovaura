import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/cache/offline_cache.dart';

void main() {
  test('writeBounded keeps only the most recent decks', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cache = OfflineCache(prefs);
    final prefix = cache.publicKey('questions.');
    for (var i = 0; i < 5; i++) {
      await cache.writeBounded('${prefix}n$i', [i], prefix: prefix, max: 3);
    }
    // Reopening n2 makes it the newest.
    await cache.writeBounded('${prefix}n2', [2], prefix: prefix, max: 3);
    await cache.writeBounded('${prefix}n5', [5], prefix: prefix, max: 3);
    expect(cache.keysWithPrefix(prefix).toSet(), {
      '${prefix}n4',
      '${prefix}n2',
      '${prefix}n5',
    });
    expect(cache.read('${prefix}n0'), isNull);
  });

  test('writeBounded also caps total size, keeping the newest deck', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cache = OfflineCache(prefs);
    final prefix = cache.publicKey('questions.');
    final big = List.filled(400, 'x' * 10); // ~5.2k chars once encoded
    for (var i = 0; i < 4; i++) {
      await cache.writeBounded(
        '${prefix}n$i',
        big,
        prefix: prefix,
        max: 40,
        maxBytes: 11000,
      );
    }
    // Room for two decks of ~5.2k chars under 11k.
    expect(cache.keysWithPrefix(prefix).toSet(), {
      '${prefix}n2',
      '${prefix}n3',
    });
    await cache.writeBounded(
      '${prefix}huge',
      List.filled(5000, 'y' * 10),
      prefix: prefix,
      maxBytes: 10000,
    );
    expect(cache.keysWithPrefix(prefix), ['${prefix}huge']);
  });

  test('decks saved before the limits existed are trimmed on the next '
      'write, and logout keeps the public ones', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cache = OfflineCache(prefs);
    final prefix = cache.publicKey('questions.');
    final big = List.filled(60000, 'x').join(); // ~60k chars per deck
    // Legacy state: 100 decks written with plain write(), no index key.
    for (var i = 0; i < 100; i++) {
      await cache.write('${prefix}old$i', big);
    }
    await cache.writeBounded('${prefix}new', big, prefix: prefix);

    final kept = cache.keysWithPrefix(prefix);
    expect(kept, contains('${prefix}new'));
    expect(kept.length, lessThanOrEqualTo(40));
    final chars = kept.fold<int>(0, (n, k) => n + prefs.getString(k)!.length);
    expect(chars, lessThanOrEqualTo(3000000));

    await cache.clearUserData();
    expect(cache.keysWithPrefix(prefix), isNotEmpty);
  });
}
