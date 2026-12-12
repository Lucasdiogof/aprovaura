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
    this.exit,
    this.cut = false,
  });

  /// Clipe que leva esta pose de volta ao repouso (farm → farm-out). Quem interrompe
  /// este clipe com outro de fora da mesma família passa por ele antes.
  final AurudoClip? exit;

  /// Entra com corte seco (entradas partem do palco vazio; um crossfade mostraria dois corpos).
  final bool cut;

  final String name;
  final bool loop;

  /// Quadros por segundo do clipe (E2 gerado pelo Wan roda a 24; o resto a 60).
  final double fps;

  /// Pasta em lib/assets/mascot/ (aurudo2 = proposta C, aurudo2_d = proposta D).
  final String set;

  /// Contorno da pose de repouso no quadro (frações), medido no pack; o widget
  /// enquadra essa pose e o salto ou os braços erguidos podem sair da caixa.
  final Rect rest;

  String get asset => 'lib/assets/mascot/$set/webp/$name.webp';

  /// H.264 com alfa empilhado (cor em cima, máscara embaixo) na resolução [px].
  String videoAsset(int px) => 'lib/assets/mascot/$set/$px/$name.mp4';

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

/// Comandos para os players do Aurudo ([AurudoClipPlayer] em WebP, `AurudoVideoPlayer` em H.264):
/// fila de clipes, velocidade, pausa, cues, transições e preload. É o estado compartilhado: os
/// players só executam. Um controller serve a um player por vez (dois players dividiriam a fila).
///
/// Quando a fila acaba e o último clipe não é loop, volta para [restClip]. Interromper um clipe
/// que tem [AurudoClip.exit] (farm) com um clipe de outra família passa pelo clipe de saída antes.
class AurudoClipController extends ChangeNotifier {
  AurudoClipController({
    this.restClip = AurudoClip.idle,
    this.idleVariations = AurudoClip.idleVariations,
    this.transition,
  });

  final AurudoClip restClip;

  /// Sorteadas entre loops de [restClip]; vazia para um idle que já varia sozinho.
  final List<AurudoClip> idleVariations;
  final List<AurudoRequest> _queue = [];
  double speed = 1;
  bool paused = false;

  /// Repete o clipe atual em vez de voltar ao repouso (laboratório).
  bool repeat = false;
  Duration crossfade = const Duration(milliseconds: 100);

  /// Duração da passagem de um clipe para outro (zero = corte); null usa [crossfade] em tudo.
  final Duration Function(AurudoClip from, AurudoClip to)? transition;

  /// Repouso parado no primeiro quadro (telas de estudo: sem movimento contínuo ao lado do texto
  /// e sem decodificar à toa). As reações tocam normalmente e voltam a parar no repouso.
  bool holdRest = false;

  AurudoClip? _current;
  AurudoClip? _hint;
  bool _deferred = false;

  /// Clipe visível agora (informado pelo player quando o primeiro quadro aparece).
  AurudoClip? get current => _current;

  /// Clipe provável do próximo pedido, que o player deixa carregado (preload).
  AurudoClip? get hint => _hint;

  /// Próximo clipe da fila, sem tirá-lo (o player pré-carrega).
  AurudoClip? get upcoming => _queue.isEmpty ? null : _queue.first.clip;

  /// Há um pedido esperando o clipe atual chegar ao fim ([play] com `whenSafe`).
  bool get deferred => _deferred;

  /// Um clipe que não é loop nem repouso está no meio: cortá-lo mostraria uma pose qualquer.
  bool get _busy {
    final c = _current;
    return c != null && !c.loop && c != restClip;
  }

