import 'dart:async';
import 'dart:convert';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/aurudo_character/domain/aurudo_reaction_policy.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_catalog.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_character.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';
import 'package:aura/features/aurudo_reaction/presentation/aura_particles.dart';

/// Piloto da fase 8 (laboratório, fora do app publicado): três cenas com o design system do
/// AprovAura e uma bancada de desempenho. Dados simulados; nenhum backend.
class AurudoPilotPage extends StatelessWidget {
  const AurudoPilotPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Aurudo · piloto'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Recepção'),
              Tab(text: 'Questões'),
              Tab(text: 'Conquista'),
              Tab(text: 'Bancada'),
            ],
          ),
        ),
        body: const TabBarView(
          physics: NeverScrollableScrollPhysics(),
          children: [_Welcome(), _Session(), _Achievement(), _Bench()],
        ),
      ),
    );
  }
}

AurudoClipController _newController() =>
    AurudoClipController(restClip: AurudoCatalog.idle, idleVariations: const [])
      ..crossfade = const Duration(milliseconds: 120);

// ---------------------------------------------------------------- Cena A — recepção

class _Welcome extends StatefulWidget {
  const _Welcome();

  @override
  State<_Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<_Welcome> {
  final _c = _newController();
  bool _textIn = false, _leaving = false, _gone = false;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _run() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    setState(() => _textIn = _leaving = _gone = false);
    _c.play(AurudoCatalog.entranceSide, then: const [AurudoCatalog.greet]);
    // o texto chega quando o aceno começa, não antes de o Aurudo estar em cena
    _timers.add(
      Timer(
        const Duration(milliseconds: 2600),
        () => mounted ? setState(() => _textIn = true) : null,
      ),
    );
  }

