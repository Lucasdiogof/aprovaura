import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo2_scenes.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_catalog.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_character.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction_type.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_celebrating_animation.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_mascot_view.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_video_player.dart';

/// Plataforma de vídeo falsa: cada player nasce com um nome de clipe, inicializa sozinho (ou
/// trava/falha, se o teste pedir) e anda 16 ms de posição a cada leitura enquanto toca.
class _FakeVideo extends VideoPlayerPlatform {
  int _next = 0;
  final created = <int, String>{};
  final disposed = <int>{};
  final playing = <int, bool>{};
  final speed = <int, double>{};
  final position = <int, Duration>{};
  final events = <int, StreamController<VideoEvent>>{};
  final failing = <String>{};
  final hanging = <String>{};

  int get alive => created.length - disposed.length;
  int createdOf(String clip) => created.values.where((c) => c == clip).length;
  int idOf(String clip) =>
      created.entries.lastWhere((e) => e.value == clip).key;

  static String clipOf(VideoCreationOptions o) =>
      o.dataSource.asset!.split('/').last.replaceAll('.mp4', '');

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = _next++;
    final clip = clipOf(options);
    created[id] = clip;
    position[id] = Duration.zero;
    // onCancel próprio: sem ele o cancel() devolve um future da zona raiz, que o fake async do
    // testWidgets não processa (o descarte só aconteceria no fim do teste)
    // ignore: close_sinks, fechado no dispose(playerId)
    final ev = events[id] = StreamController<VideoEvent>(onCancel: () async {});
    if (failing.contains(clip)) {
      scheduleMicrotask(
        () => ev.addError(PlatformException(code: 'x', message: 'falhou')),
      );
    } else if (!hanging.contains(clip)) {
      scheduleMicrotask(
        () => ev.add(
          VideoEvent(
            eventType: VideoEventType.initialized,
            duration: const Duration(seconds: 1),
            size: const Size(360, 720),
          ),
        ),
      );
    }
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => events[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async {
    disposed.add(playerId);
    await events[playerId]?.close();
  }

  @override
  Future<void> play(int playerId) async => playing[playerId] = true;

  @override
  Future<void> pause(int playerId) async => playing[playerId] = false;

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(
    int playerId,
    bool preventsDisplaySleep,
  ) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double s) async =>
      speed[playerId] = s;

  @override
  Future<void> seekTo(int playerId, Duration p) async => position[playerId] = p;

  @override
  Future<Duration> getPosition(int playerId) async {
    if (playing[playerId] ?? false) {
      position[playerId] =
          position[playerId]! + const Duration(milliseconds: 16);
    }
    return position[playerId]!;
  }

  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox();

  void complete(String clip) =>
      events[idOf(clip)]!.add(VideoEvent(eventType: VideoEventType.completed));

  void breakDown(String clip) => events[idOf(clip)]!.addError(
    PlatformException(code: 'x', message: 'decoder caiu'),
  );
}

