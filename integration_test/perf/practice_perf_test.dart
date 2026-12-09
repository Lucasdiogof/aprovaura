import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/domain/subject_area.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:aura/features/practice/presentation/pages/practice_page.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_card.dart';

import 'perf_support.dart';

/// Practice screen: open, objective switches (cache hit / partial miss),
/// 50 open/close cycles, scroll jank and the alignment of every section.
/// Run: see docs/PERFORMANCE.md (`PERF_NAME=practice`).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('practice perf', (tester) async {
    final backend = FakeBackend();
    await bootstrap(backend);
    Widget app(Widget child) => BlocProvider<LocaleCubit>.value(
      value: sl<LocaleCubit>(),
      child: MaterialApp(theme: AppTheme.light, home: child),
    );
    final cards = find.byType(SubjectCard);
    final cubit = sl<ContentCategoryCubit>();
    final out = <String, Object>{};

    debugPrint('perf step A');
    // A: cold open
    await tester.pumpWidget(app(const PracticePage()));
    out['A_cold_open_ms'] = await untilFound(tester, cards);
    out['A_requests'] = backend.snapshotCalls();

    debugPrint('perf step B');
    // B: objective switches. Each objective is visited twice per lap:
    // first visit = partial miss (subjects known, activity not), the rest =
    // memo hit. A visit older than the TTL would be a hit plus a refresh.
    backend.calls.clear();
    final firstVisit = <double>[];
    final repeat = <double>[];
    final seen = {ContentCategory.enem};
    final order = [
      ContentCategory.vestibular,
      ContentCategory.concurso,
      ContentCategory.enem,
    ];
    for (var i = 0; i < 12; i++) {
      final c = order[i % 3];
      await cubit.select(c);
      await tester.pump();
      final ms = await untilFound(tester, cards);
      (seen.add(c) ? firstVisit : repeat).add(ms);
      await tester.pump(const Duration(milliseconds: 400));
    }
    out['B_switch_first_visit_ms'] = firstVisit;
    out['B_switch_repeat_ms'] = stats(repeat);
    out['B_requests'] = backend.snapshotCalls();

    debugPrint('perf step C');
    // C: 50 open/close cycles
    backend.calls.clear();
    final rss0 = rssMb();
    final open = <double>[];
    for (var i = 0; i < 50; i++) {
      await tester.pumpWidget(app(const PracticePage()));
      open.add(await untilFound(tester, cards));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(app(const SizedBox.shrink()));
      await tester.pump(const Duration(milliseconds: 50));
    }
    out['C_open_ms'] = stats(open);
    out['C_requests'] = backend.snapshotCalls();
    out['C_rss_mb'] = {'start': rss0, 'end': rssMb()};

    debugPrint('perf step D');
    // D: scroll jank on the biggest list (Concursos)
    await cubit.select(ContentCategory.concurso);
    await tester.pumpWidget(app(const PracticePage()));
    await untilFound(tester, cards);
    await tester.pump(const Duration(milliseconds: 500));
    final list = find.byType(CustomScrollView);
    out['D_scroll'] = await frames(() async {
      for (var i = 0; i < 6; i++) {
        await tester.timedDrag(
          list,
          const Offset(0, -500),
          const Duration(milliseconds: 500),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
      for (var i = 0; i < 6; i++) {
        await tester.timedDrag(
          list,
          const Offset(0, 500),
          const Duration(milliseconds: 500),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
    });

    debugPrint('perf step E');
    // E: every section, every objective: where does its title land?
    final align = <Map<String, Object>>[];
    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    for (final c in ContentCategory.values) {
      await cubit.select(c);
      await tester.pumpWidget(app(const PracticePage()));
      await untilFound(tester, cards);
      await tester.pump(const Duration(milliseconds: 500));
      final areas = SubjectArea.of(c);
      for (var i = 0; i < areas.length; i++) {
        final label = areas[i].pt;
        final chip = find.widgetWithText(InkWell, label).first;
        tester.widget<InkWell>(chip).onTap!();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump(const Duration(milliseconds: 500));
        final y = tester.getTopLeft(find.text(label).last).dy;
        final p = scrollable.position;
        align.add({
          'objective': c.dbValue,
          'section': label,
          'title_y': double.parse(y.toStringAsFixed(1)),
          'at_end': p.pixels >= p.maxScrollExtent - 1,
        });
      }
    }
    out['E_alignment'] = align;

    binding.reportData = out;
  });
}
