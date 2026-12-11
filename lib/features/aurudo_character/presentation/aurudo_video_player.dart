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
///
/// Usa o mesmo [AurudoClipController] do player WebP. Cada pedido ganha um token; inicialização,
/// primeiro quadro e fim de clipe de pedidos antigos são ignorados e o controller antigo é
/// descartado. Falha volta ao repouso; falha do repouso chama [onFailure] (quem usa troca de
/// formato ou mostra a imagem estática).
class AurudoVideoPlayer extends StatefulWidget {
  const AurudoVideoPlayer({
    required this.controller,
    this.size = 200,
    this.resolution = 360,
    this.stats,
    this.onFailure,
    this.loadTimeout = const Duration(seconds: 3),
    super.key,
  });

  final AurudoClipController controller;
  final double size;
  final int resolution;
  final AurudoPlayerStats? stats;
  final ValueChanged<Object>? onFailure;
  final Duration loadTimeout;

  /// Registra pedidos, quadros e falhas no log (laboratório).
  static bool trace = false;

  @override
  State<AurudoVideoPlayer> createState() => _AurudoVideoPlayerState();
}

class _Slot {
  _Slot(this.video, this.req) {
    AurudoLiveResources.videoControllers++;
  }
  final VideoPlayerController video;
  final AurudoRequest req;
  final Set<double> fired = {};
  bool ended = false;
  VoidCallback? listener;

  bool _disposed = false;

  Future<void> dispose() {
    if (_disposed) return Future.value();
    _disposed = true;
    AurudoLiveResources.videoControllers--;
    if (listener != null) video.removeListener(listener!);
    return video.dispose();
  }
}

class _AurudoVideoPlayerState extends State<AurudoVideoPlayer> {
  _Slot? _front, _back;
  int _token = 0;
  bool _reduceMotion = false, _started = false;
  Timer? _fadeTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onCommand);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_started) {
      _started = true;
      _start(AurudoRequest(widget.controller.restClip, const {}));
    }
  }

  void _onCommand() {
    final c = widget.controller;
    _front?.video.setPlaybackSpeed(c.speed.clamp(0.25, 2));
    c.paused ? _front?.video.pause() : null;
    final next = c.take();
    if (next == null) return;
    if (_reduceMotion) {
      for (final cue in next.cues.values) {
        cue();
      }
      while (c.take() != null) {}
      return;
    }
    _start(next);
  }

  void _log(String m) {
    if (AurudoVideoPlayer.trace) debugPrint('AURUDO_VIDEO $m');
  }

  Future<void> _start(AurudoRequest req) async {
    final token = ++_token;
    _log('pedido ${req.clip.name} #$token');
    final asked = Stopwatch()..start();
    final video = VideoPlayerController.asset(
      req.clip.videoAsset(widget.resolution),
      // sem áudio e sem roubar o foco de áudio de quem está ouvindo música
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    final slot = _Slot(video, req);
    try {
      await video.initialize().timeout(widget.loadTimeout);
      if (_stale(token)) return unawaited(slot.dispose());
      await video.setLooping(req.clip.loop);
      if (_reduceMotion) {
        await video.seekTo(Duration.zero);
      } else {
        await video.play();
        await _firstFrame(video).timeout(widget.loadTimeout);
      }
      if (_stale(token)) return unawaited(slot.dispose());
    } catch (e) {
      _log('falha ${req.clip.name} #$token: $e');
      unawaited(slot.dispose());
      if (!mounted) return;
      widget.stats
        ?..lastError = 'clipe ${req.clip.name} (vídeo): $e'
        ..failures += 1;
      if (token != _token) return;
      if (req.clip != widget.controller.restClip) {
        unawaited(_start(AurudoRequest(widget.controller.restClip, const {})));
      } else {
        widget.onFailure?.call(e);
      }
      return;
    }
    _log('na tela ${req.clip.name} #$token ${asked.elapsedMilliseconds} ms');
    widget.stats
      ?..clip = req.clip.name
      ..firstFrameMs.add(asked.elapsedMicroseconds / 1000);
    slot.listener = () => _onValue(slot, token);
    video.addListener(slot.listener!);
    final old = _front;
    _fadeTimer?.cancel();
    final back = _back;
    _back = null;
    if (back != null) unawaited(back.dispose());
    setState(() {
      _front = slot;
      _back = req.clip.cut ? null : old;
    });
    if (req.clip.cut && old != null) unawaited(old.dispose());
    widget.controller.markShown(req.clip);
    // o anterior fica embaixo só durante o crossfade
    _fadeTimer = Timer(
      widget.controller.crossfade + const Duration(milliseconds: 50),
      () {
        final b = _back;
        if (b == null || !mounted) return;
        setState(() => _back = null);
        unawaited(b.dispose());
      },
    );
  }

  bool _stale(int token) => !mounted || token != _token;

  /// O `initialize` termina antes de haver imagem na textura; espera a posição andar.
  Future<void> _firstFrame(VideoPlayerController v) {
    if (v.value.position > Duration.zero) return Future.value();
    final done = Completer<void>();
    void check() {
      if (v.value.position > Duration.zero && !done.isCompleted) {
        done.complete();
      }
      if (v.value.hasError && !done.isCompleted) {
        done.completeError(v.value.errorDescription ?? 'erro');
      }
    }

    v.addListener(check);
    return done.future.whenComplete(() => v.removeListener(check));
  }

  void _onValue(_Slot slot, int token) {
    if (token != _token || slot.ended) return;
    final v = slot.video.value;
    if (v.hasError) {
      _log('erro ${slot.req.clip.name}: ${v.errorDescription}');
      slot.ended = true;
      unawaited(_start(AurudoRequest(widget.controller.restClip, const {})));
      return;
    }
    final t = v.position.inMicroseconds / 1e6;
    for (final cue in slot.req.cues.entries) {
      if (t >= cue.key && slot.fired.add(cue.key)) cue.value();
    }
    final c = widget.controller;
    if (slot.req.clip.loop) {
      final next = c.take();
      if (next != null) {
        slot.ended = true;
        unawaited(_start(next));
      }
      return;
    }
    if (v.isCompleted ||
        (v.duration > Duration.zero && v.position >= v.duration)) {
      slot.ended = true;
      _log('fim ${slot.req.clip.name} em ${v.position.inMilliseconds}/${v.duration.inMilliseconds} ms');
      unawaited(_start(c.afterEnd(slot.req)));
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onCommand);
    _token++;
    _fadeTimer?.cancel();
    unawaited(_front?.dispose());
    unawaited(_back?.dispose());
    super.dispose();
  }

  Widget _layer(_Slot slot) {
    final size = widget.size, rest = slot.req.clip.rest;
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
    final front = _front, back = _back;
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (back != null) _layer(back),
          if (front != null)
            TweenAnimationBuilder<double>(
              key: ObjectKey(front),
              tween: Tween(begin: back == null ? 1 : 0, end: 1),
              duration: widget.controller.crossfade,
              builder: (context, o, child) => Opacity(opacity: o, child: child),
              child: Stack(clipBehavior: Clip.none, children: [_layer(front)]),
            ),
        ],
      ),
    );
  }
}
