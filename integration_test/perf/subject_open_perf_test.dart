import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/catalog/presentation/widgets/catalog_leaf_tile.dart';
import 'package:aura/features/catalog/presentation/widgets/catalog_node_tile.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/practice/presentation/pages/practice_page.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_card.dart';

import 'perf_support.dart';

/// Time from tapping a subject on Practice to its first topic on screen:
/// first visit (nothing saved) vs return visit (saved copy shown at once,
/// server asked in the background). The fake server answers in [latency];
/// the app's own share is what is left after subtracting the round trips.
/// Run with `PERF_NAME=subject_open` (see docs/PERFORMANCE.md).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('subject open perf', (tester) async {
    final backend = FakeBackend();
    await bootstrap(backend);
    await sl<ContentCategoryCubit>().select(ContentCategory.concurso);
    await tester.pumpWidget(
      BlocProvider<LocaleCubit>.value(
        value: sl<LocaleCubit>(),
        child: MaterialApp(theme: AppTheme.light, home: const PracticePage()),
      ),
    );
    final cards = find.byType(SubjectCard);
    final out = <String, Object>{
      'practice_open_ms': await untilFound(tester, cards),
      'latency_ms': backend.latency.inMilliseconds,
    };
    await tester.pump(const Duration(milliseconds: 600));

    final tiles = find.byWidgetPredicate(
      (w) => w is CatalogNodeTile || w is CatalogLeafTile,
    );
    final first = <double>[];
    final back = <double>[];
    final calls = <String, Object>{};
    for (var i = 0; i < 6; i++) {
      for (final visit in [first, back]) {
        final card = cards.at(i);
        await tester.ensureVisible(card);
        await tester.pump(const Duration(milliseconds: 200));
        backend.calls.clear();
        final sw = Stopwatch()..start();
        await tester.tap(card, warnIfMissed: false);
        await tester.pump();
        await untilFound(tester, tiles);
        visit.add(sw.elapsedMicroseconds / 1000);
        if (identical(visit, first)) {
          calls['subject_$i'] = backend.snapshotCalls();
        }
        await tester.pump(const Duration(milliseconds: 600));
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.pop();
        await tester.pump(const Duration(milliseconds: 500));
      }
    }
    out['first_visit_ms'] = first;
    out['return_visit_ms'] = back;
    out['requests_first_visit'] = calls;
    binding.reportData = out;
  });
}
