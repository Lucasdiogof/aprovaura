import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/domain/subject_area.dart';

/// Fake Supabase transport for the performance harnesses: answers the RPCs
/// the screens call with deterministic data, after a fixed latency, and
/// counts the requests. The harnesses measure what the *app* does (requests
/// made, time on the UI thread, memory); server time is simulated by
/// [latency] and says nothing about real query plans.
class FakeBackend extends http.BaseClient {
  FakeBackend({
    this.latency = const Duration(milliseconds: 250),
    this.totalQuestions = 15000,
    this.deckSize = 20,
  });

  final Duration latency;

  /// Size of the simulated bank: spread over the subjects as counts.
  final int totalQuestions;

  /// Questions returned by `get_catalog_questions` for one topic.
  final int deckSize;

  /// Lets a test answer RPCs itself (stateful scenarios); null = default data.
  Object? Function(String name, Map<String, dynamic> params)? hook;

  /// False = a server without the navigation RPCs (migration 20270111000200):
  /// they answer 404 PGRST202 and the app uses the older calls.
  bool hasNavigationRpcs = const bool.fromEnvironment('NAV_RPCS');
  static const _navigationRpcs = {
    'practice_overview',
    'catalog_children_overview',
    'get_catalog_questions_page',
  };

  final calls = <String, int>{};
  int bytesServed = 0;

  Map<String, int> snapshotCalls() => Map<String, int>.from(calls);

  List<String> _keys(ContentCategory c) =>
      SubjectArea.of(c).expand((a) => a.subjects).toSet().toList();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final isRpc = request.url.path.contains('/rpc/');
    final name = request.url.pathSegments.last;
    if (isRpc) calls[name] = (calls[name] ?? 0) + 1;
    await Future<void>.delayed(isRpc ? latency : Duration.zero);
    // A call without parameters sends the body `null`.
    final decoded = request is http.Request && request.body.isNotEmpty
        ? jsonDecode(request.body)
        : null;
    final params = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};
    if (isRpc && !hasNavigationRpcs && _navigationRpcs.contains(name)) {
      const missing = '{"code":"PGRST202","message":"function not found"}';
      return http.StreamedResponse(
        Stream.value(utf8.encode(missing)),
        404,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    final body = isRpc ? jsonEncode(_answer(name, params)) : '[]';
    bytesServed += body.length;
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }

  Object? _answer(String name, Map<String, dynamic> p) {
    final h = hook;
    if (h != null) {
      final r = h(name, p);
      if (r != null) return r;
    }
    final cat =
        ContentCategory.fromDb(p['p_category'] as String?) ??
        ContentCategory.enem;
    switch (name) {
      case 'practice_overview':
        return {
          'version': 1,
          'subjects': {
            for (final c in ContentCategory.values)
              c.dbValue: [
                for (final k in _keys(c))
                  {'subject': k, 'count': totalQuestions ~/ _keys(c).length},
              ],
          },
          'activity': {
            for (final c in ContentCategory.values)
              c.dbValue: [
                for (final k in _keys(c).take(6))
                  {
                    'subject': k,
                    'answered': 20,
                    'last': DateTime.now().toIso8601String(),
                  },
              ],
          },
        };
      case 'catalog_children_overview':
        final s = p['p_subject'] ?? 'x';
        return [
          for (var i = 0; i < 12; i++)
            {
              'id': 'node-$s-${p['p_parent'] ?? 'root'}-$i',
              'subject': s,
              'parent_id': p['p_parent'],
              'title': 'Tópico $i de $s',
              'description': 'Descrição do tópico $i',
              'icon': null,
              'order_index': i,
              'created_at': '2026-01-01T00:00:00Z',
              'manual_difficulty': null,
              'total': 10,
              'completed': 3,
              'content_version': 1,
            },
        ];
      case 'content_category_subjects':
        final keys = _keys(cat);
        return [
          for (final k in keys)
            {'subject': k, 'question_count': totalQuestions ~/ keys.length},
        ];
      case 'my_subject_activity':
        return [
          for (final k in _keys(cat).take(6))
            {
              'subject': k,
              'answered': 20,
              'last_answered_at': DateTime.now().toIso8601String(),
            },
        ];
      case 'catalog_children':
      case 'catalog_children_with_difficulty':
        final s = p['p_subject'] ?? 'x';
        return [
          for (var i = 0; i < 12; i++)
            {
              'id': 'node-$s-${p['p_parent'] ?? 'root'}-$i',
              'title': 'Tópico $i de $s',
              'description': 'Descrição do tópico $i',
              'icon': null,
            },
        ];
      case 'catalog_node_progress':
      case 'catalog_node_progress_by_category':
        return [
          for (final id in (p['p_node_ids'] as List? ?? const []))
            {'node_id': id, 'completed': 3, 'total': 10},
        ];
      case 'list_favorite_topics':
        return [
          for (var i = 0; i < 15; i++)
            {
              'catalog_node_id': 'fav-$i',
              'subject': 'portugues',
              'title': 'Favorito $i',
              'parent_title': 'Pai',
              'favorite_count': i + 1,
            },
        ];
      case 'list_pending_error_topics':
        return [
          for (var i = 0; i < 15; i++)
            {
              'catalog_node_id': 'err-$i',
              'subject': 'matematica',
              'title': 'Erro $i',
              'parent_title': 'Pai',
              'wrong_count': i + 1,
            },
        ];
      case 'get_daily_question_count':
        return 7;
      case 'get_profile_stats':
        return [
          {'total_answered': 300, 'correct_answered': 180},
        ];
      case 'get_catalog_questions':
        return [for (var i = 0; i < deckSize; i++) question(i)];
      default:
        return <dynamic>[];
    }
  }

  /// A question shaped like the real rows (five options, explanation).
  static Map<String, dynamic> question(int i) => {
    'id': '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
    'catalog_node_id': 'node',
    'prompt': 'Enunciado da questão $i. ${'Texto de apoio ' * 25}',
    'options': [for (var o = 0; o < 5; o++) 'Alternativa $o ${'x' * 40}'],
    'correct_index': i % 5,
    'explanation': 'Explicação da questão $i. ${'Comentário ' * 30}',
    'order_index': i,
    'difficulty': 'medium',
    'created_at': '2026-01-01T00:00:00Z',
  };
}

