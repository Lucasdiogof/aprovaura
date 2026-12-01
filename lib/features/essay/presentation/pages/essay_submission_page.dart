import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/aurudo_reaction/domain/aurudo_reaction_resolver.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_essay_reactions.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_reaction_sequence.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_reaction_stage.dart';
import 'package:aura/features/access/presentation/cubit/access_cubit.dart';
import 'package:aura/features/age/l10n/age_strings.dart';
import 'package:aura/features/age/presentation/pages/age_page.dart';
import 'package:aura/features/age/presentation/pages/guardian_request_page.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/essay/presentation/widgets/essay_ai_access_note.dart';
import 'package:aura/features/essay/domain/entities/essay_attempt.dart';
import 'package:aura/features/essay/domain/entities/essay_theme_summary.dart';
import 'package:aura/features/essay/domain/repositories/essay_repository.dart';
import 'package:aura/features/essay/l10n/essay_strings.dart';
import 'package:aura/features/essay/presentation/cubit/essay_submission_cubit.dart';
import 'package:aura/features/essay/presentation/cubit/essay_submission_state.dart';
import 'package:aura/features/essay/domain/entities/essay_theme.dart';
import 'package:aura/features/essay/presentation/pages/essay_editor_page.dart';
import 'package:aura/features/essay/presentation/widgets/essay_attempt_status_label.dart';
import 'package:aura/features/essay/presentation/widgets/essay_report_correction.dart';
import 'package:aura/features/essay/presentation/widgets/essay_result_view.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';

/// One attempt, exactly as it was sent. Read-only by construction: nothing
/// in the app can change a submission, because the server has no update or
/// delete policy for one.
///
/// While an attempt is still waiting there are no empty competency blocks
/// to look at -- the full result screen belongs to the evaluation phase.
class EssaySubmissionPage extends StatefulWidget {
  const EssaySubmissionPage({required this.submissionId, super.key});

  final String submissionId;

  @override
  State<EssaySubmissionPage> createState() => _EssaySubmissionPageState();
}

class _EssaySubmissionPageState extends State<EssaySubmissionPage> {
  @override
  Widget build(BuildContext context) {
    final t = EssayStrings(context.watch<LocaleCubit>().state);
    return BlocProvider(
      create: (_) =>
          EssaySubmissionCubit(sl<EssayRepository>(), widget.submissionId),
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: Column(
          children: [
            ModernAppBar(title: t.subjectLabel, showBackButton: true),
            Expanded(child: _body(t)),
          ],
        ),
      ),
    );
  }

  Widget _body(EssayStrings t) =>
      BlocBuilder<EssaySubmissionCubit, EssaySubmissionState>(
        builder: (context, state) => switch (state) {
          EssaySubmissionLoading() => const Center(
            child: AppAuraLoader.medium(),
          ),
          EssaySubmissionError() => _ErrorView(strings: t),
          EssaySubmissionLoaded(
            :final submission,
            :final isRequesting,
            :final failure,
          ) =>
            _SubmissionView(
              submission: submission,
              strings: t,
              isRequesting: isRequesting,
              failure: failure,
              gaveUpWaiting: context.read<EssaySubmissionCubit>().gaveUpWaiting,
            ),
        },
      );
}

class _SubmissionView extends StatefulWidget {
  const _SubmissionView({
    required this.submission,
    required this.strings,
    required this.isRequesting,
    required this.failure,
    required this.gaveUpWaiting,
  });

  final EssaySubmission submission;
  final EssayStrings strings;
  final bool isRequesting;
  final EssayEvaluationFailure? failure;
  final bool gaveUpWaiting;

  /// "Deixa comigo" is still up. A correction that lands meanwhile does
  /// not start a second scene on top of it -- it opens in its final state.

  @override
  State<_SubmissionView> createState() => _SubmissionViewState();
}

class _SubmissionViewState extends State<_SubmissionView> {
  /// Resolved once, the first time an evaluation is in hand -- on opening
  /// an evaluated essay, or the moment polling brings one in.
  AurudoReaction? _reaction;
  bool _instant = false;

  /// The rest of the report (competencies, feedback, the text, actions)
  /// waits for the scene, and is not in the tree before that.
  bool _reportVisible = false;
  Timer? _reportTimer;

  /// When the report joins the scene: with its stats beat, so the whole
  /// screen is usable in about 1.7s instead of waiting the full 2s.
  static final reportDelay = Duration(
    milliseconds:
        (AurudoReactionSequence.totalDuration.inMilliseconds *
                AurudoReactionSequence.statsAt)
            .round(),
  );

