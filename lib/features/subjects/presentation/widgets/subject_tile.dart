import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';

/// The visual of a card in the Practice grid, with no idea what it stands
/// for. Extracted so Redação -- which is a feature of its own, not a
/// catalog subject -- can sit in the grid looking exactly like the others
/// without being forced into the Subject enum (and from there into the mock
/// exam config and every other place that
/// walks Subject.values).
class SubjectTile extends StatelessWidget {
  const SubjectTile({
    required this.icon,
    required this.accentColor,
    required this.label,
    required this.description,
    this.caption,
    required this.onTap,
    super.key,
    this.glow = false,
  });

  final IconData icon;
  final Color accentColor;
  final String label;
  final String description;

  /// Discreet line at the bottom of the card (e.g. the question count).
  final String? caption;
  final VoidCallback onTap;

  /// Highlighted card: border lit in the subject's accent with a soft halo
  /// (softened: the accents are already muted). Off by default so other grids keep the plain card.
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm + 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: glow ? accentColor.withValues(alpha: 0.32) : colors.border,
              width: glow ? 1.2 : 1,
            ),
            boxShadow: glow
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.07),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(icon, color: accentColor, size: 19),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary.withValues(alpha: 0.7),
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: colors.textSecondary),
              ),
              if (caption case final caption?)
                // Contador ancorado ao pé do card: cards da mesma linha
                // ficam com a mesma altura e o número alinhado.
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color.lerp(
                            accentColor,
                            colors.textPrimary,
                            0.35,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
