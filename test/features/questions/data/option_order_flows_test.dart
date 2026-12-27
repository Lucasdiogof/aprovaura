import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/cache/offline_cache.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/core/sync/pending_sync_queue.dart';
import 'package:aura/features/atualidades/data/dossier_question_repository_impl.dart';
import 'package:aura/features/favorites/data/favorites_repository_impl.dart';
import 'package:aura/features/favorites/domain/entities/favorite_question.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/data/preloaded_question_repository.dart';
import 'package:aura/features/questions/data/question_repository_impl.dart';
import 'package:aura/features/questions/data/quick_practice_question_repository_impl.dart';
import 'package:aura/features/questions/data/review_question_repository_impl.dart';
import 'package:aura/features/questions/domain/entities/question.dart';
import 'package:aura/features/questions/domain/repositories/question_repository.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_cubit.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_state.dart';

/// Every source of questions, from the server row to what the screen gets:
/// the right option stays right after the shuffle, in the three languages,
/// with 4 and 5 options, and `preserve_option_order` is obeyed.
class _Server extends http.BaseClient {
  bool offline = false;
  bool paging = true;

  static const _names = {
    'pt-BR': ['zero', 'um', 'dois', 'três', 'quatro'],
    'en': ['zero', 'one', 'two', 'three', 'four'],
    'es': ['cero', 'uno', 'dos', 'tres', 'cuatro'],
  };

  static String right(String locale, int index) => _names[locale]![index];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (offline) throw http.ClientException('offline');
    final name = request.url.pathSegments.last;
    if (name == 'get_catalog_questions_page' && !paging) {
      return _answer(request, {'code': 'PGRST202', 'message': 'no'}, 404);
    }
    if (request.method == 'GET') return _answer(request, <dynamic>[], 200);
    final body =
        jsonDecode((request as http.Request).body) as Map<String, dynamic>;
    final names = _names[body['p_locale']]!;
    return _answer(request, [
      for (var i = 0; i < 10; i++)
        {
          'id': 'q$i',
          'order_index': i,
          'total_count': 10,
          'prompt': 'p$i',
          // Even ids have 4 options, odd ones 5; q0 to q4 keep their order.
          'options': names.take(4 + i % 2).toList(),
          'correct_index': i % 4,
          'difficulty': 'medio',
          if (i < 5) 'preserve_option_order': true,
          if (i == 5) 'preserve_option_order': false,
          if (i == 6) 'preserve_option_order': null,
        },
    ], 200);
  }

  http.StreamedResponse _answer(http.BaseRequest r, Object body, int status) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(body))),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: r,
      );
}

class _Progress extends Mock implements ProgressRepository {}

class _Favorites extends Mock implements FavoritesRepository {}

class _Monitor extends Mock implements ConnectionMonitor {}

class _Queue extends Mock implements PendingSyncQueue {}

class _Locale extends LocaleCubit {
  void use(AppLanguage l) => emit(l);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Server server;
  late _Locale locale;
  late _Monitor monitor;
  late Map<String, Future<QuestionRepository> Function()> sources;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    locale = _Locale();
    monitor = _Monitor();
    when(() => monitor.isOnline).thenAnswer((_) => !server.offline);
    final queue = _Queue();
    when(queue.pendingAnswerIds).thenReturn({});
    final client = SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: server,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': _jwt(),
        'refresh_token': 'r',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {
          'id': 'u1',
          'aud': 'authenticated',
          'app_metadata': <String, dynamic>{},
          'user_metadata': <String, dynamic>{},
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
    final cache = OfflineCache(await SharedPreferences.getInstance());
    final catalog = QuestionRepositoryImpl(client, locale, cache);
    final review = ReviewQuestionRepositoryImpl(client, locale, cache);
    final quick = QuickPracticeQuestionRepositoryImpl(
      client,
      locale,
      cache,
      queue,
      monitor,
    );
    final dossier = DossierQuestionRepositoryImpl(client, locale);
    final favorites = FavoritesRepositoryImpl(
      client,
      locale,
      cache,
      queue,
      monitor,
    );
    sources = {
      'praticar': () async => catalog,
      'revisão de erros': () async => review,
      'treino rápido': () async => quick,
      'dossiê': () async => dossier,
      'favoritos': () async {
        final r = await favorites.listFavoriteQuestions('n');
        return PreloadedQuestionRepository([
          for (final f in (r as Success<List<FavoriteQuestion>>).data)
            f.question,
        ]);
      },
    };
  });

  Future<List<Question>> shown(String source) async {
    final cubit = MultipleChoiceCubit(
      await sources[source]!(),
      _Progress(),
      _Favorites(),
      catalogNodeId: 'n',
      trackProgress: false,
    );
    addTearDown(cubit.close);
    final state = await cubit.stream
        .firstWhere((s) => s is! MultipleChoiceLoading)
        .timeout(const Duration(seconds: 5));
    return (state as MultipleChoicePlaying).questions;
  }

  void check(List<Question> questions, AppLanguage language) {
    final db = language.databaseLocale;
    expect(questions, hasLength(10));
    for (final q in questions) {
      final i = int.parse(q.id.substring(1));
      expect(q.options, hasLength(4 + i % 2));
      expect(q.options.toSet(), hasLength(q.options.length));
      expect(q.options[q.correctIndex], _Server.right(db, i % 4));
      if (i < 5) {
        expect(q.options, [
          for (var o = 0; o < 4 + i % 2; o++) _Server.right(db, o),
        ], reason: 'q$i keeps the stored order');
      }
    }
  }

  for (final source in [
    'praticar',
    'revisão de erros',
    'treino rápido',
    'dossiê',
    'favoritos',
  ]) {
    test('$source: right index and stored order, in every language', () async {
      final orders = <String>{};
      for (final language in AppLanguage.values) {
        locale.use(language);
        for (var round = 0; round < 8; round++) {
          final questions = await shown(source);
          check(questions, language);
          orders.add(
            questions.where((q) => q.id == 'q7').single.correctIndex.toString(),
          );
        }
      }
      // The others are still shuffled (24 rounds in a row in the same place
      // has odds of 5^-23).
      expect(orders.length, greaterThan(1));
    });
  }

  test('praticar offline: the saved block keeps the flag', () async {
    locale.use(AppLanguage.portuguese);
    await shown('praticar');
    server.offline = true;
    check(await shown('praticar'), AppLanguage.portuguese);
  });

  test('praticar and treino rápido offline, from whole saved decks', () async {
    locale.use(AppLanguage.portuguese);
    server.paging = false;
    await shown('praticar');
    server.offline = true;
    check(await shown('praticar'), AppLanguage.portuguese);
    check(await shown('treino rápido'), AppLanguage.portuguese);
  });
}

String _jwt() {
  String b(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(hours: 1));
  return '${b({'alg': 'HS256'})}.${b({'exp': exp.millisecondsSinceEpoch ~/ 1000, 'sub': 'u1'})}.sig';
}
