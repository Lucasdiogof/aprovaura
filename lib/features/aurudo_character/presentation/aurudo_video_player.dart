import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_shaders/flutter_shaders.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';

/// Composição do H.264 empilhado: a metade de baixo (máscara em cinza) vira o alfa da de cima.
abstract final class AurudoStackedAlpha {
  /// Vermelho da máscara → alfa, com um piso de 2% contra o ruído do codec nas bordas.
  static const maskToAlpha = ColorFilter.matrix([
    0, 0, 0, 0, 0, //
    0, 0, 0, 0, 0, //
    0, 0, 0, 0, 0, //
    1.0417, 0, 0, 0, -5.31, //
  ]);

  /// O vídeo do plugin só vira imagem de GPU fora da web (na web o `video_player` é um
  /// elemento HTML e não pode ser capturado).
  static bool get supported => !kIsWeb;

  /// Desenha o quadro empilhado [frame] em [canvas] ocupando [size] (cor × máscara).
  static void paint(ui.Image frame, Size size, Canvas canvas) {
    final w = frame.width.toDouble(), h = frame.height / 2;
    final dst = Offset.zero & size;
    canvas.saveLayer(dst, Paint());
    canvas.drawImageRect(
      frame,
      Rect.fromLTWH(0, 0, w, h),
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
    // a máscara entra numa camada própria com dstIn: o Impeller ignora o blend no drawImageRect
    // quando há colorFilter no mesmo Paint
    canvas.saveLayer(
      dst,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..colorFilter = maskToAlpha,
    );
    canvas.drawImageRect(
      frame,
      Rect.fromLTWH(0, h, w, h),
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
    canvas.restore();
  }
}

/// Player do Aurudo em H.264 com alfa empilhado, sobre o `video_player` (ExoPlayer no Android,
/// AVPlayer no iOS). O vídeo é decodificado em hardware para uma textura do Flutter; o
/// `AnimatedSampler` (flutter_shaders) captura a camada da textura numa imagem de GPU a cada
/// quadro (`toImageSync`) e o [AurudoStackedAlpha.paint] compõe cor × máscara no canvas.
/// Nenhum quadro passa pela CPU. (O `ImageFilter.shader` sobre o `VideoPlayer` foi testado e
/// descartado: no Impeller GLES do emulador as coordenadas do filtro não batem com as do filho.)
/// Textura ainda vazia é preta, e preto na máscara é alfa zero: o pior caso é transparente.
///
/// Usa o mesmo [AurudoClipController] do player WebP. Cada pedido ganha um token; um pedido novo
/// cancela na hora o decoder que ainda carregava (nunca há dois carregando). Até [maxReady]
/// clipes ficam carregados e parados no quadro zero (preload): o repouso, o [AurudoClipController.hint]
/// da tela e o próximo da fila; o resto é descartado. Fora da tela ([TickerMode] desligado) o
/// clipe pausa e os carregados são liberados. Falha volta ao repouso; falha do repouso chama
/// [onFailure] (quem usa troca de formato ou mostra a imagem estática), sem repetir pedidos.
class AurudoVideoPlayer extends StatefulWidget {
  const AurudoVideoPlayer({
    required this.controller,
    this.size = 200,
    this.resolution = 360,
    this.stats,
    this.onFailure,
    this.loadTimeout = const Duration(seconds: 3),
    this.maxReady = 2,
    this.placeholder,
    super.key,
  });

  final AurudoClipController controller;
  final double size;
  final int resolution;
  final AurudoPlayerStats? stats;
  final ValueChanged<Object>? onFailure;
  final Duration loadTimeout;

  /// Decoders parados à espera (preload). Zero desliga o preload.
  final int maxReady;

  /// O que mostrar até o primeiro clipe ter quadro (a imagem estática, na mesma pose).
  final Widget? placeholder;

  /// Registra pedidos, quadros e falhas no log (laboratório).
  static bool trace = false;

  @override
  State<AurudoVideoPlayer> createState() => _AurudoVideoPlayerState();
}

class _Cancelled implements Exception {
  const _Cancelled();
  @override
  String toString() => 'cancelado';
}

/// Um decoder: carrega sozinho ao nascer, com limite de tempo, e pode ser cancelado no meio.
class _Slot {
  _Slot(this.video, this.clip, Duration timeout, this.stats) {
    AurudoLiveResources.videoControllers++;
    _ready.future.ignore();
    _timer = Timer(timeout, () => _fail(TimeoutException('carga', timeout)));
    () async {
      await video.initialize();
      await video.setLooping(clip.loop);
    }().then((_) {
      _timer?.cancel();
      if (!_ready.isCompleted) _ready.complete();
    }, onError: _fail);
  }

  final VideoPlayerController video;
  final AurudoClip clip;
  final AurudoPlayerStats? stats;
  final _ready = Completer<void>();
  Timer? _timer;
  Map<double, VoidCallback> cues = const {};
  final Set<double> fired = {};
  bool ended = false;
  VoidCallback? listener;
  bool disposed = false;

  Future<void> get ready => _ready.future;

  void _fail(Object e) {
    _timer?.cancel();
    if (!_ready.isCompleted) _ready.completeError(e);
  }

  void detach() {
    final l = listener;
    if (l != null) video.removeListener(l);
    listener = null;
  }

  Future<void> dispose() {
    if (disposed) return Future.value();
    disposed = true;
    _fail(const _Cancelled());
    AurudoLiveResources.videoControllers--;
    stats?.disposed += 1;
    detach();
    return video.dispose();
  }
}

class _AurudoVideoPlayerState extends State<AurudoVideoPlayer>
    with WidgetsBindingObserver {
  _Slot? _front, _back, _loading;
  final List<_Slot> _ready = [];
  int _token = 0;
  bool _reduceMotion = false, _started = false, _active = true;
  Duration _fade = Duration.zero;
  Timer? _fadeTimer;

  /// Fora do primeiro plano o vídeo sai da tela e os decoders são liberados depois de um quadro
  /// sem ele. Risco conhecido: no Impeller GLES do emulador, ir para o segundo plano no meio do
  /// gesto derruba o raster em ~1 de 4 tentativas (o `toImageSync` do AnimatedSampler sobre a
  /// textura de vídeo; sem o sampler, 0 em 8). Isto reduz a janela, mas não elimina.
  bool _backgrounded = false;
  Timer? _resumeTimer;

  AurudoClipController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.addListener(_onCommand);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce && !_reduceMotion && _started) _stopForReducedMotion();
    _reduceMotion = reduce;
    final active = TickerMode.valuesOf(context).enabled;
    if (active != _active) {
      _active = active;
      _log(active ? 'visível' : 'fora da tela');
      if (!active) _releaseReady();
      _applyPlayState();
      if (active) _prepareNext();
    }
    if (!_started) {
      _started = true;
      // comando dado antes de o player existir entra direto, sem passar pelo repouso
      unawaited(_start(_c.take() ?? AurudoRequest(_c.restClip, const {})));
    }
  }