/// Registers the app's real repositories over [backend] (the same wiring as
/// `main.dart`) and returns the client. No network, no login.
Future<SupabaseClient> bootstrap(FakeBackend backend) async {
  SharedPreferences.setMockInitialValues({});
  await sl.reset();
  final prefs = await SharedPreferences.getInstance();
  final client = SupabaseClient(
    'http://localhost:1',
    'anon',
    httpClient: backend,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  sl.registerSingleton<SharedPreferences>(prefs);
  sl.registerLazySingleton<LocaleCubit>(PerfLocaleCubit.new);
  registerSupabaseDependencies();
  // The real wiring points at Supabase.instance; swap in the fake client
  // (everything is lazy, nothing has resolved it yet).
  await sl.unregister<SupabaseClient>();
  sl.registerSingleton<SupabaseClient>(client);
  return client;
}

class PerfLocaleCubit extends LocaleCubit {
  PerfLocaleCubit() {
    emit(AppLanguage.portuguese);
  }
}

double pct(List<double> v, double p) {
  if (v.isEmpty) return 0;
  final s = [...v]..sort();
  return s[((s.length - 1) * p).round()];
}

Map<String, Object> stats(List<double> v) => {
  'n': v.length,
  'p50': double.parse(pct(v, .5).toStringAsFixed(2)),
  'p90': double.parse(pct(v, .9).toStringAsFixed(2)),
  'p99': double.parse(pct(v, .99).toStringAsFixed(2)),
  'max': double.parse(pct(v, 1).toStringAsFixed(2)),
};

int rssMb() => (ProcessInfo.currentRss / 1048576).round();

/// Collects frame timings while [body] runs.
Future<Map<String, Object>> frames(Future<void> Function() body) async {
  final build = <double>[], raster = <double>[], total = <double>[];
  void on(List<FrameTiming> t) {
    for (final f in t) {
      build.add(f.buildDuration.inMicroseconds / 1000);
      raster.add(f.rasterDuration.inMicroseconds / 1000);
      total.add(f.totalSpan.inMicroseconds / 1000);
    }
  }

  SchedulerBinding.instance.addTimingsCallback(on);
  await body();
  await Future<void>.delayed(const Duration(milliseconds: 300));
  SchedulerBinding.instance.removeTimingsCallback(on);
  return {
    'frames': total.length,
    'build_ms': stats(build),
    'raster_ms': stats(raster),
    'total_ms': stats(total),
    'over_16ms': total.where((t) => t > 16.7).length,
    'over_33ms': total.where((t) => t > 33.4).length,
  };
}

/// Pumps frames until [finder] matches; returns the elapsed milliseconds.
Future<double> untilFound(
  WidgetTester tester,
  Finder finder, {
  int timeoutMs = 15000,
}) async {
  final sw = Stopwatch()..start();
  while (finder.evaluate().isEmpty) {
    await tester.pump(const Duration(milliseconds: 16));
    if (sw.elapsedMilliseconds > timeoutMs) break;
  }
  return sw.elapsedMicroseconds / 1000;
}
