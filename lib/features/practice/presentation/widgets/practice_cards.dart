import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';

/// Atalhos de prática que podem ocupar o destaque da Home. O destaque muda de
/// conteúdo conforme o contexto do aluno; a estrutura da tela não muda.
enum PracticeFocus { quick, errors, flashcards }

const double _radius = 20;
const double _tileIcon = 40;

class _Pressable extends StatelessWidget {
  const _Pressable({
    required this.onTap,
    required this.label,
    required this.child,
    this.radius = _radius,
  });
  final VoidCallback onTap;
  final String label;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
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

/// Superfície padrão dos cards secundários: mesmo canto, mesma borda.
class _Surface extends StatelessWidget {
  const _Surface({required this.child, this.radius = _radius});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: _tileIcon,
      height: _tileIcon,
      decoration: BoxDecoration(
        color: c.primary.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 22, color: c.primary),
    );
  }
}

/// O único bloco dominante: número ou título como protagonista, uma ação.
class PracticeHero extends StatelessWidget {
  const PracticeHero({
    required this.icon,
    required this.eyebrow,
    required this.body,
    required this.cta,
    required this.onTap,
    this.value,
    this.unit,
    this.title,
    super.key,
  });

  final IconData icon;
  final String eyebrow;
  final String body;
  final String cta;
  final VoidCallback onTap;

  /// Número real em destaque (com [unit]); sem ele, o [title] é o protagonista.
  final int? value;
  final String? unit;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = [
      eyebrow,
      if (value != null) '$value $unit' else ?title,
      body,
    ].join('. ');
    return _Pressable(
      onTap: onTap,
      label: label,
      radius: _radius,
      child: Ink(
        decoration: BoxDecoration(
          color: c.primary.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: c.primary.withValues(alpha: .22)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: c.primary),
                  const SizedBox(width: 8),
                  Text(
                    eyebrow.toUpperCase(),
                    style: TextStyle(
                      color: c.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (value != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$value',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 40,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        unit ?? '',
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                )
              else
                Text(
                  title ?? '',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 24,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.5,
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                body,
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    cta,
                    style: TextStyle(
                      color: c.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward_rounded, size: 18, color: c.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Atalho secundário em meia largura: ícone, título e uma linha de estado.
class PracticeTile extends StatelessWidget {
  const PracticeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Pressable(
      onTap: onTap,
      label: '$title. $subtitle',
      child: _Surface(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _IconTile(icon: icon),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: c.textHint,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Linha utilitária em largura total (Montar simulado).
class PracticeRow extends StatelessWidget {
  const PracticeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Pressable(
      onTap: onTap,
      label: '$title. $subtitle',
      child: _Surface(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _IconTile(icon: icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.textSecondary,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, size: 18, color: c.textHint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Favoritos: a linha mais discreta, mesma gramática dos demais.
class FavoritesRow extends StatelessWidget {
  const FavoritesRow({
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
    return _Pressable(
      onTap: onTap,
      label: '$title. $subtitle',
      radius: 16,
      child: _Surface(
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.bookmark_border_rounded, size: 20, color: c.primary),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.textSecondary, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, size: 18, color: c.textHint),
            ],
          ),
        ),
      ),
    );
  }
}