  /// Movimento reduzido ligado no meio: a reação para na hora e o repouso fica parado.
  void _stopForReducedMotion() {
    while (_c.take() != null) {}
    final f = _front;
    if (f != null && f.clip == _c.restClip && _loading == null) {
      unawaited(f.video.pause());
    } else {
      // o _start lê _reduceMotion já ligado: carrega o repouso e para no quadro 0
      scheduleMicrotask(() {
        if (mounted) unawaited(_start(AurudoRequest(_c.restClip, const {})));
      });
    }
    _releaseReady();
  }

  @override
  void didUpdateWidget(AurudoVideoPlayer old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onCommand);
      widget.controller.addListener(_onCommand);
    }
    // carregados na resolução antiga não servem mais
    if (old.resolution != widget.resolution) _releaseReady();
  }

  void _log(String m) {
    if (AurudoVideoPlayer.trace) debugPrint('AURUDO_VIDEO $m');
  }

  /// Velocidade e pausa valem para o clipe da frente, inclusive os que ainda vão começar.
  void _applyPlayState() {
    final f = _front;
    if (f == null || f.ended || f.disposed || _reduceMotion) return;
    final v = f.video;
    final hold =
        _c.paused || !_active || (_c.holdRest && f.clip == _c.restClip);
    if (hold) {
      if (v.value.isPlaying) unawaited(v.pause());
    } else {
      unawaited(v.setPlaybackSpeed(_c.speed.clamp(0.25, 2)));
      if (!v.value.isPlaying) unawaited(v.play());
    }
  }

  void _onCommand() {
    _applyPlayState();
    final next = _c.take();
    if (next == null) {
      _prepareNext();
      return;
    }
    if (_reduceMotion) {
      for (final cue in next.cues.values) {
        cue();
      }
      while (_c.take() != null) {}
      return;
    }
    unawaited(_start(next));
  }

  _Slot _open(AurudoClip clip) => _Slot(
    VideoPlayerController.asset(
      clip.videoAsset(widget.resolution),
      // sem áudio e sem roubar o foco de áudio de quem está ouvindo música
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    ),
    clip,
    widget.loadTimeout,
    widget.stats,
  );

  _Slot? _takeReady(AurudoClip clip) {
    final i = _ready.indexWhere((s) => s.clip == clip);
    return i < 0 ? null : _ready.removeAt(i);
  }

  Future<void> _start(AurudoRequest req) async {
    final token = ++_token;
    final stats = widget.stats;
    stats?.requests += 1;
    final front = _front;
    // o repouso pedido com o repouso já na tela: nada a trocar
    if (front != null &&
        _loading == null &&
        !front.ended &&
        req.clip.loop &&
        req.clip == front.clip) {
      front.cues = req.cues;
      return;
    }
    var slot = _takeReady(req.clip);
    final warm = slot != null;
    final pending = _loading;
    _loading = null;
    if (slot == null && pending?.clip == req.clip) {
      slot = pending;
    } else if (pending != null) {
      // um decoder carregando por vez: o pedido antigo morre aqui, não 3 s depois
      stats?.cancelled += 1;
      unawaited(pending.dispose());
    }
    slot ??= _open(req.clip);
    if (warm) stats?.preloadHits += 1;
    _loading = slot;
    slot
      ..cues = req.cues
      ..fired.clear()
      ..ended = false;
    _log('pedido ${req.clip.name} #$token${warm ? ' (carregado)' : ''}');
    final asked = Stopwatch()..start();
    final v = slot.video;
    try {
      await slot.ready;
      if (_stale(token)) return;
      if (_reduceMotion) {
        await v.seekTo(Duration.zero);
      } else {
        await v.setPlaybackSpeed(_c.speed.clamp(0.25, 2));
        await v.play();
        await _firstFrame(v, token);
      }
      if (_stale(token)) return;
      if (_c.paused || !_active || (_c.holdRest && req.clip == _c.restClip)) {
        await v.pause();
      }
      if (_stale(token)) return;
    } catch (e) {
      if (_stale(token) || e is _Cancelled) return;
      _log('falha ${req.clip.name} #$token: $e');
      if (identical(_loading, slot)) _loading = null;
      unawaited(slot.dispose());
      stats
        ?..lastError = 'clipe ${req.clip.name} (vídeo): $e'
        ..failures += 1;
      _fallBack(req.clip, e);
      return;
    }
    _loading = null;
    final ms = asked.elapsedMicroseconds / 1000;
    _log('na tela ${req.clip.name} #$token ${ms.round()} ms');
    stats
      ?..clip = req.clip.name
      ..firstFrameMs.add(ms);
    (warm ? stats?.warmFirstFrameMs : stats?.coldFirstFrameMs)?.add(ms);
    slot.listener = () => _onValue(slot!, token);
    v.addListener(slot.listener!);
    final old = _front;
    old?.detach();
    // interromper um clipe no meio mostra uma pose qualquer: corte, nunca dois corpos
    final interrupted = old != null && !old.clip.loop && !old.ended;
    final fade = interrupted ? Duration.zero : _c.fadeFor(old?.clip, req.clip);
    _fadeTimer?.cancel();
    final back = _back;
    _back = null;
    if (back != null) _retire(back);
    setState(() {
      _front = slot;
      _fade = fade;
      _back = fade == Duration.zero ? null : old;
    });
    if (old != null && fade == Duration.zero) _retire(old);
    if (fade > Duration.zero) {
      // o anterior fica embaixo só durante o crossfade
      _fadeTimer = Timer(fade + const Duration(milliseconds: 50), () {
        final b = _back;
        if (b == null || !mounted) return;
        setState(() => _back = null);
        _retire(b);
      });
    }
    _c.markShown(req.clip);
    _prepareNext();
  }

  /// Falha de um clipe volta ao repouso; falha do repouso desce um degrau (uma vez só).
  void _fallBack(AurudoClip clip, Object e) {
    if (clip != _c.restClip) {
      unawaited(_start(AurudoRequest(_c.restClip, const {})));
    } else {
      widget.onFailure?.call(e);
    }
  }

  bool _stale(int token) => !mounted || token != _token;

  /// O `initialize` termina antes de haver imagem na textura e o `video_player` só atualiza a
  /// posição a cada 100 ms; aqui a posição é lida direto do player até andar (um quadro saiu).
  Future<void> _firstFrame(VideoPlayerController v, int token) async {
    final sw = Stopwatch()..start();
    while (!_stale(token)) {
      if (v.value.hasError) {
        throw StateError(v.value.errorDescription ?? 'erro');
      }
      final p = await v.position;
      if (p != null && p > Duration.zero) return;
      if (sw.elapsed > widget.loadTimeout) {
        throw TimeoutException('primeiro quadro', widget.loadTimeout);
      }
      await Future<void>.delayed(const Duration(milliseconds: 8));
    }
  }

  /// Clipes que vale manter carregados agora, em ordem de prioridade.
  List<AurudoClip> _wanted() {
    if (widget.maxReady <= 0 || !_active || _reduceMotion) return const [];
    final shown = _front?.clip;
    final out = <AurudoClip>[];
    for (final c in [_c.upcoming, _c.hint, _c.restClip]) {
      if (c != null && c != shown && !out.contains(c)) out.add(c);
    }
    return out.take(widget.maxReady).toList();
  }

  void _prepareNext() {
    if (!mounted) return;
    final want = _wanted();
    for (final s in [..._ready]) {
      if (!want.contains(s.clip)) {
        _ready.remove(s);
        unawaited(s.dispose());
      }
    }
    for (final clip in want) {
      // o que está no fundo do crossfade volta a ficar carregado em seguida (_retire)
      if (_ready.any((s) => s.clip == clip) ||
          _loading?.clip == clip ||
          _back?.clip == clip) {
        continue;
      }
      final s = _open(clip);
      _ready.add(s);
      _log('preload ${clip.name}');
      unawaited(
        s.ready.then(
          (_) => s.video.seekTo(Duration.zero),
          onError: (Object e) {
            if (e is _Cancelled) return;
            _log('preload falhou ${clip.name}: $e');
            _ready.remove(s);
            unawaited(s.dispose());
          },
        ),
      );
    }
  }

  /// Um clipe que saiu da frente volta a ficar carregado se ainda for útil, senão é descartado.
  void _retire(_Slot s) {
    s.detach();
    if (s.disposed) return;
    if (_wanted().contains(s.clip) && !_ready.any((r) => r.clip == s.clip)) {
      unawaited(s.video.pause().then((_) => s.video.seekTo(Duration.zero)));
      s.ended = false;
      _ready.add(s);
      _prepareNext();
    } else {
      unawaited(s.dispose());
    }
  }

  void _releaseReady() {
    for (final s in _ready) {
      unawaited(s.dispose());
    }
    _ready.clear();
  }

  void _onValue(_Slot slot, int token) {
    if (token != _token || slot.ended || !identical(slot, _front)) return;
    final v = slot.video.value;
    if (v.hasError) {
      _log('erro ${slot.clip.name}: ${v.errorDescription}');
      slot.ended = true;
      widget.stats
        ?..lastError = 'clipe ${slot.clip.name} (vídeo): ${v.errorDescription}'
        ..failures += 1;
      _fallBack(slot.clip, StateError(v.errorDescription ?? 'erro'));
      return;
    }
    final t = v.position.inMicroseconds / 1e6;
    for (final cue in slot.cues.entries) {
      if (t >= cue.key && slot.fired.add(cue.key)) cue.value();
    }
    if (slot.clip.loop) return;
    if (v.isCompleted ||
        (v.duration > Duration.zero && v.position >= v.duration)) {
      slot.ended = true;
      _log(
        'fim ${slot.clip.name} em ${v.position.inMilliseconds}/${v.duration.inMilliseconds} ms',
      );
      // cues que o timer de 100 ms do plugin não chegou a ver disparam no fim
      for (final cue in slot.cues.entries) {
        if (slot.fired.add(cue.key)) cue.value();
      }
      unawaited(_start(_c.afterEnd(AurudoRequest(slot.clip, slot.cues))));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumeTimer?.cancel();
    if (state == AppLifecycleState.resumed) {
      if (!_backgrounded) return;
      // a superfície volta antes do vídeo: alguns quadros só com a imagem parada
      _resumeTimer = Timer(const Duration(milliseconds: 400), () {
        if (!mounted || !_backgrounded) return;
        _releaseAll();
        setState(() => _backgrounded = false);
        unawaited(_start(AurudoRequest(_c.restClip, const {})));
      });
    } else if (!_backgrounded) {
      // tira o vídeo da tela e só libera os decoders depois de um quadro sem ele: soltar a
      // superfície com a textura ainda na última árvore derruba o raster (Impeller GLES)
      _backgrounded = true;
      while (_c.take() != null) {}
      final token = ++_token;
      setState(() {});
      unawaited(
        WidgetsBinding.instance.endOfFrame
            .then(
              (_) => Future<void>.delayed(const Duration(milliseconds: 120)),
            )
            .then((_) {
              if (mounted && _backgrounded && token == _token) _releaseAll();
            }),
      );
    }
  }

  void _releaseAll() {
    _token++;
    _fadeTimer?.cancel();
    for (final s in {_front, _back, _loading, ..._ready}) {
      unawaited(s?.dispose());
    }
    _front = _back = _loading = null;
    _ready.clear();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resumeTimer?.cancel();
    _c.removeListener(_onCommand);
    _releaseAll();
    super.dispose();
  }

  Widget _layer(_Slot slot) {
    final size = widget.size, rest = slot.clip.rest;
    // mesmo enquadramento do player WebP: a pose de repouso cabe na caixa, apoiada embaixo
    final fit = applyBoxFit(
      BoxFit.contain,
      Size(rest.width, rest.height),
      Size.square(size),
    ).destination;
    final d = fit.width / rest.width;
    final left = (size - fit.width) / 2 - rest.left * d;
    final top = size - fit.height - rest.top * d;
    return Positioned(
      left: left,
      top: top,
      width: d,
      height: d,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: d * 2,
          child: SizedBox(
            width: d,
            height: d * 2,
            child: AnimatedSampler(
              (image, size, canvas) => AurudoStackedAlpha.paint(
                image,
                Size(size.width, size.height / 2),
                canvas,
              ),
              child: VideoPlayer(slot.video),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final front = _backgrounded ? null : _front;
    final back = _backgrounded ? null : _back;
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (front == null && widget.placeholder != null)
            Positioned.fill(child: widget.placeholder!),
          if (back != null) _layer(back),
          if (front != null)
            TweenAnimationBuilder<double>(
              key: ObjectKey(front),
              tween: Tween(begin: back == null ? 1 : 0, end: 1),
              duration: _fade,
              builder: (context, o, child) => Opacity(opacity: o, child: child),
              child: Stack(clipBehavior: Clip.none, children: [_layer(front)]),
            ),
        ],
      ),
    );
  }
}
