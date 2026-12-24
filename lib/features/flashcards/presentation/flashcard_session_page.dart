import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_finished_view.dart';
import 'package:aura/features/flashcards/presentation/flashcard_widgets.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_markdown.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_spacing.dart';

/// Requires a route-scoped FlashcardSessionCubit and the existing LocaleCubit.
class FlashcardSessionPage extends StatelessWidget {
  const FlashcardSessionPage({
    super.key,
    this.title,
    this.subtitle,
    this.topics = const {},
  });

  /// Matéria ou tópico escolhido; [subtitle] a matéria quando [title] é tópico.
  final String? title, subtitle;

  /// Título de cada tópico (por id), para identificar o do cartão atual.
  final Map<String, String> topics;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state;
    final t = FlashcardStrings(lang);
    final cubit = context.read<FlashcardSessionCubit>();
    return BlocBuilder<FlashcardSessionCubit, FlashcardSessionState>(
      builder: (context, state) {
        final active = state is FlashcardSessionActive;
        final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        return PopScope(
          canPop: !active,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final leave = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(t.leaveTitle),
                content: Text(t.leaveBody),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(t.keepGoing),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(t.leave),
                  ),
                ],
              ),
            );
            if (leave == true && context.mounted) Navigator.of(context).pop();
          },
          child: Scaffold(
            backgroundColor: context.colors.background,
            body: switch (state) {
              FlashcardSessionActive() => SafeArea(
                child: Column(
                  children: [
                    _Header(state: state, t: t, lang: lang, page: this),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 260),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0.06, 0),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: _Deck(
                          key: ValueKey(state.card.id),
                          state: state,
                          t: t,
                          onReveal: cubit.reveal,
                          onGrade: cubit.grade,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _ => Column(
                children: [
                  ModernAppBar(
                    title: t.title,
                    subtitle: subtitle ?? title,
                    showBackButton: true,
                  ),
                  Expanded(
                    child: _Result(
                      state: state,
                      t: t,
                      cubit: cubit,
                      scopeTitle: title,
                    ),
                  ),
                ],
              ),
            },
          ),
        );
      },
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    required this.state,
    required this.t,
    required this.cubit,
    this.scopeTitle,
  });
  final String? scopeTitle;
  final FlashcardSessionState state;
  final FlashcardStrings t;
  final FlashcardSessionCubit cubit;

  @override
  Widget build(BuildContext context) => switch (state) {
    FlashcardSessionLoading() => Center(
      child: Semantics(label: t.loading, child: const AppAuraLoader.medium()),
    ),
    FlashcardSessionError(:final failure, :final retryable) => FcMessage(
      icon: Icons.cloud_off_rounded,
      title: t.commErrorTitle,
      body: failure.message,
      action: retryable ? t.retry : t.close,
      onAction: retryable ? cubit.load : () => Navigator.of(context).maybePop(),
      secondary: retryable ? t.close : null,
      onSecondary: () => Navigator.of(context).maybePop(),
    ),
    FlashcardSessionEmpty(:final reason, :final newAvailable) => FcMessage(
      icon: switch (reason) {
        FlashcardEmptyReason.noCards => Icons.inbox_outlined,
        _ => Icons.check_circle_outline_rounded,
      },
      title: t.emptyTitle(reason),
      body: t.emptyBody(reason, fresh: newAvailable),
      action: t.close,
      onAction: () => Navigator.of(context).maybePop(),
    ),
    FlashcardSessionFinished() => FlashcardFinishedView(
      state: state as FlashcardSessionFinished,
      t: t,
      scopeTitle: scopeTitle,
      onContinue: cubit.load,
      onBack: () => Navigator.of(context).maybePop(),
    ),
    FlashcardSessionActive() => const SizedBox.shrink(),
  };
}

class _Header extends StatelessWidget {
  const _Header({
    required this.state,
    required this.t,
    required this.lang,
    required this.page,
  });
  final FlashcardSessionActive state;
  final FlashcardStrings t;
  final AppLanguage lang;
  final FlashcardSessionPage page;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final card = state.card;
    final subject = subjectFromKey(card.subject).label(lang);
    final topic = page.topics[card.nodeId] ?? page.title;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal - 8,
        4,
        AppSpacing.pageHorizontal,
        8,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: t.close,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                    ),
                    if (topic != null && topic != subject)
                      Text(
                        topic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                  ],
                ),
              ),
              Semantics(
                label: '${state.index + 1} / ${state.total}',
                child: Text(
                  '${state.index + 1}/${state.total}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: state.index / state.total),
              duration: const Duration(milliseconds: 300),
              builder: (_, v, _) => FcProgressBar(v, height: 5),
            ),
          ),
        ],
      ),
    );
  }
}