void main() {
  late _FakeVideo fake;

  setUp(() {
    fake = _FakeVideo();
    VideoPlayerPlatform.instance = fake;
    AurudoLiveResources.videoControllers = 0;
  });

  Widget host(
    AurudoClipController c, {
    AurudoPlayerStats? stats,
    ValueChanged<Object>? onFailure,
    bool ticker = true,
    int maxReady = 2,
  }) => Directionality(
    textDirection: TextDirection.ltr,
    child: TickerMode(
      enabled: ticker,
      child: AurudoVideoPlayer(
        controller: c,
        stats: stats,
        onFailure: onFailure,
        maxReady: maxReady,
      ),
    ),
  );

  Future<void> settle(WidgetTester tester, [int frames = 20]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> unmount(WidgetTester tester, AurudoClipController c) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester, 220); // vence o limite de carga de quem ficou travado
    c.dispose();
  }

  testWidgets('pausa e retoma o clipe da frente', (tester) async {
    final c = AurudoCatalog.newController();
    await tester.pumpWidget(host(c, maxReady: 0));
    await settle(tester);
    final idle = fake.idOf('idle');
    expect(fake.playing[idle], isTrue);
    c.setPaused(true);
    await settle(tester, 2);
    expect(fake.playing[idle], isFalse);
    c.setPaused(false);
    await settle(tester, 2);
    expect(fake.playing[idle], isTrue, reason: 'a fase 8 só pausava');
    await unmount(tester, c);
  });

  testWidgets('velocidade e pausa dadas antes da carga valem no clipe novo', (
    tester,
  ) async {
    final c = AurudoCatalog.newController()
      ..speed = 0.5
      ..paused = true;
    await tester.pumpWidget(host(c, maxReady: 0));
    await settle(tester);
    final idle = fake.idOf('idle');
    expect(fake.speed[idle], 0.5);
    expect(fake.playing[idle], isFalse);
    await unmount(tester, c);
  });

  testWidgets('comando dado antes do player existir entra sem passar pelo '
      'repouso', (tester) async {
    final c = AurudoCatalog.newController()..play(AurudoCatalog.correct);
    await tester.pumpWidget(host(c, maxReady: 0));
    await settle(tester);
    expect(fake.created.values.first, 'correct');
    await unmount(tester, c);
  });

  testWidgets('falha do repouso avisa uma vez e não repete pedidos', (
    tester,
  ) async {
    fake.failing.add('idle');
    final c = AurudoCatalog.newController();
    var failures = 0;
    await tester.pumpWidget(host(c, onFailure: (_) => failures++));
    await settle(tester, 40);
    expect(failures, 1);
    expect(fake.createdOf('idle'), lessThanOrEqualTo(2)); // pedido + preload
    expect(fake.alive, 0);
    await unmount(tester, c);
  });

  testWidgets('erro do decoder no meio do repouso desce um degrau, sem laço', (
    tester,
  ) async {
    final c = AurudoCatalog.newController();
    var failures = 0;
    await tester.pumpWidget(host(c, onFailure: (_) => failures++));
    await settle(tester);
    fake.breakDown('idle');
    await settle(tester, 30);
    expect(failures, 1);
    expect(fake.createdOf('idle'), 1);
    await unmount(tester, c);
  });

  testWidgets('falha de uma reação volta ao repouso sem avisar falha', (
    tester,
  ) async {
    fake.failing.add('correct');
    final c = AurudoCatalog.newController();
    var failures = 0;
    final stats = AurudoPlayerStats();
    await tester.pumpWidget(
      host(c, stats: stats, onFailure: (_) => failures++, maxReady: 0),
    );
    await settle(tester);
    AurudoCatalog.play(c, AurudoMove.correct);
    await settle(tester, 30);
    expect(failures, 0);
    expect(stats.failures, 1);
    expect(c.current, AurudoCatalog.idle);
    await unmount(tester, c);
  });

  testWidgets('troca rápida cancela a carga anterior na hora', (tester) async {
    fake.hanging.addAll(['correct', 'comfort', 'celebrate', 'greet']);
    final c = AurudoCatalog.newController();
    final stats = AurudoPlayerStats();
    await tester.pumpWidget(host(c, stats: stats, maxReady: 0));
    await settle(tester);
    for (final m in [
      AurudoMove.correct,
      AurudoMove.comfort,
      AurudoMove.celebrate,
      AurudoMove.greet,
    ]) {
      AurudoCatalog.play(c, m, interrupt: true);
      await settle(tester, 2);
    }
    // repouso na frente + só o último carregando
    expect(fake.alive, 2);
    expect(stats.cancelled, 3);
    expect(AurudoLiveResources.videoControllers, 2);
    await unmount(tester, c);
  });

  testWidgets('descartar durante a carga não deixa decoder nem timer', (
    tester,
  ) async {
    fake.hanging.add('idle');
    final c = AurudoCatalog.newController();
    await tester.pumpWidget(host(c));
    await settle(tester, 3);
    expect(fake.alive, 1);
    await tester.pumpWidget(const SizedBox());
    await settle(tester, 3);
    expect(fake.alive, 0);
    expect(AurudoLiveResources.videoControllers, 0);
    c.dispose();
  });

  testWidgets('preload: o clipe avisado sai do decoder já carregado', (
    tester,
  ) async {
    final c = AurudoCatalog.newController();
    final stats = AurudoPlayerStats();
    await tester.pumpWidget(host(c, stats: stats));
    await settle(tester);
    AurudoCatalog.prepare(c, AurudoMove.correct);
    await settle(tester);
    expect(fake.createdOf('correct'), 1);
    AurudoCatalog.play(c, AurudoMove.correct);
    await settle(tester);
    expect(fake.createdOf('correct'), 1, reason: 'não abriu outro decoder');
    expect(stats.preloadHits, 1);
    expect(stats.warmFirstFrameMs, hasLength(1));
    // volta ao repouso pelo decoder guardado
    fake.complete('correct');
    await settle(tester);
    expect(c.current, AurudoCatalog.idle);
    expect(fake.createdOf('idle'), 1);
    await unmount(tester, c);
  });

  testWidgets('orçamento: nunca mais que frente + fundo + maxReady', (
    tester,
  ) async {
    final c = AurudoCatalog.newController();
    await tester.pumpWidget(host(c));
    await settle(tester);
    var peak = 0;
    for (final m in [
      AurudoMove.correct,
      AurudoMove.comfort,
      AurudoMove.celebrate,
      AurudoMove.greet,
      AurudoMove.farm,
    ]) {
      AurudoCatalog.prepare(c, m);
      await settle(tester, 3);
      AurudoCatalog.play(c, m, interrupt: true);
      for (var i = 0; i < 10; i++) {
        await settle(tester, 1);
        if (fake.alive > peak) peak = fake.alive;
      }
    }
    expect(peak, lessThanOrEqualTo(4));
    await unmount(tester, c);
  });

  testWidgets('fora da tela: pausa e libera os carregados', (tester) async {
    final c = AurudoCatalog.newController();
    await tester.pumpWidget(host(c));
    await settle(tester);
    AurudoCatalog.prepare(c, AurudoMove.correct);
    await settle(tester);
    expect(fake.alive, 2);
    await tester.pumpWidget(host(c, ticker: false));
    await settle(tester);
    expect(fake.alive, 1);
    expect(fake.playing[fake.idOf('idle')], isFalse);
    await tester.pumpWidget(host(c));
    await settle(tester);
    expect(fake.playing[fake.idOf('idle')], isTrue);
    expect(fake.alive, 2, reason: 'recarrega o avisado ao voltar');
    await unmount(tester, c);
  });

  testWidgets('repouso parado: reação toca e volta a parar no repouso', (
    tester,
  ) async {
    final c = AurudoCatalog.newController()..holdRest = true;
    await tester.pumpWidget(host(c));
    await settle(tester);
    expect(fake.playing[fake.idOf('idle')], isFalse);
    AurudoCatalog.play(c, AurudoMove.correct);
    await settle(tester);
    expect(fake.playing[fake.idOf('correct')], isTrue);
    fake.complete('correct');
    await settle(tester);
    expect(c.current, AurudoCatalog.idle);
    expect(fake.playing[fake.idOf('idle')], isFalse);
    await unmount(tester, c);
  });

  testWidgets('cues que o timer do plugin não viu disparam no fim do clipe', (
    tester,
  ) async {
    final c = AurudoCatalog.newController();
    await tester.pumpWidget(host(c, maxReady: 0));
    await settle(tester);
    var fired = 0;
    c.play(AurudoCatalog.greet, cues: {0.99: () => fired++});
    await settle(tester, 3);
    fake.complete('greet');
    await settle(tester);
    expect(fired, 1);
    await unmount(tester, c);
  });

  group('controller', () {
    test('ponto seguro: pedido no meio de uma reação espera o fim', () {
      final c = AurudoCatalog.newController();
      c.play(AurudoCatalog.celebrate);
      expect(c.take()!.clip, AurudoCatalog.celebrate);
      c.markShown(AurudoCatalog.celebrate);
      AurudoCatalog.play(c, AurudoMove.correct);
      expect(c.deferred, isTrue);
      expect(c.take(), isNull);
      expect(c.upcoming, AurudoCatalog.correct);
      AurudoCatalog.play(c, AurudoMove.comfort); // o mais novo substitui
      expect(
        c.afterEnd(const AurudoRequest(AurudoCatalog.celebrate, {})).clip,
        AurudoCatalog.comfort,
      );
      expect(c.deferred, isFalse);
    });

    test('interromper corta na hora; repouso em loop nunca adia', () {
      final c = AurudoCatalog.newController()..markShown(AurudoCatalog.greet);
      AurudoCatalog.play(c, AurudoMove.correct, interrupt: true);
      expect(c.take()!.clip, AurudoCatalog.correct);
      c.markShown(AurudoCatalog.idle);
      AurudoCatalog.play(c, AurudoMove.celebrate);
      expect(c.take()!.clip, AurudoCatalog.celebrate);
    });

    test('farm em loop sai pelo farm_out mesmo esperando ponto seguro', () {
      final c = AurudoCatalog.newController()
        ..markShown(AurudoCatalog.farmLoop);
      AurudoCatalog.play(c, AurudoMove.correct);
      expect(c.take()!.clip, AurudoCatalog.farmOut);
      expect(c.take()!.clip, AurudoCatalog.correct);
    });
  });

  group('política de transição', () {
    Duration t(AurudoClip a, AurudoClip b) =>
        AurudoCatalog.newController().fadeFor(a, b);
    test(
      'entradas e farm cortam; mesma família funde; E1↔E2 é corte suave',
      () {
        expect(
          t(AurudoCatalog.idle, AurudoCatalog.entranceSide),
          Duration.zero,
        );
        expect(t(AurudoCatalog.idle, AurudoCatalog.farmIn), Duration.zero);
        expect(t(AurudoCatalog.farmOut, AurudoCatalog.idle), Duration.zero);
        expect(t(AurudoCatalog.farmIn, AurudoCatalog.farmLoop), Duration.zero);
        expect(
          t(AurudoCatalog.idle, AurudoCatalog.correct),
          const Duration(milliseconds: 100),
        );
        expect(
          t(AurudoCatalog.greet, AurudoCatalog.celebrate),
          const Duration(milliseconds: 100),
        );
        expect(
          t(AurudoCatalog.idle, AurudoCatalog.greet),
          const Duration(milliseconds: 40),
        );
        expect(
          t(AurudoCatalog.comfort, AurudoCatalog.idle),
          const Duration(milliseconds: 40),
        );
      },
    );
  });

  group('Aurudo2Reaction (palco de resultado e conquistas)', () {
    setUp(() {
      AurudoFormats.reset();
      Aurudo2Reaction.backendOverride = AurudoBackend.stackedVideo;
    });
    tearDown(() => Aurudo2Reaction.backendOverride = null);

    Widget stage({
      AurudoReactionType type = AurudoReactionType.great,
      bool instant = false,
      bool reduce = false,
    }) => MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Center(
          child: Aurudo2Reaction(type: type, instant: instant),
        ),
      ),
    );

    bool playing(String clip) =>
        fake.created.values.contains(clip) &&
        (fake.playing[fake.idOf(clip)] ?? false) &&
        !fake.disposed.contains(fake.idOf(clip));

    Future<void> boot(WidgetTester tester, Widget w) async {
      // o AssetManifest é lido de verdade: espera a escada de formatos escolher o vídeo
      await tester.runAsync(() => AurudoFormats.available());
      await tester.pumpWidget(w);
      // o `then` do futuro lido fora do relógio falso só roda numa volta real
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await settle(tester);
    }

    Future<void> leave(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await settle(tester, 220);
    }

    testWidgets('toca a reação uma vez e volta ao repouso; reconstruir não '
        'reencena', (tester) async {
      await boot(tester, stage());
      expect(fake.created.values.first, 'celebrate');
      expect(fake.alive, 2, reason: 'o gesto e o repouso já carregado');
      fake.complete('celebrate');
      await settle(tester);
      expect(playing('idle'), isTrue);
      expect(fake.createdOf('idle'), 1, reason: 'o repouso veio pré-carregado');
      expect(fake.alive, 1, reason: 'em repouso sobra um decoder só');
      await tester.pumpWidget(stage());
      await settle(tester);
      expect(fake.createdOf('celebrate'), 1);
      await leave(tester);
      expect(fake.alive, 0);
    });

    testWidgets('instant ligado no meio da reação, mesmo tipo: corta para o '
        'repouso', (tester) async {
      await boot(tester, stage());
      expect(playing('celebrate'), isTrue);
      await tester.pumpWidget(stage(instant: true));
      await settle(tester);
      expect(playing('celebrate'), isFalse);
      expect(fake.created.values, contains('idle'));
      await leave(tester);
      expect(fake.alive, 0);
    });

    testWidgets('já visto (instant) e depois instant desligado: não reencena', (
      tester,
    ) async {
      await boot(tester, stage(instant: true));
      await tester.pumpWidget(stage());
      await settle(tester);
      expect(fake.created.values, isNot(contains('celebrate')));
      await leave(tester);
    });

    testWidgets('movimento reduzido: nenhuma reação toca, repouso parado', (
      tester,
    ) async {
      await boot(tester, stage(reduce: true, instant: true));
      expect(fake.created.values, isNot(contains('celebrate')));
      expect(playing('idle'), isFalse);
      await leave(tester);
    });

    testWidgets('movimento reduzido ligado no meio da reação: para na hora', (
      tester,
    ) async {
      await boot(tester, stage());
      expect(playing('celebrate'), isTrue);
      await tester.pumpWidget(stage(reduce: true, instant: true));
      await settle(tester);
      expect(playing('celebrate'), isFalse);
      expect(playing('idle'), isFalse);
      await leave(tester);
      expect(fake.alive, 0);
    });

    testWidgets('palco real (AurudoMascotView): 100% comemora com o Aurudo 2.0 '
        'por padrão', (tester) async {
      await boot(
        tester,
        MaterialApp(
          theme: AppTheme.light,
          home: const Center(
            child: AurudoMascotView(type: AurudoReactionType.perfectFarmAura),
          ),
        ),
      );
      expect(find.byType(Aurudo2Reaction), findsOneWidget);
      expect(fake.created.values.first, 'celebrate');
      await leave(tester);
      expect(fake.alive, 0);
    });

    testWidgets('padrão do app: WebP, nenhum decoder de vídeo aberto', (
      tester,
    ) async {
      Aurudo2Reaction.backendOverride = null;
      await tester.runAsync(() => AurudoFormats.available());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Center(
            child: AurudoMascotView(type: AurudoReactionType.perfectFarmAura),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester
          .pump(); // formato escolhido; o teste não decodifica o WebP animado
      expect(find.byType(Aurudo2Reaction), findsOneWidget);
      expect(find.byType(AurudoClipPlayer), findsOneWidget);
      expect(find.byType(AurudoVideoPlayer), findsNothing);
      expect(fake.created, isEmpty);
      await leave(tester);
    });

    testWidgets(
      'Aurudo animado indisponível (só a imagem parada): o palco volta '
      'ao mascote anterior',
      (tester) async {
        Aurudo2Reaction.backendOverride = AurudoBackend.still;
        await boot(
          tester,
          MaterialApp(
            theme: AppTheme.light,
            home: const Center(
              child: AurudoMascotView(type: AurudoReactionType.great),
            ),
          ),
        );
        await settle(tester);
        expect(find.byType(Aurudo2Reaction), findsNothing);
        expect(find.byType(AurudoCelebratingAnimation), findsOneWidget);
        await leave(tester);
        expect(fake.alive, 0);
      },
    );

    testWidgets('segundo plano no meio do gesto libera os decoders; na volta '
        'só o repouso, sem reencenar', (tester) async {
      await boot(tester, stage());
      expect(fake.alive, 2);
      for (final st in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(st);
      }
      await settle(tester);
      expect(fake.alive, 0, reason: 'nenhuma textura registrada fora do app');
      for (final st in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(st);
      }
      await tester.pump();
      expect(fake.alive, 0, reason: 'o primeiro quadro na volta é sem vídeo');
      await tester.pump(const Duration(milliseconds: 450));
      await settle(tester);
      expect(playing('idle'), isTrue);
      expect(
        fake.created.values.where((c) => c == 'celebrate').length,
        1,
        reason: 'o gesto não volta a tocar',
      );
      await leave(tester);
      expect(fake.alive, 0);
    });

    testWidgets('sair da tela no meio da reação descarta todos os decoders', (
      tester,
    ) async {
      await boot(tester, stage());
      expect(playing('celebrate'), isTrue);
      await leave(tester);
      expect(fake.alive, 0);
      expect(AurudoLiveResources.videoControllers, 0);
    });
  });
}
