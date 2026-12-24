import 'dart:math' as math;

import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/l10n/flashcard_strings.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_cubit.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_spacing.dart';

/// Resultado da sessão: só números da própria sessão.
class FlashcardFinishedView extends StatelessWidget {
  const FlashcardFinishedView({
    super.key,
    required this.state,
    required this.t,
    required this.onContinue,
    required this.onBack,
    this.scopeTitle,
  });
  final FlashcardSessionFinished state;
  final FlashcardStrings t;
  final VoidCallback onContinue, onBack;
  final String? scopeTitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = state.summary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    Color gradeColor(FlashcardGrade g) => switch (g) {
      FlashcardGrade.again => c.error,
      FlashcardGrade.hard => c.warning,
      FlashcardGrade.good => c.success,
      FlashcardGrade.easy =>
        dark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
    };
    final top = s.grades.values.fold(0, math.max);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: _Celebration()),
          const SizedBox(height: 16),
          Text(
            t.wellDone,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.wellDoneBody,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.textSecondary, height: 1.4),
          ),
          if (scopeTitle != null) ...[
            const SizedBox(height: 6),
            Text(
              scopeTitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _Stat(t.cardsStudiedLabel, s.studied)),
              const SizedBox(width: 10),
              Expanded(child: _Stat(t.learnedNow, s.learned)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Stat(t.newLabel, s.newCards, small: true)),
              const SizedBox(width: 10),
              Expanded(child: _Stat(t.reviewedLabel, s.reviewed, small: true)),
              if (s.duration != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _Stat(
                    t.timeLabel,
                    null,
                    text: t.duration(s.duration!),
                    small: true,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.howYouDid,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final g in FlashcardGrade.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          child: Text(
                            t.grade(g),
                            style: TextStyle(
                              fontSize: 13,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: top == 0 ? 0 : s.grades[g]! / top,
                              minHeight: 7,
                              color: gradeColor(g),
                              backgroundColor: c.border.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${s.grades[g]}',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (state.canContinue == true) ...[
            AppActionWidth(
              child: AppButton(
                label: t.continueStudying,
                onPressed: onContinue,
              ),
            ),
            const SizedBox(height: 8),
          ],
          AppActionWidth(
            child: OutlinedButton(
              onPressed: onBack,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: Text(t.backToSubject),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.text, this.small = false});
  final String label;
  final int? value;
  final String? text;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            text ?? '$value',
            style: TextStyle(
              fontSize: small ? 18 : 28,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Selo de conclusão: entra com um leve "pop", anéis suaves e faíscas curtas.
/// Sem movimento reduzido ele aparece já parado.
class _Celebration extends StatefulWidget {
  const _Celebration();
  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.value = 1;
    } else if (!_c.isCompleted && !_c.isAnimating) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      image: true,
      child: SizedBox(
        width: 150,
        height: 150,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) {
            final pop = Curves.elasticOut.transform(
              (_c.value / 0.7).clamp(0.0, 1.0),
            );
            return CustomPaint(
              painter: _RaysPainter(_c.value, c.primary, c.warning),
              child: Center(
                child: Transform.scale(
                  scale: pop,
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: c.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: c.primary.withValues(alpha: 0.35),
                          blurRadius: 24,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 46,
                      color: c.onPrimary,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.t, this.color, this.spark);
  final double t;
  final Color color, spark;

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero);
    final p = Curves.easeOutCubic.transform(
      ((t - 0.25) / 0.75).clamp(0.0, 1.0),
    );
    final fade = (1 - (t - 0.6).clamp(0.0, 0.4) / 0.4 * 0.35);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color.withValues(alpha: 0.18 * (1 - p * 0.4));
    canvas.drawCircle(o, 46 + 20 * p, ring);
    canvas.drawCircle(o, 46 + 8 * p, ring);
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 + 0.3;
      final r0 = 52 + 8 * p, r1 = r0 + (i.isEven ? 10 : 5) * p;
      final dot = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = i.isEven ? 3 : 2.2
        ..color = (i % 3 == 0 ? spark : color).withValues(alpha: p * fade);
      canvas.drawLine(
        o + Offset(math.cos(a) * r0, math.sin(a) * r0),
        o + Offset(math.cos(a) * r1, math.sin(a) * r1),
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.t != t;
}
