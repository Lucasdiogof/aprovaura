import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/l10n/theory_strings.dart';
import 'package:aura/features/learning/presentation/widgets/learning_focus_ring.dart';
import 'package:aura/shared/widgets/content_width.dart';

/// Lista pura de fichas. Serve de aba "Teoria" da matéria ([groupByTopic] +
/// [topicTitles]) ou de seção no tópico ([shrinkWrap]). Vazio, offline e
/// retry são tratados aqui; carregando/erro ficam com quem busca os dados.
class TheorySheetList extends StatelessWidget {
  const TheorySheetList({
    required this.sheets,
    required this.onOpen,
    required this.t,
    super.key,
    this.groupByTopic = false,
    this.topicTitles = const {},
    this.savedContent = false,
    this.onRetry,
    this.shrinkWrap = false,
  });

  final List<TheorySheetSummary> sheets;
  final ValueChanged<TheorySheetSummary> onOpen;
  final TheoryStrings t;
  final bool groupByTopic;

  /// `catalogNodeId` -> título do tópico (cabeçalho do grupo).
  final Map<String, String> topicTitles;

  /// Mostra o aviso "conteúdo salvo" com botão de tentar de novo.
  final bool savedContent;
  final VoidCallback? onRetry;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    if (sheets.isEmpty) {
      return TheoryMessage(
        icon: Icons.menu_book_outlined,
        title: t.listEmptyTitle,
        body: t.listEmptyBody,
      );
    }
    final ordered = [...sheets]
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    // Uma célula por assunto (título + fichas), para as colunas não ficarem
    // vazias quando cada assunto tem uma ficha só.
    final cells = <List<Widget>>[];
    String? lastTopic;
    for (final s in ordered) {
      final tile = _SheetTile(sheet: s, t: t, onTap: () => onOpen(s));
      if (groupByTopic && s.catalogNodeId == lastTopic) {
        cells.last.add(tile);
        continue;
      }
      final title = groupByTopic ? topicTitles[s.catalogNodeId] : null;
      lastTopic = s.catalogNodeId;
      cells.add([if (title != null) _TopicHeader(title), tile]);
    }
    final children = <Widget>[
      if (savedContent) _SavedBanner(t: t, onRetry: onRetry),
      ...appColumnRows(context, [
        for (final cell in cells)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: cell,
          ),
      ]),
    ];
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: AppSpacing.lg,
      ),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, i) => children[i],
    );
  }
}

/// Ícone + título + texto + ação opcional, centralizado (vazio e erro).
class TheoryMessage extends StatelessWidget {
  const TheoryMessage({
    required this.icon,
    required this.body,
    super.key,
    this.title,
    this.iconColor,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String? title;
  final String body;
  final Color? iconColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: iconColor ?? colors.textSecondary),
            const SizedBox(height: 16),
            if (title != null) ...[
              Semantics(
                header: true,
                child: Text(
                  title!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopicHeader extends StatelessWidget {
  const _TopicHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.md),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: context.colors.textSecondary,
        ),
      ),
    ),
  );
}

class _SheetTile extends StatelessWidget {
  const _SheetTile({required this.sheet, required this.t, required this.onTap});

  final TheorySheetSummary sheet;
  final TheoryStrings t;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final meta =
        '${t.kindLabel(sheet.kind)} · ${t.readMinutes(sheet.readMinutes)}';
    final status = [
      if (sheet.isRead) t.readLabel,
      if (sheet.isFavorite) t.favoriteLabel,
    ];
    return Semantics(
      button: true,
      label: [sheet.title, meta, ...status].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: LearningFocusRing(
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: colors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sheet.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            meta,
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (sheet.isFavorite)
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.sm),
                        child: Icon(
                          Icons.star_rounded,
                          size: 20,
                          color: colors.warning,
                        ),
                      ),
                    if (sheet.isRead)
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.sm),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 20,
                          color: colors.success,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedBanner extends StatelessWidget {
  const _SavedBanner({required this.t, required this.onRetry});

  final TheoryStrings t;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 20,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  t.savedContentNotice,
                  style: TextStyle(fontSize: 13, color: colors.textSecondary),
                ),
              ),
            ],
          ),
          if (onRetry != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: onRetry, child: Text(t.retry)),
            ),
        ],
      ),
    );
  }
}
