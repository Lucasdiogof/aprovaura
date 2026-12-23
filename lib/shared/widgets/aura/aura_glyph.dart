import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';

/// The Aura mark: the four-point star from the Aprovaura logo, drawn as a
/// vector and filled with the brand gradient. It is the unit symbol of Aura
/// (the score) -- used next to Aura amounts, never as decoration on its own.
class AuraGlyph extends StatelessWidget {
  const AuraGlyph({this.size = 18, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: AuraStarPainter(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.auraViolet, colors.auraCyan],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Aura mark with a thin band of light travelling around its points --
/// for where it sits on its own, without a pill around it, and still has
/// to read as "alive" (Home's running total). Same running-light idea as
/// [AuraAnimatedBorder], traced along the star's own outline instead of a
/// card's. Reduced motion gets a still highlight instead of a loop.
class AuraGlowingGlyph extends StatefulWidget {
  const AuraGlowingGlyph({this.size = 18, super.key});

  final double size;

  @override
  State<AuraGlowingGlyph> createState() => _AuraGlowingGlyphState();
}

class _AuraGlowingGlyphState extends State<AuraGlowingGlyph>
    with SingleTickerProviderStateMixin {
  static const _loopDuration = Duration(milliseconds: 2200);
  static const _staticPhase = 0.1;

  AnimationController? _loop;
  bool _reducedMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion) {
      _loop?.stop();
    } else {
      final loop = _loop ??= AnimationController(
        vsync: this,
        duration: _loopDuration,
      );
      if (!loop.isAnimating) loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final loop = _loop;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _GlowingStarPainter(
              phase: loop == null || _reducedMotion
                  ? const AlwaysStoppedAnimation<double>(_staticPhase)
                  : loop,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.auraViolet, colors.auraCyan],
              ),
              glowColor: colors.auraCyan,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowingStarPainter extends CustomPainter {
  _GlowingStarPainter({
    required this.phase,
    required this.gradient,
    required this.glowColor,
  }) : super(repaint: phase);

  final Animation<double> phase;
  final Gradient gradient;
  final Color glowColor;

  static const _bandFraction = 0.34;

  Size? _cachedSize;
  ui.PathMetric? _cachedMetric;

  ui.PathMetric _metricFor(Size size) {
    if (_cachedSize == size) return _cachedMetric!;
    _cachedSize = size;
    return _cachedMetric = AuraStarPainter.starPath(
      size,
    ).computeMetrics().first;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(
      AuraStarPainter.starPath(size),
      Paint()
        ..isAntiAlias = true
        ..shader = gradient.createShader(rect),
    );

    final metric = _metricFor(size);
    final length = metric.length;
    final band = length * _bandFraction;
    final start = phase.value * length;

    Path extract(double from, double to) {
      final span = to - from;
      from %= length;
      to = from + span;
      if (to <= length) return metric.extractPath(from, to);
      return metric.extractPath(from, length)
        ..addPath(metric.extractPath(0, to - length), Offset.zero);
    }

    final band1 = extract(start, start + band);
    canvas
      ..drawPath(
        band1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.16
          ..strokeCap = StrokeCap.round
          ..color = glowColor.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      )
      ..drawPath(
        band1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.07
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.85),
      );
  }

  @override
  bool shouldRepaint(_GlowingStarPainter old) =>
      old.phase != phase ||
      old.gradient != gradient ||
      old.glowColor != glowColor;
}

/// Four-point star with concave sides (the logo's sparkle). Public so other
/// brand elements (e.g. a future selection sparkle) share the exact shape.
class AuraStarPainter extends CustomPainter {
  const AuraStarPainter({required this.gradient, this.waist = 0.18});

  final Gradient gradient;

  /// How far the sides pinch toward the center (0 = diamond, 0.5 = cross).
  final double waist;

  static Path starPath(Size size, {double waist = 0.18}) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final pinchX = w * waist;
    final pinchY = h * waist;
    return Path()
      ..moveTo(cx, 0)
      ..quadraticBezierTo(cx + pinchX * 0.35, cy - pinchY * 0.35, w, cy)
      ..quadraticBezierTo(cx + pinchX * 0.35, cy + pinchY * 0.35, cx, h)
      ..quadraticBezierTo(cx - pinchX * 0.35, cy + pinchY * 0.35, 0, cy)
      ..quadraticBezierTo(cx - pinchX * 0.35, cy - pinchY * 0.35, cx, 0)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(
      starPath(size, waist: waist),
      Paint()
        ..isAntiAlias = true
        ..shader = gradient.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(AuraStarPainter oldDelegate) =>
      oldDelegate.gradient != gradient || oldDelegate.waist != waist;
}