  void _start() {
    AurudoCatalog.play(_c, AurudoMove.farewell);
    _timers.add(
      Timer(
        const Duration(milliseconds: 1500),
        () => mounted ? setState(() => _leaving = true) : null,
      ),
    );
    _timers.add(
      Timer(
        const Duration(milliseconds: 2100),
        () => mounted ? setState(() => _gone = true) : null,
      ),
    );
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: AppSpacing.xxl,
      ),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AnimatedSlide(
                offset: _leaving ? const Offset(1.4, 0) : Offset.zero,
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeInCubic,
                child: _gone
                    ? const SizedBox(width: 220, height: 220)
                    : AurudoCharacter(controller: _c, size: 220),
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: _textIn ? 1 : 0,
            duration: const Duration(milliseconds: 400),
            child: AnimatedSlide(
              offset: _textIn ? Offset.zero : const Offset(0, .15),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              child: Column(
                children: [
                  Text(
                    'Oi! Eu sou o Aurudo.',
                    style: text.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Vou estudar com você e comemorar cada conquista.',
                    style: text.bodyLarge?.copyWith(
                      color: colors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _textIn ? _start : null,
                      child: const Text('Começar'),
                    ),
                  ),
                  TextButton(
                    onPressed: _run,
                    child: const Text('Repetir cena'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Cena B — sessão de questões

class _Session extends StatefulWidget {
  const _Session();

  @override
  State<_Session> createState() => _SessionState();
}

const _questions = [
  ('Qual é o resultado de 3/4 + 1/8?', ['5/8', '7/8', '4/12', '1'], 1),
  (
    'Qual organela é responsável pela respiração celular?',
    ['Ribossomo', 'Lisossomo', 'Mitocôndria', 'Complexo de Golgi'],
    2,
  ),
  (
    '“Os alunos chegaram cedo.” O sujeito da oração é:',
    ['Oculto', 'Os alunos', 'Indeterminado', 'Cedo'],
    1,
  ),
  (
    'Em que ano foi proclamada a República no Brasil?',
    ['1822', '1888', '1889', '1891'],
    2,
  ),
];

class _SessionState extends State<_Session> {
  final _c = _newController();
  final _policy = AurudoReactionPolicy(cooldown: const Duration(seconds: 15));
  int _q = 0, _done = 0, _burst = 0;
  int? _picked;
  bool _farming = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _answer(int i) {
    if (_picked != null) return;
    final right = i == _questions[_q % _questions.length].$3;
    setState(() {
      _picked = i;
      _done++;
    });
    final move = _policy.onAnswer(correct: right, now: DateTime.now());
    if (move == null || _farming) {
      return; // no modo foco o Aurudo segue farmando
    }
    AurudoCatalog.play(
      _c,
      move,
      cues: {
        if (move == AurudoMove.celebrate)
          0.3: () => mounted ? setState(() => _burst++) : null,
      },
    );
  }

  void _next() => setState(() {
    _picked = null;
    _q++;
  });

  void _toggleFarm() {
    setState(() => _farming = !_farming);
    AurudoCatalog.play(_c, _farming ? AurudoMove.farm : AurudoMove.rest);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final (question, options, right) = _questions[_q % _questions.length];
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: AppSpacing.lg,
      ),
      children: [
        // cabeçalho: progresso à esquerda, Aurudo pequeno à direita (não cobre nem empurra o conteúdo)
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Matemática · Revisão',
                    style: text.labelLarge?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: (_done % 10) / 10,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _policy.streak >= 2
                        ? 'Sequência: ${_policy.streak} acertos'
                        : ' ',
                    style: text.bodySmall?.copyWith(color: colors.auraViolet),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            SizedBox(
              width: 104,
              height: 104,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // partículas atrás do personagem: nunca sobre o visor
                  if (_burst > 0)
                    Positioned.fill(
                      key: ValueKey(_burst),
                      child: const AuraParticles(
                        style: AuraParticlesStyle.burst,
                        count: 10,
                      ),
                    ),
                  AurudoCharacter(controller: _c, size: 104),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Questão ${_q + 1}',
                  style: text.labelLarge?.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(question, style: text.titleMedium),
                const SizedBox(height: AppSpacing.lg),
                for (var i = 0; i < options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        side: BorderSide(
                          color: _picked == null
                              ? colors.border
                              : i == right
                              ? colors.success
                              : i == _picked
                              ? colors.error
                              : colors.border,
                          width: _picked != null && (i == right || i == _picked)
                              ? 2
                              : 1,
                        ),
                      ),
                      onPressed: () => _answer(i),
                      child: Text(
                        '${String.fromCharCode(65 + i)})  ${options[i]}',
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                // disponível assim que a resposta é marcada: nunca espera a animação
                FilledButton(
                  onPressed: _picked == null ? null : _next,
                  child: const Text('Próxima questão'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SwitchListTile(
          value: _farming,
          onChanged: (_) => _toggleFarm(),
          title: const Text('Modo foco (Aurudo farmando aura)'),
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Cena C — conquista

class _Achievement extends StatefulWidget {
  const _Achievement();

  @override
  State<_Achievement> createState() => _AchievementState();
}

class _AchievementState extends State<_Achievement>
    with SingleTickerProviderStateMixin {
  final _c = _newController();
  late final _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  int _burst = 0;
  bool _textIn = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _celebrate());
  }

  void _celebrate() {
    _t?.cancel();
    setState(() => _textIn = false);
    // partículas e aura saem com o pulo do clipe, não antes de o personagem estar na tela
    AurudoCatalog.play(
      _c,
      AurudoMove.celebrate,
      cues: {
        0.3: () {
          if (!mounted) return;
          setState(() => _burst++);
          _glow.forward(from: 0);
        },
      },
    );
    _t = Timer(
      const Duration(milliseconds: 500),
      () => mounted ? setState(() => _textIn = true) : null,
    );
  }

  @override
  void dispose() {
    _t?.cancel();
    _glow.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SizedBox(
                width: 240,
                height: 240,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    // aura atrás do corpo, centrada no tronco (abaixo do visor), some ao voltar ao repouso
                    AnimatedBuilder(
                      animation: _glow,
                      builder: (context, _) {
                        final v = Curves.easeOut.transform(
                          1 - (2 * _glow.value - 1).abs(),
                        );
                        return Transform.translate(
                          offset: const Offset(0, 40),
                          child: Container(
                            width: 220 + 60 * v,
                            height: 220 + 60 * v,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  colors.auraViolet.withValues(alpha: .35 * v),
                                  colors.auraCyan.withValues(alpha: .12 * v),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    Positioned.fill(
                      key: ValueKey(_burst),
                      child: const AuraParticles(
                        style: AuraParticlesStyle.burst,
                        count: 14,
                      ),
                    ),
                    AurudoCharacter(controller: _c, size: 220),
                  ],
                ),
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: _textIn ? 1 : 0,
            duration: const Duration(milliseconds: 450),
            child: Column(
              children: [
                Text(
                  'Conquista desbloqueada',
                  style: text.labelLarge?.copyWith(color: colors.auraViolet),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '7 dias seguidos de estudo!',
                  style: text.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '+120 de aura',
                  style: text.titleMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                OutlinedButton(
                  onPressed: _celebrate,
                  child: const Text('Ver de novo'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Bancada de desempenho

class _Bench extends StatefulWidget {
  const _Bench();

  @override
  State<_Bench> createState() => _BenchState();
}

class _BenchState extends State<_Bench> {
  AurudoClipController? _c;
  AurudoBackend? _backend;
  AurudoPlayerStats? _stats;
  double _size = 200;
  String _log = '';
  bool _running = false;

  Future<Map<String, Object>> _runOne(
    AurudoBackend backend,
    double size,
  ) async {
    final c = _newController();
    final stats = AurudoPlayerStats();
    final timings = <FrameTiming>[];
    void onTimings(List<FrameTiming> t) => timings.addAll(t);
    setState(() {
      _c = c;
      _backend = backend;
      _stats = stats;
      _size = size;
    });
    await Future<void>.delayed(const Duration(seconds: 2)); // carrega o idle
    SchedulerBinding.instance.addTimingsCallback(onTimings);
    final sw = Stopwatch()..start();
    const seq = [
      AurudoMove.greet,
      AurudoMove.correct,
      AurudoMove.comfort,
      AurudoMove.celebrate,
      AurudoMove.farm,
      AurudoMove.rest,
    ];
    for (var round = 0; round < 3; round++) {
      for (final m in seq) {
        AurudoCatalog.play(c, m);
        await Future<void>.delayed(
          Duration(milliseconds: m == AurudoMove.farm ? 2500 : 3400),
        );
      }
    }
    // troca rápida: 20 pedidos a cada 80 ms
    for (var i = 0; i < 20; i++) {
      AurudoCatalog.play(c, seq[i % seq.length]);
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
    AurudoCatalog.play(c, AurudoMove.rest);
    await Future<void>.delayed(const Duration(seconds: 2));
    final secs = sw.elapsedMilliseconds / 1000;
    SchedulerBinding.instance.removeTimingsCallback(onTimings);
    double ms(Duration d) => d.inMicroseconds / 1000;
    final raster = timings.map((t) => ms(t.rasterDuration)).toList()..sort();
    final build = timings.map((t) => ms(t.buildDuration)).toList()..sort();
    final total = timings.map((t) => ms(t.totalSpan)).toList()..sort();
    double p(List<double> l, double q) =>
        l.isEmpty ? 0 : l[((l.length - 1) * q).round()];
    final ff = [...stats.firstFrameMs]..sort();
    final r = <String, Object>{
      'backend': backend.name,
      'size_dp': size,
      'seconds': secs,
      'frames_presented': timings.length,
      'ui_fps': (timings.length / secs).toStringAsFixed(1),
      'jank_frames_over_16ms': timings
          .where((t) => ms(t.totalSpan) > 16.7)
          .length,
      'build_ms_p50_p90': [p(build, .5), p(build, .9)],
      'raster_ms_p50_p90_max': [
        p(raster, .5),
        p(raster, .9),
        raster.isEmpty ? 0 : raster.last,
      ],
      'frame_total_ms_p90': p(total, .9),
      'first_frame_ms_p50_p90_max': [
        p(ff, .5),
        p(ff, .9),
        ff.isEmpty ? 0 : ff.last,
      ],
      'clips_started': ff.length,
      'failures': stats.failures,
      'webp_frames_shown': stats.framesShown,
      'webp_frames_skipped': stats.framesSkipped,
      'last_error': stats.lastError,
    };
    setState(() {
      _c = null;
      _backend = null;
    });
    await Future<void>.delayed(const Duration(seconds: 2)); // descarte
    r['live_after_dispose'] = {
      'video_controllers': AurudoLiveResources.videoControllers,
      'webp_sources': AurudoLiveResources.webpSources,
    };
    c.dispose();
    return r;
  }

  Future<void> _runAll() async {
    setState(() {
      _running = true;
      _log = '';
    });
    for (final b in [AurudoBackend.stackedVideo, AurudoBackend.webp]) {
      for (final size in [140.0, 200.0]) {
        final r = await _runOne(b, size);
        final line = jsonEncode(r);
        debugPrint('AURUDO_BENCH $line');
        if (mounted) setState(() => _log += '$line\n\n');
      }
    }
    debugPrint('AURUDO_BENCH_DONE');
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = _c, b = _backend;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        FilledButton(
          onPressed: _running ? null : _runAll,
          child: Text(_running ? 'Medindo…' : 'Medir H.264 × WebP'),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 220,
          child: Center(
            child: c == null || b == null
                ? const Text('—')
                : AurudoCharacter(
                    key: ValueKey('$b$_size'),
                    controller: c,
                    backend: b,
                    size: _size,
                    stats: _stats,
                  ),
          ),
        ),
        SelectableText(
          _log,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
        ),
      ],
    );
  }
}