class _Deck extends StatelessWidget {
  const _Deck({
    super.key,
    required this.state,
    required this.t,
    required this.onReveal,
    required this.onGrade,
  });
  final FlashcardSessionActive state;
  final FlashcardStrings t;
  final VoidCallback onReveal;
  final ValueChanged<FlashcardGrade> onGrade;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final card = state.card;
    final now = DateTime.now().toUtc();
    const pad = AppSpacing.pageHorizontal;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: pad, vertical: 8),
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(minHeight: box.maxHeight - 16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.border),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 32,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        t.question.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    DefaultTextStyle.merge(
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      child: TheoryMarkdown(
                        data: card.front,
                        centered: true,
                        scale: state.revealed ? 1.2 : 1.6,
                      ),
                    ),
                    if (card.hint != null &&
                        card.hint!.isNotEmpty &&
                        !state.revealed) ...[
                      const SizedBox(height: 16),
                      Text(
                        t.hint,
                        style: TextStyle(color: colors.textSecondary),
                      ),
                      TheoryMarkdown(data: card.hint!),
                    ],
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      alignment: Alignment.topCenter,
                      curve: Curves.easeOutCubic,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: !state.revealed
                            ? const SizedBox(width: double.infinity)
                            : Column(
                                key: const ValueKey('answer'),
                                children: [
                                  const SizedBox(height: 20),
                                  Divider(color: colors.border),
                                  const SizedBox(height: 14),
                                  Semantics(
                                    header: true,
                                    liveRegion: true,
                                    child: Text(
                                      t.answerLabel.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 12,
                                        letterSpacing: 1,
                                        fontWeight: FontWeight.w700,
                                        color: colors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  DefaultTextStyle.merge(
                                    textAlign: TextAlign.center,
                                    child: TheoryMarkdown(
                                      data: card.back,
                                      scale: 1.3,
                                      centered: true,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!card.requestedLocaleServed)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              t.fallback,
              style: TextStyle(color: colors.textSecondary, fontSize: 13),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(pad, 12, pad, 12),
          child: AppActionWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!state.revealed) ...[
                  AppButton(label: t.reveal, onPressed: onReveal),
                  const SizedBox(height: 8),
                  Text(
                    t.tryRecall,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: colors.textSecondary),
                  ),
                ] else ...[
                  LayoutBuilder(
                    builder: (context, box) {
                      final tall =
                          MediaQuery.textScalerOf(context).scale(10) > 13 ||
                          box.maxWidth < 300;
                      final w = tall ? box.maxWidth : (box.maxWidth - 8) / 2;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final g in FlashcardGrade.values)
                            SizedBox(
                              width: w,
                              child: _GradeButton(
                                grade: g,
                                label: t.grade(g),
                                interval: t.interval(
                                  FlashcardSm2.review(
                                    cardId: card.id,
                                    previous: card.schedule,
                                    grade: g,
                                    reviewedAt: now,
                                  ).dueAt!.difference(now),
                                ),
                                loading:
                                    state.saving && state.pendingGrade == g,
                                onPressed:
                                    state.saving ||
                                        (state.pendingGrade != null &&
                                            state.pendingGrade != g)
                                    ? null
                                    : () {
                                        HapticFeedback.selectionClick();
                                        onGrade(g);
                                      },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
                if (state.failure != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      state.failure!.message,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.error),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Cores semânticas do projeto: errei = error, difícil = warning, bom = success.
/// O app não tem token de azul: o par do "fácil" segue a mesma família Tailwind
/// (600 no claro, 500/400 no escuro) das demais cores. Cor nunca é o único sinal:
/// cada nota tem ícone próprio e o texto/intervalo permanece.
class _GradeButton extends StatelessWidget {
  const _GradeButton({
    required this.grade,
    required this.label,
    required this.interval,
    required this.loading,
    required this.onPressed,
  });
  final FlashcardGrade grade;
  final String label, interval;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (accent, icon) = switch (grade) {
      FlashcardGrade.again => (colors.error, Icons.close_rounded),
      FlashcardGrade.hard => (colors.warning, Icons.trending_down_rounded),
      FlashcardGrade.good => (colors.success, Icons.check_rounded),
      FlashcardGrade.easy => (
        dark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
        Icons.done_all_rounded,
      ),
    };
    final disabled = onPressed == null && !loading;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: Semantics(
        button: true,
        label: '$label, $interval',
        child: Material(
          color: accent.withValues(alpha: dark ? 0.18 : 0.10),
          shape: RoundedRectangleBorder(
            side: BorderSide(color: accent.withValues(alpha: 0.8), width: 1.2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: loading ? null : onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: AppAuraLoader.small(),
                          )
                        : Icon(icon, color: accent, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                          Text(
                            interval,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
