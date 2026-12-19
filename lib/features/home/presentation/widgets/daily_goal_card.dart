import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/home/domain/entities/daily_goal.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/shared/widgets/aura/aura_animated_border.dart';

/// How many questions the user has answered today versus the daily target.
///
/// Two looks, both read straight from [DailyGoal.isComplete] (no rule of
/// its own):
/// - still to do: a band of light runs around the outline
///   ([AuraAnimatedBorder]); everything inside stays still;
/// - done: fully static, "Meta batida!", a slightly firmer border.
///
/// [goal] is null while it loads: the card shows its shell but doesn't
/// start any animation until the real state is known.
class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({required this.strings, required this.goal, super.key});

  final HomeStrings strings;
  final DailyGoal? goal;

  static const _switch = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final goal = this.goal ?? const DailyGoal(answered: 0);
    final done = this.goal != null && goal.isComplete;
    final animate = this.goal != null && !done;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final switchDuration = reduced ? Duration.zero : _switch;

    final pct = goal.target <= 0
        ? 0
        : (goal.answered * 100 / goal.target).round();
    final status = goal.isExceeded
        ? (goal.timesReached >= 2
              ? strings.dailyGoalExceeded(goal.timesReached)
              : strings.dailyGoalSurpassed)
        : done
        ? strings.dailyGoalCompleteBadge
        : null;

    return AuraAnimatedBorder(
      active: animate,
      borderRadius: AppRadius.lg,
      child: AnimatedContainer(
        duration: switchDuration,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          14,
          AppSpacing.lg,
          14,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          // Same width in both states (no layout shift): a touch firmer once done.
          border: Border.all(
            color: done
                ? colors.primary.withValues(alpha: .4)
                : colors.border.withValues(alpha: .8),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.dailyGoalEyebrow.toUpperCase(),
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${goal.answered}',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(
                          text: ' ${strings.dailyGoalOutOf(goal.target)}',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (status != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16,
                          color: colors.success,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            status,
                            style: TextStyle(
                              color: colors.success,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            _Ring(
              progress: goal.progress,
              label: '$pct%',
              caption: strings.dailyGoalRingCaption,
            ),
          ],
        ),
      ),
    );
  }
}

/// Anel de progresso: trilho fraco, arco na cor da marca, % e legenda dentro.
class _Ring extends StatelessWidget {
  const _Ring({
    required this.progress,
    required this.label,
    required this.caption,
  });
  final double progress;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: '$label $caption',
      excludeSemantics: true,
      child: SizedBox(
        width: 68,
        height: 68,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              // Só o anel anima (preenche ao abrir e a cada questão nova); com
              // movimento reduzido pula direto para o valor.
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => CircularProgressIndicator(
                  value: v,
                  strokeWidth: 5,
                  strokeCap: StrokeCap.round,
                  backgroundColor: c.primary.withValues(alpha: .16),
                  valueColor: AlwaysStoppedAnimation(c.primary),
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  caption,
                  maxLines: 1,
                  style: TextStyle(color: c.textHint, fontSize: 9),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
