import 'package:material_ui/material_ui.dart';

/// Which side of the streak a card is on: study streak alive (fire) or
/// days gone by without studying (ice).
enum StreakTone { fire, ice }

/// Semantic colours for the streak card's two states, tail -> head of the
/// travelling light. Kept apart from [AppColors] because only the streak
/// card uses them; each theme gets a variant with enough contrast on its
/// own background (deeper hues on light, brighter on dark).
class StreakPalette {
  const StreakPalette._(this.tail, this.mid, this.head);

  final Color tail;
  final Color mid;
  final Color head;

  List<Color> get band => [tail, mid, head];

  static const _fireDark = StreakPalette._(
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFFFACC15),
  );
  static const _fireLight = StreakPalette._(
    Color(0xFFDC2626),
    Color(0xFFEA580C),
    Color(0xFFF59E0B),
  );
  static const _iceDark = StreakPalette._(
    Color(0xFF3B82F6),
    Color(0xFF22D3EE),
    Color(0xFFBAE6FD),
  );
  static const _iceLight = StreakPalette._(
    Color(0xFF2563EB),
    Color(0xFF0891B2),
    Color(0xFF38BDF8),
  );

  static StreakPalette of(BuildContext context, StreakTone tone) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (tone) {
      StreakTone.fire => dark ? _fireDark : _fireLight,
      StreakTone.ice => dark ? _iceDark : _iceLight,
    };
  }
}
