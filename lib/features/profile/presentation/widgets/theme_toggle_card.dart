import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/shared/widgets/aura_sparkle_burst.dart';

const _sunColor = Color(0xFFF2A93B);

/// The light/dark switch, styled as its own card: a sun/moon icon that
/// morphs, a track that slides from sky to night, and the brand's own
/// sparkle burst instead of a plain Material switch. "Seguir o sistema"
/// stays a separate option above this -- tapping here always picks an
/// explicit side.
class ThemeToggleCard extends StatefulWidget {
  const ThemeToggleCard({
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.onToggle,
    super.key,
  });

  final bool isDark;
  final String title;
  final String subtitle;
  final VoidCallback onToggle;

  @override
  State<ThemeToggleCard> createState() => _ThemeToggleCardState();
}

class _ThemeToggleCardState extends State<ThemeToggleCard>
    with SingleTickerProviderStateMixin {
  late final _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!MediaQuery.disableAnimationsOf(context)) _burst.forward(from: 0);
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: _handleTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (widget.isDark ? colors.auraViolet : _sunColor)
                      .withValues(alpha: 0.16),
                ),
                child: Icon(
                  widget.isDark
                      ? Icons.nightlight_round
                      : Icons.wb_sunny_rounded,
                  color: widget.isDark ? colors.auraViolet : _sunColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              _ThemeSwitch(
                isDark: widget.isDark,
                burst: _burst,
                sparkleColors: [
                  colors.primary,
                  colors.auraCyan,
                  colors.auraViolet,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch({
    required this.isDark,
    required this.burst,
    required this.sparkleColors,
  });

  final bool isDark;
  final Animation<double> burst;
  final List<Color> sparkleColors;

  static const _width = 60.0;
  static const _height = 32.0;
  static const _thumbSize = 26.0;
  static const _pad = 3.0;
  static const _trackLight = Color(0xFFBFE3FA);
  static const _trackDark = Color(0xFF241D47);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _width,
      height: _height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: _width,
            height: _height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_height / 2),
              color: isDark ? _trackDark : _trackLight,
              border: Border.all(color: isDark ? Colors.white : Colors.black),
            ),
          ),
          // A couple of stars that only show once the track has gone dark.
          Positioned(left: 10, top: 9, child: _Star(visible: isDark)),
          Positioned(left: 18, top: 17, child: _Star(visible: isDark, size: 2)),
          AnimatedAlign(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: isDark
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.all(_pad),
              child: SizedBox(
                width: _thumbSize,
                height: _thumbSize,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: _thumbSize * 2,
                      height: _thumbSize * 2,
                      child: AuraSparkleBurst(
                        controller: burst,
                        colors: sparkleColors,
                      ),
                    ),
                    Container(
                      width: _thumbSize,
                      height: _thumbSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? context.colors.auraViolet : _sunColor,
                      ),
                      child: Icon(
                        isDark
                            ? Icons.nightlight_round
                            : Icons.wb_sunny_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({required this.visible, this.size = 3});

  final bool visible;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: visible ? 0.9 : 0,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
      ),
    );
  }
}
