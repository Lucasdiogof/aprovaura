import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:aura/core/theme/app_spacing.dart';

/// Side padding that keeps a centered message (empty, error) narrow on wide
/// screens. Screens themselves span the window: they use
/// [AppSpacing.pageHorizontal], [appColumnRows] and [AppActionWidth].
double appHorizontalPadding(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return max(AppSpacing.pageHorizontal, (width - 640) / 2);
}

/// Lays [cells] out in rows for a browsing list that spans the whole window:
/// one column on phones, up to three on wide screens, so cards never stretch
/// edge to edge. Returns the rows so the caller's list stays lazy.
List<Widget> appColumnRows(
  BuildContext context,
  List<Widget> cells, {
  double gap = AppSpacing.md,
}) {
  final columns = (MediaQuery.sizeOf(context).width / 480).floor().clamp(1, 3);
  if (columns == 1) return cells;
  return [
    for (var first = 0; first < cells.length; first += columns)
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            for (var i = first; i < first + columns; i++)
              Expanded(
                child: i < cells.length ? cells[i] : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
  ];
}

/// Keeps a button from stretching across a wide window: centered, and as wide
/// as the phone layout makes it.
class AppActionWidth extends StatelessWidget {
  const AppActionWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Align(heightFactor: 1, child: SizedBox(width: 480, child: child));
}
