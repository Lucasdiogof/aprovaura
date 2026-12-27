import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/content_category/domain/content_category.dart';

/// Goal-selection cards (ENEM | Vestibulares | Concursos | ENADE): icon over a
/// one-line label, in one row or, where the labels would shrink, two. The selected card gets a lit border (violet -> cyan), a soft
/// glow and a tinted fill. No "Todas", no chips.
class ContentCategoryTabBar extends StatelessWidget {
  const ContentCategoryTabBar({
    required this.selected,
    required this.language,
    required this.onChanged,
    super.key,
  });

  final ContentCategory selected;
  final AppLanguage language;
  final ValueChanged<ContentCategory> onChanged;

  static IconData _icon(ContentCategory c) => switch (c) {
    ContentCategory.enem => Icons.school_rounded,
    ContentCategory.vestibular => Icons.menu_book_rounded,
    ContentCategory.concurso => Icons.account_balance_rounded,
    ContentCategory.enade => Icons.workspace_premium_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (context, box) {
          const values = ContentCategory.values;
          final perRow = box.maxWidth < 440 ? 2 : values.length;
          return Column(
            spacing: AppSpacing.sm,
            children: [
              for (var first = 0; first < values.length; first += perRow)
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final category in values.skip(first).take(perRow))
                      Expanded(
                        child: _GoalCard(
                          label: category.label(language),
                          icon: _icon(category),
                          active: category == selected,
                          onTap: () => onChanged(category),
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            padding: active
                ? const EdgeInsets.all(1.6)
                : const EdgeInsets.all(1),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: active
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [colors.auraViolet, colors.auraCyan],
                    )
                  : null,
              color: active ? null : colors.border,
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: colors.auraViolet.withValues(alpha: 0.35),
                        blurRadius: 14,
                        spreadRadius: 0.5,
                      ),
                    ]
                  : const [],
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 76),
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: active
                    ? Color.alphaBlend(
                        colors.auraViolet.withValues(alpha: 0.10),
                        colors.surface,
                      )
                    : colors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg - 1),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 24,
                    color: active ? colors.auraViolet : colors.textSecondary,
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        color: active
                            ? colors.textPrimary
                            : colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
