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
        maxChars: 11000,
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
      maxChars: 10000,
    );
    expect(cache.keysWithPrefix(prefix), ['${prefix}huge']);
  });
}
