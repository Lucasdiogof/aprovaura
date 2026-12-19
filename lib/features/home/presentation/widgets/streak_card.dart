import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/core/theme/streak_palette.dart';
import 'package:aura/features/home/l10n/home_strings.dart';
import 'package:aura/features/home/presentation/widgets/streak_flame.dart';
import 'package:aura/features/streak/domain/entities/streak.dart';
import 'package:aura/shared/widgets/aura/aura_animated_border.dart';

/// The Home streak card, one of three looks decided by [status]:
/// fire (streak alive), ice (days without studying) or a plain, still card
/// for someone who never studied (no number is invented for them).
///
/// The sentence is always one line: the font shrinks to fit the width
/// instead of wrapping or ending in "...". Only under extreme accessibility
/// text scales does it give up and wrap, so it stays readable.
class StreakCard extends StatelessWidget {
  const StreakCard({required this.strings, required this.status, super.key});

  final HomeStrings strings;
  final StreakStatus status;

  static const _fontSize = 16.0;
  static const _wrapAboveScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = switch (status.phase) {
      StreakPhase.fire => StreakTone.fire,
      StreakPhase.ice => StreakTone.ice,
      StreakPhase.none => null,
    };
    final palette = tone == null ? null : StreakPalette.of(context, tone);
    final label = switch (status.phase) {
      StreakPhase.fire => strings.streakDaysCount(status.days),
      StreakPhase.ice => strings.streakIceCount(status.days),
      StreakPhase.none => strings.streakDaysCount(0),
    };
    final style = TextStyle(
      fontSize: _fontSize,
      fontWeight: FontWeight.w700,
      color: colors.textPrimary,
    );
    final extremeScale =
        MediaQuery.textScalerOf(context).scale(_fontSize) >
        _fontSize * _wrapAboveScale;
    final text = extremeScale
        ? Text(label, maxLines: 2, style: style)
        : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(label, maxLines: 1, softWrap: false, style: style),
          );

    final card = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        // A discreet hint of the state's hue over the theme's own surface.
        color: palette == null
            ? colors.secondary
            : Color.alphaBlend(
                palette.mid.withValues(alpha: .07),
                colors.secondary,
              ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: palette == null
            ? null
            : Border.all(color: palette.mid.withValues(alpha: .35)),
      ),
      child: Row(
        children: [
          _Badge(tone: tone, palette: palette),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: text),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: palette == null
          ? card
          : AuraAnimatedBorder(
              active: true,
              borderRadius: AppRadius.lg,
              colors: palette.band,
              strokeWidth: 2,
              beams: 2,
              bandFraction: 0.5,
              child: card,
            ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.tone, required this.palette});

  final StreakTone? tone;
  final StreakPalette? palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      width: 40,
      height: 40,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colors.surface,
        shape: BoxShape.circle,
        border: p == null
            ? null
            : Border.all(color: p.mid.withValues(alpha: .5)),
        boxShadow: p == null
            ? null
            : [BoxShadow(color: p.mid.withValues(alpha: .35), blurRadius: 12)],
      ),
      alignment: Alignment.center,
      child: switch (tone) {
        StreakTone.fire => StreakFlame(alive: true, color: p!.mid),
        StreakTone.ice => Icon(Icons.ac_unit_rounded, size: 22, color: p!.head),
        null => const StreakFlame(alive: false),
      },
    );
  }
}
