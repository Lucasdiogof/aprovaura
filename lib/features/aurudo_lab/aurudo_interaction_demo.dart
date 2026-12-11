import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';

/// Como o Aurudo entra em cena.
enum AurudoEntrance { below, side, surprise }

/// Entrada do personagem como movimento do bloco inteiro (o clipe cuida do
/// corpo): antecipação curta, ultrapassagem leve e assentamento.
class AurudoEntranceTransition extends StatelessWidget {
  const AurudoEntranceTransition({
    required this.animation,
    required this.kind,
    required this.child,
    super.key,
  });

  final Animation<double> animation;
  final AurudoEntrance kind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        final back = Curves.easeOutBack.transform(t);
        switch (kind) {
          case AurudoEntrance.below:
            // Sobe de trás da borda, passa um pouco do lugar e assenta; corta na base.
            return ClipRect(
              child: FractionalTranslation(
                translation: Offset(0, 1 - back),
                child: child,
              ),
            );
          case AurudoEntrance.side:
            return FractionalTranslation(
              translation: Offset(
                -1.4 * (1 - Curves.easeOutCubic.transform(t)),
                0,
              ),
              child: Transform.rotate(
                // Inclina para a frente ao chegar e endireita (follow-through).
                angle: 0.12 * (1 - t) * (1 - t) - 0.05 * _bump(t, 0.7),
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            );
          case AurudoEntrance.surprise:
            // Aparece achatado, estica além do tamanho e volta: squash and stretch.
            final s = Curves.elasticOut.transform(t);
            return Opacity(
              opacity: (t * 6).clamp(0, 1),
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(
                  0.6 + 0.4 * s + 0.06 * _bump(t, 0.25),
                  0.3 + 0.7 * s - 0.04 * _bump(t, 0.25),
                  1,
                ),
                child: child,
              ),
            );
        }
      },
    );
  }

  static double _bump(double t, double at) {
    final d = (t - at) / 0.2;
    return d.abs() >= 1 ? 0 : 1 - d * d;
  }
}

/// Demo de interação: o Aurudo entra, espera vivo ao lado de uma questão e
/// reage ao acerto e ao erro, voltando sozinho ao repouso.
class AurudoInteractionDemo extends StatefulWidget {
  const AurudoInteractionDemo({super.key});

  @override
  State<AurudoInteractionDemo> createState() => _AurudoInteractionDemoState();
}

class _AurudoInteractionDemoState extends State<AurudoInteractionDemo>
    with SingleTickerProviderStateMixin {
  static const _ink = Color(0xFF2E1065);

  final _cc = AurudoClipController();
  final _dc = AurudoClipController(
    restClip: AurudoDClip.d.idle,
    idleVariations: const [],
  );
  final _stats = AurudoPlayerStats();

  /// Proposta D: o próprio clipe faz a entrada (caminha até o lugar).
  bool _useD = false;
  AurudoClipController get _c => _useD ? _dc : _cc;
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );
  AurudoEntrance _kind = AurudoEntrance.below;
  int? _picked;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    unawaited(precacheAurudoClips());
    unawaited(precacheAurudoClips(AurudoDClip.d.all));
    _appear(AurudoEntrance.below);
  }

  @override
  void dispose() {
    _enter.dispose();
    _cc.dispose();
    _dc.dispose();
    super.dispose();
  }

  void _appear(AurudoEntrance kind) {
    setState(() {
      _kind = kind;
      _picked = null;
    });
    if (_useD) {
      _enter.value = 1;
      _c.play(AurudoDClip.d.entrance);
      return;
    }
    _enter.forward(from: 0);
    // O aceno começa enquanto ainda assenta: a ação se sobrepõe à entrada.
    _c.play(AurudoClip.greet);
  }

  void _answer(int i) {
    setState(() => _picked = i);
    if (_useD) {
      _streak = i == 2 ? _streak + 1 : 0;
      if (i != 2) {
        _c.play(AurudoDClip.d.comfort);
      } else if (_streak >= 3) {
        _c.play(
          AurudoDClip.d.celebrateBig,
          then: [AurudoDClip.d.farmIn, AurudoDClip.d.farmLoop],
        );
      } else {
        _c.play(AurudoDClip.d.celebrate);
      }
      return;
    }
    if (i == 2) {
      _streak++;
      _c.play(
        _streak >= 3 ? AurudoClip.farmIn : AurudoClip.correct,
        then: _streak >= 3 ? [AurudoClip.farmLoop] : const [],
      );
    } else {
      _streak = 0;
      _c.play(AurudoClip.wrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mascot = LayoutBuilder(
      builder: (context, box) => AurudoEntranceTransition(
        animation: _enter,
        kind: _kind,
        child: AurudoClipPlayer(
          key: ValueKey(_useD),
          controller: _c,
          stats: _stats,
          size: box.maxHeight.clamp(120.0, 260.0),
        ),
      ),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF3ECFD), Color(0xFFFBF9FE)],
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 6,
              children: [
                for (final (k, label) in const [
                  (AurudoEntrance.below, 'Entra por baixo'),
                  (AurudoEntrance.side, 'Entra pela lateral'),
                  (AurudoEntrance.surprise, 'Surge de surpresa'),
                ])
                  if (!_useD || k == AurudoEntrance.below)
                    ActionChip(
                      label: Text(_useD ? 'Entra caminhando' : label),
                      onPressed: () => _appear(k),
                    ),
                FilterChip(
                  label: const Text('Proposta D'),
                  selected: _useD,
                  onSelected: (v) {
                    setState(() {
                      _useD = v;
                      _streak = 0;
                    });
                    _appear(_kind);
                  },
                ),
              ],
            ),
          ),
          Expanded(flex: 5, child: Center(child: mascot)),
          if (_stats.lastError.isNotEmpty)
            Text(
              'erro: ${_stats.lastError}',
              style: const TextStyle(fontSize: 10, color: Colors.red),
            ),
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Card(
                elevation: 2,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _streak >= 3
                            ? '3 seguidas! O Aurudo está farmando Aura.'
                            : 'Quanto é 7 × 8?  (3 acertos seguidos = farm)',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final (i, opt) in ['54', '48', '56', '63'].indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              foregroundColor: _ink,
                              backgroundColor: _picked != i
                                  ? null
                                  : i == 2
                                  ? const Color(0xFFE9F9EF)
                                  : const Color(0xFFFDECEC),
                            ),
                            onPressed: () => _answer(i),
                            child: Text(opt),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
