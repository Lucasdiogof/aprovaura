import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';

void main() {
  // Os WebP não são versionados (gerar com tool/aurudo2/pack.py).
  final generated = File(AurudoClip.greet.asset).existsSync();

  testWidgets('clipe ausente vira erro de diagnóstico, sem exceção', (
    tester,
  ) async {
    const missing = AurudoClip('nao_existe', set: 'nao_existe');
    final c = AurudoClipController(restClip: missing, idleVariations: const []);
    final stats = AurudoPlayerStats();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: AurudoClipPlayer(controller: c, stats: stats),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(stats.lastError, contains('nao_existe'));
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });

  testWidgets('comando dado antes do player existir entra antes do repouso', (
    tester,
  ) async {
    const rest = AurudoClip('repouso', set: 'nao_existe', loop: true);
    final c = AurudoClipController(restClip: rest, idleVariations: const []);
    final stats = AurudoPlayerStats();
    c.play(const AurudoClip('gesto', set: 'nao_existe'));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: AurudoClipPlayer(controller: c, stats: stats),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    // tentou o gesto pedido primeiro e só depois o repouso (antes: só o repouso, ~5 s de atraso)
    expect(stats.failures, 2);
    expect(stats.lastError, contains('repouso'));
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });

  testWidgets(
    'troca rápida de clipes decodifica sem erro e volta ao repouso',
    skip: !generated,
    (tester) async {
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
    },
  );
}