  /// Toca [clip], interrompendo o atual; [then] entra na fila depois dele.
  ///
  /// Com [whenSafe], se uma reação estiver no meio, o pedido espera ela voltar ao repouso
  /// (ponto seguro) em vez de cortá-la; um pedido mais novo substitui o que esperava.
  void play(
    AurudoClip clip, {
    List<AurudoClip> then = const [],
    Map<double, VoidCallback> cues = const {},
    bool whenSafe = false,
  }) {
    final exit = _current?.exit;
    final leaving = exit != null && clip != exit && clip.exit != exit;
    _queue
      ..clear()
      ..addAll([
        if (leaving) AurudoRequest(exit, const {}),
        AurudoRequest(clip, cues),
        ...then.map((c) => AurudoRequest(c, const {})),
      ]);
    _deferred = whenSafe && _busy;
    notifyListeners();
  }

  /// Deixa [clip] carregado para a próxima reação (null libera).
  void prepare(AurudoClip? clip) {
    if (clip == _hint) return;
    _hint = clip;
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

  void setHoldRest(bool v) {
    holdRest = v;
    notifyListeners();
  }

  /// Passagem de [from] para [to]: zero é corte (uso dos players).
  Duration fadeFor(AurudoClip? from, AurudoClip to) {
    if (from == null || to.cut) return Duration.zero;
    return transition?.call(from, to) ?? crossfade;
  }

  /// Próximo pedido da fila (uso dos players); nada enquanto um pedido espera o ponto seguro.
  AurudoRequest? take() =>
      _queue.isEmpty || _deferred ? null : _queue.removeAt(0);

  /// O que tocar quando [finished] (não loop) termina (uso dos players).
  AurudoRequest afterEnd(AurudoRequest finished) {
    _deferred = false;
    return take() ?? (repeat ? finished : AurudoRequest(restClip, const {}));
  }

  /// O player avisa qual clipe ficou visível (uso dos players).
  void markShown(AurudoClip clip) => _current = clip;
}

class AurudoRequest {
  const AurudoRequest(this.clip, this.cues);
  final AurudoClip clip;
  final Map<double, VoidCallback> cues;
}

/// Estatísticas do player para o laboratório.
class AurudoPlayerStats {
  int requests = 0;
  int cancelled = 0;
  int disposed = 0;
  int preloadHits = 0;
  int framesShown = 0;
  int framesSkipped = 0;
  int decodeMicros = 0;
  int decodes = 0;
  int failures = 0;
  String clip = '';
  String lastError = '';

  /// Do pedido ao primeiro quadro visível, por clipe tocado (ms).
  final List<double> firstFrameMs = [];

  /// [firstFrameMs] separado: decoder criado no pedido (frio) ou já carregado (preload).
  final List<double> coldFirstFrameMs = [];
  final List<double> warmFirstFrameMs = [];

  double get avgDecodeMs => decodes == 0 ? 0 : decodeMicros / decodes / 1000;
}

/// Bytes dos clipes WebP com limite de memória (LRU por tamanho). Uma carga que falhou sai do
/// cache, para a próxima tentativa ler de novo.
class AurudoBytesCache {
  AurudoBytesCache({
    this.maxBytes = 24 << 20,
    Future<ByteData> Function(String)? load,
  }) : _load = load ?? rootBundle.load;

  static final shared = AurudoBytesCache();

  final int maxBytes;
  final Future<ByteData> Function(String) _load;
  final _entries = <String, Future<Uint8List>>{};
  final _sizes = <String, int>{};

  int get totalBytes => _sizes.values.fold(0, (a, b) => a + b);
  int get length => _entries.length;

  Future<Uint8List> get(String asset) {
    final hit = _entries.remove(asset);
    if (hit != null) {
      return _entries[asset] = hit; // vai para o fim: mais recente
    }
    late final Future<Uint8List> f;
    f = _entries[asset] = _load(asset).then(
      (d) {
        final bytes = d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
        if (_entries[asset] == f) {
          _sizes[asset] = bytes.length;
          _evict(keep: asset);
        }
        return bytes;
      },
      onError: (Object e, StackTrace st) {
        if (_entries[asset] == f) _entries.remove(asset);
        Error.throwWithStackTrace(e, st);
      },
    );
    return f;
  }

