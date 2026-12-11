import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_catalog.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_video_player.dart';

/// Como o Aurudo está sendo desenhado agora.
enum AurudoBackend { stackedVideo, webp, still }

/// O Aurudo numa tela: escolhe o formato e desce a escada de fallback sozinho.
///
/// 1. H.264 com alfa empilhado ([AurudoVideoPlayer]) fora da web (Android e iOS); resolução 360
///    ou 480 px pelo tamanho físico na tela.
/// 2. WebP animado ([AurudoClipPlayer]): web, Skia, ou falha do vídeo.
/// 3. Imagem estática; se nem ela carregar, espaço vazio. O mascote nunca trava a tela.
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
    super.key,
  });

  final AurudoClipController controller;
  final double size;

  /// Força um formato (laboratório e comparativo). Null: automático.
  final AurudoBackend? backend;
  final AurudoPlayerStats? stats;
  final ValueChanged<AurudoBackend>? onBackend;

  /// Formato inicial automático.
  static AurudoBackend preferred() => kIsWeb || !AurudoStackedAlpha.supported
      ? AurudoBackend.webp
      : AurudoBackend.stackedVideo;

  @override
  State<AurudoCharacter> createState() => _AurudoCharacterState();
}

class _AurudoCharacterState extends State<AurudoCharacter> {
  late AurudoBackend _backend = widget.backend ?? AurudoCharacter.preferred();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.onBackend?.call(_backend),
    );
  }

  @override
  void didUpdateWidget(AurudoCharacter old) {
    super.didUpdateWidget(old);
    if (widget.backend != old.backend && widget.backend != null) {
      _set(widget.backend!);
    }
  }

  void _set(AurudoBackend b) {
    if (!mounted) return;
    setState(() => _backend = b);
    widget.onBackend?.call(b);
  }

  /// Desce um degrau a partir de [from] (ignora avisos atrasados de um formato que já saiu).
  void _degrade(AurudoBackend from) {
    if (from != _backend) return;
    _set(
      from == AurudoBackend.stackedVideo
          ? AurudoBackend.webp
          : AurudoBackend.still,
    );
  }

  @override
  Widget build(BuildContext context) {
    final still = Image.asset(
      AurudoCatalog.still,
      width: widget.size,
      height: widget.size,
      errorBuilder: (_, _, _) => SizedBox.square(dimension: widget.size),
    );
    final child = switch (_backend) {
      AurudoBackend.stackedVideo => AurudoVideoPlayer(
        key: const ValueKey('video'),
        controller: widget.controller,
        size: widget.size,
        resolution: widget.size * MediaQuery.devicePixelRatioOf(context) <= 420
            ? 360
            : 480,
        stats: widget.stats,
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
      AurudoBackend.still => still,
    };
    // Decorativo: leitores de tela não precisam do mascote (o texto da tela já diz o que houve).
    return ExcludeSemantics(
      child: SizedBox.square(dimension: widget.size, child: child),
    );
  }
}
