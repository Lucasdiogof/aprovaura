import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/shared/widgets/app_back_button.dart';

class ModernAppBar extends StatelessWidget {
  const ModernAppBar({
    required this.title,
    super.key,
    this.subtitle,
    this.showBackButton = false,
    this.onBack,
    this.trailing,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final bool showBackButton;
  final VoidCallback? onBack;
  // Optional action at the far right (e.g. an overflow menu).
  final Widget? trailing;

  /// Título menor (telas de prática, onde o topo precisa ceder espaço ao conteúdo).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(showBackButton ? 16 : 24, 14, 24, 14),
        decoration: BoxDecoration(
          color: context.colors.background,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          // Sem subtítulo: seta e título centralizados pelo próprio layout (sem "empurrões" em pixels, que
          // variam com a fonte de cada plataforma). Com subtítulo: tudo no topo, e o título ganha só o
          // espaço que falta para a linha dele ficar na altura do centro da seta.
          crossAxisAlignment: subtitle == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            if (showBackButton) ...[
              AppBackButton(onPressed: onBack),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTitle(context),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 14,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    // Títulos longos (nomes de tópico) encolhem para não tomar 3 linhas do topo.
    final size = compact
        ? (title.length > 32 ? 16.5 : 18.5)
        : (title.length > 32 ? 19.5 : 23.5);
    final text = Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: size,
        height: 1.1,
        fontWeight: FontWeight.w700,
        color: context.colors.textPrimary,
      ),
    );
    if (!showBackButton || subtitle == null) {
      return text;
    }
    // Linha do título = size * 1.1; a seta ocupa 30: centraliza a linha na seta.
    return Padding(
      padding: EdgeInsets.only(top: (_backSize - size * 1.1) / 2),
      child: text,
    );
  }

  static const _backSize = 30.0; // = AppBackButton.size padrão
}
