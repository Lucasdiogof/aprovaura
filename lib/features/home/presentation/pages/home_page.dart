import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aura/features/xp/presentation/cubit/xp_cubit.dart';
import 'package:aura/features/xp/presentation/cubit/xp_state.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_cubit.dart';
import 'package:aura/features/home/presentation/cubit/home_summary_state.dart';
import 'package:aura/features/home/presentation/widgets/daily_goal_card.dart';
import 'package:aura/features/home/presentation/widgets/home_hero.dart';
import 'package:aura/features/home/presentation/widgets/streak_card.dart';
import 'package:aura/features/learning/presentation/widgets/learning_home_section.dart';
import 'package:aura/features/practice/presentation/widgets/practice_options_list.dart';
import 'package:aura/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:aura/features/streak/domain/entities/streak.dart';
import 'package:aura/features/streak/presentation/cubit/streak_cubit.dart';
import 'package:aura/features/streak/presentation/cubit/streak_state.dart';
import 'package:aura/features/streak/presentation/widgets/streak_lost_bottom_sheet.dart';
import 'package:aura/shared/widgets/aura_bottom_nav_bar.dart';
import 'package:aura/shared/widgets/aura_shimmer.dart';

/// Home is where a session starts without having to decide on a subject
/// first: the streak, then the three shortcuts that pick the questions for
/// you. Browsing the catalog by subject lives on the Practice tab.
class HomePage extends StatefulWidget {
  const HomePage({this.onProfileTap, super.key});

  final VoidCallback? onProfileTap;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _displayName(String name, String email) {
    if (name.isNotEmpty) return name.split(' ').first;
    final localPart = email.split('@').first;
    if (localPart.isEmpty) return localPart;
    return localPart[0].toUpperCase() + localPart.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LocaleCubit>().state;
    final t = HomeStrings(language);
    final profileState = context.watch<ProfileCubit>().state;
    // Blank while the profile is still loading: falling back to the email
    // right away flashed "Appleteste" before the real "Apple" arrived.
    final displayName = profileState.profile == null && profileState.loading
        ? ''
        : _displayName(
            profileState.profile?.name ?? '',
            profileState.authUser.email,
          );
    final streakState = context.watch<StreakCubit>().state;
    final xpState = context.watch<XpCubit>().state;
    final streakStatus = switch (streakState) {
      StreakLoaded(:final streak) => streak.statusAt(),
      _ => StreakStatus.none,
    };
    final summaryState = context.watch<HomeSummaryCubit>().state;
    // Null while loading: the goal card waits for the real state before
    // animating anything. Loaded without a goal = the count failed: no card.
    final goalFailed =
        summaryState is HomeSummaryLoaded && summaryState.dailyGoal == null;
    final dailyGoal = switch (summaryState) {
      HomeSummaryLoaded(:final dailyGoal) => dailyGoal,
      _ => null,
    };
    // Enquanto a meta e a sequência ainda não chegaram, um esqueleto evita
    // mostrar "0/10" e "sem sequência" por um instante antes do real.
    final waitingGoalAndStreak =
        summaryState is HomeSummaryLoading && streakState is! StreakLoaded;

    return BlocListener<StreakCubit, StreakState>(
      listenWhen: (previous, current) =>
          current is StreakLoaded && current.streak.hasUnseenBreak,
      listener: (context, state) {
        final streak = (state as StreakLoaded).streak;
        context.read<StreakCubit>().dismissBreakNotice();
        StreakLostBottomSheet.show(
          context,
          lostDays: streak.lastBrokenStreak ?? 0,
        );
      },
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: Stack(
          children: [
            SafeArea(
              // The shell reports the floating bar as bottom inset: applying
              // it here would cut the page above the glass.
              bottom: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxl,
                  AppSpacing.pageHorizontal,
                  AuraBottomNavBar.clearance(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HomeHero(
                      strings: t,
                      displayName: displayName,
                      // Hidden (not a misleading 0) until the real total loads.
                      auraTotal: switch (xpState) {
                        XpLoaded(:final xp) => xp.totalXp,
                        _ => null,
                      },
                      avatarUrl: profileState.profile?.avatarUrl,
                      onProfileTap: widget.onProfileTap,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (waitingGoalAndStreak)
                      const AuraShimmer(
                        child: Column(
                          children: [
                            AuraSkeleton(height: 78, radius: 20),
                            SizedBox(height: AppSpacing.md),
                            AuraSkeleton(height: 56, radius: 20),
                          ],
                        ),
                      )
                    else ...[
                      if (!goalFailed) ...[
                        DailyGoalCard(strings: t, goal: dailyGoal),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      StreakCard(strings: t, status: streakStatus),
                    ],
                    // Ritmo único: 12 dp entre cards, igual acima e abaixo do
                    // card de sequência.
                    const SizedBox(height: AppSpacing.md),
                    const LearningHomeSection(),
                    const PracticeOptionsList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
