import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/shared/widgets/aura/aura_badge.dart';

/// Home's compact hero: the person's name, their running Aura total below
/// it, the profile icon alongside both, and a low-key subtitle. Its own
/// widget so the composition reads as one deliberate block instead of a
/// bare greeting bolted onto the page.
class HomeHero extends StatelessWidget {
  const HomeHero({
    required this.strings,
    required this.displayName,
    super.key,
    this.auraTotal,
    this.avatarUrl,
    this.onProfileTap,
  });

  final HomeStrings strings;
  final String displayName;

  /// Null until the real total has loaded -- the pill simply doesn't show
  /// rather than flashing a misleading 0.
  final int? auraTotal;

  /// Profile photo shown top-right; null falls back to a person icon.
  final String? avatarUrl;
  final VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  if (auraTotal != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    AuraCounter(total: auraTotal!),
                  ],
                ],
              ),
            ),
            if (onProfileTap != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Semantics(
                button: true,
                label: strings.navProfile,
                child: InkWell(
                  onTap: onProfileTap,
                  customBorder: const CircleBorder(),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: colors.primary.withValues(alpha: 0.14),
                    backgroundImage: (avatarUrl?.isNotEmpty ?? false)
                        ? NetworkImage(avatarUrl!)
                        : null,
                    child: (avatarUrl?.isNotEmpty ?? false)
                        ? null
                        : Icon(Icons.person_outline, color: colors.primary),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          strings.homeSubtitle,
          style: TextStyle(color: colors.textSecondary),
        ),
      ],
    );
  }
}
