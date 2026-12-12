import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/features/flashcards/data/flashcard_repository_impl.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';

class _Server {
  late HttpServer _http;
  int status = 200;
  Object? body;
  final Map<String, Object?> bodies = {};
  final Map<String, int> statuses = {};
  final List<(String, Map<String, dynamic>)> calls = [];

  Future<void> start() async {
    _http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _http.listen((req) async {
      final name = req.uri.pathSegments.last;
      final raw = await utf8.decoder.bind(req).join();
      calls.add((
        name,
        raw.isEmpty ? {} : jsonDecode(raw) as Map<String, dynamic>,
      ));
      req.response.statusCode = statuses[name] ?? status;
      req.response.headers.contentType = ContentType.json;
      req.response.write(
        jsonEncode(bodies.containsKey(name) ? bodies[name] : body),
      );
      await req.response.close();
    });
  }

  int get port => _http.port;
  Future<void> stop() => _http.close(force: true);
  Map<String, dynamic> last(String name) =>
      calls.lastWhere((c) => c.$1 == name).$2;
}

Future<SupabaseClient> _client(int port) async {
  String b(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp =
      DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/
      1000;
  final token =
      '${b({'alg': 'HS256', 'typ': 'JWT'})}.${b({'sub': 'u-1', 'exp': exp, 'role': 'authenticated'})}.sig';
  final c = SupabaseClient('http://127.0.0.1:$port', 'anon-key');
  await c.auth.recoverSession(
    jsonEncode({
      'access_token': token,
      'refresh_token': 'r',
      'token_type': 'bearer',
      'expires_in': 7200,
      'expires_at': exp,
      'user': {
        'id': 'u-1',
        'aud': 'authenticated',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
  return c;
}

const row = {
  'id': 'FC-test',
  'catalog_node_id': 'fixture',
  'subject': 'fixture',
  'front_md': 'SYNTHETIC FRONT',
  'back_md': 'SYNTHETIC BACK',
  'version': 2,
  'translation_revision': 3,
  'requested_locale_served': true,
  'interval_days': 0,
  'ease': 2.5,
  'reps': 0,
  'lapses': 0,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late _Server server;
  late FlashcardRepositoryImpl repo;
  late LocaleCubit locale;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    await server.start();
    locale = LocaleCubit();
    await locale.setLanguage(AppLanguage.english);
    repo = FlashcardRepositoryImpl(await _client(server.port), locale);
  });
  tearDown(() async {
    await locale.close();
    await server.stop();
  });
  test('session sends scope, mode and locale, maps version', () async {
    server.body = [row];
    final result = await repo.session(
      const FlashcardScope(
        nodeId: 'fixture',
        category: 'enem',
        limit: 5,
        newLimit: 20,
        mode: 'new',
      ),
    );
    expect(
      (result as Success<List<Flashcard>>).data.single.translationRevision,
      3,
    );
    expect(server.last('get_flashcard_session'), {
      'p_node_id': 'fixture',
      'p_subject': null,
      'p_category': 'enem',
      'p_locale': 'en',
      'p_limit': 5,
      'p_new_limit': 20,
      'p_mode': 'new',
    });
  });
  test('cached version or translation revision mismatch invalidates', () async {
    server.body = [
      {'id': 'FC-test', 'version': 2, 'translation_revision': 4},
    ];
    expect(
      (await repo.validateSession([Flashcard.fromJson(row)]) as Success<bool>)
          .data,
      isFalse,
    );
    server.body = [
      {'id': 'FC-test', 'version': 2, 'translation_revision': 3},
    ];
    expect(
      (await repo.validateSession([Flashcard.fromJson(row)]) as Success<bool>)
          .data,
      isTrue,
    );
  });
  test('owner mismatch never submitted; receipt preserves UUIDs', () async {
    FlashcardReviewEvent event(String owner) => FlashcardReviewEvent(
      id: 'evt',
      cardId: 'FC-test',
      grade: FlashcardGrade.good,
      reviewedAt: DateTime.utc(2026, 1, 1),
      ownerId: owner,
      contentVersion: 2,
    );
    expect(
      await repo.submit([event('other')]),
      isA<Error<FlashcardReviewReceipt>>(),
    );
    expect(server.calls, isEmpty);
    server.body = {
      'accepted': <Object?>[],
      'duplicates': ['evt'],
      'rejected': <Object?>[],
    };
    final result = await repo.submit([event('u-1')]);
    expect(
      (result as Success<FlashcardReviewReceipt>).data.acknowledged('evt'),
      isTrue,
    );
    expect(
      (server.last('submit_flashcard_reviews')['p_reviews'] as List)
          .single['id'],
      'evt',
    );
  });
  test('premium denied and history cursor mapped', () async {
    server.status = 402;
    server.body = {'code': 'PT402', 'message': 'premium_required'};
    final denied = await repo.session(const FlashcardScope());
    expect(
      (denied as Error<List<Flashcard>>).failure,
      isA<PremiumRequiredFailure>(),
    );
    server.status = 200;
    server.body = [];
    final before = DateTime.utc(2026, 1, 1);
    await repo.history(before: before, beforeId: 'cursor', limit: 50);
    expect(server.last('get_flashcard_history'), {
      'p_before': before.toIso8601String(),
      'p_before_id': 'cursor',
      'p_limit': 50,
    });
  });
}
