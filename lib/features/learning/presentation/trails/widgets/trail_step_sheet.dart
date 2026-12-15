import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/l10n/trails_strings.dart';
import 'package:aura/features/learning/presentation/trails/widgets/trail_detail_view.dart';
import 'package:aura/features/learning/presentation/widgets/learning_focus_ring.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/app_sheet_frame.dart';

/// Registra um marco ('theory_done' | 'practice_done'); devolve a etapa
/// atualizada ou null se falhou.
typedef RecordStepEvent =
    Future<TrackStep?> Function(String stepId, String event);

Future<void> showTrailStepSheet(
  BuildContext context, {
  required TrackStep step,
  required AppLanguage language,
  required FutureOr<void> Function(String slug) onOpenSheet,
  required FutureOr<void> Function(List<String> nodeIds, String stepId)
  onPractice,
  required RecordStepEvent onRecord,
  Future<TrackStep?> Function(String stepId)? onRefresh,
  Future<void> Function(TrackStep step)? onOpenResource,
  Future<Map<String, dynamic>?> Function(TrackStep step)? onStudyStatus,
  String? Function()? failureText,
  TrackStep? Function()? nextStep,
  ValueChanged<TrackStep>? onOpenNext,
}) {
  return AppSheetFrame.show(
    context,
    (_) => TrailStepSheetContent(
      step: step,
      language: language,
      onOpenSheet: onOpenSheet,
      onPractice: onPractice,
      onRecord: onRecord,
      onRefresh: onRefresh,
      onOpenResource: onOpenResource,
      onStudyStatus: onStudyStatus,
      failureText: failureText,
      nextStep: nextStep,
      onOpenNext: onOpenNext,
    ),
  );
}

class TrailStepSheetContent extends StatefulWidget {
  const TrailStepSheetContent({
    required this.step,
    required this.language,
    required this.onOpenSheet,
    required this.onPractice,
    this.onOpenResource,
    this.onStudyStatus,
    this.onRefresh,
    required this.onRecord,
    this.failureText,
    this.nextStep,
    this.onOpenNext,
    super.key,
  });

  final TrackStep step;
  final AppLanguage language;
  final FutureOr<void> Function(String slug) onOpenSheet;
  final FutureOr<void> Function(List<String> nodeIds, String stepId) onPractice;

  /// Recarrega a etapa depois de ler uma ficha ou praticar (progresso mudou).
  final Future<TrackStep?> Function(String stepId)? onRefresh;
  final Future<void> Function(TrackStep step)? onOpenResource;
  final Future<Map<String, dynamic>?> Function(TrackStep step)? onStudyStatus;
  final RecordStepEvent onRecord;

  /// Texto da recusa quando [onRecord] falha; null = mensagem genérica.
  final String? Function()? failureText;

  /// Próxima etapa a estudar (depois de concluir esta) e como abri-la.
  final TrackStep? Function()? nextStep;
  final ValueChanged<TrackStep>? onOpenNext;

  @override
  State<TrailStepSheetContent> createState() => _TrailStepSheetContentState();
}

