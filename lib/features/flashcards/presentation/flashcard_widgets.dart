import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:material_ui/material_ui.dart';

/// Quadrado de ícone dos itens do Praticar: 40 dp, primária a 10%.
class FcIconTile extends StatelessWidget {
  const FcIconTile(this.icon, {super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: context.colors.primary.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, size: 22, color: context.colors.primary),
  );
}

class FcProgressBar extends StatelessWidget {
  const FcProgressBar(this.value, {super.key, this.height = 3});
  final double value;
  final double height;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: LinearProgressIndicator(
      value: value.clamp(0.0, 1.0),
      minHeight: height,
      color: context.colors.primary,
      backgroundColor: context.colors.border.withValues(alpha: 0.6),
    ),
  );
}

/// Linha clicável: ícone, título, subtítulo e progresso discreto. [boxed]
/// desenha o contorno arredondado (categorias); sem ele é uma linha de lista
/// separada por divisor (matérias e tópicos).
class FcRow extends StatelessWidget {
  const FcRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.progress,
    this.boxed = false,
    this.semanticLabel,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final double? progress;
  final bool boxed;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: boxed ? 16 : 4,
        vertical: boxed ? 14 : 12,
      ),
      child: Row(
        children: [
          FcIconTile(icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    color: c.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: TextStyle(fontSize: 13, color: c.textSecondary),
                  ),
                ],
                if (progress != null) ...[
                  const SizedBox(height: 8),
                  FcProgressBar(progress!),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: c.textHint),
        ],
      ),
    );
    return Semantics(
      button: true,
      label: semanticLabel,
      child: boxed
          ? Material(
              color: c.surface,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: c.border),
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: onTap, child: content),
            )
          : InkWell(
              onTap: onTap,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: c.border.withValues(alpha: 0.6)),
                  ),
                ),
                child: content,
              ),
            ),
    );
  }
}

/// Estado vazio / erro: ícone, título, explicação e até duas ações.
class FcMessage extends StatelessWidget {
  const FcMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
    this.secondary,
    this.onSecondary,
    this.scrollable = true,
  });
  final IconData icon;
  final String title, body;
  final String? action, secondary;
  final VoidCallback? onAction, onSecondary;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: c.primary.withValues(alpha: 0.10),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 30, color: c.primary),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: c.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14.5, height: 1.4, color: c.textSecondary),
        ),
        if (action != null) ...[
          const SizedBox(height: 24),
          AppButton(label: action!, onPressed: onAction),
        ],
        if (secondary != null)
          TextButton(onPressed: onSecondary, child: Text(secondary!)),
      ],
    );
    if (!scrollable) return column;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: appHorizontalPadding(context),
          vertical: 24,
        ),
        child: column,
      ),
    );
  }
}
