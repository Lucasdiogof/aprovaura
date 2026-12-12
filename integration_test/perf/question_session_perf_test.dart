import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_cubit.dart';
import 'package:aura/features/questions/presentation/cubit/multiple_choice_state.dart';
import 'package:aura/features/questions/presentation/widgets/multiple_choice_view.dart';
import 'package:aura/features/questions/presentation/widgets/quiz_answer_option.dart';
import 'package:aura/features/streak/domain/repositories/streak_repository.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/xp/domain/repositories/xp_repository.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/shared/widgets/app_button.dart';

import 'perf_support.dart';

/// A 555-question topic played through the real view over the paged RPC:
/// time per answer->next cycle, visible waits for a block (`isLoadingMore`),
/// requests made, frame timings, then the same topic reopened without a
/// connection (saved blocks). Run with `PERF_NAME=question_session`.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('question session perf', (tester) async {
    const total = 555;
    var offline = false;
    final backend = FakeBackend(latency: const Duration(milliseconds: 150))
      ..hasNavigationRpcs = true;
    backend.hook = (name, p) {
      if (offline) throw const SocketException('offline');
      if (name == 'get_catalog_questions_page') {
        final after = p['p_after_order'] as int?;
        final limit = p['p_limit'] as int;
        final start = after == null ? 0 : after + 1;
        final end = (start + limit).clamp(0, total);
        return [
          for (var i = start; i < end; i++)
            {
              ...FakeBackend.question(i),
              'id': '00000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
              'total_count': total,
            },
        ];
      }
      if (name == 'register_question_answered') return <dynamic>[];
      return null;
    };
    await bootstrap(backend);

    Future<void> open() async {
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
            BlocProvider<XpCubit>(create: (_) => XpCubit(sl<XpRepository>())),
            BlocProvider<StreakCubit>(
              create: (_) => StreakCubit(sl<StreakRepository>()),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: MultipleChoiceView(
                catalogNodeId: 'node',
                onEmpty: (_) => const Text('vazio'),
              ),
            ),
          ),
        ),
      );
    }

    final out = <String, Object>{'latency_ms': 150};
    MultipleChoiceCubit cubit() => tester
        .element(find.byType(QuizAnswerOption).first)
        .read<MultipleChoiceCubit>();

    await open();
    final t0 = Stopwatch()..start();
    await untilFound(tester, find.byType(QuizAnswerOption));
    out['first_question_ms'] = t0.elapsedMicroseconds / 1000;
    out['calls_open'] = backend.snapshotCalls();

    final cycle = <double>[];
    var waits = 0;
    out['frames_online'] = await frames(() async {
      for (var i = 0; i < 60; i++) {
        final sw = Stopwatch()..start();
        await tester.tap(find.byType(QuizAnswerOption).first);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.byType(AppButton).last, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));
        final s = cubit().state;
        if (s is MultipleChoicePlaying && s.isLoadingMore) waits++;
        await tester.pump(const Duration(milliseconds: 250));
        cycle.add(sw.elapsedMicroseconds / 1000);
      }
    });
    out['cycle_ms'] = stats(cycle);
    out['visible_block_waits'] = waits;
    out['pages_requested'] = backend.calls['get_catalog_questions_page'] ?? 0;
    out['rss_mb'] = rssMb();

    // Reopen with no connection: the first saved block must open at once.
    offline = true;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
    await open();
    final t1 = Stopwatch()..start();
    await untilFound(tester, find.byType(QuizAnswerOption), timeoutMs: 8000);
    out['offline_reopen_ms'] = t1.elapsedMicroseconds / 1000;
    out['offline_shows_question'] = find
        .byType(QuizAnswerOption)
        .evaluate()
        .isNotEmpty;
    binding.reportData = out;
  });
}
