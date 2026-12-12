import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_cubit.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_markdown.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Requires a route-scoped FlashcardSessionCubit and the existing LocaleCubit.
/// Not linked into navigation until entitlement/offline integration is ready.
class FlashcardSessionPage extends StatelessWidget {
  const FlashcardSessionPage({super.key, this.topicTitle});
  final String? topicTitle;

  @override
  Widget build(BuildContext context) {
    final t = FlashcardStrings(context.watch<LocaleCubit>().state);
    final cubit = context.read<FlashcardSessionCubit>();
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          ModernAppBar(
            title: t.title,
            subtitle: topicTitle,
            showBackButton: true,
          ),
          Expanded(
            child: BlocBuilder<FlashcardSessionCubit, FlashcardSessionState>(
              builder: (context, state) => switch (state) {
                FlashcardSessionLoading() => Center(
                  child: Semantics(
                    label: t.loading,
                    child: const AppAuraLoader.medium(),
                  ),
                ),
                FlashcardSessionError(:final failure, :final retryable) =>
                  _Message(
                    title: failure.message,
                    action: retryable ? t.retry : t.close,
                    onAction: retryable
                        ? cubit.load
                        : () => Navigator.of(context).maybePop(),
                  ),
                FlashcardSessionFinished(:final reviewed) => _Message(
                  title: reviewed == 0 ? t.empty : t.done,
                  body: reviewed == 0 ? null : t.count(reviewed),
                  action: t.newSession,
                  onAction: cubit.load,
                ),
                FlashcardSessionActive() => _Deck(
                  key: ValueKey(state.card.id),
                  state: state,
                  t: t,
                  onReveal: cubit.reveal,
                  onGrade: cubit.grade,
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.action,
    required this.onAction,
    this.body,
  });
  final String title, action;
  final String? body;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: appHorizontalPadding(context),
        vertical: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: 12),
            Text(body!, textAlign: TextAlign.center),
          ],
          const SizedBox(height: 24),
          AppButton(label: action, onPressed: onAction),
        ],
      ),
    ),
  );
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
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: appHorizontalPadding(context),
          vertical: 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${state.index + 1} / ${state.total}',
              textAlign: TextAlign.end,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: state.index / state.total,
              color: colors.primary,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border.all(color: colors.border),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.front,
                    style: TextStyle(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // A pergunta é o foco: maior e sobre fundo suave; Markdown e
                  // fórmulas escalam juntos e rolam com a página em fontes grandes.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border(
                        left: BorderSide(color: colors.primary, width: 4),
                      ),
                    ),
                    child: TheoryMarkdown(data: card.front, scale: 1.2),
                  ),
                  if (card.hint != null &&
                      card.hint!.isNotEmpty &&
                      !state.revealed) ...[
                    const SizedBox(height: 16),
                    Text(t.hint, style: TextStyle(color: colors.textSecondary)),
                    TheoryMarkdown(data: card.hint!),
                  ],
                  if (state.revealed) ...[
                    const SizedBox(height: 16),
                    Divider(color: colors.border),
                    const SizedBox(height: 12),
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        t.back,
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TheoryMarkdown(data: card.back),
                  ],
                ],
              ),
            ),
            if (!card.requestedLocaleServed) ...[
              const SizedBox(height: 8),
              Text(t.fallback, style: TextStyle(color: colors.textSecondary)),
            ],
            const SizedBox(height: 20),
            if (!state.revealed) ...[
              AppButton(label: t.reveal, onPressed: onReveal),
              if (state.failure != null)
                Text(
                  state.failure!.message,
                  style: TextStyle(color: colors.error),
                ),
            ] else ...[
              Text(
                t.rating,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              for (final g in FlashcardGrade.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _GradeButton(
                    grade: g,
                    label:
                        '${t.grade(g)} · ${t.interval(FlashcardSm2.review(cardId: card.id, previous: card.schedule, grade: g, reviewedAt: now).dueAt!.difference(now))}',
                    loading: state.saving && state.pendingGrade == g,
                    onPressed:
                        state.saving ||
                            (state.pendingGrade != null &&
                                state.pendingGrade != g)
                        ? null
                        : () => onGrade(g),
                  ),
                ),
              if (state.failure != null)
                Text(
                  state.failure!.message,
                  style: TextStyle(color: colors.error),
                ),
            ],
          ],
        ),
      ),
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
    required this.loading,
    required this.onPressed,
  });
  final FlashcardGrade grade;
  final String label;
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
      child: Material(
        color: accent.withValues(alpha: dark ? 0.18 : 0.10),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: accent, width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: loading ? null : onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: AppAuraLoader.small(),
                        )
                      : Icon(icon, color: accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
