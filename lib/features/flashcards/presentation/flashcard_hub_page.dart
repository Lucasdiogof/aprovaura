import 'package:go_router/go_router.dart';
import 'dart:async';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_navigation.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class FlashcardHubPage extends StatelessWidget {
  const FlashcardHubPage({super.key});
  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state;
    final t = FlashcardStrings(lang);
    final cubit = context.read<FlashcardHubCubit>();
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(title: t.hub, showBackButton: true),
          BlocBuilder<FlashcardHubCubit, FlashcardHubState>(
            builder: (context, s) => s.loading
                ? const SizedBox.shrink()
                : Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: t.settings,
                      icon: const Icon(Icons.tune),
                      onPressed: () => _editPrefs(context, cubit, t, s.prefs),
                    ),
                  ),
          ),
          Expanded(
            child: BlocBuilder<FlashcardHubCubit, FlashcardHubState>(
              builder: (context, s) {
                if (s.loading)
                  return Center(
                    child: Semantics(
                      label: t.loading,
                      child: const AppAuraLoader.medium(),
                    ),
                  );
                Future<void> open(FlashcardScope scope, {String? title}) async {
                  if (s.resumeScope != null && !s.resumeScope!.matches(scope)) {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(t.newSession),
                        content: Text(t.replaceSession),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: Text(t.cancel),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: Text(t.newSession),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true || !context.mounted) return;
                  }
                  await FlashcardNavigation.openSession(
                    context,
                    scope,
                    title: title,
                  );
                  if (!cubit.isClosed) await cubit.load();
                }

                final groups = <String, List<FlashcardNodeOverview>>{};
                for (final row in s.rows) {
                  groups.putIfAbsent(row.subject, () => []).add(row);
                }
                final stat = s.stats;
                final colors = context.colors;
                final perf = <Widget>[
                  if (stat.isNotEmpty) ...[
                    Text(
                      t.performance,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Panel(
                      children: [
                        _Cols(
                          children: [
                            for (final entry in [
                              (t.studied, 'studied'),
                              (t.learned, 'learned'),
                              (t.overdue, 'overdue'),
                              (t.today, 'reviews_today'),
                            ])
                              _Stat(
                                label: entry.$1,
                                value: (stat[entry.$2] as num?)?.toInt() ?? 0,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.learnedExplanation,
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const Divider(height: 24),
                        _Cols(
                          children: [
                            for (final (i, g) in FlashcardGrade.values.indexed)
                              _Stat(
                                label: t.grade(g),
                                value:
                                    ((stat['grades_today'] as Map?)?['${i + 1}']
                                            as num?)
                                        ?.toInt() ??
                                    0,
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => FlashcardNavigation.openHistory(context),
                      icon: const Icon(Icons.history),
                      label: Text(t.history),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ];
                final header = <Widget>[
                  if (s.resumeScope != null) ...[
                    AppButton(
                      label: t.resume,
                      onPressed: () => open(s.resumeScope!),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (s.failure != null) ...[
                    Text(
                      s.failure!.message,
                      style: TextStyle(color: colors.textSecondary),
                    ),
                    // Plano bloqueado não é problema de conexão: não pedir rede.
                    if (s.failure is! PremiumRequiredFailure) ...[
                      const SizedBox(height: 8),
                      Text(t.onlineRequired),
                    ],
                    const SizedBox(height: 12),
                    if (s.failure is PremiumRequiredFailure) ...[
                      // Fluxo de assinatura existente; tentar de novo fica secundário.
                      AppButton(
                        label: t.seePlans,
                        onPressed: () => unawaited(context.push('/assinatura')),
                      ),
                      TextButton(onPressed: cubit.load, child: Text(t.retry)),
                    ] else
                      AppButton(label: t.retry, onPressed: cubit.load),
                    const SizedBox(height: 16),
                  ],
                  if (s.pending > 0 || s.rejections.isNotEmpty)
                    _Panel(
                      children: [
                        Text('${t.pendingSync}: ${s.pending}'),
                        if (s.pending > 0)
                          AppButton(label: t.sync, onPressed: cubit.load),
                        if (s.rejections.isNotEmpty) ...[
                          Text(
                            '${t.rejectedSync}: ${s.rejections.length}',
                            style: TextStyle(
                              color: colors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(t.rejectedHelp),
                          for (final reason in _reasonCounts(
                            s.rejections,
                          ).entries)
                            Text('${t.reason(reason.key)}: ${reason.value}'),
                        ],
                      ],
                    ),
                  if (s.failure == null && s.rows.isEmpty) ...[
                    const SizedBox(height: 24),
                    Text(t.noContent, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                  ],
                  if (s.rows.isNotEmpty) ...[
                    _Cols(
                      children: [
                        _ActionTile(
                          label: t.due,
                          value: s.due,
                          button: t.startReview,
                          onPressed: s.due == 0
                              ? null
                              : () => open(
                                  FlashcardScope(
                                    category: cubit.category,
                                    mode: 'due',
                                    limit: s.prefs.limit,
                                    newLimit: 0,
                                  ),
                                ),
                        ),
                        _ActionTile(
                          label: t.newCards,
                          value: s.newAvailable,
                          button: t.startNew,
                          onPressed: s.newAvailable == 0
                              ? null
                              : () => open(
                                  FlashcardScope(
                                    category: cubit.category,
                                    mode: 'new',
                                    limit: s.prefs.limit,
                                    newLimit: s.prefs.newLimit,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  ...perf,
                  if (groups.isNotEmpty) ...[
                    Text(
                      t.bySubject,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ];
                final subjects = groups.entries.toList(growable: false);
                return ListView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: appHorizontalPadding(context),
                    vertical: 20,
                  ),
                  itemCount: header.length + subjects.length,
                  itemBuilder: (context, index) {
                    if (index < header.length) return header[index];
                    final group = subjects[index - header.length];
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _Panel(
                        children: [
                          Row(
                            children: [
                              Icon(
                                subjectFromKey(group.key).icon,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  subjectFromKey(group.key).label(lang),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          _Metric(
                            label: t.studied,
                            value: group.value.fold(0, (n, r) => n + r.studied),
                          ),
                          _Metric(
                            label: t.learned,
                            value: group.value.fold(0, (n, r) => n + r.learned),
                          ),
                          AppButton(
                            label: t.title,
                            onPressed: () => open(
                              FlashcardScope(
                                subject: group.key,
                                category: cubit.category,
                                limit: s.prefs.limit,
                                newLimit: s.prefs.newLimit,
                              ),
                              title: subjectFromKey(group.key).label(lang),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ExpansionTile(
                            title: Text(t.byTopic),
                            children: [
                              for (final row in group.value)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(row.nodeTitle),
                                  subtitle: Text(
                                    '${t.studied}: ${row.studied}/${row.total} · ${t.learned}: ${row.learned} · ${t.due}: ${row.due}',
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => open(
                                    FlashcardScope(
                                      nodeId: row.nodeId,
                                      subject: row.subject,
                                      category: cubit.category,
                                      limit: s.prefs.limit,
                                      newLimit: s.prefs.newLimit,
                                    ),
                                    title: row.nodeTitle,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editPrefs(
    BuildContext context,
    FlashcardHubCubit cubit,
    FlashcardStrings t,
    FlashcardPrefs current,
  ) async {
    var value = current;
    final saved = await showDialog<FlashcardPrefs>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(t.settings),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Stepper(
                label: t.perSession,
                value: value.limit,
                min: FlashcardPrefs.limitRange.min,
                max: FlashcardPrefs.limitRange.max,
                step: 5,
                onChanged: (v) => set(() => value = value.copyWith(limit: v)),
              ),
              _Stepper(
                label: t.newPerDay,
                value: value.newLimit,
                min: FlashcardPrefs.newRange.min,
                max: FlashcardPrefs.newRange.max,
                step: 5,
                onChanged: (v) =>
                    set(() => value = value.copyWith(newLimit: v)),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(t.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(value),
              child: Text(t.save),
            ),
          ],
        ),
      ),
    );
    if (saved != null) await cubit.savePrefs(saved);
  }

  Map<String, int> _reasonCounts(Map<String, dynamic> rows) {
    final result = <String, int>{};
    for (final r in rows.values) {
      final reason = (r as Map)['reason'] as String;
      result[reason] = (result[reason] ?? 0) + 1;
    }
    return result;
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: context.colors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: context.colors.textSecondary),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$value',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: context.colors.textPrimary,
          ),
        ),
      ],
    ),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
  });
  final String label;
  final int value, min, max, step;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      IconButton(
        icon: const Icon(Icons.remove_circle_outline),
        onPressed: value > min
            ? () => onChanged((value - step).clamp(min, max))
            : null,
      ),
      Text('$value', style: const TextStyle(fontWeight: FontWeight.w700)),
      IconButton(
        icon: const Icon(Icons.add_circle_outline),
        onPressed: value < max
            ? () => onChanged((value + step).clamp(min, max))
            : null,
      ),
    ],
  );
}

/// Duas colunas quando cabe (largura e fonte normais); uma coluna caso contrário.
class _Cols extends StatelessWidget {
  const _Cols({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final big = MediaQuery.textScalerOf(context).scale(10) > 13;
      final cols = box.maxWidth < 280 || big ? 1 : 2;
      final w = (box.maxWidth - 12 * (cols - 1)) / cols;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [for (final c in children) SizedBox(width: w, child: c)],
      );
    },
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$value',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: context.colors.textPrimary,
        ),
      ),
      Text(
        label,
        style: TextStyle(fontSize: 13, color: context.colors.textSecondary),
      ),
    ],
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.label,
    required this.value,
    required this.button,
    required this.onPressed,
  });
  final String label, button;
  final int value;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => _Panel(
    children: [
      _Stat(label: label, value: value),
      const SizedBox(height: 12),
      AppButton(label: button, onPressed: onPressed),
    ],
  );
}
