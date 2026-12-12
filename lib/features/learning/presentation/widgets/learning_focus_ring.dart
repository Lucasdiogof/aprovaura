import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';

/// Contorno de foco de teclado (2 px, [AppColors.primary]: >= 5:1 sobre as
/// superfícies) para cartões e abas; o realce padrão do InkWell fica perto
/// de 1.3:1. Só aparece no modo de navegação por teclado.
class LearningFocusRing extends StatefulWidget {
  const LearningFocusRing({
    required this.child,
    super.key,
    this.radius = AppRadius.md,
  });

  final Widget child;
  final double radius;

  @override
  State<LearningFocusRing> createState() => _LearningFocusRingState();
}

class _LearningFocusRingState extends State<LearningFocusRing> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final show =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (f) => setState(() => _focused = f),
      // DecoratedBox sempre presente: trocar a árvore ao focar recriaria o
      // filho e o foco se perderia.
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          border: show
              ? Border.all(color: context.colors.primary, width: 2)
              : null,
        ),
        child: widget.child,
      ),
    );
  }
}
