import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';

/// Small uppercase section label with an icon ("REVISAR ERROS", "TRILHAS").
/// One style for every Home section title. With [onTap] the whole label is a
/// button (48 dp tall touch target, ripple, button semantics) -- used by
/// Trails, where tapping the title opens the full list.
class SectionEyebrow extends StatelessWidget {
  const SectionEyebrow({
    required this.icon,
    required this.label,
    super.key,
    this.onTap,
    this.semanticLabel,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// Spoken instead of [label] when it must say more (e.g. "Trilhas, ver todas").
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Row(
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
    if (onTap == null) return row;
    return Semantics(
      header: true,
      button: true,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      // Sem InkWell: o respingo pintaria os 48 dp inteiros (uma faixa cinza
      // acima do texto). O retorno do toque é só o texto ficar mais claro.
      child: _Pressable(
        onTap: onTap!,
        child: ConstrainedBox(
          // 48 dp de alvo; o texto fica rente à base, então o espaço extra sobe e não afasta o card.
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(alignment: AlignmentDirectional.bottomStart, child: row),
        ),
      ),
    );
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onTap,
    onTapDown: (_) => _set(true),
    onTapUp: (_) => _set(false),
    onTapCancel: () => _set(false),
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 90),
      opacity: _down ? .55 : 1,
      child: widget.child,
    ),
  );
}
