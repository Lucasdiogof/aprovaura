import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Clipe pré-renderizado do Aurudo (WebP animado com alfa, 60 fps).
///
/// Todos os clipes começam e terminam na mesma pose de repouso; por isso um
/// fade curto basta para emendar qualquer um em qualquer outro.
class AurudoClip {
  const AurudoClip(
    this.name, {
    this.loop = false,
    this.set = 'aurudo2',
    this.rest = const Rect.fromLTRB(0.032, 0.135, 0.948, 0.985),
    this.fps = 60,
  });

  final String name;
  final bool loop;

  /// Quadros por segundo do clipe (E2 gerado pelo Wan roda a 24; o resto a 60).
  final double fps;

  /// Pasta em lib/assets/mascot/ (aurudo2 = proposta C, aurudo2_d = proposta D).
  final String set;

  /// Contorno da pose de repouso no quadro (frações), medido no pack; o widget
  /// enquadra essa pose e o salto ou os braços erguidos podem sair da caixa.
  final Rect rest;

  String get asset => 'lib/assets/mascot/$set/$name.webp';

  @override
  bool operator ==(Object other) =>
      other is AurudoClip &&
      other.name == name &&
      other.set == set &&
      other.loop == loop &&
      other.fps == fps;

  @override
  int get hashCode => Object.hash(name, set, loop, fps);

  static const idle = AurudoClip('idle', loop: true);
  static const idleLook = AurudoClip('idle_look');
  static const idleTilt = AurudoClip('idle_tilt');
  static const greet = AurudoClip('greet');
  static const correct = AurudoClip('correct');
  static const wrong = AurudoClip('wrong');
  static const farmIn = AurudoClip('farm_in');
  static const farmLoop = AurudoClip('farm_loop', loop: true);
  static const farmOut = AurudoClip('farm_out');

  /// Variações sorteadas entre loops do idle (idle combinatório, como o do Duolingo).
  static const idleVariations = [idleLook, idleTilt];

  static const all = [
    idle,
    idleLook,
    idleTilt,
    greet,
    correct,
    wrong,
    farmIn,
    farmLoop,
    farmOut,
  ];
}

/// Clipes dos modelos 3D (Blender) renderizados a 60 fps: D, D2 e D3 usam o mesmo rig e as mesmas animações.
///
/// O idle já varia sozinho (respiração, peso, olhar, piscadas) em 6 s de loop.
class AurudoDClip {
  const AurudoDClip(this.label, this.set, this.rest);

  /// Contorno da pose de repouso medido pelo `pack_d.py` (`rest_rect`).
  static const d = AurudoDClip(
    'D',
    'aurudo2_d',
    Rect.fromLTRB(0.236, 0.261, 0.778, 0.808),
  );
  static const d2 = AurudoDClip(
    'D2',
    'aurudo2_d2',
    Rect.fromLTRB(0.214, 0.224, 0.803, 0.806),
  );
  static const d3 = AurudoDClip(
    'D3',
    'aurudo2_d3',
    Rect.fromLTRB(0.214, 0.224, 0.803, 0.806),
  );
  static const models = [d, d2, d3];

  final String label;
  final String set;
  final Rect rest;

  AurudoClip _clip(String name, {bool loop = false}) =>
      AurudoClip(name, loop: loop, set: set, rest: rest);
  AurudoClip get idle => _clip('idle', loop: true);
  AurudoClip get entrance => _clip('entrance');
  AurudoClip get celebrate => _clip('celebrate');
  AurudoClip get celebrateBig => _clip('celebrate_big');
  AurudoClip get comfort => _clip('comfort');
  AurudoClip get farmIn => _clip('farm_in');
  AurudoClip get farmLoop => _clip('farm_loop', loop: true);
  AurudoClip get farmOut => _clip('farm_out');

  List<AurudoClip> get all => [
    idle,
    entrance,
    celebrate,
    celebrateBig,
    comfort,
    farmIn,
    farmLoop,
    farmOut,
  ];
}

