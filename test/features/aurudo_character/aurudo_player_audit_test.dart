import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_catalog.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';

/// Auditoria da fase 8 do player WebP e do controller: falha volta ao repouso, cache com
/// limite e sem futuros falhos, promessas antigas não mudam o estado, descarte em trocas
/// concorrentes, movimento reduzido e saída do farm.
void main() {
  final fixture = File('test/fixtures/aurudo/clip.webp').readAsBytesSync();
  ByteData bytes() => ByteData.sublistView(Uint8List.fromList(fixture));

  const rest = AurudoClip('rest', loop: true, set: 't');
  const a = AurudoClip('a', set: 't');
  const b = AurudoClip('b', set: 't');
  // em loop fica na tela até outro pedido (o b normal volta ao repouso ao terminar)
  const bLoop = AurudoClip('b', loop: true, set: 't');

  AurudoClipController controller() =>
      AurudoClipController(restClip: rest, idleVariations: const []);

  Widget host(Widget child, {bool reduced = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Directionality(textDirection: TextDirection.ltr, child: child),
  );

  Future<void> settle(WidgetTester tester, [int ms = 60]) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: ms ~/ 4)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  group('AurudoBytesCache', () {
    test('carga que falhou sai do cache e a próxima tenta de novo', () async {
      var calls = 0;
      final cache = AurudoBytesCache(
        load: (_) async {
          calls++;
          if (calls == 1) throw StateError('rede');
          return bytes();
        },
      );
      await expectLater(cache.get('x'), throwsStateError);
      expect(cache.length, 0);
      expect(await cache.get('x'), isNotEmpty);
      expect(calls, 2);
      expect(cache.length, 1);
    });

    test(
      'limite de bytes com LRU: o menos usado sai, o recém-pedido fica',
      () async {
        final cache = AurudoBytesCache(
          maxBytes: 100,
          load: (_) async => ByteData(40),
        );
        await cache.get('a');
        await cache.get('b');
        await cache.get('a'); // a fica mais recente que b
        await cache.get('c'); // 120 > 100: b sai
        expect(cache.totalBytes, 80);
        var reloaded = 0;
        final probe = AurudoBytesCache(
          maxBytes: 100,
          load: (_) async {
            reloaded++;
            return ByteData(40);
          },
        );
        await probe.get('a');
        await probe.get('a');
        expect(reloaded, 1);
      },
    );
  });

  group('AurudoClipController', () {
    test('farm sai pelo farm-out antes de qualquer outro clipe', () {
      final c = AurudoClipController(
        restClip: AurudoCatalog.idle,
        idleVariations: const [],
      );
      c.markShown(AurudoCatalog.farmLoop);
      AurudoCatalog.play(c, AurudoMove.correct);
      expect(c.take()?.clip, AurudoCatalog.farmOut);
      expect(c.take()?.clip, AurudoCatalog.correct);
      expect(c.take(), isNull);
    });

    test('dentro da família do farm não há saída intermediária', () {
      final c = AurudoClipController(
        restClip: AurudoCatalog.idle,
        idleVariations: const [],
      );
      c.markShown(AurudoCatalog.farmIn);
      c.play(AurudoCatalog.farmLoop);
      expect(c.take()?.clip, AurudoCatalog.farmLoop);
      c.markShown(AurudoCatalog.farmLoop);
      AurudoCatalog.play(c, AurudoMove.rest);
      expect(c.take()?.clip, AurudoCatalog.farmOut);
      expect(c.take()?.clip, AurudoCatalog.idle);
    });

    test('fim de clipe: fila, senão repouso', () {
      final c = controller()..play(a, then: const [b]);
      final first = c.take()!;
      expect(first.clip, a);
      expect(c.afterEnd(first).clip, b);
      expect(c.afterEnd(AurudoRequest(b, const {})).clip, rest);
    });
  });

  group('AurudoClipPlayer', () {
    testWidgets('clipe que falha volta ao repouso, sem exceção', (
      tester,
    ) async {
      final c = controller();
      final stats = AurudoPlayerStats();
      final cache = AurudoBytesCache(
        load: (k) async =>
            k.contains('/a.') ? throw StateError('ruim') : bytes(),
      );
      await tester.pumpWidget(
        host(AurudoClipPlayer(controller: c, stats: stats, cache: cache)),
      );
      await settle(tester);
      c.play(a);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(stats.failures, 1);
      expect(c.current, rest);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });

    testWidgets('falha do repouso mostra o fallback e avisa', (tester) async {
      final c = controller();
      Object? failure;
      final cache = AurudoBytesCache(
        load: (_) async => throw StateError('sem asset'),
      );
      await tester.pumpWidget(
        host(
          AurudoClipPlayer(
            controller: c,
            cache: cache,
            fallback: const Text('estático'),
            onFailure: (e) => failure = e,
          ),
        ),
      );
      await settle(tester);
      expect(failure, isNotNull);
      expect(find.text('estático'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });

    testWidgets('carga lenta de um pedido antigo não sobrescreve o mais novo', (
      tester,
    ) async {
      final c = controller();
      final slow = Completer<ByteData>();
      final cache = AurudoBytesCache(
        load: (k) => k.contains('/a.') ? slow.future : Future.value(bytes()),
      );
      await tester.pumpWidget(
        host(AurudoClipPlayer(controller: c, cache: cache)),
      );
      await settle(tester);
      c.play(a);
      await tester.pump();
      c.play(bLoop);
      await settle(tester);
      expect(c.current, bLoop);
      slow.complete(bytes());
      await settle(tester);
      expect(c.current, bLoop);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });

    testWidgets('descartar durante uma carga pendente libera tudo', (
      tester,
    ) async {
      final base = AurudoLiveResources.webpSources;
      final c = controller();
      final slow = Completer<ByteData>();
      final cache = AurudoBytesCache(
        load: (k) => k.contains('/a.') ? slow.future : Future.value(bytes()),
      );
      await tester.pumpWidget(
        host(AurudoClipPlayer(controller: c, cache: cache)),
      );
      await settle(tester);
      c.play(a);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      slow.complete(bytes());
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(AurudoLiveResources.webpSources, base);
      c.dispose();
    });

    testWidgets('movimento reduzido: sem ticker e os cues disparam na hora', (
      tester,
    ) async {
      final c = controller();
      var cued = false;
      final cache = AurudoBytesCache(load: (_) async => bytes());
      await tester.pumpWidget(
        host(AurudoClipPlayer(controller: c, cache: cache), reduced: true),
      );
      await settle(tester);
      c.play(a, cues: {0.5: () => cued = true});
      await tester.pump();
      expect(cued, isTrue);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    });
  });
}
