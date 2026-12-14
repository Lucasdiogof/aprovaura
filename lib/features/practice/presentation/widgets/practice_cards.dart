import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/practice/presentation/widgets/practice_illustrations.dart';

/// Qual atalho recebe o destaque sutil (borda e seta preenchida). As posições
/// nunca mudam: só o destaque acompanha o contexto do aluno.
enum PracticeFocus { quick, errors, flashcards }

Color _face(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? context.colors.surfaceElevated
    : Colors.white;

class _Tap extends StatelessWidget {
  const _Tap({
    required this.onTap,
    required this.radius,
    required this.child,
    this.label,
  });
  final VoidCallback onTap;
  final double radius;
  final Widget child;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: child,
      ),
    ),
  );
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.filled});
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? c.primaryFill : c.primary.withValues(alpha: .12),
      ),
      child: Icon(
        Icons.arrow_forward_rounded,
        size: 18,
        color: filled ? c.onPrimary : c.primary,
      ),
    );
  }
}

BoxDecoration _bannerDecoration(
  BuildContext context, {
  required Color tint,
  required bool focused,
}) {
  final c = context.colors;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(24),
    color: Color.alphaBlend(tint.withValues(alpha: .09), c.surface),
    border: Border.all(
      color: focused ? c.primary.withValues(alpha: .75) : c.border,
      width: focused ? 1.6 : 1,
    ),
  );
}

/// Prática rápida: o card de destaque, na cor da marca.
class PracticeHeroCard extends StatelessWidget {
  const PracticeHeroCard({
    required this.title,
    required this.body,
    required this.cta,
    required this.onTap,
    super.key,
  });
  final String title;
  final String body;
  final String cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            c.primaryFill,
            Color.lerp(c.primaryFill, Colors.black, .30)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: c.primaryFill.withValues(alpha: .28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: _Tap(
        onTap: onTap,
        radius: 28,
        label: '$title. $body',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 14, 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      body,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .88),
                        fontSize: 13.5,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            cta,
                            style: TextStyle(
                              color: Color.lerp(
                                c.primaryFill,
                                Colors.black,
                                .2,
                              ),
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 17,
                            color: Color.lerp(c.primaryFill, Colors.black, .2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PracticeIllustration(
                size: 118,
                painter: QuickPracticePainter(accent: c.auraCyan),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Revisar erros: a quantidade real em destaque, tom positivo.
class ErrorsBanner extends StatelessWidget {
  const ErrorsBanner({
    required this.title,
    required this.tagline,
    required this.onTap,
    required this.focused,
    this.count,
    this.unit,
    this.allClearTitle,
    this.allClearBody,
    super.key,
  });
  final String title;
  final String tagline;
  final VoidCallback onTap;
  final bool focused;

  /// Null enquanto desconhecida (falha ou carregando): sem número inventado.
  final int? count;
  final String? unit;
  final String? allClearTitle;
  final String? allClearBody;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = count;
    final clear = n == 0;
    return DecoratedBox(
      decoration: _bannerDecoration(context, tint: c.success, focused: focused),
      child: _Tap(
        onTap: onTap,
        radius: 24,
        label: [
          title,
          if (n != null && n > 0) '$n $unit' else if (clear) allClearTitle,
        ].join('. '),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: c.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (n != null && n > 0)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$n',
                            style: TextStyle(
                              color: c.textPrimary,
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              unit ?? '',
                              style: TextStyle(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      )
                    else if (clear)
                      Text(
                        allClearTitle ?? '',
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      clear ? (allClearBody ?? tagline) : tagline,
                      style: TextStyle(
                        color: c.textSecondary,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PracticeIllustration(
                    size: 76,
                    painter: ErrorsRecoveryPainter(
                      color: c.success,
                      face: _face(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _Arrow(filled: focused),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flashcards: a novidade principal, com cartões sobrepostos e revisão espaçada.
class FlashcardsBanner extends StatelessWidget {
  const FlashcardsBanner({
    required this.title,
    required this.tagline,
    required this.onTap,
    required this.focused,
    required this.loading,
    this.status,
    this.highlight = false,
    super.key,
  });
  final String title;
  final String tagline;
  final VoidCallback onTap;
  final bool focused;
  final bool loading;

  /// Linha de estado com número real ("12 cartões para revisar hoje") ou o
  /// estado vazio/em dia; null quando o plano não permite saber.
  final String? status;

  /// Há revisões pendentes: o estado ganha a cor da marca.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: _bannerDecoration(
        context,
        tint: c.auraCyan,
        focused: focused,
      ),
      child: _Tap(
        onTap: onTap,
        radius: 24,
        label: [title, ?status].join('. '),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tagline,
                      style: TextStyle(
                        color: c.textSecondary,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (loading)
                      Container(
                        width: 130,
                        height: 12,
                        decoration: BoxDecoration(
                          color: c.border,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      )
                    else if (status != null)
                      Text(
                        status!,
                        style: TextStyle(
                          color: highlight ? c.primary : c.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PracticeIllustration(
                    size: 104,
                    painter: FlashcardStackPainter(
                      violet: c.auraViolet,
                      cyan: c.auraCyan,
                      face: _face(context),
                      ink: c.textPrimary,
                    ),
                  ),
                  _Arrow(filled: focused),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Montar simulado: destaque intermediário, linha única.
class MockExamCard extends StatelessWidget {
  const MockExamCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: c.surface,
        border: Border.all(color: c.border),
      ),
      child: _Tap(
        onTap: onTap,
        radius: 22,
        label: '$title. $subtitle',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: c.primary.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: PracticeIllustration(
                  size: 64,
                  painter: MockExamPainter(
                    color: c.primary,
                    face: _face(context),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.textSecondary,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Favoritos: a opção mais discreta, compacta.
class FavoritesCard extends StatelessWidget {
  const FavoritesCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Tap(
      onTap: onTap,
      radius: 18,
      label: '$title. $subtitle',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: c.surface,
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Icon(Icons.bookmark_rounded, size: 22, color: c.warning),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                color: c.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: c.textSecondary, fontSize: 12.5),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}
