import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// A capsule that slides between evenly spaced slots, stretching toward its
/// destination and contracting back into shape on arrival, instead of just
/// teleporting from one [Positioned] to another.
///
/// Knows nothing about icons, labels or tabs -- only slot geometry -- so a
/// segmented control or a tab bar could reuse it the same way the app's
/// bottom navigation does.
class AuraSlidingPill extends StatefulWidget {
  const AuraSlidingPill({
    required this.index,
    required this.slotWidth,
    required this.size,
    this.colors = const [],
    this.colorBlend = 0.5,
    this.duration = const Duration(milliseconds: 380),
    this.curve = Curves.easeOutCubic,
    this.elasticity = 0.35,
    this.borderRadius,
    this.top = 0,
    this.reducedMotion = false,
    super.key,
  });

  /// Which slot the pill currently sits over.
  final int index;

  /// Width of one slot. The pill is centered within `index`'s slot.
  final double slotWidth;

  /// The pill's size at rest.
  final Size size;

  /// Fill colors. One paints a flat fill throughout. Two blend into a
  /// gradient that flows from the first (trailing) to the second (leading)
  /// only while the pill is in flight, and fall back to a flat fill of the
  /// first color the instant it is at rest -- so a resting bar looks no
  /// different whether this list has one entry or two.
  final List<Color> colors;

  /// How far the leading edge's blend reaches toward the second color at
  /// the peak of the stretch, when [colors] has two entries.
  final double colorBlend;

  final Duration duration;
  final Curve curve;

  /// 0 keeps the pill a fixed width throughout (a plain slide). 1 is a
  /// pronounced stretch. Tuned low by default: a hint of elasticity reads
  /// as alive, too much reads as a toy.
  final double elasticity;

  final BorderRadius? borderRadius;

  /// Offset from the top of the stack it is painted in.
  final double top;

  /// Skips the stretch and jumps straight to the destination.
  final bool reducedMotion;

  @override
  State<AuraSlidingPill> createState() => _AuraSlidingPillState();
}

class _AuraSlidingPillState extends State<AuraSlidingPill>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..value = 1;

  late double _fromCenter = _centerFor(widget.index);
  late double _toCenter = _fromCenter;

  double _centerFor(int index) => widget.slotWidth * (index + 0.5);

  /// Where the pill actually is right now, mid-flight included -- so a
  /// second tap before the first arrival continues from there instead of
  /// jumping back to the old target first.
  double _liveCenter() {
    final t = widget.curve.transform(_controller.value);
    return lerpDouble(_fromCenter, _toCenter, t)!;
  }

  @override
  void didUpdateWidget(AuraSlidingPill old) {
    super.didUpdateWidget(old);
    if (widget.duration != old.duration) _controller.duration = widget.duration;

    final targetMoved = old.index != widget.index;
    final slotResized = old.slotWidth != widget.slotWidth;
    if (!targetMoved && !slotResized) return;

    final liveCenter = _liveCenter();
    _toCenter = _centerFor(widget.index);

    if (!targetMoved) {
      // Only the layout changed (rotation, a larger font) -- follow at
      // once, there is nothing here worth re-animating.
      _fromCenter = _toCenter;
      _controller.value = 1;
      return;
    }

    _fromCenter = liveCenter;
    if (widget.reducedMotion || widget.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller
        ..value = 0
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius =
        widget.borderRadius ?? BorderRadius.circular(widget.size.height / 2);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = widget.curve.transform(_controller.value);
        final center = lerpDouble(_fromCenter, _toCenter, t)!;
        final direction = (_toCenter - _fromCenter).sign;

        // Zero at both ends of the flight, peaking in the middle: the
        // pill stretches while traveling and is back to its resting
        // width the instant it departs or arrives.
        final bump = direction == 0
            ? 0.0
            : math.sin(math.pi * t) * widget.elasticity;

        final halfWidth = widget.size.width / 2;
        final stretch = bump * halfWidth;
        // The leading edge (in the direction of travel) reaches ahead
        // more than the trailing edge lags -- an even split reads as the
        // pill growing symmetrically, not as it sliding.
        final leadDelta = stretch * 0.65;
        final trailDelta = stretch * 0.35;

        final leadEdge = direction >= 0
            ? center + halfWidth + leadDelta
            : center - halfWidth - leadDelta;
        final trailEdge = direction >= 0
            ? center - halfWidth - trailDelta
            : center + halfWidth + trailDelta;

        final left = math.min(leadEdge, trailEdge);
        final width = (leadEdge - trailEdge).abs();

        Color? fill;
        Gradient? gradient;
        if (widget.colors.length < 2) {
          fill = widget.colors.isEmpty ? null : widget.colors.first;
        } else {
          final reach = bump.abs() * widget.colorBlend;
          final trailing = Color.lerp(
            widget.colors[0],
            widget.colors[1],
            reach * 0.4,
          )!;
          final leading = Color.lerp(
            widget.colors[0],
            widget.colors[1],
            reach,
          )!;
          gradient = LinearGradient(
            begin: direction >= 0
                ? Alignment.centerLeft
                : Alignment.centerRight,
            end: direction >= 0 ? Alignment.centerRight : Alignment.centerLeft,
            colors: [trailing, leading],
          );
        }

        return Positioned(
          top: widget.top,
          left: left,
          width: width,
          height: widget.size.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              gradient: gradient,
              borderRadius: radius,
            ),
          ),
        );
      },
    );
  }
}
