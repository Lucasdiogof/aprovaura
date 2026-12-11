import 'package:material_ui/material_ui.dart';
import 'package:aura/features/aurudo_character/presentation/aurudo_clip_player.dart';
import 'package:aura/shared/widgets/aura/aurudo_illustration.dart';

/// Um personagem por vez, grande ou no tamanho real do app, para avaliar o modelo.
class AurudoCharacterView extends StatefulWidget {
  const AurudoCharacterView({super.key});

  @override
  State<AurudoCharacterView> createState() => _AurudoCharacterViewState();
}

enum _Model { a, c, d, d2, d3 }

const _labels = {
  _Model.a: 'A · ilustração',
  _Model.c: 'C · rig V3',
  _Model.d: 'D',
  _Model.d2: 'D2',
  _Model.d3: 'D3',
};

class _AurudoCharacterViewState extends State<AurudoCharacterView> {
  _Model _model = _Model.d2;
  bool _dark = false;

  /// null = grande (ocupa a área); senão o tamanho lógico usado no app.
  double? _appSize;
  AurudoClipController? _ctrl;

  AurudoDClip? get _family => switch (_model) {
    _Model.d => AurudoDClip.d,
    _Model.d2 => AurudoDClip.d2,
    _Model.d3 => AurudoDClip.d3,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _rebuild();
  }

  void _rebuild() {
    _ctrl?.dispose();
    final f = _family;
    _ctrl = switch (_model) {
      _Model.a => null,
      _Model.c => AurudoClipController(),
      _ => AurudoClipController(restClip: f!.idle, idleVariations: const []),
    };
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  void _act(String a) {
    final c = _ctrl;
    if (c == null) return;
    final f = _family;
    if (f == null) {
      c.play(switch (a) {
        'entrada' => AurudoClip.greet,
        'acerto' || 'conquista' => AurudoClip.correct,
        'acolhe' => AurudoClip.wrong,
        'farm' => AurudoClip.farmIn,
        _ => AurudoClip.idle,
      }, then: a == 'farm' ? const [AurudoClip.farmLoop] : const []);
      return;
    }
    c.play(switch (a) {
      'entrada' => f.entrance,
      'acerto' => f.celebrate,
      'conquista' => f.celebrateBig,
      'acolhe' => f.comfort,
      'farm' => f.farmIn,
      _ => f.idle,
    }, then: a == 'farm' ? [f.farmLoop] : const []);
  }

  @override
  Widget build(BuildContext context) {
    final bg = _dark ? const Color(0xFF141022) : const Color(0xFFF6F3FC);
    return Column(
      children: [
        Expanded(
          child: ColoredBox(
            color: bg,
            child: LayoutBuilder(
              builder: (context, box) {
                final size =
                    _appSize ??
                    (box.biggest.shortestSide * 0.92).clamp(120.0, 900.0);
                final ctrl = _ctrl;
                return Center(
                  child: ctrl == null
                      ? AurudoIllustration(pose: AurudoPose.neutral, size: size)
                      : AurudoClipPlayer(
                          key: ValueKey(_model),
                          controller: ctrl,
                          size: size,
                        ),
                );
              },
            ),
          ),
        ),
        Material(
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<_Model>(
                  segments: [
                    for (final m in _Model.values)
                      ButtonSegment(value: m, label: Text(_labels[m]!)),
                  ],
                  selected: {_model},
                  onSelectionChanged: (s) => setState(() {
                    _model = s.first;
                    _rebuild();
                  }),
                ),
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
                    ButtonSegment(value: 0, label: Text('Grande')),
                    ButtonSegment(value: 96, label: Text('App 96')),
                    ButtonSegment(value: 140, label: Text('App 140')),
                    ButtonSegment(value: 200, label: Text('App 200')),
                  ],
                  selected: {_appSize ?? 0},
                  onSelectionChanged: (s) =>
                      setState(() => _appSize = s.first == 0 ? null : s.first),
                ),
                for (final a in const [
                  'idle',
                  'entrada',
                  'acerto',
                  'conquista',
                  'acolhe',
                  'farm',
                ])
                  ActionChip(label: Text(a), onPressed: () => _act(a)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
