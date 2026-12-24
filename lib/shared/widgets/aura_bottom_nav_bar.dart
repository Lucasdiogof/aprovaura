import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/shared/widgets/aura_sliding_pill.dart';
import 'package:aura/shared/widgets/aura_sparkle_burst.dart';

/// One tab in [AuraBottomNavBar].
class AuraNavDestination {
  const AuraNavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;

  /// Filled version of the same icon. The change of weight is half of what
  /// makes the active tab obvious; the pill behind it is the other half.
  final IconData selectedIcon;

  final String label;
}

/// The app's bottom navigation.
///
/// Built by hand rather than from Material's `NavigationBar` because the
/// active tab needed far more presence than the default indicator gives,
/// and because the pill has to slide between tabs instead of blinking out
/// in one place and in again in another.
///
/// Labels stay under every tab, selected or not: an icon alone asks people
/// to remember what a lightning bolt means.
class AuraBottomNavBar extends StatefulWidget {
  const AuraBottomNavBar({
    required this.currentIndex,
    required this.destinations,
    required this.onTap,
    super.key,
  });

  final int currentIndex;
  final List<AuraNavDestination> destinations;

  /// Called only for a tab that is not already selected.
  final ValueChanged<int> onTap;

  /// Height of the lane the pill lives in, above the labels.
  static const _pillHeight = 34.0;
  static const _pillWidth = 62.0;
  static const _pillTop = 6.0;
  static const _labelSize = 11.5;
  static const _labelGap = AppSpacing.xs;

  /// Gap between the pill and the screen edges / the home indicator.
  static const _floatMargin = 12.0;

  /// The pill lane, the gap, and however tall one line of label is at the
  /// reader's font size.
  static double _barHeight(BuildContext context) {
    final labelHeight = MediaQuery.textScalerOf(
      context,
    ).scale(_labelSize * 1.3);
    return _pillTop + _pillHeight + _labelGap + labelHeight + _pillTop;
  }

  /// What a page's own scrollable must add at the bottom so its last
  /// content can clear the floating pill instead of staying hidden under
  /// it forever (only the part still scrolling past should show blurred).
  /// The shell's `extendBody` already reports the bar, its margin and the
  /// system inset as the page's bottom padding.
  static double clearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + _floatMargin;

  @override
  State<AuraBottomNavBar> createState() => _AuraBottomNavBarState();
}

class _AuraBottomNavBarState extends State<AuraBottomNavBar>
    with SingleTickerProviderStateMixin {
  static const _slide = Duration(milliseconds: 280);
  static const _burst = Duration(milliseconds: 450);

  late final _burstController = AnimationController(
    vsync: this,
    duration: _burst,
  );

  @override
  void didUpdateWidget(AuraBottomNavBar old) {
    super.didUpdateWidget(old);
    // Only a real change of tab is worth celebrating.
    if (old.currentIndex != widget.currentIndex && !_animationsOff) {
      _burstController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _burstController.dispose();
    super.dispose();
  }

  bool get _animationsOff => MediaQuery.disableAnimationsOf(context);

  void _handleTap(int index) {
    // Tapping the tab you are already on does nothing at all: no sparkles,
    // no haptic, no navigation event.
    if (index == widget.currentIndex) return;
    if (!_animationsOff) HapticFeedback.selectionClick();
    widget.onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduced = _animationsOff;
    final dark = Theme.of(context).brightness == Brightness.dark;

    final glassTint = colors.surface.withValues(alpha: dark ? 0.38 : 0.26);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AuraBottomNavBar._floatMargin,
        0,
        AuraBottomNavBar._floatMargin,
        AuraBottomNavBar._floatMargin + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: Container(
                decoration: BoxDecoration(
                  // Glass: content still shows through the blur, dimmed, not
                  // hidden -- too much alpha here and the bar reads as solid.
                  color: glassTint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: colors.border.withValues(alpha: 0.9),
                  ),
                ),
                child: SizedBox(
                  // Grows with the label instead of clipping it: at a large
                  // system font size a fixed 64 cut the text off by a few
                  // pixels.
                  height: AuraBottomNavBar._barHeight(context),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final slotWidth =
                          constraints.maxWidth / widget.destinations.length;
                      final pillLeft =
                          slotWidth * widget.currentIndex +
                          (slotWidth - AuraBottomNavBar._pillWidth) / 2;

                      return Stack(
                        children: [
                          // The pill travels between tabs on its own layer, so it
                          // slides instead of appearing somewhere else. It
                          // stretches toward the destination tab and settles
                          // back into shape on arrival, and only drifts from
                          // violet towards cyan while actually in flight.
                          AuraSlidingPill(
                            index: widget.currentIndex,
                            slotWidth: slotWidth,
                            size: const Size(
                              AuraBottomNavBar._pillWidth,
                              AuraBottomNavBar._pillHeight,
                            ),
                            top: AuraBottomNavBar._pillTop,
                            duration: reduced ? Duration.zero : _slide,
                            reducedMotion: reduced,
                            colors: [
                              colors.primary.withValues(alpha: 0.14),
                              colors.auraCyan.withValues(alpha: 0.14),
                            ],
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          // The burst lands on the destination immediately -- it is
                          // an arrival, not something dragged across the bar.
                          if (!reduced)
                            Positioned(
                              left: pillLeft,
                              top: AuraBottomNavBar._pillTop,
                              width: AuraBottomNavBar._pillWidth,
                              height: AuraBottomNavBar._pillHeight,
                              child: AuraSparkleBurst(
                                controller: _burstController,
                                colors: [
                                  colors.primary,
                                  colors.auraCyan,
                                  colors.auraViolet,
                                ],
                              ),
                            ),
                          Row(
                            children: [
                              for (final (index, destination)
                                  in widget.destinations.indexed)
                                Expanded(
                                  child: _NavItem(
                                    destination: destination,
                                    selected: index == widget.currentIndex,
                                    reduced: reduced,
                                    onTap: () => _handleTap(index),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.reduced,
    required this.onTap,
  });

  final AuraNavDestination destination;
  final bool selected;
  final bool reduced;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = selected ? colors.primary : colors.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: 40,
        child: Padding(
          // Same top inset as the pill lane, so the pill sits exactly
          // behind the icon rather than half a pixel off it.
          padding: const EdgeInsets.only(top: AuraBottomNavBar._pillTop),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: AuraBottomNavBar._pillHeight,
                child: Center(
                  child: AnimatedScale(
                    // A touch bigger, not a pop: the pill already says
                    // which one is active.
                    scale: selected ? 1.08 : 1,
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    // A tween of its own, not just a conditional color: the
                    // icon eases into the new tone instead of snapping the
                    // instant the pill starts moving.
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: tone),
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      builder: (context, color, _) => Icon(
                        selected ? destination.selectedIcon : destination.icon,
                        size: 24,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AuraBottomNavBar._labelGap),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: AnimatedDefaultTextStyle(
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: AuraBottomNavBar._labelSize,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: tone,
                  ),
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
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
