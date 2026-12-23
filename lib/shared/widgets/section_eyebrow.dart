import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';

/// Small uppercase section label with an icon ("REVISAR ERROS", "TRILHAS").
/// One style for every Home section title. Not tappable: each section's own
/// card is the thing to tap, and the bottom nav already has a dedicated tab
/// for seeing everything (Trilhas, Flashcards).
class SectionEyebrow extends StatelessWidget {
  const SectionEyebrow({required this.icon, required this.label, super.key});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: c.primary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              color: c.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ),
      ],
    );
  }
}
