import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';

/// Clipes da proposta E (fase 7): E1 a 60 fps, E2 (Wan) a 24 fps, farm por rig em camadas.
/// WebP gerados por tool/aurudo2/e/pack_e.sh em lib/assets/mascot/aurudo2_e/ (não versionados).
abstract final class AurudoEClips {
  static const _set = 'aurudo2_e';
  static const _rest = Rect.fromLTRB(0.142, 0.148, 0.855, 0.9);

  static const idle = AurudoClip('idle', loop: true, set: _set, rest: _rest);
  static const greet = AurudoClip('greet', set: _set, rest: _rest, fps: 24);
  static const correct = AurudoClip('correct', set: _set, rest: _rest);
  static const wrong = AurudoClip('wrong', set: _set, rest: _rest);
  static const comfort = AurudoClip('comfort', set: _set, rest: _rest, fps: 24);
  static const celebrate = AurudoClip(
    'celebrate',
    set: _set,
    rest: _rest,
    fps: 24,
  );
  static const entrance = AurudoClip(
    'entrance',
    set: _set,
    rest: _rest,
    fps: 24,
  );
  static const entranceBottom = AurudoClip(
    'entrance_bottom',
    set: _set,
    rest: _rest,
    fps: 24,
  );
  static const farmIn = AurudoClip('farm_in', set: _set, rest: _rest);
  static const farmLoop = AurudoClip(
    'farm_loop',
    loop: true,
    set: _set,
    rest: _rest,
  );
  static const farmOut = AurudoClip('farm_out', set: _set, rest: _rest);

  static const all = [
    idle,
    greet,
    correct,
    wrong,
    comfort,
    celebrate,
    entrance,
    entranceBottom,
    farmIn,
    farmLoop,
    farmOut, //
  ];
}

/// Laboratório da fase 7: todos os clipes aprovados, fundo claro/escuro, tamanhos de uso (96/140/200),
/// troca rápida (estresse do controlador) e uma questão simulada com o Aurudo ao lado, sem cobrir conteúdo.
class AurudoELabPage extends StatefulWidget {
  const AurudoELabPage({super.key});

  @override
  State<AurudoELabPage> createState() => _AurudoELabPageState();
}

class _AurudoELabPageState extends State<AurudoELabPage> {
  final _c = AurudoClipController(
    restClip: AurudoEClips.idle,
    idleVariations: const [],
  );
  final _stats = AurudoPlayerStats();
  final _rng = Random();
  bool _dark = false;
  double _size = 140;
  bool _farm = false;
  int _confetti = 0;
  int _question = 1, _streak = 0, _misses = 0;
  int? _picked;
  Timer? _stress, _status;
  int _stressLeft = 0;

