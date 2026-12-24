import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/features/learning/presentation/widgets/learning_focus_ring.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';

IconData stepKindIcon(StepKind kind) => switch (kind) {
  StepKind.theory => Icons.menu_book_outlined,
  StepKind.practice => Icons.edit_note,
  StepKind.mixed => Icons.auto_stories_outlined,
  StepKind.review => Icons.replay,
  StepKind.assessment => Icons.fact_check_outlined,
  StepKind.mock => Icons.timer_outlined,
  StepKind.flashcards => Icons.style_outlined,
  StepKind.errorReview => Icons.rule,
};

/// Corpo da trilha: resumo, objetivos, próxima atividade e jornada vertical.
class TrailDetailView extends StatelessWidget {
  const TrailDetailView({
    required this.detail,
    required this.language,
    required this.onPrimary,
    required this.onStepTap,
    super.key,
    this.busy = false,
  });

  final LearningTrackDetail detail;
  final AppLanguage language;
  final bool busy;

  /// Iniciar (não matriculado) ou continuar na próxima etapa.
  final VoidCallback onPrimary;
  final ValueChanged<TrackStep> onStepTap;

  @override
  Widget build(BuildContext context) {
    final t = TrailsStrings(language);
    final colors = context.colors;
    final s = detail.summary;
    final next = detail.nextStep;
    // Concluída é marco do servidor; com etapas novas o selo fica e o
    // botão de continuar volta.
    final finished = s.completed && s.pendingNewSteps == 0;
    final heading = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.textPrimary,
    );
    Widget h(String text) => Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xxl,
        bottom: AppSpacing.sm,
      ),
      child: Semantics(header: true, child: Text(text, style: heading)),
    );
    final subjects = s.subjects
        .map((k) => subjectFromKey(k).label(language))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.lg,
        AppSpacing.pageHorizontal,
        AppSpacing.xxl,
      ),
      children: [
        Semantics(
          header: true,
          child: Text(
            s.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
        ),
        if (s.description != null && s.description!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(s.description!, style: TextStyle(color: colors.textSecondary)),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          [
            t.stepCount(s.stepCount),
            if (s.estimatedMinutes != null && s.estimatedMinutes! > 0)
              t.minutes(s.estimatedMinutes!),
          ].join(' · '),
          style: TextStyle(color: colors.textSecondary),
        ),
        if (!detail.requestedLocaleServed) ...[
          const SizedBox(height: AppSpacing.sm),
          TrailStatusLine(
            icon: Icons.translate_rounded,
            iconColor: colors.warning,
            text: t.localeFallback,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          label: t.progressOf(s.completedSteps, s.stepCount),
          child: ExcludeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: s.progress,
                      minHeight: 8,
                      backgroundColor: colors.border,
                      color: finished ? colors.success : colors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  t.progressOf(s.completedSteps, s.stepCount),
                  style: TextStyle(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ),
        if (next != null) ...[
          h(t.nextTitle),
          _NextCard(
            step: next,
            language: language,
            onTap: () => onStepTap(next),
          ),
        ],
        if (s.completed) ...[
          const SizedBox(height: AppSpacing.lg),
          TrailStatusLine(
            icon: Icons.check_circle,
            iconColor: colors.success,
            text: finished
                ? t.trailCompleted
                : t.stateLabel(StepState.completed),
          ),
          if (!finished) ...[
            const SizedBox(height: AppSpacing.sm),
            TrailStatusLine(
              icon: Icons.fiber_new_outlined,
              iconColor: colors.primary,
              text: t.newSteps(s.pendingNewSteps),
            ),
          ],
        ],
        if (!finished) ...[
          const SizedBox(height: AppSpacing.lg),
          AppActionWidth(
            child: AppButton(
              label: s.enrolled || s.completedSteps > 0
                  ? t.continueLabel
                  : t.start,
              isLoading: busy,
              onPressed: next == null ? null : onPrimary,
            ),
          ),
        ],
        if (detail.objectives.isNotEmpty) ...[
          h(t.goalsTitle),
          for (final o in detail.objectives)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3, right: 8),
                    child: Icon(
                      Icons.flag_outlined,
                      size: 16,
                      color: colors.primary,
                    ),
                  ),
                  Expanded(child: Text(o)),
                ],
              ),
            ),
        ],
        if (subjects.length > 1) ...[
          h(t.coversTitle),
          Text(
            subjects.join(', '),
            style: TextStyle(color: colors.textSecondary),
          ),
        ],
        h(t.journeyTitle),
        for (var i = 0; i < detail.steps.length; i++)
          _StepRow(
            step: detail.steps[i],
            language: language,
            isFirst: i == 0,
            isLast: i == detail.steps.length - 1,
            onTap: () => onStepTap(detail.steps[i]),
          ),
      ],
    );
  }
}