class _TrailStepSheetContentState extends State<TrailStepSheetContent> {
  late TrackStep _step = widget.step;
  Map<String, dynamic>? _study;
  bool _busy = false;
  bool _justCompleted = false;
  TrackStep? _next;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStudy();
  }

  Future<void> _loadStudy() async {
    final load = widget.onStudyStatus;
    final s = _step;
    if (load == null ||
        s.state == StepState.completed ||
        (s.kind != StepKind.flashcards && s.kind != StepKind.errorReview)) {
      return;
    }
    final st = await load(s);
    if (mounted) setState(() => _study = st);
  }

  Future<void> _refresh() async {
    final updated = await widget.onRefresh?.call(_step.id);
    if (!mounted) return;
    setState(() {
      _error = null;
      if (updated != null) _step = updated;
    });
  }

  Future<void> _mark(String event) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final updated = await widget.onRecord(_step.id, event);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = updated == null
          ? widget.failureText?.call() ??
                TrailsStrings(widget.language).actionFailed
          : null;
      if (updated != null) {
        _step = updated;
        if (updated.state == StepState.completed) {
          _justCompleted = true;
          final n = widget.nextStep?.call();
          _next = n != null && n.id != updated.id ? n : null;
        }
      }
    });
    // O botão de marcar some quando dá certo: anuncia o novo estado.
    if (updated != null) {
      final t = TrailsStrings(widget.language);
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          event == 'theory_done'
              ? t.theoryDone
              : '${t.practiceDone}. ${t.stepNumber(updated.position)}: '
                    '${t.stateLabel(updated.state)}',
          Directionality.of(context),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TrailsStrings(widget.language);
    final colors = context.colors;
    final s = _step;
    final locked = s.state == StepState.locked;
    final label = Theme.of(context).textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.textPrimary,
    );

    final children = <Widget>[
      Row(
        children: [
          Icon(stepKindIcon(s.shownKind), color: colors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '${t.stepNumber(s.position)} · ${t.kindLabel(s.shownKind)}',
              style: TextStyle(color: colors.textSecondary),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      Semantics(
        header: true,
        child: Text(
          _shownTitle(s),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
      ),
      if (_shownObjective(s) case final objective?) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(objective, style: TextStyle(color: colors.textSecondary)),
      ],
      if (locked) ...[
        const SizedBox(height: AppSpacing.lg),
        TrailStatusLine(
          icon: Icons.lock_outline,
          iconColor: colors.warning,
          text: t.lockedNotice,
        ),
      ] else ...[
        if (s.hasTheory) ...[
          const SizedBox(height: AppSpacing.xl),
          Semantics(header: true, child: Text(t.theorySection, style: label)),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < s.sheetSlugs.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _SheetAction(
                icon: Icons.menu_book_outlined,
                label: t.readSheet(i, s.sheetSlugs.length),
                onTap: () async {
                  setState(() => _error = null);
                  await widget.onOpenSheet(s.sheetSlugs[i]);
                  await _refresh();
                },
              ),
            ),
          if (s.theoryDone)
            TrailStatusLine(
              icon: Icons.check_circle,
              iconColor: colors.success,
              text: t.theoryDone,
            )
          else
            _SheetAction(
              icon: Icons.task_alt,
              label: t.markTheoryDone,
              onTap: _busy ? null : () => _mark('theory_done'),
            ),
        ] else if (s.kind == StepKind.theory) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(t.noSheets, style: TextStyle(color: colors.textSecondary)),
        ],
        if ((s.kind == StepKind.flashcards || s.kind == StepKind.errorReview) &&
            widget.onOpenResource != null) ...[
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: s.kind == StepKind.flashcards
                ? t.openFlashcards
                : t.openErrorReview,
            onPressed: () async {
              await widget.onOpenResource!(s);
              // Voltando da sessao: o criterio mudou no servidor.
              if (mounted) {
                setState(() => _error = null);
                await _loadStudy();
              }
            },
          ),
          if (s.state != StepState.completed && _study != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              t.studyStatus(_study!),
              style: TextStyle(color: colors.textSecondary),
            ),
            if (_study!['state'] == 'met') ...[
              const SizedBox(height: AppSpacing.sm),
              _SheetAction(
                icon: Icons.task_alt,
                label: t.markStepDone,
                onTap: _busy ? null : () => _mark('study_done'),
              ),
            ],
          ],
        ],
        if (s.hasPractice && !s.practiceUnavailable) ...[
          const SizedBox(height: AppSpacing.xl),
          Semantics(header: true, child: Text(t.practiceSection, style: label)),
          const SizedBox(height: AppSpacing.sm),
          ...[
            Text(
              t.answered(
                s.practiceAnswered < s.practiceGoal
                    ? s.practiceAnswered
                    : s.practiceGoal,
                s.practiceGoal,
              ),
              style: TextStyle(color: colors.textPrimary),
            ),
            if (s.passPct != null && s.practiceAnswered > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.scoreLine(
                  s.practiceCorrect,
                  s.practiceAnswered,
                  s.scorePct,
                  s.passPct!,
                ),
                style: TextStyle(color: colors.textSecondary),
              ),
              if (_practiceDone(s) && !s.passScoreMet)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    t.passScoreHint,
                    style: TextStyle(color: colors.textPrimary),
                  ),
                ),
            ],
            if (s.practiceAvailable < s.practiceTarget) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.fewQuestions(s.practiceAvailable, s.practiceTarget),
                style: TextStyle(color: colors.textSecondary),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: _practiceDone(s) ? t.practiceAgain : t.practice,
              onPressed: () async {
                setState(() => _error = null);
                await widget.onPractice(s.nodeIds, s.id);
                await _refresh();
              },
            ),
            if (_practiceDone(s) &&
                s.passScoreMet &&
                s.state != StepState.completed) ...[
              const SizedBox(height: AppSpacing.sm),
              _SheetAction(
                icon: Icons.task_alt,
                label: t.practiceDone,
                onTap: _busy ? null : () => _mark('practice_done'),
              ),
            ],
          ],
        ] else if (s.practiceUnavailable && !s.hasTheory) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(t.noQuestions, style: TextStyle(color: colors.textSecondary)),
        ],
      ],
      if (_justCompleted) ...[
        const SizedBox(height: AppSpacing.xl),
        TrailStatusLine(
          icon: Icons.check_circle,
          iconColor: colors.success,
          text: t.stepCompleted,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_next != null && widget.onOpenNext != null)
          AppButton(
            label: '${t.nextStepButton}: ${_next!.displayTitle}',
            onPressed: () {
              final next = _next!;
              Navigator.of(context).pop();
              widget.onOpenNext!(next);
            },
          )
        else if (_next == null)
          Text(t.trailFinished, style: TextStyle(color: colors.textSecondary)),
      ],
      if (_busy) ...[
        const SizedBox(height: AppSpacing.md),
        const LinearProgressIndicator(),
      ],
      if (_error != null) ...[
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          child: Text(_error!, style: TextStyle(color: colors.error)),
        ),
      ],
    ];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  // Texto vindo do banco (não alterado lá): "e resolver questões" sai do
  // objetivo quando a etapa só tem teoria.
  static final _mixedObjective = RegExp(
    r'\s+(e|and|y)\s+(resolver questões|solve questions|resolver preguntas)[^.]*',
    caseSensitive: false,
  );

  String _shownTitle(TrackStep s) => s.displayTitle;

  String? _shownObjective(TrackStep s) {
    final o = s.objective;
    if (o == null || o.isEmpty) return null;
    return s.shownKind == s.kind ? o : o.replaceFirst(_mixedObjective, '');
  }

  bool _practiceDone(TrackStep s) =>
      s.practiceAvailable > 0 &&
      s.practiceAnswered >=
          (s.practiceAvailable < s.practiceTarget
              ? s.practiceAvailable
              : s.practiceTarget);
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      enabled: onTap != null,
      onTap: onTap,
      child: LearningFocusRing(
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: colors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: colors.primary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(color: colors.textPrimary),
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
