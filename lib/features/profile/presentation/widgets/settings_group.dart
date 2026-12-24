import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';

/// The card around one [SettingsTile]. Each row is its own card, with a gap
/// between them.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: radius,
        border: Border.all(color: colors.border),
      ),
      // The row paints its own ink, which would otherwise spill out of the
      // rounded corners.
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}
