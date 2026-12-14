import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Ilustrações originais dos cards de prática da Home, desenhadas em vetor:
/// mesma grade, mesmos cantos arredondados e a mesma paleta da marca.
/// Todas desenham em um quadrado [size] x [size].
class PracticeIllustration extends StatelessWidget {
  const PracticeIllustration({
    required this.painter,
    required this.size,
    super.key,
  });

  final CustomPainter painter;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: painter),
    ),
  );
}

void _sparkle(Canvas canvas, Offset c, double r, Color color) {
  final p = Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r);
  canvas.drawPath(p, Paint()..color = color);
}

/// Prática rápida: raio dentro de um anel de progresso, com linhas de velocidade.
class QuickPracticePainter extends CustomPainter {
  const QuickPracticePainter({required this.accent});
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s * .54, s * .52);
    final ring = Rect.fromCircle(center: c, radius: s * .38);
    canvas.drawArc(
      ring,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .07
        ..color = Colors.white.withValues(alpha: .18),
    );
    canvas.drawArc(
      ring,
      -math.pi * .65,
      math.pi * 1.45,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * .07
        ..color = accent,
    );
    // Linhas de velocidade à esquerda.
    final line = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * .035
      ..color = Colors.white.withValues(alpha: .55);
    canvas
      ..drawLine(Offset(s * .02, s * .38), Offset(s * .16, s * .38), line)
      ..drawLine(Offset(s * .0, s * .52), Offset(s * .12, s * .52), line)
      ..drawLine(Offset(s * .04, s * .66), Offset(s * .18, s * .66), line);
    // Raio.
    final bolt = Path()
      ..moveTo(s * .62, s * .22)
      ..lineTo(s * .38, s * .56)
      ..lineTo(s * .52, s * .56)
      ..lineTo(s * .44, s * .82)
      ..lineTo(s * .70, s * .45)
      ..lineTo(s * .55, s * .45)
      ..close();
    canvas
      ..drawPath(
        bolt.shift(Offset(0, s * .02)),
        Paint()
          ..color = Colors.black.withValues(alpha: .18)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .03),
      )
      ..drawPath(
        bolt,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Colors.white.withValues(alpha: .86)],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        bolt,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = s * .02
          ..color = Colors.white,
      );
    _sparkle(canvas, Offset(s * .9, s * .2), s * .07, Colors.white);
    _sparkle(canvas, Offset(s * .84, s * .84), s * .045, accent);
  }

  @override
  bool shouldRepaint(QuickPracticePainter old) => old.accent != accent;
}

/// Revisar erros: degraus de evolução e um selo de conquista (sem culpa).
class ErrorsRecoveryPainter extends CustomPainter {
  const ErrorsRecoveryPainter({required this.color, required this.face});
  final Color color;
  final Color face;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    const heights = [.30, .48, .68];
    for (var i = 0; i < 3; i++) {
      final left = s * (.10 + i * .25);
      final h = s * heights[i];
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, s * .88 - h, s * .20, h),
        Radius.circular(s * .07),
      );
      canvas.drawRRect(
        r,
        Paint()..color = color.withValues(alpha: .35 + i * .27),
      );
    }
    // Seta de evolução subindo por cima dos degraus.
    final arrow = Path()
      ..moveTo(s * .12, s * .46)
      ..quadraticBezierTo(s * .40, s * .40, s * .62, s * .22);
    canvas.drawPath(
      arrow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * .04
        ..color = color.withValues(alpha: .55),
    );
    // Selo com check.
    final badge = Offset(s * .78, s * .24);
    canvas
      ..drawCircle(badge, s * .17, Paint()..color = face)
      ..drawCircle(badge, s * .14, Paint()..color = color);
    final check = Path()
      ..moveTo(badge.dx - s * .06, badge.dy + s * .005)
      ..lineTo(badge.dx - s * .015, badge.dy + s * .05)
      ..lineTo(badge.dx + s * .07, badge.dy - s * .05);
    canvas.drawPath(
      check,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = s * .045
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(ErrorsRecoveryPainter old) =>
      old.color != color || old.face != face;
}

/// Flashcards: três cartões sobrepostos, com sombra e profundidade, e o selo
/// de revisão espaçada (setas circulares).
class FlashcardStackPainter extends CustomPainter {
  const FlashcardStackPainter({
    required this.violet,
    required this.cyan,
    required this.face,
    required this.ink,
  });
  final Color violet;
  final Color cyan;
  final Color face;
  final Color ink;