  void _evict({required String keep}) {
    while (totalBytes > maxBytes) {
      final oldest = _entries.keys.firstWhere(
        (k) => k != keep && _sizes.containsKey(k),
        orElse: () => keep,
      );
      if (oldest == keep) return;
      _entries.remove(oldest);
      _sizes.remove(oldest);
    }
  }

  void clear() {
    _entries.clear();
    _sizes.clear();
  }
}

/// Carrega os bytes dos clipes antes do primeiro uso (preload).
Future<void> precacheAurudoClips([List<AurudoClip> clips = AurudoClip.all]) =>
    Future.wait(
      clips.map((c) => AurudoBytesCache.shared.get(c.asset)),
    ).then((_) {}, onError: (Object _) {});

/// Recursos nativos vivos (laboratório e testes de descarte).
abstract final class AurudoLiveResources {
  static int webpSources = 0;
  static int videoControllers = 0;
}

/// Codec e o que ele usa: buffer e descriptor vivem exatamente enquanto o codec vive (na web o
/// decodificador do navegador lê os bytes na primeira decodificação, então não saem antes).
class _Source {
  _Source(this.buffer, this.descriptor, this.codec) {
    AurudoLiveResources.webpSources++;
  }
  final ui.ImmutableBuffer buffer;
  final ui.ImageDescriptor descriptor;
  final ui.Codec codec;
  bool _disposed = false;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    AurudoLiveResources.webpSources--;
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}

/// Player de clipes com decodificação sequencial (um quadro em memória por vez,
/// mais o quadro do fade). Respeita [TickerMode] e o "reduzir movimento".
///
/// Falha de um clipe volta ao repouso; falha do próprio repouso mostra [fallback]
/// e avisa [onFailure]: o mascote nunca trava a tela.
class AurudoClipPlayer extends StatefulWidget {
  const AurudoClipPlayer({
    required this.controller,
    this.size = 200,
    this.stats,
    this.cache,
    this.fallback,
    this.onFailure,
    super.key,
  });

  final AurudoClipController controller;
  final double size;
  final AurudoPlayerStats? stats;
  final AurudoBytesCache? cache;
  final Widget? fallback;
  final ValueChanged<Object>? onFailure;

  @override
  State<AurudoClipPlayer> createState() => _AurudoClipPlayerState();
}

class _AurudoClipPlayerState extends State<AurudoClipPlayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;

  _Source? _src;
  AurudoRequest? _req;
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
  bool _started = false;
  bool _failed = false;

  ui.Image? _image;
  ui.Image? _fadeFrom;
  double _fade = 1;

  bool _reduceMotion = false;