class _NextCard extends StatelessWidget {
  const _NextCard({
    required this.step,
    required this.language,
    required this.onTap,
  });

  final TrackStep step;
  final AppLanguage language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = TrailsStrings(language);
    final colors = context.colors;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          '${t.nextTitle}: ${t.stepNumber(step.position)}, ${step.displayTitle}, '
          '${t.kindLabel(step.shownKind)}',
      onTap: onTap,
      child: LearningFocusRing(
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: colors.primary, width: 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Icon(stepKindIcon(step.shownKind), color: colors.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.displayTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                        Text(
                          '${t.stepNumber(step.position)} · ${t.kindLabel(step.shownKind)}',
                          style: TextStyle(color: colors.textSecondary),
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
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.step,
    required this.language,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final TrackStep step;
  final AppLanguage language;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = TrailsStrings(language);
    final colors = context.colors;
    final locked = step.state == StepState.locked;
    final done = step.state == StepState.completed;
    final active = step.state == StepState.inProgress;
    final accent = done
        ? colors.success
        : active
        ? colors.primary
        : colors.textSecondary;
    final lineColor = colors.border;

    final node = Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? colors.success : colors.surface,
        // textHint fica em 2.6:1 no claro; textSecondary passa de 3:1.
        border: Border.all(color: accent, width: 2),
      ),
      child: Icon(
        done
            ? Icons.check
            : locked
            ? Icons.lock_outline
            : stepKindIcon(step.shownKind),
        size: 18,
        // Branco sobre o verde do escuro dá 2.3:1; a superfície passa de 3:1
        // nos dois temas.
        color: done ? colors.surface : accent,
      ),
    );

    final meta = <String>[
      t.kindLabel(step.shownKind),
      if (step.estimatedMinutes != null && step.estimatedMinutes! > 0)
        t.minutes(step.estimatedMinutes!),
      if (step.hasPractice && !step.practiceUnavailable)
        '${step.practiceProgress}/${step.practiceGoal}',
    ].join(' · ');

    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          '${t.stepNumber(step.position)}, ${step.displayTitle}, '
          '${t.stateLabel(step.state)}, $meta',
      onTap: onTap,
      child: LearningFocusRing(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 36,
                    child: Column(
                      children: [
                        Container(
                          width: 2,
                          height: 6,
                          color: isFirst ? Colors.transparent : lineColor,
                        ),
                        node,
                        Expanded(
                          child: Container(
                            width: 2,
                            color: isLast ? Colors.transparent : lineColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.displayTitle,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: locked
                                  ? colors.textSecondary
                                  : colors.textPrimary,
                            ),
                          ),
                          Text(
                            meta,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            t.stateLabel(step.state),
                            // Verde do claro como texto fica em 3.3:1 (< 4.5).
                            style: TextStyle(
                              color: done
                                  ? colors.textPrimary
                                  : colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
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
    );
  }
}

/// Ícone colorido + texto em cor de leitura: o verde e o âmbar do tema claro
/// passam de 3:1 como ícone, mas não de 4.5:1 como texto.
class TrailStatusLine extends StatelessWidget {
  const TrailStatusLine({
    required this.icon,
    required this.iconColor,
    required this.text,
    super.key,
  });

  final IconData icon;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: iconColor),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Text(text, style: TextStyle(color: context.colors.textPrimary)),
      ),
    ],
  );
}
