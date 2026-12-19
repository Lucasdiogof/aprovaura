import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/features/learning/presentation/widgets/learning_focus_ring.dart';
import 'package:aura/shared/widgets/section_eyebrow.dart';

/// Seção "TRILHAS" da Home. [data] nulo ⇒ não renderiza nada.
class TrailsHomeSection extends StatelessWidget {
  const TrailsHomeSection({
    required this.language,
    required this.onContinue,
    super.key,
    this.onSeeAll,
    this.data,
  });

  final AppLanguage language;
  final ContinueLearning? data;
  final ValueChanged<ContinueLearning> onContinue;

  /// Null ⇒ sem trilhas publicadas: o atalho "Ver trilhas" some.
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (d == null) return const SizedBox.shrink();
    final t = TrailsStrings(language);
    final colors = context.colors;
    final isSheet = d.kind == ContinueKind.sheet;
    final value = isSheet
        ? d.readProgress
        : (d.stepCount == 0 ? 0.0 : d.completedSteps / d.stepCount);
    final progressLabel = isSheet
        ? t.readPercent((value * 100).round())
        : [
            t.progressOf(d.completedSteps, d.stepCount),
            if (d.pendingNewSteps > 0) t.newSteps(d.pendingNewSteps),
          ].join(' · ');
    final title = isSheet ? d.stepTitle : d.trackTitle;
    // Fonte grande: mais linhas antes das reticências, senão o título some.
    final lines = MediaQuery.textScalerOf(context).scale(10) > 13 ? 4 : 2;
    final subtitle = isSheet ? d.trackTitle : d.stepTitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // O próprio título leva à lista completa de trilhas (sem botão extra).
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SectionEyebrow(
            icon: isSheet ? Icons.menu_book_outlined : Icons.layers_outlined,
            label: isSheet ? t.homeReadingTitle : t.homeTitle,
            onTap: onSeeAll,
            semanticLabel: onSeeAll == null
                ? null
                : '${isSheet ? t.homeReadingTitle : t.homeTitle}. ${t.homeSeeAll}',
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          button: true,
          excludeSemantics: true,
          label: '$title, $subtitle, $progressLabel',
          onTap: () => onContinue(d),
          child: LearningFocusRing(
            child: Material(
              color: Color.alphaBlend(
                colors.primary.withValues(alpha: .06),
                colors.surface,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                side: BorderSide(color: colors.primary.withValues(alpha: .22)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                onTap: () => onContinue(d),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      _Badge(
                        icon: isSheet
                            ? Icons.menu_book_rounded
                            : Icons.layers_rounded,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: lines,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                height: 1.25,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              subtitle,
                              maxLines: lines,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              child: LinearProgressIndicator(
                                value: value,
                                minHeight: 8,
                                backgroundColor: colors.primary.withValues(
                                  alpha: .16,
                                ),
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              progressLabel,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: colors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Selo do ícone da trilha: quadrado arredondado com o tom da marca.
class _Badge extends StatelessWidget {
  const _Badge({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: c.primary.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.primary.withValues(alpha: .28)),
      ),
      child: Icon(icon, size: 22, color: c.primary),
    );
  }
}
