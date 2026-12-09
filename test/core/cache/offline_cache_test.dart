import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/error/result.dart';

void main() {
  late OfflineCache cache;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    cache = OfflineCache(prefs);
  });

  final row = [
    {'id': 'a'},
  ];

  test(
    'offline: the last good answer comes back; real errors do not',
    () async {
      final key = cache.publicKey('catalog.pt.x');
      final ok = await cache.rowsWithFallback(key, () async => row);
      expect(ok, isA<Success<List<Map<String, dynamic>>>>());

      final offline = await cache.rowsWithFallback(
        key,
        () async => throw const SocketException('down'),
      );
      expect((offline as Success).data, row);

      final refused = await cache.rowsWithFallback(
        key,
        () async => throw StateError('server said no'),
      );
      expect(refused, isA<Error<List<Map<String, dynamic>>>>());
    },
  );

  test('an empty answer is not saved over a good one', () async {
    final key = cache.publicKey('catalog.pt.y');
    await cache.rowsWithFallback(key, () async => row);
    await cache.rowsWithFallback(key, () async => []);
    expect(cache.read(key), row);
  });

  test('language is part of the key: another language never reads it', () {
    final pt = cache.publicKey('catalog.pt-BR.portugues');
    final en = cache.publicKey('catalog.en.portugues');
    cache.write(pt, row);
    expect(cache.read(en), isNull);
  });

  test('personal data is per account and removed on sign-out', () async {
    final a = cache.userKey('user-a', 'progress');
    final b = cache.userKey('user-b', 'progress');
    final pub = cache.publicKey('catalog.pt.z');
    await cache.write(a, {'n': 1});
    await cache.write(pub, row);
    expect(cache.read(b), isNull);

    await cache.clearUserData();
    expect(cache.read(a), isNull);
    expect(cache.read(pub), row);
  });
}
