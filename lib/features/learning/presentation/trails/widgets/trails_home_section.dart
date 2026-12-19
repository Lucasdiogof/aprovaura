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
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: BorderSide(color: colors.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => onContinue(d),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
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
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              subtitle,
                              maxLines: lines,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: colors.textSecondary),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              child: LinearProgressIndicator(
                                value: value,
                                minHeight: 6,
                                backgroundColor: colors.border,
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
                      Icon(Icons.arrow_forward, color: colors.primary),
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
