import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aura/shared/widgets/aura_sliding_pill.dart';

const _slotWidth = 90.0;
const _pillSize = Size(62, 34);

void main() {
  /// Four slots wide, nothing else in the tree -- so the pill's own
  /// DecoratedBox is the only one a finder can see.
  Future<void> pumpPill(
    WidgetTester tester, {
    required int index,
    double elasticity = 0.35,
    Duration duration = const Duration(milliseconds: 380),
    bool reducedMotion = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: _slotWidth * 4,
          height: 60,
          child: Stack(
            children: [
              AuraSlidingPill(
                index: index,
                slotWidth: _slotWidth,
                size: _pillSize,
                elasticity: elasticity,
                duration: duration,
                reducedMotion: reducedMotion,
                colors: const [Colors.deepPurple, Colors.cyan],
              ),
            ],
          ),
        ),
      ),
    );
  }

  double left(WidgetTester tester) =>
      tester.getTopLeft(find.byType(DecoratedBox)).dx;
  double width(WidgetTester tester) =>
      tester.getSize(find.byType(DecoratedBox)).width;
  double center(WidgetTester tester) => left(tester) + width(tester) / 2;

  double restLeftFor(int index) =>
      _slotWidth * (index + 0.5) - _pillSize.width / 2;

  group(AuraSlidingPill, () {
    testWidgets('sits centered over its slot at rest', (tester) async {
      await pumpPill(tester, index: 2);
      await tester.pump();

      expect(left(tester), closeTo(restLeftFor(2), 0.5));
      expect(width(tester), closeTo(_pillSize.width, 0.5));
    });

    testWidgets('reaches the destination slot, adjacent or not', (
      tester,
    ) async {
      await pumpPill(tester, index: 0);
      await tester.pump();

      await pumpPill(tester, index: 1);
      await tester.pumpAndSettle();
      expect(left(tester), closeTo(restLeftFor(1), 0.5));

      await pumpPill(tester, index: 3);
      await tester.pumpAndSettle();
      expect(left(tester), closeTo(restLeftFor(3), 0.5));
    });

    testWidgets('stretches past its resting width mid-flight', (
      tester,
    ) async {
      await pumpPill(tester, index: 0);
      await tester.pump();

      await pumpPill(tester, index: 3);
      // Roughly the midpoint of a 380ms flight, where the stretch peaks.
      await tester.pump(const Duration(milliseconds: 190));

      expect(width(tester), greaterThan(_pillSize.width));

      await tester.pumpAndSettle();
      // And it is back to normal once it lands.
      expect(width(tester), closeTo(_pillSize.width, 0.5));
    });

    testWidgets('a new target mid-flight continues, it does not jump back', (
      tester,
    ) async {
      await pumpPill(tester, index: 0);
      await tester.pump();

      await pumpPill(tester, index: 3);
      await tester.pump(const Duration(milliseconds: 120));
      final midFlightCenter = center(tester);

      // Redirected toward tab 1 instead: the pill must carry on from
      // wherever it already is, not snap back to slot 0 first. The edges
      // reshape around the new direction right away -- the stretch itself
      // is asymmetric, so the rendered midpoint shifts by a pixel or two --
      // but nothing close to a jump back toward slot 0.
      await pumpPill(tester, index: 1);
      await tester.pump();

      expect(center(tester), closeTo(midFlightCenter, 3));

      await tester.pumpAndSettle();
      expect(left(tester), closeTo(restLeftFor(1), 0.5));
    });

    testWidgets('zero elasticity never stretches', (tester) async {
      await pumpPill(tester, index: 0, elasticity: 0);
      await tester.pump();

      await pumpPill(tester, index: 0, elasticity: 0);
      await pumpPill(tester, index: 2, elasticity: 0);
      await tester.pump(const Duration(milliseconds: 190));

      expect(width(tester), closeTo(_pillSize.width, 0.5));
    });

    testWidgets('reduced motion jumps straight to the destination', (
      tester,
    ) async {
      await pumpPill(tester, index: 0, reducedMotion: true);
      await tester.pump();

      await pumpPill(tester, index: 3, reducedMotion: true);
      await tester.pump();

      expect(left(tester), closeTo(restLeftFor(3), 0.5));
      expect(width(tester), closeTo(_pillSize.width, 0.5));
    });
  });
}
