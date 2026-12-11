import 'dart:async';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_lab/aurudo_character_view.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';
import 'package:aura/features/aurudo_lab/aurudo_interaction_demo.dart';
import 'package:aura/features/aurudo_reaction/domain/entities/aurudo_reaction_type.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_farm_hands_animation.dart';
import 'package:aura/features/aurudo_reaction/presentation/aurudo_mascot_view.dart';
import 'package:aura/shared/widgets/aura/aurudo_illustration.dart';

/// Laboratório interno do Aurudo 2.0: compara o motor atual (A), os clipes do
/// rig V3 (C) e o Aurudo 3D articulado (D), e mostra a demo de interação.
class AurudoLabPage extends StatelessWidget {
  const AurudoLabPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Aurudo Lab'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Comparar A × C × D × D2 × D3'),
              Tab(text: 'Entrada e interação'),
              Tab(text: 'Personagem'),
            ],
          ),
        ),
        body: const TabBarView(
          physics: NeverScrollableScrollPhysics(),
          children: [
            _CompareTab(),
            AurudoInteractionDemo(),
            AurudoCharacterView(),
          ],
        ),
      ),
    );
  }
}

enum _Action { idle, greet, correct, special, wrong, farm, farmStop, sequence }

extension on _Action {
  String get label => switch (this) {
    _Action.idle => 'Idle',
    _Action.greet => 'Aparição + aceno',
    _Action.correct => 'Acertou',
    _Action.special => 'Conquista especial',
    _Action.wrong => 'Errou (acolhe)',
    _Action.farm => 'Farmar aura',
    _Action.farmStop => 'Parar farm',
    _Action.sequence => 'Sequência sem cortes',
  };
}

enum _Bg { light, dark, checker }

const _modelNames = ['3D articulado', 'fidelidade', 'híbrido IA'];

class _CompareTab extends StatefulWidget {
  const _CompareTab();

  @override
  State<_CompareTab> createState() => _CompareTabState();
}

class _CompareTabState extends State<_CompareTab> {
  final _c = AurudoClipController();
  final _stats = AurudoPlayerStats();
  final _ds = [
    for (final m in AurudoDClip.models)
      AurudoClipController(restClip: m.idle, idleVariations: const []),
  ];
  final _dStats = [for (final _ in AurudoDClip.models) AurudoPlayerStats()];

  void _playD(
    AurudoClip Function(AurudoDClip m) first, [
    List<AurudoClip> Function(AurudoDClip m)? then,
  ]) {
    for (var i = 0; i < _ds.length; i++) {
      final m = AurudoDClip.models[i];
      _ds[i].play(first(m), then: then?.call(m) ?? const []);
    }
  }

  final _fps = _FpsMeter();
  _Action _action = _Action.idle;
  int _replay = 0;
  double _size = 200;
  double _speed = 1;
  bool _paused = false;
  _Bg _bg = _Bg.light;
  Timer? _ui;

  @override
  void initState() {
    super.initState();
    unawaited(precacheAurudoClips());
    for (final m in AurudoDClip.models) {
      unawaited(precacheAurudoClips(m.all));
    }
    _fps.start();
    _ui = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ui?.cancel();
    _fps.stop();
    timeDilation = 1;
    _c.dispose();
    for (final d in _ds) {
      d.dispose();
    }
    super.dispose();
  }

  void _run(_Action a) {
    setState(() {
      _action = a;
      _replay++;
    });
    switch (a) {
      case _Action.idle:
        _c.play(AurudoClip.idle);
        _playD((m) => m.idle);
      case _Action.greet:
        _c.play(AurudoClip.greet);
        _playD((m) => m.entrance);
      case _Action.correct:
        _c.play(AurudoClip.correct);
        _playD((m) => m.celebrate);
      case _Action.special:
        _c.play(AurudoClip.correct);
        _playD((m) => m.celebrateBig);
      case _Action.wrong:
        _c.play(AurudoClip.wrong);
        _playD((m) => m.comfort);
      case _Action.farm:
        _c.play(AurudoClip.farmIn, then: [AurudoClip.farmLoop]);
        _playD((m) => m.farmIn, (m) => [m.farmLoop]);
      case _Action.farmStop:
        _c.play(AurudoClip.farmOut);
        _playD((m) => m.farmOut);
      case _Action.sequence:
        _c.play(
          AurudoClip.greet,
          then: [
            AurudoClip.correct,
            AurudoClip.wrong,
            AurudoClip.farmIn,
            AurudoClip.farmLoop,
          ],
        );
        _playD(
          (m) => m.entrance,
          (m) => [m.celebrate, m.comfort, m.celebrateBig, m.farmIn, m.farmLoop],
        );
    }
  }

  Widget _current() {
    final key = ValueKey(_replay);
    return switch (_action) {
      _Action.idle || _Action.greet || _Action.sequence => AurudoIllustration(
        key: key,
        pose: AurudoPose.neutral,
        size: _size,
      ),
      _Action.correct || _Action.special => AurudoMascotView(
        key: key,
        type: AurudoReactionType.great,
        size: _size,
      ),
      _Action.wrong => AurudoMascotView(
        key: key,
        type: AurudoReactionType.encourage,
        size: _size,
      ),
      _Action.farm || _Action.farmStop => AurudoFarmHandsAnimation(
        key: key,
        size: _size,
        loop: _action == _Action.farm,
      ),
    };
  }

