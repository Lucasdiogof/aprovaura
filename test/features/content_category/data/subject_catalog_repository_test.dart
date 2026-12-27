import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/features/content_category/data/subject_catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';

class _Http extends http.BaseClient {
  final calls = <String, int>{};
  bool offline = false;
  Duration latency = Duration.zero;
  Object?
  overview; // body of practice_overview; null = answers like an older server
  bool overviewMissing = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final name = request.url.pathSegments.last;
    calls[name] = (calls[name] ?? 0) + 1;
    await Future<void>.delayed(latency);
    if (offline) throw http.ClientException('offline');
    if (name == 'practice_overview' && overviewMissing) {
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(jsonEncode({'code': 'PGRST202', 'message': 'nope'})),
        ),
        404,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    final body = switch (name) {
      'practice_overview' when overview != null => overview,
      'content_category_subjects' => [
        {'subject': 'portugues', 'question_count': 10},
        {'subject': 'matematica', 'question_count': 10},
      ],
      _ => <dynamic>[],
    };
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

String _jwt() {
  String b(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(hours: 1));
  return '${b({'alg': 'HS256'})}.${b({'exp': exp.millisecondsSinceEpoch ~/ 1000, 'sub': 'x'})}.sig';
}

Future<void> _signIn(SupabaseClient c, String id) async {
  await c.auth.setInitialSession(
    jsonEncode({
      'access_token': _jwt(),
      'refresh_token': 'r',
      'token_type': 'bearer',
      'expires_in': 3600,
      'user': {
        'id': id,
        'aud': 'authenticated',
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
}

void main() {
  late _Http net;
  late SupabaseClient client;
  late SubjectCatalogRepositoryImpl repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    net = _Http();
    client = SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: net,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repo = SubjectCatalogRepositoryImpl(
      client,
      OfflineCache(await SharedPreferences.getInstance()),
    );
  });

  test('second read is served from memory, no new request', () async {
    final first = await repo.subjectKeys(ContentCategory.concurso);
    final before = Map.of(net.calls);
    final second = await repo.subjectKeys(ContentCategory.concurso);
    expect(second, first);
    expect(net.calls, before);
    expect(repo.peekSubjectKeys(ContentCategory.concurso), first);
  });

  test('simultaneous reads share one round trip', () async {
    net.latency = const Duration(milliseconds: 50);
    final r = await Future.wait([
      repo.subjectKeys(ContentCategory.enem),
      repo.subjectKeys(ContentCategory.enem),
      repo.subjectKeys(ContentCategory.enem),
    ]);
    expect(r[0], r[1]);
    // One read fetches every objective (raw lists), however many callers asked
    // at once.
    expect(
      net.calls['content_category_subjects'],
      ContentCategory.values.length,
    );
    expect(net.calls['my_subject_activity'], 1);
  });

  test('offline after a good read still answers from the cache', () async {
    final good = await repo.subjectKeys(ContentCategory.enem);
    net.offline = true;
    final again = await repo.refreshSubjectKeys(ContentCategory.enem);
    expect(again.toSet(), good.toSet());
  });

  test('another account never sees the previous memo', () async {
    await _signIn(client, 'user-a');
    await repo.subjectKeys(ContentCategory.enem);
    expect(repo.peekSubjectKeys(ContentCategory.enem), isNotNull);

    await _signIn(client, 'user-b');
    // The ordered memo belongs to user-a: user-b triggers a fresh read.
    final calls = net.calls['my_subject_activity'] ?? 0;
    await repo.subjectKeys(ContentCategory.enem);
    expect(net.calls['my_subject_activity'], greaterThan(calls));
  });

  const overview = {
    'version': 7,
    'subjects': {
      'enem': [
        {'subject': 'matematica', 'count': 9},
        {'subject': 'fisica', 'count': 4},
      ],
      'vestibular': [
        {'subject': 'portugues', 'count': 5},
      ],
      'concurso': [
        {'subject': 'direito', 'count': 3},
      ],
    },
    'activity': {
      'enem': [
        {'subject': 'fisica', 'answered': 12, 'last': '2999-01-01T00:00:00Z'},
      ],
    },
  };

  group('practice_overview', () {
    test('one request fills the three objectives and the activity', () async {
      net.overview = overview;
      final enem = await repo.subjectKeys(ContentCategory.enem);
      expect(net.calls['practice_overview'], 1);
      expect(net.calls['content_category_subjects'], isNull);
      expect(net.calls['my_subject_activity'], isNull);
      expect(enem.first, 'fisica'); // answered recently: first
      expect(repo.countOf(ContentCategory.concurso, 'direito'), 3);
      expect(repo.contentVersion, 7);
    });

    test('switching objective needs no new request', () async {
      net.overview = overview;
      await repo.subjectKeys(ContentCategory.enem);
      final before = Map.of(net.calls);
      final peek = repo.peekSubjectKeys(ContentCategory.concurso);
      expect(peek, contains('direito'));
      expect(net.calls, before);
    });

    test('server without the function: legacy calls, no retry storm', () async {
      net.overviewMissing = true;
      await repo.subjectKeys(ContentCategory.enem);
      await repo.refreshSubjectKeys(ContentCategory.enem);
      expect(net.calls['practice_overview'], 1);
      expect(net.calls['content_category_subjects'], greaterThan(0));
    });

    test('offline: falls back to the last cached subjects', () async {
      net.overview = overview;
      await repo.subjectKeys(ContentCategory.enem);
      net.offline = true;
      final again = await repo.refreshSubjectKeys(ContentCategory.enem);
      expect(again.toSet().containsAll({'matematica', 'fisica'}), isTrue);
    });

    test(
      'another account does not reuse the previous account ordering',
      () async {
        net.overview = overview;
        await _signIn(client, 'user-a');
        await repo.subjectKeys(ContentCategory.enem);
        await _signIn(client, 'user-b');
        final calls = net.calls['practice_overview'] ?? 0;
        await repo.subjectKeys(ContentCategory.enem);
        expect(net.calls['practice_overview'], greaterThan(calls));
      },
    );
  });
}
