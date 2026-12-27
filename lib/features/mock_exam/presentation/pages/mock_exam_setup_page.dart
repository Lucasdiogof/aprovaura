import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/core/utils/fold_text.dart';
import 'package:aura/features/mock_exam/domain/mock_exam_failure.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/mock_exam/l10n/mock_exam_strings.dart';
import 'package:aura/features/mock_exam/presentation/cubit/mock_exam_setup_cubit.dart';
import 'package:aura/features/mock_exam/presentation/cubit/mock_exam_setup_state.dart';
import 'package:aura/features/mock_exam/presentation/pages/mock_exam_session_page.dart';
import 'package:aura/features/mock_exam/presentation/widgets/mock_exam_active_sheet.dart';
import 'package:aura/features/mock_exam/presentation/widgets/mock_exam_confirm_sheet.dart';
import 'package:aura/features/mock_exam/presentation/widgets/mock_exam_subject_tile.dart';
import 'package:aura/features/subjects/presentation/subject_style.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:aura/shared/widgets/subject_search_field.dart';

class MockExamSetupPage extends StatelessWidget {
  const MockExamSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MockExamSetupCubit(
        sl<MockExamRepository>(),
        language: context.read<LocaleCubit>().state,
      ),
      child: const _MockExamSetupView(),
    );
  }
}

class _MockExamSetupView extends StatefulWidget {
  const _MockExamSetupView();

  @override
  State<_MockExamSetupView> createState() => _MockExamSetupViewState();
}

class _MockExamSetupViewState extends State<_MockExamSetupView> {
  /// Above the built-in subjects, scrolling alone is no longer enough.
  static const _searchAbove = 16;

  String _query = '';

  Future<void> _start(BuildContext context, AppLanguage language) async {
    final cubit = context.read<MockExamSetupCubit>();
    if (!cubit.state.canStart) return;

    final confirmed = await showMockExamConfirmSheet(
      context,
      selections: cubit.state.orderedSelections,
      language: language,
    );
    if (!confirmed || !context.mounted) return;

    final result = await cubit.submit();
    if (!context.mounted) return;
    switch (result) {
      case MockExamCreated(:final mockExamId):
        _openSession(context, mockExamId);
      case MockExamAlreadyActive(:final active):
        final choice = await showMockExamActiveSheet(
          context,
          active: active,
          language: language,
          onDiscard: cubit.discardActive,
        );
        if (!context.mounted) return;
        switch (choice) {
          case MockExamActiveChoice.continueExam when active != null:
            _openSession(context, active.id);
          case MockExamActiveChoice.discarded:
            // Back to the config the user already built -- nothing is lost,
            // and "Iniciar simulado" now creates the new one.
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(MockExamStrings(language).discardedMessage),
              ),
            );
          case _:
            break;
        }
      case MockExamSubmitFailed(:final failure):
        await AppInfoBottomSheet.showError(
          context,
          description: _failureMessage(context, failure, language),
        );
    }
  }

  void _openSession(BuildContext context, String mockExamId) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MockExamSessionPage(mockExamId: mockExamId),
      ),
    );
  }

  String _failureMessage(
    BuildContext context,
    MockExamFailure failure,
    AppLanguage language,
  ) {
    final subject = failure.subject;
    return MockExamStrings(language).failureMessage(
      failure,
      subjectLabel: subject == null
          ? null
          : subjectStyle(subject, language).label,
      difficultyLabel: failure.difficulty?.label(language),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final t = MockExamStrings(language);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: BlocBuilder<MockExamSetupCubit, MockExamSetupState>(
        builder: (context, state) {
          final cubit = context.read<MockExamSetupCubit>();
          final query = foldText(_query.trim());
          final shown = [
            for (final s in state.subjects)
              if (foldText(subjectStyle(s, language).label).contains(query)) s,
          ];
          return Column(
            children: [
              ModernAppBar(title: t.setupTitle, showBackButton: true),
              Expanded(
                child: switch (state.status) {
                  MockExamSetupStatus.loading => const Center(
                    child: AppAuraLoader.medium(),
                  ),
                  MockExamSetupStatus.loadError => _LoadErrorView(
                    strings: t,
                    onRetry: cubit.load,
                  ),
                  MockExamSetupStatus.ready => ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      AppSpacing.lg,
                      AppSpacing.pageHorizontal,
                      AppSpacing.xxl,
                    ),
                    children: [
                      Text(
                        t.setupDescription,
                        style: TextStyle(color: context.colors.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (state.subjects.length > _searchAbove) ...[
                        SubjectSearchField(
                          hint: t.searchSubject,
                          onChanged: (v) => setState(() => _query = v),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (shown.isEmpty)
                          Text(
                            t.noSubjectFound,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: context.colors.textSecondary,
                            ),
                          ),
                      ],
                      for (final row in appColumnRows(context, [
                        for (final subject in shown)
                          MockExamSubjectTile(
                            key: ValueKey(subject),
                            subject: subject,
                            state: state,
                            language: language,
                            onToggle: () => cubit.toggleSubject(subject),
                            onDifficultyChanged: (difficulty) =>
                                cubit.setDifficulty(subject, difficulty),
                            onIncrease: () => cubit.increase(subject),
                            onDecrease: () => cubit.decrease(subject),
                          ),
                      ])) ...[row, const SizedBox(height: AppSpacing.sm)],
                    ],
                  ),
                },
              ),
              if (state.status == MockExamSetupStatus.ready)
                _SummaryBar(
                  state: state,
                  strings: t,
                  onStart: () => _start(context, language),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Sticky footer: live "N matérias · M questões" and the start button,
/// disabled whenever the config can't be sent (nothing selected,
/// submitting, or anything out of range).
class _SummaryBar extends StatelessWidget {
  const _SummaryBar({
    required this.state,
    required this.strings,
    required this.onStart,
  });

  final MockExamSetupState state;
  final MockExamStrings strings;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final hasSelection = state.selectedSubjectCount > 0;
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.md,
            AppSpacing.pageHorizontal,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hasSelection
                          ? strings.summary(
                              state.selectedSubjectCount,
                              state.totalQuestions,
                            )
                          : strings.emptySummary,
                      style: TextStyle(
                        fontWeight: hasSelection
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: hasSelection
                            ? context.colors.textPrimary
                            : context.colors.textSecondary,
                      ),
                    ),
                  ),
                  if (state.isAtGlobalLimit)
                    Text(
                      strings.globalLimitReached,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.colors.warning,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              AppActionWidth(
                child: AppButton(
                  label: strings.startButton,
                  isLoading: state.isSubmitting,
                  onPressed: state.canStart ? onStart : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({required this.strings, required this.onRetry});

  final MockExamStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: context.colors.error,
            ),
            const SizedBox(height: 16),
            Text(
              strings.loadErrorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.textSecondary),
            ),
            const SizedBox(height: 20),
            AppButton(label: strings.retryButton, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