/// Comandos para um [AurudoClipPlayer]: fila de clipes, velocidade, pausa e cues.
///
/// Quando a fila acaba e o último clipe não é loop, volta para [restClip].
class AurudoClipController extends ChangeNotifier {
  AurudoClipController({
    this.restClip = AurudoClip.idle,
    this.idleVariations = AurudoClip.idleVariations,
  });

  final AurudoClip restClip;

  /// Sorteadas entre loops de [restClip]; vazia para um idle que já varia sozinho.
  final List<AurudoClip> idleVariations;
  final List<_Request> _queue = [];
  double speed = 1;
  bool paused = false;

  /// Repete o clipe atual em vez de voltar ao repouso (laboratório).
  bool repeat = false;
  Duration crossfade = const Duration(milliseconds: 100);

  /// Toca [clip] agora, interrompendo o atual; [then] entra na fila depois dele.
  void play(
    AurudoClip clip, {
    List<AurudoClip> then = const [],
    Map<double, VoidCallback> cues = const {},
  }) {
    _queue
      ..clear()
      ..add(_Request(clip, cues))
      ..addAll(then.map((c) => _Request(c, const {})));
    notifyListeners();
  }

  void setSpeed(double v) {
    speed = v;
    notifyListeners();
  }

  void setPaused(bool v) {
    paused = v;
    notifyListeners();
  }

  _Request? _take() => _queue.isEmpty ? null : _queue.removeAt(0);
}

class _Request {
  const _Request(this.clip, this.cues);
  final AurudoClip clip;
  final Map<double, VoidCallback> cues;
}

/// Estatísticas do player para o laboratório.
class AurudoPlayerStats {
  int framesShown = 0;
  int framesSkipped = 0;
  int decodeMicros = 0;
  int decodes = 0;
  String clip = '';
  String lastError = '';

  double get avgDecodeMs => decodes == 0 ? 0 : decodeMicros / decodes / 1000;
}

/// Player de clipes com decodificação sequencial (um quadro em memória por vez,
/// mais o quadro do fade). Respeita [TickerMode] e o "reduzir movimento".
class AurudoClipPlayer extends StatefulWidget {
  const AurudoClipPlayer({
    required this.controller,
    this.size = 200,
    this.stats,
    super.key,
  });

  final AurudoClipController controller;
  final double size;
  final AurudoPlayerStats? stats;

  @override
  State<AurudoClipPlayer> createState() => _AurudoClipPlayerState();
}

final Map<String, Future<Uint8List>> _bytesCache = {};

/// Carrega os bytes dos clipes antes do primeiro uso (preload).
Future<void> precacheAurudoClips([List<AurudoClip> clips = AurudoClip.all]) =>
    Future.wait(clips.map((c) => _bytes(c.asset)))
        .then((_) {}, onError: (Object _) {});

// Guarda os bytes e cria um ImmutableBuffer por reprodução: na web o decodificador
// do navegador pode desanexar o buffer, então ele não pode ser reaproveitado.
Future<Uint8List> _bytes(String asset) => _bytesCache.putIfAbsent(
  asset,
  () async => (await rootBundle.load(asset)).buffer.asUint8List(),
);

