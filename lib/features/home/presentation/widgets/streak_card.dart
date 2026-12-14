import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/features/home/presentation/widgets/streak_flame.dart';

class StreakCard extends StatelessWidget {
  const StreakCard({
    required this.strings,
    required this.streakDays,
    this.activeToday = false,
    super.key,
  });

  final HomeStrings strings;
  final int streakDays;

  /// Today already counts: the nudge to "do an activity today" would be
  /// wrong, so it becomes a see-you-tomorrow instead.
  final bool activeToday;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: context.colors.secondary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: context.colors.surface,
              shape: BoxShape.circle,
              border: streakDays > 0
                  ? Border.all(
                      color: const Color(0xFFE8763D).withValues(alpha: .45),
                    )
                  : null,
            ),
            alignment: Alignment.center,
            // A dead streak gets a still flame: nothing to celebrate yet.
            child: StreakFlame(alive: streakDays > 0),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.streakDaysCount(streakDays),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.colors.textPrimary,
                  ),
                ),
                Text(
                  activeToday
                      ? strings.streakDoneTodaySubtitle(streakDays)
                      : strings.streakSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
