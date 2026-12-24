import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_navigation.dart';
import 'package:aura/features/flashcards/presentation/flashcard_widgets.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class _Data {
  const _Data(this.stats, this.days, this.grades, this.complete);
  final Map<String, dynamic> stats;

  /// Revisões por dia, do mais antigo (há 6 dias) até hoje.
  final List<int> days;

  /// Avaliações dos últimos 7 dias, por nota.
  final Map<FlashcardGrade, int> grades;

  /// O histórico cobriu os 7 dias inteiros (senão o gráfico seria parcial).
  final bool complete;
}

/// Estatísticas detalhadas, fora da tela inicial.
class FlashcardPerformancePage extends StatefulWidget {
  const FlashcardPerformancePage({super.key});
  @override
  State<FlashcardPerformancePage> createState() => _PerformanceState();
}

class _PerformanceState extends State<FlashcardPerformancePage> {
  late Future<_Data?> _future = _load();

  Future<_Data?> _load() async {
    final repo = context.read<FlashcardHubCubit>().runtime.repository;
    final stats = await repo.stats();
    if (stats is! Success<Map<String, dynamic>>) return null;
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day - 6);
    final days = List.filled(7, 0);
    final grades = {for (final g in FlashcardGrade.values) g: 0};
    DateTime? before;
    String? beforeId;
    var complete = false;
    for (var page = 0; page < 5 && !complete; page++) {
      final r = await repo.history(before: before, beforeId: beforeId);
      if (r is! Success<List<Map<String, dynamic>>>) break;
      if (r.data.isEmpty) {
        complete = true;
        break;
      }
      for (final e in r.data) {
        final at = DateTime.parse(e['reviewed_at'] as String).toLocal();
        if (at.isBefore(start)) {
          complete = true;
          continue;
        }
        final i = DateTime(at.year, at.month, at.day).difference(start).inDays;
        if (i >= 0 && i < 7) days[i]++;
        final g = (e['grade'] as num).toInt();
        if (g >= 1 && g <= 4) {
          grades[FlashcardGrade.values[g - 1]] =
              grades[FlashcardGrade.values[g - 1]]! + 1;
        }
      }
      final last = r.data.last;
      before = DateTime.parse(last['reviewed_at'] as String);
      beforeId = last['id'] as String;
      if (r.data.length < 50) complete = true;
    }
    return _Data(stats.data, days, grades, complete);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state;
    final t = FlashcardStrings(lang);
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          ModernAppBar(title: t.myPerformance, showBackButton: true),
          Expanded(
            child: FutureBuilder<_Data?>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Center(
                    child: Semantics(
                      label: t.loading,
                      child: const AppAuraLoader.medium(),
                    ),
                  );
                }
                final d = snap.data;
                if (d == null) {
                  return FcMessage(
                    icon: Icons.cloud_off_rounded,
                    title: t.commErrorTitle,
                    body: t.commErrorBody,
                    action: t.retry,
                    onAction: () => setState(() => _future = _load()),
                  );
                }
                final rows = {
                  for (final r in context.read<FlashcardHubCubit>().state.rows)
                    r.nodeId: r,
                }.values;
                final subjects =
                    FlashcardSubjectSummary.group(
                        rows,
                      ).where((s) => s.studied > 0).toList()
                      ..sort((a, b) => b.studied.compareTo(a.studied));
                final total = rows.fold(0, (n, r) => n + r.total);
                int n(String k) => (d.stats[k] as num?)?.toInt() ?? 0;
                final studied = n('studied');
                final activeDays = d.days.where((x) => x > 0).length;
                return ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal,
                    vertical: 16,
                  ),
                  children: [
                    _Heading(t.overviewHeading),
                    _Grid([
                      _Big(t.studied, '$studied', sub: '/ $total'),
                      _Big(t.learned, '${n('learned')}'),
                      _Big(t.today, '${n('reviews_today')}'),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      t.learnedExplanation,
                      style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    _Heading(t.pendingHeading),
                    _Grid([
                      _Big(t.due, '${n('due')}'),
                      _Big(t.overdue, '${n('overdue')}'),
                    ]),
                    if (subjects.isEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        t.nothingYet,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textSecondary),
                      ),
                    ] else ...[
                      const SizedBox(height: 20),
                      _Heading(t.progressBySubject),
                      ...appColumnRows(context, gap: AppSpacing.xl, [
                        for (final s in subjects)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        subjectFromKey(s.subject).label(lang),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: c.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${s.studied}/${s.total}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                FcProgressBar(s.studied / s.total, height: 5),
                              ],
                            ),
                          ),
                      ]),
                    ],
                    if (d.complete && activeDays >= 2) ...[
                      const SizedBox(height: 20),
                      _Heading('${t.reviewsDone} · ${t.last7Days}'),
                      _DayBars(days: d.days),
                      const SizedBox(height: 20),
                      _Heading('${t.ratingsToday} · ${t.last7Days}'),
                      for (final g in FlashcardGrade.values)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 70,
                                child: Text(
                                  t.grade(g),
                                  style: TextStyle(color: c.textPrimary),
                                ),
                              ),
                              Expanded(
                                child: FcProgressBar(
                                  d.grades.values.fold(0, (a, b) => a + b) == 0
                                      ? 0
                                      : d.grades[g]! /
                                            d.grades.values.fold(
                                              0,
                                              (a, b) => a + b,
                                            ),
                                  height: 6,
                                ),
                              ),
                              SizedBox(
                                width: 36,
                                child: Text(
                                  '${d.grades[g]}',
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    FcRow(
                      icon: Icons.history_rounded,
                      title: t.history,
                      onTap: () => FlashcardNavigation.openHistory(context),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid(this.children);
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth >= 640 ? children.length : 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final c in children)
            SizedBox(
              width: (box.maxWidth - 10 * (columns - 1)) / columns,
              child: c,
            ),
        ],
      );
    },
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: context.colors.textPrimary,
      ),
    ),
  );
}

class _Big extends StatelessWidget {
  const _Big(this.label, this.value, {this.sub});
  final String label, value;
  final String? sub;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
              children: [
                if (sub != null)
                  TextSpan(
                    text: ' $sub',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: c.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Text(label, style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
        ],
      ),
    );
  }
}

class _DayBars extends StatelessWidget {
  const _DayBars({required this.days});
  final List<int> days;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = days.fold(1, (a, b) => b > a ? b : a);
    final now = DateTime.now();
    return SizedBox(
      height: 90,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, v) in days.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      v == 0 ? '' : '$v',
                      style: TextStyle(fontSize: 11, color: c.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      height: 4 + 48.0 * v / top,
                      decoration: BoxDecoration(
                        color: v == 0 ? c.border : c.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${now.subtract(Duration(days: 6 - i)).day}',
                      style: TextStyle(fontSize: 11, color: c.textHint),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
