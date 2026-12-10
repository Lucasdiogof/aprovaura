import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_lab/aurudo_clip_player.dart';

void main() {
  testWidgets('troca rápida de clipes decodifica sem erro e volta ao repouso', (
    tester,
  ) async {
    final c = AurudoClipController();
    final stats = AurudoPlayerStats();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: AurudoClipPlayer(controller: c, stats: stats),
      ),
    );
    await tester.runAsync(() async {
      for (final clip in [
        AurudoClip.greet,
        AurudoClip.correct,
        AurudoClip.wrong,
        AurudoClip.farmIn,
      ]) {
        c.play(clip);
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
      c.play(AurudoClip.farmOut);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
    }
    expect(tester.takeException(), isNull);
    expect(stats.framesShown, greaterThan(0));
    expect(stats.clip, AurudoClip.farmOut.name);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    c.dispose();
  });
}
