import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';

/// Placeholder sólido do tamanho do conteúdo real, pra evitar o "pisca"
/// quando ele chega. Use dentro de [AuraShimmer].
class AuraSkeleton extends StatelessWidget {
  const AuraSkeleton({required this.height, required this.radius, super.key});
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.border),
      ),
    );
  }
}

/// Brilho que corre sobre os [AuraSkeleton] do [child], um só para o bloco
/// inteiro. Parado com "reduzir movimento".
class AuraShimmer extends StatefulWidget {
  const AuraShimmer({required this.child, super.key});
  final Widget child;

  @override
  State<AuraShimmer> createState() => _AuraShimmerState();
}

class _AuraShimmerState extends State<AuraShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final base = context.colors.textPrimary;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            base.withValues(alpha: 0),
            base.withValues(alpha: .10),
            base.withValues(alpha: 0),
          ],
          stops: const [0.35, 0.5, 0.65],
          transform: _Slide(_c.value),
        ).createShader(rect),
        child: child,
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.t);
  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (t * 2 - 1), 0, 0);
}
