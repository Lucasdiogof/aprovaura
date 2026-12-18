import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';

/// An icon, a big value and a small label underneath -- the pattern used
/// for result/progress stats (quiz results today; Home's daily-goal panel
/// and Profile's progress summary reuse it too).
class StatCell extends StatelessWidget {
  const StatCell({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    super.key,
    this.iconWidget,
    this.compact = false,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  /// Replaces [icon] inside the tinted circle (e.g. the Aura glyph).
  final Widget? iconWidget;

  /// Versão menor (cartão de resultado): ícone, valor e rótulo reduzidos.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 36 : 44,
          height: compact ? 36 : 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child:
              iconWidget ??
              Icon(icon, color: iconColor, size: compact ? 18 : 22),
        ),
        SizedBox(height: compact ? 6 : 10),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: compact ? 19 : 22,
            color: context.colors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: compact ? 11 : 12,
            color: context.colors.textSecondary,
          ),
        ),
      ],
    );
  }
}