  BoxDecoration get _bgDecoration => switch (_bg) {
    _Bg.light => const BoxDecoration(color: Color(0xFFF6F3FC)),
    _Bg.dark => const BoxDecoration(color: Color(0xFF141022)),
    _Bg.checker => const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFFDDDDDD), Color(0xFFFFFFFF)],
        stops: [0.5, 0.5],
        tileMode: TileMode.repeated,
        begin: Alignment.topLeft,
        end: Alignment(-0.92, -0.92),
      ),
    ),
  };

  Widget _panel(String title, String subtitle, Widget child) {
    final dark = _bg == _Bg.dark;
    return Expanded(
      child: DecoratedBox(
        decoration: _bgDecoration,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: dark ? Colors.white : const Color(0xFF2E1065),
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: dark ? Colors.white70 : Colors.black54,
              ),
            ),
            Expanded(child: Center(child: child)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final perf =
        'UI ${_fps.fps.toStringAsFixed(0)} fps · build ${_fps.buildMs.toStringAsFixed(1)} ms · '
        'raster ${_fps.rasterMs.toStringAsFixed(1)} ms\n'
        'C: ${_stats.clip} · espera ${_stats.avgDecodeMs.toStringAsFixed(2)} ms/quadro · '
        'quadros ${_stats.framesShown} · pulados ${_stats.framesSkipped}\n'
        '${[for (var i = 0; i < _ds.length; i++) '${AurudoDClip.models[i].label}: ${_dStats[i].clip} · espera ${_dStats[i].avgDecodeMs.toStringAsFixed(2)} ms · pulados ${_dStats[i].framesSkipped}${_dStats[i].lastError.isEmpty ? '' : ' (indisponível)'}'].join('  |  ')}'
        '${_stats.lastError.isEmpty ? '' : '\nerro C: ${_stats.lastError}'}'
        '';
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              _panel(
                'A · motor atual',
                'poses inteiras + transform',
                _current(),
              ),
              _panel(
                'C · rig V3 pré-renderizado',
                'WebP alfa 60 fps, fila + fade 100 ms',
                AurudoClipPlayer(controller: _c, size: _size, stats: _stats),
              ),
              for (var i = 0; i < _ds.length; i++)
                _panel(
                  '${AurudoDClip.models[i].label} · ${_modelNames[i]}',
                  'Blender, mesmo rig, 60 fps',
                  AurudoClipPlayer(
                    controller: _ds[i],
                    size: _size,
                    stats: _dStats[i],
                  ),
                ),
            ],
          ),
        ),
        Material(
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final a in _Action.values)
                      ChoiceChip(
                        label: Text(a.label),
                        selected: _action == a,
                        onSelected: (_) => _run(a),
                      ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: _paused ? 'Continuar' : 'Pausar',
                      icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                      onPressed: () {
                        setState(() => _paused = !_paused);
                        _c.setPaused(_paused);
                        for (final d in _ds) {
                          d.setPaused(_paused);
                        }
                      },
                    ),
                    IconButton(
                      tooltip: 'Replay',
                      icon: const Icon(Icons.replay),
                      onPressed: () => _run(_action),
                    ),
                    const Text('Loop'),
                    Switch(
                      value: _c.repeat,
                      onChanged: (v) => setState(() {
                        _c.repeat = v;
                        for (final d in _ds) {
                          d.repeat = v;
                        }
                      }),
                    ),
                    const Spacer(),
                    SegmentedButton<_Bg>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: _Bg.light, label: Text('Claro')),
                        ButtonSegment(value: _Bg.dark, label: Text('Escuro')),
                        ButtonSegment(value: _Bg.checker, label: Text('Alfa')),
                      ],
                      selected: {_bg},
                      onSelectionChanged: (s) => setState(() => _bg = s.first),
                    ),
                  ],
                ),
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text('Velocidade ${_speed.toStringAsFixed(2)}x'),
                    ),
                    Expanded(
                      child: Slider(
                        value: _speed,
                        min: 0.1,
                        max: 2,
                        divisions: 19,
                        onChanged: (v) {
                          setState(() => _speed = v);
                          // Afeta A e C igualmente (os dois usam Ticker).
                          timeDilation = 1 / v;
                        },
                      ),
                    ),
                    SizedBox(
                      width: 90,
                      child: Text('Tamanho ${_size.round()}'),
                    ),
                    Expanded(
                      child: Slider(
                        value: _size,
                        min: 72,
                        max: 320,
                        onChanged: (v) => setState(() => _size = v),
                      ),
                    ),
                  ],
                ),
                Text(perf, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Mede FPS e tempos de build/raster pelos [FrameTiming] do engine.
class _FpsMeter {
  final List<FrameTiming> _window = [];
  double fps = 0, buildMs = 0, rasterMs = 0;

  void start() => SchedulerBinding.instance.addTimingsCallback(_onTimings);

  void stop() => SchedulerBinding.instance.removeTimingsCallback(_onTimings);

  void _onTimings(List<FrameTiming> timings) {
    _window.addAll(timings);
    final now = timings.last.timestampInMicroseconds(FramePhase.rasterFinish);
    _window.removeWhere(
      (t) => now - t.timestampInMicroseconds(FramePhase.rasterFinish) > 1e6,
    );
    fps = _window.length.toDouble();
    buildMs =
        _window.fold<double>(0, (s, t) => s + t.buildDuration.inMicroseconds) /
        _window.length /
        1000;
    rasterMs =
        _window.fold<double>(0, (s, t) => s + t.rasterDuration.inMicroseconds) /
        _window.length /
        1000;
  }
}