  void _card(
    Canvas canvas,
    Size size, {
    required Offset center,
    required double angle,
    required Paint fill,
    bool detail = false,
  }) {
    final s = size.width;
    final w = s * .50;
    final h = s * .64;
    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      Radius.circular(s * .08),
    );
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle)
      ..drawRRect(
        r.shift(Offset(0, s * .03)),
        Paint()
          ..color = Colors.black.withValues(alpha: .22)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .035),
      )
      ..drawRRect(r, fill);
    if (detail) {
      final line = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * .04
        ..color = ink.withValues(alpha: .22);
      canvas
        ..drawLine(Offset(-w * .32, -h * .22), Offset(w * .12, -h * .22), line)
        ..drawLine(Offset(-w * .32, -h * .08), Offset(w * .30, -h * .08), line)
        ..drawLine(Offset(-w * .32, h * .06), Offset(w * .02, h * .06), line);
      _sparkle(canvas, Offset(w * .22, h * .27), s * .07, violet);
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    _card(
      canvas,
      size,
      center: Offset(s * .31, s * .50),
      angle: -.34,
      fill: Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [violet, Color.lerp(violet, Colors.black, .25)!],
        ).createShader(rect),
    );
    _card(
      canvas,
      size,
      center: Offset(s * .69, s * .47),
      angle: .32,
      fill: Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cyan, Color.lerp(cyan, violet, .45)!],
        ).createShader(rect),
    );
    _card(
      canvas,
      size,
      center: Offset(s * .50, s * .54),
      angle: -.03,
      fill: Paint()..color = face,
      detail: true,
    );
    // Selo de revisão espaçada.
    final b = Offset(s * .80, s * .82);
    canvas
      ..drawCircle(b, s * .15, Paint()..color = violet)
      ..drawCircle(
        b,
        s * .15,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .02
          ..color = face,
      );
    final arc = Rect.fromCircle(center: b, radius: s * .07);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * .03
      ..color = Colors.white;
    canvas
      ..drawArc(arc, -.5, math.pi * .85, false, stroke)
      ..drawArc(arc, math.pi - .5, math.pi * .85, false, stroke);
    // Pontas de seta no fim de cada arco.
    for (final a in [-.5 + math.pi * .85, math.pi - .5 + math.pi * .85]) {
      final tip = b + Offset(math.cos(a), math.sin(a)) * (s * .07);
      final dir = Offset(-math.sin(a), math.cos(a));
      final n = Offset(math.cos(a), math.sin(a));
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx + dir.dx * s * .04, tip.dy + dir.dy * s * .04)
          ..lineTo(tip.dx + n.dx * s * .035, tip.dy + n.dy * s * .035)
          ..lineTo(tip.dx - n.dx * s * .035, tip.dy - n.dy * s * .035)
          ..close(),
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(FlashcardStackPainter old) =>
      old.violet != violet ||
      old.cyan != cyan ||
      old.face != face ||
      old.ink != ink;
}

/// Montar simulado: prova com questões marcadas e um lápis.
class MockExamPainter extends CustomPainter {
  const MockExamPainter({required this.color, required this.face});
  final Color color;
  final Color face;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paper = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * .14, s * .10, s * .58, s * .78),
      Radius.circular(s * .09),
    );
    canvas
      ..drawRRect(
        paper.shift(Offset(0, s * .03)),
        Paint()
          ..color = Colors.black.withValues(alpha: .14)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .03),
      )
      ..drawRRect(paper, Paint()..color = face)
      ..drawRRect(
        paper,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .02
          ..color = color.withValues(alpha: .35),
      );
    final line = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * .04
      ..color = color.withValues(alpha: .28);
    for (var i = 0; i < 3; i++) {
      final y = s * (.30 + i * .17);
      canvas
        ..drawCircle(
          Offset(s * .26, y),
          s * .04,
          Paint()..color = i == 0 ? color : color.withValues(alpha: .28),
        )
        ..drawLine(Offset(s * .38, y), Offset(s * (.60 - i * .04), y), line);
    }
    // Lápis.
    canvas
      ..save()
      ..translate(s * .74, s * .62)
      ..rotate(.62);
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(-s * .05, -s * .30, s * .10, s * .46),
      Radius.circular(s * .03),
    );
    canvas.drawRRect(body, Paint()..color = color);
    final tip = Path()
      ..moveTo(-s * .05, s * .16)
      ..lineTo(s * .05, s * .16)
      ..lineTo(0, s * .27)
      ..close();
    canvas
      ..drawPath(tip, Paint()..color = face)
      ..drawPath(
        tip,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .02
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(MockExamPainter old) =>
      old.color != color || old.face != face;
}
