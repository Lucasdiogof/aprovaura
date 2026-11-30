import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/features/auth/domain/repositories/auth_repository.dart';
import 'package:aura/features/intro/data/intro_store.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:aura/shared/widgets/aura/aurudo_illustration.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/onboarding/l10n/onboarding_strings.dart';
import 'package:aura/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:aura/features/onboarding/presentation/cubit/onboarding_state.dart';
import 'package:aura/features/onboarding/presentation/widgets/social_profile_step.dart';
import 'package:aura/features/profile/domain/entities/goal.dart';
import 'package:aura/features/profile/domain/repositories/profile_repository.dart';
import 'package:aura/features/profile/presentation/widgets/exam_year_selector.dart';
import 'package:aura/features/profile/presentation/widgets/goal_selector.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_multi_selector.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/app_info_bottom_sheet.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  // Quem entrou por Google/Apple ainda não tem nome nem usuário: confirma isso antes das escolhas de estudo.
  bool _needsProfile = false;

  @override
  void initState() {
    super.initState();
    // An interrupted setup resumes here (the router checks this flag).
    final auth = sl<AuthRepository>();
    final uid = auth.currentUser?.id;
    if (uid != null) {
      unawaited(IntroStore(sl<SharedPreferences>()).markSetupPending(uid));
    }
    if (auth.hasSocialIdentity) unawaited(_checkProfile());
  }

  Future<void> _checkProfile() async {
    final result = await sl<ProfileRepository>().getCurrent();
    if (!mounted) return;
    if (result case Success(:final data) when data.name.trim().isEmpty || (data.username ?? '').isEmpty) {
      setState(() => _needsProfile = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_needsProfile) {
      return SocialProfileStep(
        suggestedName: sl<AuthRepository>().suggestedDisplayName,
        onDone: () => setState(() => _needsProfile = false),
      );
    }
    return BlocProvider(
      create: (_) => OnboardingCubit(sl<ProfileRepository>()),
      child: const _OnboardingView(),
    );
  }
}

class _OnboardingView extends StatelessWidget {
  const _OnboardingView();

  Future<void> _finish(BuildContext context) async {
    final result = await context.read<OnboardingCubit>().submit();
    if (!context.mounted) return;
    switch (result) {
      case Success():
        await IntroStore(sl<SharedPreferences>()).clearSetupPending();
        if (context.mounted) context.go('/home');
      case Error(:final failure):
        await AppInfoBottomSheet.showError(
          context,
          description: failure.message,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final t = OnboardingStrings(language);
    return BlocBuilder<OnboardingCubit, OnboardingState>(
      builder: (context, state) {
        final skipsExamYear = state.goal == Goal.contaPropria;
        final totalSteps = skipsExamYear ? 2 : 3;
        final displayStep = state.step == 0
            ? 1
            : (skipsExamYear ? 2 : state.step + 1);
        final canContinue = switch (state.step) {
          0 => state.goal != null,
          1 => state.examYear != null,
          _ => true,
        };
        final isLastStep = state.step == 2;

        return Scaffold(
          backgroundColor: context.colors.background,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (state.step > 0)
                        IconButton(
                          onPressed: context.read<OnboardingCubit>().back,
                          icon: Icon(
                            Icons.arrow_back,
                            color: context.colors.primary,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          t.stepOf(displayStep, totalSteps),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.colors.textSecondary),
                        ),
                      ),
                      if (state.step > 0) const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      // A hello on the first step only; later steps stay
                      // focused on the choice itself.
                      if (state.step == 0) ...[
                        const AurudoIllustration(
                          pose: AurudoPose.neutral,
                          size: 72,
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Text(
                          switch (state.step) {
                            0 => t.goalQuestion,
                            1 => t.examYearQuestion,
                            _ => t.subjectsQuestion,
                          },
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: context.colors.textPrimary,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: SingleChildScrollView(
                      child: switch (state.step) {
                        0 => GoalSelector(
                          language: language,
                          selected: state.goal,
                          onSelect: context.read<OnboardingCubit>().selectGoal,
                        ),
                        1 => ExamYearSelector(
                          language: language,
                          selected: state.examYear,
                          onSelect: context
                              .read<OnboardingCubit>()
                              .selectExamYear,
                        ),
                        _ => SubjectMultiSelector(
                          language: language,
                          selected: state.selectedSubjects,
                          onToggle: context
                              .read<OnboardingCubit>()
                              .toggleSubject,
                        ),
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: isLastStep ? t.finishButton : t.continueButton,
                    isLoading: state.saving,
                    onPressed: !canContinue
                        ? null
                        : isLastStep
                        ? () => _finish(context)
                        : context.read<OnboardingCubit>().next,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