  @override
  void initState() {
    super.initState();
    unawaited(precacheAurudoClips(AurudoEClips.all));
    _status = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _stress?.cancel();
    _status?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _play(AurudoClip clip, {List<AurudoClip> then = const []}) {
    _farm = clip == AurudoEClips.farmIn;
    if (clip == AurudoEClips.celebrate) _confetti++;
    _c.play(clip, then: then);
  }

  void _toggleFarm() => _farm
      ? setState(() => _play(AurudoEClips.farmOut))
      : setState(
          () => _play(AurudoEClips.farmIn, then: const [AurudoEClips.farmLoop]),
        );

  /// 24 trocas a cada 60 ms entre clipes sorteados: nenhum clipe pode ficar preso, piscar preto ou acumular.
  void _stressTest() {
    _stress?.cancel();
    _stressLeft = 24;
    _stress = Timer.periodic(const Duration(milliseconds: 60), (t) {
      if (--_stressLeft <= 0) {
        t.cancel();
        _play(AurudoEClips.idle);
        return;
      }
      _play(AurudoEClips.all[_rng.nextInt(AurudoEClips.all.length)]);
    });
  }

  /// Reage só quando importa: 3 acertos seguidos (comemoração) ou 2 erros seguidos (acolhimento).
  /// A próxima questão nunca espera o clipe.
  void _answer(int i) {
    if (_picked != null) return;
    final right = i == 2;
    setState(() {
      _picked = i;
      if (right) {
        _streak++;
        _misses = 0;
        if (_streak % 3 == 0) {
          _play(AurudoEClips.celebrate);
        } else if (_streak == 1) {
          _play(AurudoEClips.correct);
        }
      } else {
        _misses++;
        _streak = 0;
        if (_misses >= 2) {
          _misses = 0;
          _play(AurudoEClips.comfort);
        }
      }
    });
  }

  void _next() => setState(() {
    _picked = null;
    _question++;
  });

  @override
  Widget build(BuildContext context) {
    final bg = _dark ? const Color(0xFF121020) : const Color(0xFFF7F4FB);
    final fg = _dark ? Colors.white : const Color(0xFF1E1B2E);
    return Theme(
      data: ThemeData(
        colorSchemeSeed: const Color(0xFF6D28D9),
        brightness: _dark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(title: const Text('Aurudo · fase 7 (laboratório)')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (label, clip) in const [
                  ('Idle', AurudoEClips.idle),
                  ('Aceno', AurudoEClips.greet),
                  ('Acerto', AurudoEClips.correct),
                  ('Erro', AurudoEClips.wrong),
                  ('Acolhimento', AurudoEClips.comfort),
                  ('Comemoração', AurudoEClips.celebrate),
                  ('Entrada lateral', AurudoEClips.entrance),
                  ('Entrada por baixo', AurudoEClips.entranceBottom),
                ])
                  FilledButton.tonal(
                    onPressed: () => setState(() => _play(clip)),
                    child: Text(label),
                  ),
                FilledButton(
                  onPressed: _toggleFarm,
                  child: Text(_farm ? 'Farm: sair' : 'Farm: entrar'),
                ),
                OutlinedButton(
                  onPressed: _stressTest,
                  child: const Text('Troca rápida ×24'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Claro')),
                    ButtonSegment(value: true, label: Text('Escuro')),
                  ],
                  selected: {_dark},
                  onSelectionChanged: (s) => setState(() => _dark = s.first),
                ),
                SegmentedButton<double>(
                  segments: const [
                    ButtonSegment(value: 96, label: Text('96')),
                    ButtonSegment(value: 140, label: Text('140')),
                    ButtonSegment(value: 200, label: Text('200')),
                  ],
                  selected: {_size},
                  onSelectionChanged: (s) => setState(() => _size = s.first),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'clipe: ${_stats.clip} · decodificação média ${_stats.avgDecodeMs.toStringAsFixed(2)} ms · '
              'pulados ${_stats.framesSkipped}${_stats.lastError.isEmpty ? '' : ' · ERRO: ${_stats.lastError}'}',
              style: TextStyle(color: fg.withValues(alpha: 0.7), fontSize: 12),
            ),
            const SizedBox(height: 16),
            // Questão simulada: o Aurudo ocupa uma coluna própria, nunca por cima do texto ou dos botões.
            LayoutBuilder(
              builder: (context, box) {
                final side = box.maxWidth >= 520;
                final mascot = SizedBox(
                  width: _size,
                  height: _size,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: _Confetti(
                          key: ValueKey(_confetti),
                          active: _confetti > 0,
                        ),
                      ),
                      AurudoClipPlayer(
                        controller: _c,
                        size: _size,
                        stats: _stats,
                      ),
                    ],
                  ),
                );
                final card = _QuestionCard(
                  number: _question,
                  picked: _picked,
                  onPick: _answer,
                  onNext: _next,
                );
                return side
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: card),
                          const SizedBox(width: 12),
                          mascot,
                        ],
                      )
                    : Column(
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: mascot,
                          ),
                          card,
                        ],
                      );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.picked,
    required this.onPick,
    required this.onNext,
  });

  final int number;
  final int? picked;
  final ValueChanged<int> onPick;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const options = ['12', '18', '24', '30'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Questão $number',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Um caderno custa R\$ 8 e uma caneta, R\$ 4. Quanto custam 2 cadernos e 2 canetas?',
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: picked == null
                        ? null
                        : i == 2
                        ? cs.primaryContainer
                        : i == picked
                        ? cs.errorContainer
                        : null,
                  ),
                  onPressed: () => onPick(i),
                  child: Text(
                    '${String.fromCharCode(65 + i)}) R\$ ${options[i]}',
                  ),
                ),
              ),
            FilledButton(
              onPressed: picked == null ? null : onNext,
              child: const Text('Próxima'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Partículas da comemoração: atrás do personagem e só nas laterais/base, nunca sobre o visor.
class _Confetti extends StatefulWidget {
  const _Confetti({required this.active, super.key});

  final bool active;

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _a.forward();
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? const SizedBox.shrink()
      : IgnorePointer(child: CustomPaint(painter: _ConfettiPainter(_a)));
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t) : super(repaint: t);

  final Animation<double> t;
  static const _colors = [
    Color(0xFF8B5CF6),
    Color(0xFF22D3EE),
    Color(0xFFF472B6),
    Color(0xFFFBBF24),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v == 0 || v == 1) return;
    final rng = Random(7);
    final paint = Paint();
    for (var i = 0; i < 18; i++) {
      // nasce nas laterais, na altura do tronco, e cai para fora: o visor (terço superior central) fica livre
      final left = i.isEven;
      final x0 = left ? 0.12 : 0.88;
      final vx = (left ? -1 : 1) * (0.15 + rng.nextDouble() * 0.35);
      final vy = -0.5 - rng.nextDouble() * 0.4;
      final p = Offset(x0 + vx * v, 0.62 + vy * v + 1.1 * v * v) * size.width;
      paint.color = _colors[i % _colors.length].withValues(alpha: 1 - v);
      canvas.drawRect(
        Rect.fromCenter(
          center: p,
          width: size.width * 0.03,
          height: size.width * 0.018,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