class _AurudoClipPlayerState extends State<AurudoClipPlayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;

  ui.Codec? _codec;
  _Request? _req;
  int _token = 0;
  double _elapsed = 0;
  int _shown = -1;
  Future<void>? _decode;
  Future<ui.FrameInfo>? _ahead;
  final _rng = Random();
  int _restLoops = 0;
  bool _reachedEnd = false;
  Duration _fadeDuration = const Duration(milliseconds: 100);
  int _starting = 0;
  final Set<double> _firedCues = {};

  ui.Image? _image;
  ui.Image? _fadeFrom;
  double _fade = 1;

  bool _reduceMotion = false;

  AurudoPlayerStats? get _stats => widget.stats;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onCommand);
    _start(_Request(widget.controller.restClip, const {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(AurudoClipPlayer old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onCommand);
      widget.controller.addListener(_onCommand);
    }
  }

  void _onCommand() {
    final next = widget.controller._take();
    if (next != null) _start(next);
    if (widget.controller.paused) _last = Duration.zero;
  }

  Future<void> _start(_Request req) async {
    final token = ++_token;
    _starting++;
    try {
      await _swapIn(req, token);
    } catch (e) {
      // Os WebP não são versionados: gerar com tool/aurudo2/pack.py (ver docs/aurudo-2/README.md).
      _stats?.lastError = 'clipe ${req.clip.name} indisponível: $e';
      if (mounted) setState(() {});
    } finally {
      _starting--;
    }
  }

  Future<void> _swapIn(_Request req, int token) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      await _bytes(req.clip.asset),
    );
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    // Buffer e descriptor não são descartados aqui: o decodificador da web lê os
    // bytes só na primeira decodificação.
    final codec = await descriptor.instantiateCodec();
    // Espera toda decodificação em curso sair (ela confere o token) antes de trocar o codec.
    while (_decode != null) {
      await _decode;
    }
    if (!mounted || token != _token) {
      codec.dispose();
      return;
    }
    final old = _codec, ahead = _ahead;
    _ahead = null;
    _codec = codec;
    // O codec antigo só é descartado depois que o quadro pré-decodificado chega.
    if (ahead != null) {
      unawaited(
        ahead
            .then((i) => i.image.dispose(), onError: (Object _) {})
            .whenComplete(() => old?.dispose()),
      );
    } else {
      old?.dispose();
    }
    // Interromper uma variação do idle (cabeça fora do repouso) pede um fade um pouco maior.
    final interrupting = widget.controller.idleVariations.contains(_req?.clip);
    _fadeDuration = interrupting && !_reachedEnd
        ? const Duration(milliseconds: 180)
        : widget.controller.crossfade;
    _reachedEnd = false;
    _req = req;
    if (req.clip != widget.controller.restClip) _restLoops = 0;
    _elapsed = 0;
    _shown = -1;
    _firedCues.clear();
    _stats?.clip = req.clip.name;
    if (_image != null) {
      _fadeFrom?.dispose();
      _fadeFrom = _image!.clone();
      _fade = 0;
    }
    final first = _decode = _advanceTo(0, token);
    await first;
    if (_decode == first) _decode = null;
    if (!mounted || token != _token || _reduceMotion) return;
    if (!_ticker.isActive) _ticker.start();
  }

  void _onTick(Duration now) {
    final c = widget.controller;
    final dt = _last == Duration.zero
        ? 0.0
        : (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (c.paused || _codec == null || _starting > 0) return;
    _elapsed += dt * c.speed;
    if (_fade < 1) {
      final ms = _fadeDuration.inMicroseconds / 1e3;
      _fade = ms <= 0 ? 1 : (_fade + dt * 1000 / ms).clamp(0, 1);
      if (_fade >= 1) {
        _fadeFrom?.dispose();
        _fadeFrom = null;
      }
      setState(() {});
    }
    final req = _req!;
    for (final cue in req.cues.entries) {
      if (_elapsed >= cue.key && _firedCues.add(cue.key)) cue.value();
    }
    final count = _codec!.frameCount;
    var target = (_elapsed * req.clip.fps).floor();
    if (target >= count) {
      if (req.clip.loop) {
        final next = c._take();
        if (next != null) {
          unawaited(_start(next));
          return;
        }
        if (req.clip == c.restClip &&
            c.idleVariations.isNotEmpty &&
            ++_restLoops >= 2 &&
            _rng.nextDouble() < 0.5) {
          _restLoops = 0;
          final v = c.idleVariations;
          unawaited(_start(_Request(v[_rng.nextInt(v.length)], const {})));
          return;
        }
        _elapsed -= count / req.clip.fps;
        target -= count;
      } else {
        _reachedEnd = true;
        final next =
            c._take() ?? (c.repeat ? req : _Request(c.restClip, const {}));
        unawaited(_start(next));
        return;
      }
    }
    if (_decode == null && target != _shown) {
      late final Future<void> d;
      d = _decode = _advanceTo(
        target,
        _token,
      ).whenComplete(() => _decode == d ? _decode = null : null);
    }
  }

  /// Decodifica até o quadro [target] (o codec só anda para a frente; em loop
  /// ele volta ao quadro 0 sozinho). Quadros atrasados são pulados.
  Future<void> _advanceTo(int target, int token) async {
    final codec = _codec!;
    {
      final count = codec.frameCount;
      var steps = (target - _shown) % count;
      if (_shown == -1) steps = target + 1;
      ui.Image? frame;
      for (var i = 0; i < steps; i++) {
        if (token != _token || !mounted) {
          frame?.dispose();
          return;
        }
        final sw = Stopwatch()..start();
        final pending = _ahead ?? codec.getNextFrame();
        _ahead = null;
        final ui.FrameInfo info;
        try {
          info = await pending;
        } catch (e) {
          _stats?.lastError = '$e';
          frame?.dispose();
          return;
        }
        if (token != _token) {
          info.image.dispose();
          frame?.dispose();
          return;
        }
        _stats
          ?..decodeMicros += sw.elapsedMicroseconds
          ..decodes += 1;
        frame?.dispose();
        frame = info.image;
        if (i < steps - 1) _stats?.framesSkipped += 1;
      }
      if (frame == null || !mounted) return;
      _shown = target;
      _stats?.framesShown += 1;
      setState(() {
        _image?.dispose();
        _image = frame;
      });
      // Pré-decodifica o próximo quadro enquanto este é exibido.
      if (token == _token && codec == _codec) _ahead = codec.getNextFrame();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onCommand);
    _ticker.dispose();
    _token++;
    final codec = _codec, ahead = _ahead, decode = _decode;
    _ahead = null;
    // Só descarta o codec depois que a decodificação pendente e o quadro pré-decodificado chegam.
    unawaited(
      Future.wait([
        if (decode != null) decode.catchError((Object _) {}),
        if (ahead != null)
          ahead.then((i) => i.image.dispose(), onError: (Object _) {}),
      ]).whenComplete(() => codec?.dispose()),
    );
    _image?.dispose();
    _fadeFrom?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(
        painter: _FramePainter(
          _image,
          _fadeFrom,
          _fade,
          _req?.clip.rest ?? widget.controller.restClip.rest,
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.image, this.fadeFrom, this.fade, this._rest);

  final ui.Image? image;
  final ui.Image? fadeFrom;
  final double fade;
  final Rect _rest;

  void _draw(Canvas canvas, Size size, ui.Image img, double opacity) {
    final w = img.width.toDouble(), h = img.height.toDouble();
    final src = Rect.fromLTWH(0, 0, w, h);
    // O widget enquadra a pose de repouso; o salto e os braços erguidos podem sair da caixa.
    final rest = Rect.fromLTRB(
      _rest.left * w,
      _rest.top * h,
      _rest.right * w,
      _rest.bottom * h,
    );
    final fit = Alignment.bottomCenter.inscribe(
      applyBoxFit(BoxFit.contain, rest.size, size).destination,
      Offset.zero & size,
    );
    final k = fit.width / rest.width;
    final dst = Rect.fromLTWH(
      fit.left - rest.left * k,
      fit.top - rest.top * k,
      w * k,
      h * k,
    );
    canvas.drawImageRect(
      img,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, opacity),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // O clipe novo entra por cima do último quadro do anterior (sem queda de opacidade no meio).
    if (fadeFrom != null && fade < 1) _draw(canvas, size, fadeFrom!, 1);
    if (image != null) _draw(canvas, size, image!, fadeFrom == null ? 1 : fade);
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.image != image ||
      old.fadeFrom != fadeFrom ||
      old.fade != fade ||
      old._rest != _rest;
}
