import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/core/config/env_config.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/loading/app_blocking_loading_cubit.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/core/theme/theme_cubit.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/auth/domain/entities/app_user.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/error_review/domain/repositories/error_review_repository.dart';
import 'package:aura/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:aura/features/home/domain/repositories/daily_goal_repository.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_cubit.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_state.dart';
import 'package:aura/features/home/presentation/pages/home_shell_page.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/questions/presentation/widgets/quiz_answer_option.dart';
import 'package:aura/features/streak/domain/repositories/streak_repository.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_card.dart';
import 'package:aura/features/xp/domain/repositories/xp_repository.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/features/error_review/domain/entities/error_topic.dart';
import 'package:aura/features/favorites/domain/entities/favorite_topic.dart';
import 'package:aura/features/progress/domain/entities/profile_stats.dart';
import 'package:aura/features/error_review/presentation/pages/error_review_list_page.dart';
import 'package:aura/features/favorites/presentation/pages/favorites_list_page.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_cubit.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_state.dart';
import 'package:aura/main.dart' show auraClientHeader, auraOptionsMaxHeader;
import 'package:aura/shared/widgets/app_button.dart';

class _Req {
  _Req(this.name, this.start, this.ms, this.status);
  final String name;
  final int start;
  final int ms;
  final int status;
}

class _LogClient extends http.BaseClient {
  final inner = http.Client();
  final log = <_Req>[];
  final clock = Stopwatch()..start();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final start = clock.elapsedMilliseconds;
    final res = await inner.send(request);
    final bytes = await res.stream.toBytes();
    log.add(
      _Req(
        request.url.pathSegments.isEmpty ? '' : request.url.pathSegments.last,
        start,
        clock.elapsedMilliseconds - start,
        res.statusCode,
      ),
    );
    return http.StreamedResponse(
      Stream.value(bytes),
      res.statusCode,
      headers: res.headers,
      request: request,
      reasonPhrase: res.reasonPhrase,
    );
  }
}

