import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_catalog.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_character.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction_type.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/essay_reaction_tier.dart';

/// O gesto do Aurudo 2.0 para cada reação já decidida pelo `AurudoReactionResolver` (as regras
/// de quando reagir não mudam; só o desenho).
AurudoMove aurudo2MoveFor(
  AurudoReactionType type, {
  EssayReactionTier? tier,
}) => switch (type) {
  // o 100% comemora: o farm (in/loop) ficou com um olho só fechado e sai das telas até o
  // clipe ser refeito (decisão do dono na fase 9)
  AurudoReactionType.perfectFarmAura ||
  AurudoReactionType.great ||
  AurudoReactionType.levelUp ||
  AurudoReactionType.streakMilestone ||
  AurudoReactionType.dailyGoalComplete => AurudoMove.celebrate,
  AurudoReactionType.normal => AurudoMove.correct,
  AurudoReactionType.encourage => AurudoMove.comfort,
  AurudoReactionType.writing => AurudoMove.rest,
  AurudoReactionType.correctionReady => switch (tier) {
    EssayReactionTier.excellent ||
    EssayReactionTier.great => AurudoMove.celebrate,
    EssayReactionTier.developing => AurudoMove.correct,
    EssayReactionTier.encourage => AurudoMove.comfort,
    null => AurudoMove.rest,
  },
};

/// Momento do clipe principal de cada gesto em que o efeito de aura acende (s), medido nos
/// quadros: pico do salto (celebrate, quadro 37/24), braços no alto (correct, 23/60) e o meio do
/// acolhimento.
const aurudo2Peaks = {
  AurudoMove.celebrate: 1.54,
  AurudoMove.correct: 0.38,
  AurudoMove.comfort: 0.8,
};

/// Brilho de aura atrás do Aurudo, aceso por [Aurudo2AuraPulseState.burst]: nunca na frente do
/// visor, só um halo que nasce do corpo e se espalha.
class Aurudo2AuraPulse extends StatefulWidget {
  const Aurudo2AuraPulse({required this.size, required this.child, super.key});

  final double size;
  final Widget child;

  @override
  State<Aurudo2AuraPulse> createState() => Aurudo2AuraPulseState();
}

class Aurudo2AuraPulseState extends State<Aurudo2AuraPulse>
    with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  void burst() {
    if (mounted && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _t.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        // fora do layout: o halo cresce além da caixa sem empurrar o texto ao lado
        Positioned.fill(
          child: IgnorePointer(
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: AnimatedBuilder(
                animation: _t,
                builder: (context, _) {
                  final v = _t.value;
                  if (v == 0 || v == 1) return const SizedBox.shrink();
                  final o =
                      Curves.easeOut.transform(v < .25 ? v / .25 : 1) *
                      (1 - Curves.easeIn.transform(v));
                  final s =
                      widget.size * (0.7 + 0.6 * Curves.easeOut.transform(v));
                  return Container(
                    width: s,
                    height: s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          colors.auraViolet.withValues(alpha: 0.42 * o),
                          colors.auraCyan.withValues(alpha: 0.18 * o),
                          colors.auraCyan.withValues(alpha: 0),
                        ],
                        stops: const [0, 0.55, 1],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// A reação do Aurudo 2.0 num palco de resultado ou conquista (`AurudoMascotView`). Toca o gesto
/// uma vez e volta ao repouso; o farm fica em loop até a tela sair (o player libera o decoder).
/// [instant] (já visto / movimento reduzido) mostra direto o estado final, sem reencenar.
class Aurudo2Reaction extends StatefulWidget {
  const Aurudo2Reaction({
    required this.type,
    this.essayTier,
    this.size = 160,
    this.instant = false,
    this.onUnavailable,
    super.key,
  });

  final AurudoReactionType type;
  final EssayReactionTier? essayTier;
  final double size;
  final bool instant;

  /// O Aurudo animado não carregou (sem o clipe ou o decoder falhou): o palco volta ao
  /// mascote anterior em vez de ficar só na imagem parada.
  final VoidCallback? onUnavailable;

  /// Força o formato do palco (testes da lógica do palco com o player de vídeo simulado).
  @visibleForTesting
  static AurudoBackend? backendOverride;

  @override
  State<Aurudo2Reaction> createState() => _Aurudo2ReactionState();
}

class _Aurudo2ReactionState extends State<Aurudo2Reaction>
    with SingleTickerProviderStateMixin {
  final _c = AurudoCatalog.newController();
  // o idle mexe só ~2% da altura: a flutuação mantém o Aurudo vivo depois do gesto, sem fim
  late final _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  final _pulse = GlobalKey<Aurudo2AuraPulseState>();

  @override
  void initState() {
    super.initState();
    _act();
  }

  @override
  void didUpdateWidget(Aurudo2Reaction old) {
    super.didUpdateWidget(old);
    if (old.type != widget.type || old.essayTier != widget.essayTier) {
      _act();
    } else if (widget.instant && !old.instant) {
      // pediram o estado final no meio da reação: corta para o repouso, sem reencenar depois
      AurudoCatalog.play(_c, AurudoMove.rest, interrupt: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _float.value = 0.5;
    } else if (!_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  void _act() {
    final move = aurudo2MoveFor(widget.type, tier: widget.essayTier);
    if (widget.instant) return;
    if (move == AurudoMove.rest) return;
    final peak = aurudo2Peaks[move];
    AurudoCatalog.play(
      _c,
      move,
      interrupt: true,
      cues: {?peak: () => _pulse.currentState?.burst()},
    );
  }

  @override
  void dispose() {
    _float.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Aurudo2AuraPulse(
    key: _pulse,
    size: widget.size,
    // orçamento fixo: o gesto na frente e só o repouso carregado atrás (no máximo 3 decoders
    // na troca, 1 parado no repouso); nada é carregado antes de o palco existir
    child: AnimatedBuilder(
      animation: _float,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_float.value) * 2 - 1;
        return Transform.translate(
          offset: Offset(0, t * widget.size * 0.025),
          child: Transform.rotate(angle: t * 0.02, child: child),
        );
      },
      child: AurudoCharacter(
        controller: _c,
        size: widget.size,
        maxReady: 1,
        backend: Aurudo2Reaction.backendOverride,
        onBackend: (b) {
          if (b == AurudoBackend.still) widget.onUnavailable?.call();
        },
      ),
    ),
  );
}
