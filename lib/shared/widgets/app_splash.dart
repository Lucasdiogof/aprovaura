import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Tela de abertura: o mesmo fundo e o mesmo símbolo (96 dp, centralizado) da
/// splash nativa, para a troca ser imperceptível, e estrelas de quatro pontas
/// que cintilam ao redor. Sem movimento reduzido, fica parada.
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
  const _Star(this.angle, this.radius, this.size, this.phase, this.color);
  final double angle; // rad
  final double radius; // dp a partir do centro
  final double size; // dp
  final double phase; // 0..1
  final Color color;
}

const _violet = Color(0xFFB07CFF);
const _cyan = Color(0xFF4DE3FF);
const _white = Color(0xFFFFFFFF);

final _stars = <_Star>[
  for (var i = 0; i < 16; i++)
    _Star(
      i * 2.399963 + 0.4, // ângulo áureo: espalha sem formar padrão
      78 + (i * 37 % 100).toDouble() + (i.isEven ? 14 : 0),
      4.0 + (i * 5 % 9),
      (i * 0.137) % 1,
      [_violet, _cyan, _white][i % 3],
    ),
];

class _StarsPainter extends CustomPainter {
  _StarsPainter(this.t, this.still) : super(repaint: t);
  final Animation<double> t;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    for (final s in _stars) {
      final p = still ? 0.7 : (t.value + s.phase) % 1;
      // sobe e desce suavemente: 0 -> 1 -> 0 por ciclo
      final a = still ? 0.8 : math.pow(math.sin(p * math.pi), 2).toDouble();
      if (a < 0.02) continue;
      final pos =
          centre + Offset(math.cos(s.angle), math.sin(s.angle)) * s.radius;
      final r = s.size * (0.55 + 0.45 * a);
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
          ..color = s.color.withValues(alpha: 0.12 * a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r),
      );
      canvas.drawPath(path, Paint()..color = s.color.withValues(alpha: a));
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => old.still != still;
}