  EssaySubmission get submission => widget.submission;
  EssayStrings get strings => widget.strings;
  bool get isRequesting => widget.isRequesting;
  EssayEvaluationFailure? get failure => widget.failure;
  bool get gaveUpWaiting => widget.gaveUpWaiting;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveCorrection();
  }

  @override
  void didUpdateWidget(_SubmissionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _resolveCorrection();
  }

  /// Only an evaluated essay with its evaluation reaches the reaction: a
  /// pending, refused or failed marking never resolves one and never
  /// spends the reveal in the ledger.
  void _resolveCorrection() {
    if (_reaction != null) return;
    final evaluation = submission.evaluation;
    if (evaluation == null ||
        submission.status != EssaySubmissionStatus.evaluated) {
      return;
    }
    final alreadySeen = markEssayCorrectionSeen(submission.id);
    _reaction = const AurudoReactionResolver().resolveEssayCorrection(
      evaluation.totalScore,
    );
    _instant = alreadySeen || MediaQuery.disableAnimationsOf(context);
    if (_instant) {
      _reportVisible = true;
    } else {
      _reportTimer = Timer(reportDelay, _showReport);
    }
  }

  void _showReport() {
    _reportTimer?.cancel();
    if (mounted && !_reportVisible) setState(() => _reportVisible = true);
  }

  @override
  void dispose() {
    _reportTimer?.cancel();
    super.dispose();
  }

  /// Correção por IA desligada: indisponibilidade planejada, não erro.
  bool get _aiOff =>
      failure == EssayEvaluationFailure.notConfigured ||
      failure == EssayEvaluationFailure.notAllowed;

  String _failureMessage() => switch (failure) {
    EssayEvaluationFailure.dailyLimitReached => strings.evaluationDailyLimit,
    EssayEvaluationFailure.providerUnavailable => strings.evaluationUnavailable,
    EssayEvaluationFailure.invalidOutput => strings.evaluationInvalidOutput,
    EssayEvaluationFailure.notConfigured => strings.evaluationNotConfigured,
    EssayEvaluationFailure.notAllowed => strings.evaluationNotAllowed,
    _ => strings.evaluationUnavailable,
  };

  /// Atalhos do aviso de idade: a redação continua salva e nada consome cota enquanto o gate recusa.
  Future<void> _informAge() async {
    await showBirthDatePage(context);
    if (!mounted) return;
    if (sl.isRegistered<AccessCubit>()) await sl<AccessCubit>().refreshAge();
    if (!mounted) return;
    setState(() {});
    // O servidor decide de novo; se continuar recusando, o aviso muda sem gastar cota.
    unawaited(context.read<EssaySubmissionCubit>().requestEvaluation());
  }

  Future<void> _askGuardian() async {
    await showGuardianRequestSheet(
      context,
      ownEmail: sl<AuthRepository>().currentUser?.email,
      wantShare: false,
      intro: AgeStrings(context.read<LocaleCubit>().state).aiGuardianIntro,
    );
    if (sl.isRegistered<AccessCubit>()) await sl<AccessCubit>().refreshAge();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        appHorizontalPadding(context),
        AppSpacing.md,
        appHorizontalPadding(context),
        AppSpacing.xxl,
      ),
      children: [
        Text(
          submission.themeTitle,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.3,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          // Formatted here from the server's timestamp -- the database
          // never stores a formatted string. MaterialLocalizations already
          // follows the app's locale, so this needs no date package.
          // Short, not medium: medium drops the year, and a history that
          // spans two exam seasons would read as "18 de set." twice.
          MaterialLocalizations.of(
            context,
          ).formatShortDate(submission.submittedAt.toLocal()),
          style: TextStyle(fontSize: 12.5, color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        // Aligned, not stretched: inside a stretching list a chip would
        // become a full-width banner.
        Align(
          alignment: Alignment.centerLeft,
          child: EssayAttemptStatusLabel(
            // While a fresh retry is in flight, the chip says so -- not
            // the previous attempt's "failed", which submission.status
            // still holds until the new result actually comes back.
            status: isRequesting
                ? EssaySubmissionStatus.evaluating
                : submission.status,
            strings: strings,
            expanded: true,
          ),
        ),
        if ((submission.evaluation, _reaction) case (
          final evaluation?,
          final reaction?,
        )) ...[
          const SizedBox(height: AppSpacing.lg),
          // The score reveals itself: Aurudo is out of the essay flow, so
          // the scene keeps its timing and loses the character.
          AurudoReactionStage(
            reaction: reaction,
            instant: _instant,
            showMascot: false,
            headline: _CorrectionHeadline(
              text: strings.correctionHeadline(reaction.essayTier!),
            ),
            content: SizedBox(
              width: double.infinity,
              child: EssayTotalScoreCard(
                evaluation: evaluation,
                strings: strings,
              ),
            ),
            onSequenceCompleted: _showReport,
          ),
          if (_reportVisible) ...[
            const SizedBox(height: AppSpacing.lg),
            _FadeIn(
              instant: _instant,
              child: EssayResultView(
                evaluation: evaluation,
                strings: strings,
                showTotalScore: false,
              ),
            ),
          ],
        ] else if (submission.evaluation case final evaluation?) ...[
          // An evaluation outside the 'evaluated' status: shown as it was,
          // without a reaction.
          const SizedBox(height: AppSpacing.lg),
          EssayResultView(evaluation: evaluation, strings: strings),
        ],
        if ((submission.status.isInProgress || isRequesting) && !_aiOff) ...[
          const SizedBox(height: AppSpacing.md),
          _WaitingNote(
            // Says "come back later" only after the screen stopped
            // watching -- the marking may well still finish on the server.
            message: gaveUpWaiting && !isRequesting
                ? strings.stillEvaluatingHint
                : strings.evaluatingHint,
          ),
        ],
        // Only once nothing is running: a stale error from a previous
        // attempt has no business sitting next to "corrigindo sua
        // redação" while a fresh retry is in flight.
        if (!isRequesting && failure != null) ...[
          const SizedBox(height: AppSpacing.md),
          if (failure == EssayEvaluationFailure.notAllowed)
            EssayAiAccessNote(
              strings: strings,
              age: sl.isRegistered<AccessCubit>() ? sl<AccessCubit>().state.age : null,
              fallback: _failureMessage(),
              onInformAge: _informAge,
              onAskGuardian: _askGuardian,
            )
          else
            _FailureNote(message: _failureMessage(), neutral: _aiOff),
        ],
        // Offered whenever nothing is running and the attempt has no
        // result: a failed marking, or one the daily limit turned away.
        // "submitted" counts here -- it only looks in progress; with a
        // refusal recorded, nothing is actually being marked.
        if (!isRequesting &&
            !_aiOff &&
            (submission.status == EssaySubmissionStatus.failed ||
                (submission.status == EssaySubmissionStatus.submitted &&
                    failure != null))) ...[
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: strings.retryEvaluationAction,
            onPressed: () =>
                context.read<EssaySubmissionCubit>().requestEvaluation(),
          ),
        ],
        // With a scene playing, the text and the actions wait for the
        // report like everything else below the score.
        if (_reaction == null || _reportVisible) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(
            strings.submittedTextHeading.toUpperCase(),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SelectableText(
            submission.body,
            style: TextStyle(
              fontSize: 15.5,
              height: 1.7,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            strings.wordCount(submission.wordCount),
            style: TextStyle(fontSize: 12, color: colors.textSecondary),
          ),
          if (submission.status == EssaySubmissionStatus.evaluated) ...[
            const SizedBox(height: AppSpacing.xxl),
            // The attempt is frozen; the way forward is another one, which
            // never touches this one.
            EssayReportCorrection(
              submissionId: submission.id,
              repository: sl<EssayRepository>(),
              strings: strings,
            ),
            const SizedBox(height: AppSpacing.md),
            _WriteAnotherButton(themeId: submission.themeId, strings: strings),
          ],
        ],
      ],
    );
  }
}

