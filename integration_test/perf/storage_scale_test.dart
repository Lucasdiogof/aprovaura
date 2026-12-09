import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:aura/features/content_category/data/subject_catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';

import 'perf_support.dart';

// Isolate closures must not capture the test context (it holds the binding),
// so the isolate work lives in top-level functions with a clean scope.
Future<String> _encodeInIsolate(List<Map<String, dynamic>> rows) =>
    Isolate.run(() => jsonEncode(rows));

Future<void> _decodeInIsolate(String text) =>
    Isolate.run(() => jsonDecode(text)).then((_) {});

/// Serialization on the UI thread (F), the byte cap of the deck cache (G) and
/// a growing bank: 15k / 50k / 100k questions (H).
/// Run: see docs/PERFORMANCE.md (`PERF_NAME=storage`).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Runs [op] and reports its wall time plus the longest stretch the UI
  /// isolate went without servicing a 2 ms timer (what the user feels as jank).
  Future<Map<String, Object>> measure(Future<void> Function() op) async {
    var last = Stopwatch()..start();
    var maxGap = 0;
    final timer = Timer.periodic(const Duration(milliseconds: 2), (_) {
      final gap = last.elapsedMilliseconds;
      if (gap > maxGap) maxGap = gap;
      last = Stopwatch()..start();
    });
    final sw = Stopwatch()..start();
    await op();
    final wall = sw.elapsedMilliseconds;
    timer.cancel();
    return {'wall_ms': wall, 'ui_blocked_max_ms': maxGap};
  }

  testWidgets('storage and scale', (tester) async {
    final out = <String, Object>{};

    // F: JSON of a deck, on the UI isolate vs a background isolate.
    final f = <String, Object>{};
    for (final n in [20, 200, 1000, 3000, 6000]) {
      final rows = [for (var i = 0; i < n; i++) FakeBackend.question(i)];
      late String encoded;
      final enc = await measure(() async => encoded = jsonEncode(rows));
      final dec = await measure(() async => jsonDecode(encoded));
      final encIso = await measure(
        () async => encoded = await _encodeInIsolate(rows),
      );
      final decIso = await measure(() => _decodeInIsolate(encoded));
      f['$n questions'] = {
        'chars': encoded.length,
        'encode_main': enc,
        'decode_main': dec,
        'encode_isolate': encIso,
        'decode_isolate': decIso,
      };
    }
    out['F_serialization'] = f;

    // G: 100 decks of 400 questions through the cache: no cap, 40-deck cap
    // only, and the shipped caps (40 decks + 3M chars).
    final g = <String, Object>{};
    for (final mode in ['uncapped', 'count_only', 'count_and_bytes']) {
      final backend = FakeBackend();
      await bootstrap(backend);
      final cache = sl<OfflineCache>();
      final prefix = cache.publicKey('questions.');
      final rows = [for (var i = 0; i < 400; i++) FakeBackend.question(i)];
      final rss0 = rssMb();
      final t = await measure(() async {
        for (var d = 0; d < 100; d++) {
          final key = '${prefix}n$d';
          switch (mode) {
            case 'uncapped':
              await cache.write(key, rows);
            case 'count_only':
              await cache.writeBounded(
                key,
                rows,
                prefix: prefix,
                maxChars: 1 << 40,
              );
            default:
              await cache.writeBounded(key, rows, prefix: prefix);
          }
        }
      });
      var chars = 0;
      final kept = cache.keysWithPrefix(prefix);
      for (final k in kept) {
        chars += jsonEncode(cache.read(k)).length;
      }
      g[mode] = {
        'decks_kept': kept.length,
        'chars_stored': chars,
        'write_100_decks': t,
        'rss_mb': {'start': rss0, 'end': rssMb()},
      };
    }
    out['G_cache_cap'] = g;

    // H: growing bank. Subject counts scale with the bank; decks of the
    // heaviest topics scale too (average deck x 10).
    final h = <String, Object>{};
    for (final total in [15000, 50000, 100000]) {
      final avgDeck = total ~/ 1000;
      final backend = FakeBackend(
        totalQuestions: total,
        deckSize: avgDeck * 10,
      );
      await bootstrap(backend);
      final rss0 = rssMb();
      final subjects = await measure(
        () => sl<SubjectCatalogRepository>().subjectKeys(
          ContentCategory.concurso,
        ),
      );
      final children = await measure(
        () => sl<CatalogRepository>().getChildren(subject: 'portugues'),
      );
      final deck = await measure(
        () => sl<QuestionRepository>().getQuestions('node-portugues-root-0'),
      );
      h['$total questions'] = {
        'heaviest_deck_questions': avgDeck * 10,
        'subjects_cold': subjects,
        'topics_list': children,
        'open_heaviest_topic': deck,
        'bytes_served': backend.bytesServed,
        'rss_mb': {'start': rss0, 'end': rssMb()},
      };
    }
    out['H_scale'] = h;

    binding.reportData = out;
  });
}
