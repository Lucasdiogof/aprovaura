import 'dart:async';

import 'package:aura/core/error/failures.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_browse_pages.dart';
import 'package:aura/features/flashcards/presentation/flashcard_hub_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_navigation.dart';
import 'package:aura/features/flashcards/presentation/flashcard_widgets.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/aura_bottom_nav_bar.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

IconData flashcardCategoryIcon(ContentCategory c) => switch (c) {
  ContentCategory.enem => Icons.school_rounded,
  ContentCategory.vestibular => Icons.menu_book_rounded,
  ContentCategory.concurso => Icons.work_outline_rounded,
  ContentCategory.enade => Icons.workspace_premium_rounded,
};

/// Tela inicial: só a escolha do conteúdo, na mesma estrutura do Praticar.
class FlashcardHubPage extends StatelessWidget {
  const FlashcardHubPage({this.showBackButton = true, super.key});

  /// False when this is a bottom-nav tab instead of a pushed screen.
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state;
    final t = FlashcardStrings(lang);
    final cubit = context.read<FlashcardHubCubit>();
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.background,
      body: Column(
        children: [
          BlocBuilder<FlashcardHubCubit, FlashcardHubState>(
            builder: (context, s) => ModernAppBar(
              title: t.hub,
              showBackButton: showBackButton,
              trailing: s.loading
                  ? null
                  : IconButton(
                      tooltip: t.settings,
                      icon: const Icon(Icons.tune),
                      onPressed: () => _editPrefs(context, cubit, t, s.prefs),
                    ),
            ),
          ),
          Expanded(
            child: BlocBuilder<FlashcardHubCubit, FlashcardHubState>(
              builder: (context, s) {
                if (s.loading) {
                  return Center(
                    child: Semantics(
                      label: t.loading,
                      child: const AppAuraLoader.medium(),
                    ),
                  );
                }
                final categories = s.categories;
                final failure = s.failure;
                if (failure is PremiumRequiredFailure) {
                  return FcMessage(
                    icon: Icons.lock_outline_rounded,
                    title: t.restrictedTitle,
                    body: t.restrictedBody,
                    action: t.seePlans,
                    onAction: () => unawaited(context.push('/assinatura')),
                    secondary: t.retry,
                    onSecondary: cubit.load,
                  );
                }
                if (failure != null &&
                    categories.isEmpty &&
                    s.resumeScope == null) {
                  return FcMessage(
                    icon: Icons.cloud_off_rounded,
                    title: t.commErrorTitle,
                    body: t.commErrorBody,
                    action: t.retry,
                    onAction: cubit.load,
                  );
                }
                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.pageHorizontal,
                    20,
                    AppSpacing.pageHorizontal,
                    AuraBottomNavBar.clearance(context),
                  ),
                  children: [
                    Text(
                      t.whatToMemorize,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      t.chooseContent,
                      style: TextStyle(color: colors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    if (s.resumeScope != null) ...[
                      FcRow(
                        boxed: true,
                        icon: Icons.play_arrow_rounded,
                        title: t.resume,
                        onTap: () async {
                          await FlashcardNavigation.openSession(
                            context,
                            s.resumeScope!,
                            topics: {
                              for (final r in s.rows) r.nodeId: r.nodeTitle,
                            },
                          );
                          if (!cubit.isClosed) await cubit.load(silent: true);
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (s.pending > 0 || s.rejections.isNotEmpty) ...[
                      _SyncNote(state: s, t: t, onSync: cubit.load),
                      const SizedBox(height: 12),
                    ],
                    if (failure != null) ...[
                      Text(
                        t.commErrorBody,
                        style: TextStyle(color: colors.textSecondary),
                      ),
                      TextButton(onPressed: cubit.load, child: Text(t.retry)),
                    ],
                    if (categories.isEmpty && failure == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: FcMessage(
                          scrollable: false,
                          icon: Icons.inbox_outlined,
                          title: t.nothingPublished,
                          body: t.chooseContent,
                        ),
                      ),
                    for (final c in categories) ...[
                      FcRow(
                        boxed: true,
                        icon: flashcardCategoryIcon(c),
                        title: c.label(lang),
                        subtitle: t.categoryBlurb(c.dbValue),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            settings: RouteSettings(
                              name: 'flashcards/${c.dbValue}',
                            ),
                            builder: (_) => BlocProvider.value(
                              value: cubit,
                              child: FlashcardCategoryPage(category: c),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (categories.isNotEmpty || failure == null) ...[
                      const SizedBox(height: 8),
                      Divider(color: colors.border),
                      FcRow(
                        icon: Icons.bar_chart_rounded,
                        title: t.myPerformance,
                        subtitle: t.trackEvolution,
                        onTap: () =>
                            FlashcardNavigation.openPerformance(context, cubit),
                      ),
                    ],
                  ],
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
    final saved = await showModalBottomSheet<FlashcardPrefs>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.settings,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: ctx.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                _Stepper(
                  label: t.perSession,
                  value: value.limit,
                  min: FlashcardPrefs.limitRange.min,
                  max: FlashcardPrefs.limitRange.max,
                  step: 5,
                  onChanged: (v) => set(() => value = value.copyWith(limit: v)),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: t.save,
                  onPressed: () => Navigator.of(ctx).pop(value),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved != null) await cubit.savePrefs(saved);
  }
}

class _SyncNote extends StatelessWidget {
  const _SyncNote({required this.state, required this.t, required this.onSync});
  final FlashcardHubState state;
  final FlashcardStrings t;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reasons = <String, int>{};
    for (final r in state.rejections.values) {
      final k = (r as Map)['reason'] as String;
      reasons[k] = (reasons[k] ?? 0) + 1;
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.pending > 0)
            Row(
              children: [
                Expanded(child: Text('${t.pendingSync}: ${state.pending}')),
                TextButton(onPressed: onSync, child: Text(t.sync)),
              ],
            ),
          if (state.rejections.isNotEmpty) ...[
            Text(
              '${t.rejectedSync}: ${state.rejections.length}',
              style: TextStyle(color: c.error, fontWeight: FontWeight.w600),
            ),
            Text(t.rejectedHelp, style: TextStyle(color: c.textSecondary)),
            for (final e in reasons.entries)
              Text('${t.reason(e.key)}: ${e.value}'),
          ],
        ],
      ),
    );
  }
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