/// Aurudo's line for this score band, centered under him.
class _CorrectionHeadline extends StatelessWidget {
  const _CorrectionHeadline({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        color: context.colors.textPrimary,
      ),
    );
  }
}

/// The report joining the scene: one short fade, nothing sliding.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child, required this.instant});

  final Widget child;
  final bool instant;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: instant ? Duration.zero : const Duration(milliseconds: 220),
      builder: (context, value, child) => Opacity(opacity: value, child: child),
      child: child,
    );
  }
}

/// Reassurance while the server works, not a spinner that traps the
/// person on the screen: leaving is explicitly fine.
class _WaitingNote extends StatelessWidget {
  const _WaitingNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The line next to it already says what is happening.
        const ExcludeSemantics(child: AppAuraLoader.small()),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _FailureNote extends StatelessWidget {
  const _FailureNote({required this.message, this.neutral = false});

  final String message;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = neutral ? colors.textSecondary : colors.error;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tone.withValues(alpha: 0.24)),
      ),
      child: Text(
        message,
        style: TextStyle(fontSize: 13.5, height: 1.4, color: tone),
      ),
    );
  }
}

/// Opens the editor for the same proposal. The theme has to be fetched
/// first because a submission only carries its id -- one call, and then
/// straight into writing.
class _WriteAnotherButton extends StatefulWidget {
  const _WriteAnotherButton({required this.themeId, required this.strings});

  final String themeId;
  final EssayStrings strings;

  @override
  State<_WriteAnotherButton> createState() => _WriteAnotherButtonState();
}

class _WriteAnotherButtonState extends State<_WriteAnotherButton> {
  bool _loading = false;

  Future<void> _open() async {
    if (_loading) return;
    setState(() => _loading = true);
    final result = await sl<EssayRepository>().getTheme(widget.themeId);
    if (!mounted) return;
    setState(() => _loading = false);

    switch (result) {
      case Success(:final EssayTheme data):
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => EssayEditorPage(theme: data)),
        );
      case Error():
        await AppInfoBottomSheet.showError(
          context,
          description: widget.strings.themeLoadFailed,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: widget.strings.writeAnotherAction,
      isLoading: _loading,
      onPressed: _open,
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.strings});

  final EssayStrings strings;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              strings.submissionLoadFailed,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.colors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: strings.retryButton,
              onPressed: () => context.read<EssaySubmissionCubit>().load(),
            ),
          ],
        ),
      ),
    );
  }
}
