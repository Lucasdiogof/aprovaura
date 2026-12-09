import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/sync/pending_sync_queue.dart';

typedef _Reply = ({int status, Object body});

class _Net extends http.BaseClient {
  final sent = <({String rpc, Map<String, dynamic> body})>[];
  bool offline = false;
  _Reply Function(String rpc, Map<String, dynamic> body) reply = (_, _) =>
      (status: 200, body: <dynamic>[]);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (offline) throw const SocketException('down');
    final text = request is http.Request ? request.body : '';
    final decoded = text.isEmpty ? null : jsonDecode(text);
    final body = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};
    final rpc = request.url.pathSegments.last;
    sent.add((rpc: rpc, body: body));
    final r = reply(rpc, body);
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(r.body))),
      r.status,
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

Future<void> _signIn(SupabaseClient c, String id) => c.auth.setInitialSession(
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

PendingAction _answer(String q, bool ok) => PendingAction(
  kind: PendingKind.answer,
  key: q,
  payload: {'isCorrect': ok, 'answeredAt': '2026-12-09T10:00:00Z'},
);

void main() {
  late _Net net;
  late SupabaseClient client;
  late PendingSyncQueue queue;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    net = _Net();
    client = SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: net,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await _signIn(client, 'user-a');
    queue = PendingSyncQueue(await SharedPreferences.getInstance(), client);
  });

  test(
    'offline answers are sent in order on reconnect, with their time',
    () async {
      await queue.enqueue(_answer('q1', true));
      await queue.enqueue(_answer('q2', false));
      final synced = <Set<PendingKind>>[];
      queue.onFlushed(synced.add);

      net.offline = true;
      await queue.flush();
      expect(queue.pendingCount, 2, reason: 'nothing lost while offline');

      net.offline = false;
      await queue.flush();
      expect(queue.pendingCount, 0);
      expect(net.sent.map((s) => s.body['p_question_id']), ['q1', 'q2']);
      expect(net.sent.first.body['p_answered_at'], '2026-12-09T10:00:00Z');
      expect(net.sent.last.body['p_is_correct'], false);
      expect(synced.single, {PendingKind.answer});
    },
  );

  test(
    'answering the same question again keeps only the latest answer',
    () async {
      await queue.enqueue(_answer('q1', false));
      await queue.enqueue(_answer('q1', true));
      expect(queue.pendingCount, 1);
      await queue.flush();
      expect(net.sent.single.body['p_is_correct'], true);
    },
  );

  test("another account never sees or sends someone else's queue", () async {
    await queue.enqueue(_answer('q1', true));
    await _signIn(client, 'user-b');
    expect(queue.pendingCount, 0);
    await queue.flush();
    expect(net.sent, isEmpty);

    await _signIn(client, 'user-a');
    expect(queue.pendingCount, 1);
  });

  test('a refused answer is retried and dropped after 3 attempts', () async {
    net.reply = (_, _) =>
        (status: 400, body: {'code': 'XX000', 'message': 'no'});
    await queue.enqueue(_answer('q1', true));
    await queue.flush();
    expect(queue.pendingCount, 1);
    await queue.flush();
    expect(queue.pendingCount, 1);
    await queue.flush();
    expect(queue.pendingCount, 0, reason: 'dropped, never loops forever');
    expect(net.sent.length, 3);
  });

  test('server without the dated function still records the answer', () async {
    net.reply = (rpc, body) => body.containsKey('p_answered_at')
        ? (status: 404, body: {'code': 'PGRST202', 'message': 'missing'})
        : (status: 200, body: <dynamic>[]);
    await queue.enqueue(_answer('q1', true));
    await queue.flush();
    expect(queue.pendingCount, 0);
    expect(net.sent.last.body.containsKey('p_answered_at'), isFalse);
  });

  test(
    'no active Premium: stays queued and is not counted as a failure',
    () async {
      net.reply = (_, _) =>
          (status: 400, body: {'code': 'PT402', 'message': 'premium'});
      await queue.enqueue(_answer('q1', true));
      for (var i = 0; i < 5; i++) {
        await queue.flush();
      }
      expect(queue.pendingCount, 1);

      net.reply = (_, _) => (status: 200, body: <dynamic>[]);
      await queue.flush();
      expect(queue.pendingCount, 0);
    },
  );

  test('overlapping flushes share one run (no duplicate sends)', () async {
    await queue.enqueue(_answer('q1', true));
    await Future.wait([queue.flush(), queue.flush(), queue.flush()]);
    expect(net.sent.length, 1);
  });
}