  AurudoPlayerStats? get _stats => widget.stats;
  AurudoBytesCache get _cache => widget.cache ?? AurudoBytesCache.shared;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onCommand);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) _ticker.stop();
    // O primeiro clipe só começa aqui, já sabendo se o movimento está reduzido.
    if (!_started) {
      _started = true;
      // comando dado antes de o player existir entra direto, sem esperar um ciclo do repouso
      final c = widget.controller;
      final pending = c.take();
      if (pending != null && _reduceMotion) {
        for (final cue in pending.cues.values) {
          cue();
        }
        while (c.take() != null) {}
      }
      _start(
        pending != null && !_reduceMotion
            ? pending
            : AurudoRequest(c.restClip, const {}),
      );
    }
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
    final c = widget.controller;
    if (c.paused) _last = Duration.zero;
    final next = c.take();
    if (next == null) return;
    if (_reduceMotion) {
      // Movimento reduzido: fica no quadro de repouso, mas a lógica do app que espera cues segue.
      for (final cue in next.cues.values) {
        cue();
      }
      while (c.take() != null) {}
      return;
    }
    _start(next);
  }

  Future<void> _start(AurudoRequest req) async {
    final token = ++_token;
    final asked = Stopwatch()..start();
    _starting++;
    try {
      await _swapIn(req, token);
      if (token == _token && mounted) {
        _stats?.firstFrameMs.add(asked.elapsedMicroseconds / 1000);
      }
    } catch (e) {
      if (!mounted) return;
      _stats
        ?..lastError = 'clipe ${req.clip.name} indisponível: $e'
        ..failures += 1;
      if (token != _token) return; // um pedido mais novo já assumiu
      final rest = widget.controller.restClip;
      if (req.clip != rest) {
        unawaited(_start(AurudoRequest(rest, const {})));
      } else {
        setState(() => _failed = true);
        widget.onFailure?.call(e);
      }
    } finally {
      _starting--;
    }
  }

  Future<void> _swapIn(AurudoRequest req, int token) async {
    final bytes = await _cache.get(req.clip.asset);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final ui.ImageDescriptor descriptor;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
    } catch (_) {
      buffer.dispose();
      rethrow;
    }
    final ui.Codec codec;
    try {
      codec = await descriptor.instantiateCodec();
    } catch (_) {
      descriptor.dispose();
      buffer.dispose();
      rethrow;
    }
    final src = _Source(buffer, descriptor, codec);
    // Espera toda decodificação em curso sair (ela confere o token) antes de trocar o codec.
    while (_decode != null) {
      await _decode;
    }
    if (!mounted || token != _token) {
      src.dispose();
      return;
    }
    final old = _src, ahead = _ahead;
    _ahead = null;
    _src = src;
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
    _fadeDuration = req.clip.cut
        ? Duration.zero
        : interrupting && !_reachedEnd
        ? const Duration(milliseconds: 180)
        : widget.controller.fadeFor(_req?.clip, req.clip);
    _reachedEnd = false;
    _req = req;
    _failed = false;
    if (req.clip != widget.controller.restClip) _restLoops = 0;
    _elapsed = 0;
    _shown = -1;
    _firedCues.clear();
    _stats?.clip = req.clip.name;
    if (_image != null && !req.clip.cut) {
      _fadeFrom?.dispose();
      _fadeFrom = _image!.clone();
      _fade = 0;
    }
    final first = _decode = _advanceTo(0, token);
    try {
      await first;
    } finally {
      if (_decode == first) _decode = null;
    }
    if (!mounted || token != _token) return;
    widget.controller.markShown(req.clip);
    if (_reduceMotion) return;
    if (!_ticker.isActive) _ticker.start();
  }

  void _onTick(Duration now) {
    final c = widget.controller;
    final dt = _last == Duration.zero
        ? 0.0
        : (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (c.paused || _src == null || _starting > 0) return;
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
    final count = _src!.codec.frameCount;
    var target = (_elapsed * req.clip.fps).floor();
    if (target >= count) {
      if (req.clip.loop) {
        final next = c.take();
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
          unawaited(_start(AurudoRequest(v[_rng.nextInt(v.length)], const {})));
          return;
        }
        _elapsed -= count / req.clip.fps;
        target -= count;
      } else {
        _reachedEnd = true;
        unawaited(_start(c.afterEnd(req)));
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
    final codec = _src!.codec;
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
        frame?.dispose();
        if (_shown == -1) rethrow; // nem o primeiro quadro saiu: o clipe falhou
        _stats?.lastError = '$e';
        return;
      }
      if (token != _token || !mounted) {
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
    if (token == _token && _src?.codec == codec && !_reduceMotion) {
      _ahead = codec.getNextFrame();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onCommand);
    _ticker.dispose();
    _token++;
    final src = _src, ahead = _ahead, decode = _decode;
    _ahead = null;
    _src = null;
    // Só descarta o codec depois que a decodificação pendente e o quadro pré-decodificado chegam.
    unawaited(
      Future.wait([
        if (decode != null) decode.catchError((Object _) {}),
        if (ahead != null)
          ahead.then((i) => i.image.dispose(), onError: (Object _) {}),
      ]).whenComplete(() => src?.dispose()),
    );
    _image?.dispose();
    _fadeFrom?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed && _image == null) {
      return SizedBox.square(dimension: widget.size, child: widget.fallback);
    }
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
