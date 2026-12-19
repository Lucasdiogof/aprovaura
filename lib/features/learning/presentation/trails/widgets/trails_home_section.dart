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
                side: BorderSide(color: colors.border.withValues(alpha: .7)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => onContinue(d),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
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
                                color: colors.textPrimary,
                                fontSize: 15,
                                height: 1.25,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: lines,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _Progress(
                              value: value,
                              label: progressLabel,
                              // Ficha em leitura não tem etapas: fio contínuo.
                              steps: isSheet ? 0 : d.stepCount,
                              done: d.completedSteps,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 24,
                        color: colors.textHint,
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

/// Jornada: um segmento por etapa (concluída = cor cheia, atual = mais alta
/// com halo, pendente = apagada). Sem etapas ou acima de [_maxSegments], fio
/// contínuo. O contador fica ao lado, na mesma linha.
class _Progress extends StatelessWidget {
  const _Progress({
    required this.value,
    required this.label,
    required this.steps,
    required this.done,
  });
  final double value;
  final String label;
  final int steps;
  final int done;

  static const _maxSegments = 16;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final segmented = steps > 0 && steps <= _maxSegments;
    // Fonte grande: o contador desce para baixo da barra em vez de estourar.
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    final bar = segmented
        ? SizedBox(
            height: 10,
            child: Row(
              children: [
                for (var i = 0; i < steps; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: _Segment(c, current: i == done, filled: i < done),
                  ),
                ],
              ],
            ),
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 3,
              backgroundColor: c.border,
              color: c.primary,
            ),
          );
    final text = Text(
      label,
      maxLines: stacked ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: c.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [bar, const SizedBox(height: 6), text],
      );
    }
    return Row(
      children: [
        Expanded(child: bar),
        const SizedBox(width: 10),
        Flexible(flex: 0, child: text),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment(this.c, {required this.current, required this.filled});
  final AppColors c;
  final bool current;
  final bool filled;

  @override
  Widget build(BuildContext context) => Align(
    child: Container(
      height: current ? 8 : 4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: filled
            ? c.primary
            : current
            ? c.primary.withValues(alpha: .35)
            : c.border,
        border: current ? Border.all(color: c.primary, width: 1.5) : null,
        boxShadow: current
            ? [
                BoxShadow(
                  color: c.primary.withValues(alpha: .45),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
    ),
  );
}
