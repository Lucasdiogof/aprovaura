import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/sync/pending_sync_queue.dart';
import 'package:aura/features/streak/data/streak_repository_impl.dart';

class _Net extends http.BaseClient {
  final rpcs = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final rpc = request.url.pathSegments.last;
    rpcs.add(rpc);
    final body = [
      {
        'current_streak': 5,
        'longest_streak': 5,
        'last_activity_date': '2026-12-14',
        'last_broken_streak': null,
        'streak_break_version': 0,
        'seen_streak_break_version': 0,
      },
    ];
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
  return '${b({'alg': 'HS256'})}.${b({'exp': exp.millisecondsSinceEpoch ~/ 1000})}.s';
}

void main() {
  test('offline streak days are sent before the streak is read', () async {
    SharedPreferences.setMockInitialValues({});
    final net = _Net();
    final client = SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: net,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': _jwt(),
        'refresh_token': 'r',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': 'user-a',
          'aud': 'authenticated',
          'app_metadata': <String, dynamic>{},
          'user_metadata': <String, dynamic>{},
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
    final queue = PendingSyncQueue(
      await SharedPreferences.getInstance(),
      client,
    );
    await queue.enqueue(
      const PendingAction(
        kind: PendingKind.streak,
        key: '2026-12-14',
        payload: {},
      ),
    );
    final repo = StreakRepositoryImpl(client, ConnectionMonitor(client), queue);

    final result = await repo.getOrRefresh();

    expect(result, isA<Success<dynamic>>());
    expect(net.rpcs, [
      'register_activity_completion',
      'get_or_refresh_user_streak',
    ]);
    expect(queue.pendingCount, 0);
  });
}
