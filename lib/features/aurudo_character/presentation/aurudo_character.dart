import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_catalog.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_video_player.dart';

/// Como o Aurudo está sendo desenhado agora.
enum AurudoBackend { stackedVideo, webp, still }

/// Formatos que existem de fato no bundle (lidos do AssetManifest uma vez). A escada de fallback
/// só desce para o que está empacotado: nunca pede um arquivo ausente.
abstract final class AurudoFormats {
  static Future<Set<AurudoBackend>>? _cache;

  static Future<Set<AurudoBackend>> available([AssetBundle? bundle]) =>
      _cache ??= _load(bundle ?? rootBundle);

  @visibleForTesting
  static void reset() => _cache = null;

  static Future<Set<AurudoBackend>> _load(AssetBundle bundle) async {
    try {
      final assets = (await AssetManifest.loadFromAssetBundle(
        bundle,
      )).listAssets().toSet();
      const probe = AurudoCatalog.idle;
      return {
        if (AurudoStackedAlpha.supported &&
            assets.contains(probe.videoAsset(360)) &&
            assets.contains(probe.videoAsset(480)))
          AurudoBackend.stackedVideo,
        if (assets.contains(probe.asset)) AurudoBackend.webp,
        if (assets.contains(AurudoCatalog.still)) AurudoBackend.still,
      };
    } catch (_) {
      return const {AurudoBackend.still};
    }
  }
}

/// O Aurudo numa tela: escolhe o formato e desce a escada de fallback sozinho.
///
/// 1. WebP animado ([AurudoClipPlayer], 480 px): decodifica imagens comuns, sem textura de vídeo.
/// 2. Imagem estática; se nem ela carregar, espaço vazio. O mascote nunca trava a tela.
///
/// O H.264 com alfa empilhado ([AurudoVideoPlayer]) fica fora da escada automática, só quando
/// [backend] o força (laboratório): no Android (Impeller GLES) o `toImageSync` da composição
/// sobre a textura de vídeo derrubava o app ao ir para o segundo plano no meio do gesto.
///
/// Os comandos vão para o [controller] ([AurudoCatalog.play]); a troca de formato no meio de uma
/// sessão reaproveita o mesmo controller.
class AurudoCharacter extends StatefulWidget {
  const AurudoCharacter({
    required this.controller,
    this.size = 140,
    this.backend,
    this.stats,
    this.onBackend,
    this.maxReady = 2,
    this.stillWhileLoading = true,
    super.key,
  });

  final AurudoClipController controller;
  final double size;

  /// Força um formato (laboratório e comparativo). Null: automático.
  final AurudoBackend? backend;
  final AurudoPlayerStats? stats;
  final ValueChanged<AurudoBackend>? onBackend;

  /// Decoders pré-carregados (H.264).
  final int maxReady;

  /// Mostra a imagem estática até o primeiro clipe ter quadro. Desligar quando o primeiro clipe
  /// é uma entrada (o palco começa vazio).
  final bool stillWhileLoading;

  static const _ladder = [AurudoBackend.webp, AurudoBackend.still];

  /// Primeiro formato da escada, a partir de [from], que está empacotado.
  static AurudoBackend pick(
    Set<AurudoBackend> available, [
    AurudoBackend from = AurudoBackend.webp,
  ]) => _ladder
      .skip(max(0, _ladder.indexOf(from)))
      .firstWhere(available.contains, orElse: () => AurudoBackend.still);

  @override
  State<AurudoCharacter> createState() => _AurudoCharacterState();
}

class _AurudoCharacterState extends State<AurudoCharacter> {
  AurudoBackend? _backend;
  Set<AurudoBackend> _available = const {AurudoBackend.still};

  @override
  void initState() {
    super.initState();
    AurudoFormats.available().then((a) {
      if (!mounted) return;
      _available = a;
      _set(widget.backend ?? AurudoCharacter.pick(a));
    });
  }

  @override
  void didUpdateWidget(AurudoCharacter old) {
    super.didUpdateWidget(old);
    if (widget.backend != old.backend && widget.backend != null) {
      _set(widget.backend!);
    }
  }

  void _set(AurudoBackend b) {
    if (!mounted || b == _backend) return;
    setState(() => _backend = b);
    widget.onBackend?.call(b);
  }

  /// Desce um degrau a partir de [from] (ignora avisos atrasados de um formato que já saiu).
  void _degrade(AurudoBackend from) {
    if (from != _backend || from == AurudoBackend.still) return;
    final next =
        AurudoCharacter._ladder[AurudoCharacter._ladder.indexOf(from) + 1];
    _set(AurudoCharacter.pick(_available, next));
  }

  @override
  Widget build(BuildContext context) {
    final still = Image.asset(
      AurudoCatalog.still,
      width: widget.size,
      height: widget.size,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => SizedBox.square(dimension: widget.size),
    );
    final child = switch (_backend) {
      null when !widget.stillWhileLoading => SizedBox.square(
        dimension: widget.size,
      ),
      null || AurudoBackend.still => still,
      AurudoBackend.stackedVideo => AurudoVideoPlayer(
        key: const ValueKey('video'),
        controller: widget.controller,
        size: widget.size,
        resolution: widget.size * MediaQuery.devicePixelRatioOf(context) <= 420
            ? 360
            : 480,
        stats: widget.stats,
        maxReady: widget.maxReady,
        placeholder: widget.stillWhileLoading ? still : null,
        onFailure: (_) => _degrade(AurudoBackend.stackedVideo),
      ),
      AurudoBackend.webp => AurudoClipPlayer(
        key: const ValueKey('webp'),
        controller: widget.controller,
        size: widget.size,
        stats: widget.stats,
        fallback: still,
        onFailure: (_) => _degrade(AurudoBackend.webp),
      ),
    };
    // Decorativo: leitores de tela não precisam do mascote (o texto da tela já diz o que houve).
    return ExcludeSemantics(
      child: SizedBox.square(dimension: widget.size, child: child),
    );
  }
}
