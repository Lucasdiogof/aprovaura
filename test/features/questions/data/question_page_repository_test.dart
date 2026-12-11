import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/questions/data/question_repository_impl.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';

class _Http extends http.BaseClient {
  int status = 200;
  Object Function(Map<String, dynamic> params) body = (_) => <dynamic>[];
  bool offline = false;
  final params = <Map<String, dynamic>>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (offline) throw http.ClientException('offline');
    final p =
        jsonDecode((request as http.Request).body) as Map<String, dynamic>;
    params.add(p);
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body(p)))),
      status,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

List<Map<String, dynamic>> _rows(int from, int to, int total) => [
  for (var i = from; i < to; i++)
    {
      'id': 'q$i',
      'prompt': 'p$i',
      'options': ['a', 'b', 'c', 'd'],
      'correct_index': 0,
      'explanation': null,
      'difficulty': 'medio',
      'order_index': i,
      'total_count': total,
    },
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Http net;
  late OfflineCache cache;
  late QuestionRepositoryImpl repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    net = _Http();
    cache = OfflineCache(await SharedPreferences.getInstance());
    final client = SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: net,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    repo = QuestionRepositoryImpl(
      client,
      LocaleCubit(),
      cache,
      categorySource: () => ContentCategory.enem,
    );
  });

  test(
    'first block: no cursor, server total, next cursor from the last row',
    () async {
      net.body = (p) => _rows(0, 20, 45);
      final r = await repo.getQuestionPage('n') as Success<QuestionPage>;
      expect(r.data.questions.length, 20);
      expect(r.data.totalCount, 45);
      expect(r.data.next!.orderIndex, 19);
      expect(r.data.next!.id, 'q19');
      expect(net.params.single['p_after_order'], isNull);
      expect(net.params.single['p_category'], 'enem');
      expect(net.params.single['p_limit'], 20);
    },
  );

  test('cursor is sent as given and a short block ends the deck', () async {
    net.body = (p) => _rows(40, 45, 45);
    final r =
        await repo.getQuestionPage('n', after: const QuestionCursor(39, 'q39'))
            as Success<QuestionPage>;
    expect(net.params.single['p_after_order'], 39);
    expect(net.params.single['p_after_id'], 'q39');
    expect(r.data.next, isNull);
  });

  test(
    'once the last block arrives the complete deck is saved for offline',
    () async {
      net.body = (p) =>
          p['p_after_order'] == null ? _rows(0, 20, 25) : _rows(20, 25, 25);
      await repo.getQuestionPage('n');
      await repo.getQuestionPage('n', after: const QuestionCursor(19, 'q19'));
      net.offline = true;
      final r = await repo.getQuestionPage('n') as Success<QuestionPage>;
      expect(r.data.questions.length, 25); // whole deck from the cache
      expect(r.data.next, isNull);
    },
  );

  test(
    'a topic never fully read is not saved as if it were complete',
    () async {
      net.body = (p) => _rows(0, 20, 45);
      await repo.getQuestionPage('n');
      net.offline = true;
      final r = await repo.getQuestionPage('n');
      expect(r, isA<Error<QuestionPage>>());
    },
  );

  test(
    'function not deployed (PGRST202): null once, then no more requests',
    () async {
      net
        ..status = 404
        ..body = (p) => {'code': 'PGRST202', 'message': 'nope'};
      expect(await repo.getQuestionPage('n'), isNull);
      expect(await repo.getQuestionPage('n'), isNull);
      expect(net.params.length, 1);
    },
  );
}