/// Runs the real screens against the real server with a QA account.
/// The session is a refresh token pushed to /data/local/tmp/qa_session.json
/// (see docs/PERFORMANCE.md); nothing here ever sees a password.
/// Writes real progress for that account (answers one topic).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('real server flows', (tester) async {
    final out = <String, Object>{};
    final session =
        jsonDecode(File('/data/local/tmp/qa_session.json').readAsStringSync())
            as Map<String, dynamic>;
    SharedPreferences.setMockInitialValues({});
    final net = _LogClient();
    await Supabase.initialize(
      httpClient: net,
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabasePublishableKey,
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
    final client = Supabase.instance.client;
    client.rest.headers[auraClientHeader] = '1';
    client.rest.headers[auraOptionsMaxHeader] = '5';
    await client.auth.setSession(session['refresh_token'] as String);
    final user = client.auth.currentUser!;

    sl.registerSingleton<SharedPreferences>(
      await SharedPreferences.getInstance(),
    );
    sl
      ..registerLazySingleton<ThemeCubit>(ThemeCubit.new)
      ..registerLazySingleton<LocaleCubit>(LocaleCubit.new)
      ..registerLazySingleton<AppBlockingLoadingCubit>(
        AppBlockingLoadingCubit.new,
      );
    registerSupabaseDependencies();
    wireOfflineSupport();
    wireAccessSupport();
    sl
      ..registerLazySingleton<StreakCubit>(
        () => StreakCubit(sl<StreakRepository>()),
      )
      ..registerLazySingleton<XpCubit>(() => XpCubit(sl<XpRepository>()))
      ..registerLazySingleton<HomeSummaryCubit>(
        () => HomeSummaryCubit(
          sl<DailyGoalRepository>(),
          sl<ErrorReviewRepository>(),
          sl<FavoritesRepository>(),
          sl<MockExamRepository>(),
        ),
      );

    Future<double> until(Finder f, {int ms = 20000}) async {
      final sw = Stopwatch()..start();
      while (f.evaluate().isEmpty && sw.elapsedMilliseconds < ms) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      return sw.elapsedMicroseconds / 1000;
    }

    Future<void> settle([int ms = 700]) async {
      for (var i = 0; i < ms ~/ 50; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: sl<ThemeCubit>()),
          BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
          BlocProvider.value(value: sl<StreakCubit>()),
          BlocProvider.value(value: sl<XpCubit>()),
          BlocProvider.value(value: sl<AccessCubit>()),
          BlocProvider.value(value: sl<AppBlockingLoadingCubit>()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          navigatorObservers: [appRouteObserver],
          home: HomeShellPage(
            user: AppUser(id: user.id, email: 'qa'),
          ),
        ),
      ),
    );
    await settle(2500);
    final summary0 = sl<HomeSummaryCubit>().state;
    out['home_loaded'] = summary0 is HomeSummaryLoaded;
    out['home_goal_answered_before'] = summary0 is HomeSummaryLoaded
        ? summary0.dailyGoal?.answered ?? -1
        : -2;

    // Practice tab, each objective: time until the subject cards show.
    final nb = find.byType(NavigationBar);
    final tabIcons = find.descendant(
      of: nb.evaluate().isEmpty ? find.byType(Scaffold) : nb,
      matching: find.byType(InkResponse),
    );
    await tester.tap(tabIcons.at(1));
    await settle(300);
    final cards = find.byType(SubjectCard);
    final practice = <String, Object>{};
    for (final c in ContentCategory.values) {
      final sw = Stopwatch()..start();
      await sl<ContentCategoryCubit>().select(c);
      await tester.pump();
      await until(cards);
      practice[c.dbValue] = {
        'ms_to_cards': sw.elapsedMilliseconds,
        'cards_built': cards.evaluate().length,
      };
      await settle(600);
    }
    out['practice_by_objective'] = practice;

    // Subjects of the current objective: open, time to first topic, back.
    await sl<ContentCategoryCubit>().select(ContentCategory.enem);
    await settle(1200);
    final subjects = <Object>[];
    final tiles = find.byWidgetPredicate(
      (w) => w.runtimeType.toString().startsWith('CatalogNodeTile'),
    );
    for (var i = 0; i < 4; i++) {
      final card = cards.at(i);
      await tester.ensureVisible(card);
      await settle(200);
      final sw = Stopwatch()..start();
      await tester.tap(card, warnIfMissed: false);
      await tester.pump();
      final first = await until(tiles, ms: 15000);
      final shown = tiles.evaluate().isNotEmpty;
      await settle(500);
      subjects.add({
        'index': i,
        'first_visit_ms': first.round(),
        'tiles': shown,
      });
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      if (nav.canPop()) nav.pop();
      await settle(500);
      final sw2 = Stopwatch()..start();
      await tester.tap(card, warnIfMissed: false);
      await tester.pump();
      final again = await until(tiles, ms: 15000);
      subjects.add({'index': i, 'return_visit_ms': again.round()});
      sw.stop();
      sw2.stop();
      await settle(500);
      if (nav.canPop()) nav.pop();
      await settle(500);
    }
    out['subjects'] = subjects;

    const shots = bool.fromEnvironment('SHOTS');
    if (shots) {
      // The host grabs frames with adb screencap while each scene holds still.
      Future<void> shot(String name) async => settle(5500);

      await sl<LocaleCubit>().setLanguage(AppLanguage.portuguese);
      await settle(1500);
      Future<void> toTop() async {
        await tester.tap(find.text('Todas').first, warnIfMissed: false);
        await settle(900);
        for (var i = 0; i < 4; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, 1500),
          );
          await settle(300);
        }
      }

      await sl<ContentCategoryCubit>().select(ContentCategory.enem);
      await settle(1500);
      await toTop();
      await shot('praticar_enem_topo');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
      await shot('praticar_enem_meio');
      await sl<ContentCategoryCubit>().select(ContentCategory.concurso);
      await settle(1500);
      await toTop();
      await shot('praticar_concurso_topo');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1100));
      await shot('praticar_concurso_meio');
      await sl<ContentCategoryCubit>().select(ContentCategory.vestibular);
      await settle(1500);
      await toTop();
      await shot('praticar_vestibular_topo');
      binding.reportData = out;
      return;
    }

    // Time until the by-category progress answers after opening each subject.
    Future<int> progressMs(int since) async {
      final sw = Stopwatch()..start();
      while (sw.elapsedMilliseconds < 20000) {
        final hit = net.log.where(
          (r) => r.name.startsWith('catalog_node_progress') && r.start >= since,
        );
        if (hit.isNotEmpty) {
          final h = hit.first;
          return h.start + h.ms - since;
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
      return -1;
    }

    List<String> shownTexts([Finder? within]) => tester
        .widgetList<Text>(
          within == null
              ? find.byType(Text)
              : find.descendant(of: within, matching: find.byType(Text)),
        )
        .map((t) => (t.data ?? '').replaceAll('\n', ' '))
        .where((t) => t.isNotEmpty)
        .toList();

    List<double?> bars(Finder within) => tester
        .widgetList<LinearProgressIndicator>(
          find.descendant(
            of: within,
            matching: find.byType(LinearProgressIndicator),
          ),
        )
        .map((b) => b.value)
        .toList();

    final opened = <Object>[];
    for (final i in [0, 5, 10, 15]) {
      if (cards.evaluate().length <= i) continue;
      await tester.ensureVisible(cards.at(i));
      await settle(200);
      final title = tester
          .widgetList<Text>(
            find.descendant(of: cards.at(i), matching: find.byType(Text)),
          )
          .map((t) => t.data ?? '')
          .where((t) => t.isNotEmpty)
          .join(' | ');
      final since = net.clock.elapsedMilliseconds;
      await tester.tap(cards.at(i), warnIfMissed: false);
      final tilesMs = await until(tiles, ms: 15000);
      final prog = await progressMs(since);
      opened.add({
        'card': i,
        'title': title,
        'tiles_ms': tilesMs.round(),
        'progress_ms': prog,
      });
      await settle(300);
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      if (nav.canPop()) nav.pop();
      await settle(500);
    }
    out['subject_open_real'] = opened;

    // Daily goal / stats / pending errors / favorites BEFORE answering.
    Future<Map<String, Object?>> truth() async {
      final stats = await sl<ProgressRepository>().getProfileStats();
      final errs = await sl<ErrorReviewRepository>().listPendingTopics();
      final favs = await sl<FavoritesRepository>().listFavoriteTopics();
      final goal = await sl<DailyGoalRepository>().getTodayAnsweredCount();
      return {
        'answered_total': stats is Success<ProfileStats>
            ? stats.data.totalAnswered
            : -1,
        'correct_total': stats is Success<ProfileStats>
            ? stats.data.correctAnswered
            : -1,
        'error_topics': errs is Success<List<ErrorTopic>>
            ? errs.data.length
            : -1,
        'favorite_topics': favs is Success<List<FavoriteTopic>>
            ? favs.data.length
            : -1,
        'today': goal is Success<int> ? goal.data : -1,
      };
    }

    out['before'] = await truth();

    // Drill into the first subject of the current objective down to a question.
    final opt = find.byType(QuizAnswerOption);
    final node = find.byWidgetPredicate(
      (w) =>
          w.runtimeType.toString() == 'CatalogNodeTile' ||
          w.runtimeType.toString() == 'CatalogLeafTile',
    );
    final eng = find.widgetWithText(SubjectCard, 'English');
    await tester.ensureVisible(eng);
    await settle(300);
    await tester.tap(eng, warnIfMissed: false);
    await settle(1500);
    var depth = 0;
    while (opt.evaluate().isEmpty && depth < 6 && node.evaluate().isNotEmpty) {
      out['topic_list_before'] = shownTexts(node);
      out['bars_before'] = bars(node);
      await tester.ensureVisible(node.first);
      await tester.tap(node.first, warnIfMissed: false);
      await settle(2200);
      depth++;
    }
    out['depth'] = depth;
    out['reached_question'] = opt.evaluate().isNotEmpty;

    final optionCounts = <int>[];
    final answerLog = <Object>[];
    var answered = 0;
    for (var i = 0; i < 10; i++) {
      if (opt.evaluate().isEmpty) break;
      final cubit = BlocProvider.of<MultipleChoiceCubit>(
        tester.element(opt.first),
      );
      final playing = cubit.state as MultipleChoicePlaying;
      final n = opt.evaluate().length;
      optionCounts.add(n);
      if (i == 1) {
        final bm = find.byIcon(Icons.bookmark_border_rounded);
        if (bm.evaluate().isNotEmpty) {
          await tester.tap(bm.first, warnIfMissed: false);
          await settle(1200);
          out['favorited_question'] = playing.currentQuestion.id;
        }
      }
      final correct = playing.currentQuestion.correctIndex;
      const allRight = bool.fromEnvironment('ALL_RIGHT');
      final wantRight = allRight || i.isEven;
      final target = wantRight ? correct : (correct + 1) % n;
      final pick = opt.at(target);
      await tester.ensureVisible(pick);
      await tester.tap(pick, warnIfMissed: false);
      answered++;
      await settle(900);
      final after = cubit.state as MultipleChoicePlaying;
      answerLog.add({
        'id': playing.currentQuestion.id,
        'options': n,
        'correct_index': correct,
        'tapped': target,
        'selected_in_state': after.selectedIndex,
        'wanted_right': wantRight,
      });
      final next = find.byType(AppButton);
      if (next.evaluate().isEmpty) break;
      await tester.tap(next.last, warnIfMissed: false);
      await settle(1300);
    }
    out['answer_log'] = answerLog;
    out['answered_in_ui'] = answered;
    out['options_per_question'] = optionCounts;
    await settle(2500);

    // Back out to the shell; Home must refresh by itself.
    for (var i = 0; i < 10; i++) {
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      if (!nav.canPop()) break;
      nav.pop();
      await settle(900);
      if (node.evaluate().isNotEmpty && !out.containsKey('topic_list_after')) {
        await settle(1500);
        out['topic_list_after'] = shownTexts(node);
        out['bars_after'] = bars(node);
        out['requests_after_return'] = net.log
            .where((r) => r.name.startsWith('catalog_node_progress'))
            .length;
      }
    }
    await settle(3500);
    final home = sl<HomeSummaryCubit>().state;
    out['home_after'] = home is HomeSummaryLoaded
        ? {
            'goal': home.dailyGoal?.answered,
            'pending_errors': home.pendingErrorsCount,
            'favorites': home.favoritesCount,
          }
        : 'not loaded';
    out['after'] = await truth();

    // Pages that read the lists the user just changed.
    for (final page in <Widget>[
      const ErrorReviewListPage(),
      const FavoritesListPage(),
    ]) {
      final since = net.clock.elapsedMilliseconds;
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => page)));
      await settle(2500);
      out['page_${page.runtimeType}'] = {
        'ms_settled_requests': net.log
            .where((r) => r.start >= since)
            .map((r) => r.ms)
            .fold<int>(0, (m, v) => v > m ? v : m),
        'texts': shownTexts().take(14).toList(),
      };
      if (nav.canPop()) nav.pop();
      await settle(600);
    }

    final byName = <String, List<int>>{};
    for (final r in net.log) {
      (byName[r.name] ??= []).add(r.ms);
    }
    out['rpc'] = {
      for (final e in byName.entries)
        e.key: {
          'n': e.value.length,
          'max_ms': e.value.reduce((a, b) => a > b ? a : b),
          'avg_ms': e.value.reduce((a, b) => a + b) ~/ e.value.length,
          'non200': net.log
              .where((r) => r.name == e.key && r.status >= 300)
              .length,
        },
    };

    binding.reportData = out;
  });
}
