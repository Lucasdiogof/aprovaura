import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Tela de abertura: o mesmo fundo e o mesmo símbolo (96 dp, centralizado) da
/// splash nativa, para a troca ser imperceptível, e estrelas de quatro pontas
/// que cintilam pela tela e um anel delas girando em volta do símbolo, como um loading. Com movimento reduzido, fica parada.
class AppSplash extends StatefulWidget {
  const AppSplash({super.key});

  static const background = Color(0xFF0B0F1A);

  @override
  State<AppSplash> createState() => _AppSplashState();
}

class _AppSplashState extends State<AppSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AprovAura',
      debugShowCheckedModeBanner: false,
      home: Builder(
        builder: (context) {
          final still = MediaQuery.disableAnimationsOf(context);
          if (still) _c.stop();
          return ColoredBox(
            color: AppSplash.background,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _StarsPainter(_c, still)),
                  ),
                ),
                Image.asset(
                  'lib/assets/branding/aprovaura_mark.png',
                  width: 96,
                  height: 96,
                  fit: BoxFit.contain,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Star {
  const _Star(this.x, this.y, this.size, this.phase, this.color);
  final double x; // fração da largura
  final double y; // fração da altura
  final double size; // dp
  final double phase; // 0..1
  final Color color;
}

const _violet = Color(0xFFB07CFF);
const _cyan = Color(0xFF4DE3FF);
const _white = Color(0xFFFFFFFF);
const _palette = [_violet, _cyan, _white];

// Estrelas soltas pela tela inteira, posições fixas (semente) para não mudar a cada abertura.
final _stars = () {
  final r = math.Random(7);
  final all = [
    for (var i = 0; i < 16; i++)
      _Star(
        r.nextDouble(),
        r.nextDouble(),
        2.5 + r.nextDouble() * 3.5,
        r.nextDouble(),
        _palette[r.nextInt(3)],
      ),
  ];
  // Tira a estrela parada colada no anel, embaixo à esquerda do símbolo.
  return all..removeAt(6);
}();

const _orbitCount = 7;
const _orbitRadius = 90.0;

class _StarsPainter extends CustomPainter {
  _StarsPainter(this.t, this.still) : super(repaint: t);
  final Animation<double> t;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in _stars) {
      final p = still ? 0.7 : (t.value + s.phase) % 1;
      final a = still ? 0.8 : math.pow(math.sin(p * math.pi), 2).toDouble();
      if (a < 0.02) continue;
      _star(
        canvas,
        Offset(s.x * size.width, s.y * size.height),
        s.size * (0.55 + 0.45 * a),
        s.color,
        a,
      );
    }
    // Anel de estrelas girando em volta do símbolo, com cauda que some (como um loading).
    final centre = size.center(Offset.zero);
    final spin = still ? 0.0 : t.value * 2 * math.pi * 2; // 2 voltas por ciclo
    for (var i = 0; i < _orbitCount; i++) {
      final tail = (i + 1) / _orbitCount; // 0.1 (cauda) .. 1 (cabeça)
      final ang = spin - i * (2 * math.pi / _orbitCount) * 0.8;
      _star(
        canvas,
        centre + Offset(math.cos(ang), math.sin(ang)) * _orbitRadius,
        3 + 7 * tail,
        i.isEven ? _cyan : _violet,
        still ? 0.8 : 0.15 + 0.85 * tail,
      );
    }
  }

  void _star(Canvas canvas, Offset pos, double r, Color c, double a) {
    final path = Path()
      ..moveTo(pos.dx, pos.dy - r)
      ..quadraticBezierTo(pos.dx, pos.dy, pos.dx + r, pos.dy)
      ..quadraticBezierTo(pos.dx, pos.dy, pos.dx, pos.dy + r)
      ..quadraticBezierTo(pos.dx, pos.dy, pos.dx - r, pos.dy)
      ..quadraticBezierTo(pos.dx, pos.dy, pos.dx, pos.dy - r);
    canvas.drawCircle(
      pos,
      r * 1.6,
      Paint()
        ..color = c.withValues(alpha: 0.12 * a)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r),
    );
    canvas.drawPath(path, Paint()..color = c.withValues(alpha: a));
  }

  @override
  bool shouldRepaint(_StarsPainter old) => old.still != still;
}
