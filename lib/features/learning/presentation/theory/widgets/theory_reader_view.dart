import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/core/theme/app_spacing.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/l10n/theory_strings.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_markdown.dart';
import 'package:aura/shared/widgets/app_button.dart';
import 'package:aura/shared/widgets/content_width.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';

enum _MenuAction { references, copy }

/// Leitor puro de uma ficha: tudo entra por parâmetros/callbacks.
/// Só abrir não conclui nada: "Marcar como estudada" é um botão.
class TheoryReaderView extends StatefulWidget {
  const TheoryReaderView({
    required this.sheet,
    required this.t,
    required this.onToggleFavorite,
    required this.onMarkStudied,
    required this.onOpenSheet,
    super.key,
    this.onPractice,
    this.memorizeAvailable,
    this.onMemorize,
    this.savedContent = false,
    this.now,
    this.onOpenLink,
  });

  final TheorySheet sheet;
  final TheoryStrings t;
  final VoidCallback onToggleFavorite;
  final VoidCallback onMarkStudied;

  /// Anterior/próxima (slug).
  final ValueChanged<String> onOpenSheet;

  /// `onPractice(catalogNodeId)`; o botão só aparece se houver questões.
  final ValueChanged<String>? onPractice;

  /// Botão "Memorizar": aparece só quando há cartões publicados do tópico.
  final Future<bool> Function(String nodeId)? memorizeAvailable;
  final void Function(String nodeId, String title)? onMemorize;

  /// Ficha vinda do cache por falta de rede.
  final bool savedContent;
  final DateTime? now;
  final Future<void> Function(Uri uri)? onOpenLink;

  @override
  State<TheoryReaderView> createState() => _TheoryReaderViewState();
}

class _TheoryReaderViewState extends State<TheoryReaderView> {
  final _scroll = ScrollController();
  final _refsKey = GlobalKey();
  final _progress = ValueNotifier<double>(0);

  @override
  void dispose() {
    _scroll.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(TheoryReaderView old) {
    super.didUpdateWidget(old);
    final a = old.sheet.summary, b = widget.sheet.summary;
    if (a.id != b.id) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _progress.value = 0;
      return;
    }
    // O botão some ao marcar e a estrela só troca de ícone: o leitor de
    // tela não perceberia a mudança sem um anúncio.
    final t = widget.t;
    if (!a.isRead && b.isRead) _announce(t.studiedAnnouncement);
    if (a.isFavorite != b.isFavorite) {
      _announce(b.isFavorite ? t.favoriteAdded : t.favoriteRemoved);
    }
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  void _measure(ScrollMetrics m) {
    final max = m.maxScrollExtent;
    _progress.value = max <= 0 ? 1 : (m.pixels / max).clamp(0.0, 1.0);
  }

  void _onMenu(_MenuAction a) {
    switch (a) {
      case _MenuAction.references:
        final ctx = _refsKey.currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx, duration: Duration.zero);
      case _MenuAction.copy:
        Clipboard.setData(ClipboardData(text: widget.sheet.bodyMd));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(widget.t.textCopied)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final sheet = widget.sheet;
    final s = sheet.summary;
    final colors = context.colors;
    const h = AppSpacing.pageHorizontal;
    final now = widget.now ?? DateTime.now();
    final outdated = sheet.expiresAt != null && sheet.expiresAt!.isBefore(now);

    return Scaffold(
      backgroundColor: colors.background,
      body: Column(
        children: [
          ModernAppBar(
            title: s.title,
            subtitle: '${sheet.nodeTitle} · ${t.readMinutes(s.readMinutes)}',
            showBackButton: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: s.isFavorite ? t.removeFavorite : t.addFavorite,
                  onPressed: widget.onToggleFavorite,
                  icon: Icon(
                    s.isFavorite
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: s.isFavorite ? colors.warning : colors.textSecondary,
                  ),
                ),
                PopupMenuButton<_MenuAction>(
                  tooltip: t.moreActions,
                  icon: Icon(Icons.more_vert, color: colors.textSecondary),
                  onSelected: _onMenu,
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _MenuAction.references,
                      child: Text(t.goToReferences),
                    ),
                    PopupMenuItem(
                      value: _MenuAction.copy,
                      child: Text(t.copyText),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ValueListenableBuilder<double>(
            valueListenable: _progress,
            // Rótulo em passos de 10% e sem o valor da barra (que mudaria a
            // cada pixel rolado): o leitor de tela não fica repetindo números.
            builder: (_, v, _) => Semantics(
              label: t.progressLabel((v * 10).round() * 10),
              excludeSemantics: true,
              child: LinearProgressIndicator(
                value: v,
                minHeight: 3,
                color: colors.primary,
                backgroundColor: colors.border,
              ),
            ),
          ),
          Expanded(
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (n) {
                _measure(n.metrics);
                return false;
              },
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  _measure(n.metrics);
                  return false;
                },
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(h, AppSpacing.lg, h, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        t.kindLabel(s.kind),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (widget.savedContent)
                        _Notice(Icons.cloud_off_outlined, t.savedContentNotice),
                      if (!sheet.requestedLocaleServed)
                        _Notice(
                          Icons.translate_rounded,
                          t.localeFallbackNotice,
                        ),
                      if (outdated)
                        _Notice(
                          Icons.update_rounded,
                          t.outdatedNotice,
                          color: colors.warning,
                        ),
                      TheoryMarkdown(
                        data: sheet.bodyMd,
                        onOpenLink: widget.onOpenLink,
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      if (s.isRead)
                        _StudiedLabel(t.studied)
                      else
                        AppActionWidth(
                          child: AppButton(
                            label: t.markStudied,
                            onPressed: widget.onMarkStudied,
                          ),
                        ),
                      if (widget.onPractice != null &&
                          sheet.questionCount > 0) ...[
                        const SizedBox(height: AppSpacing.md),
                        AppActionWidth(
                          child: OutlinedButton(
                            onPressed: () =>
                                widget.onPractice!(s.catalogNodeId),
                            child: Text(
                              t.practice,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                      if (widget.memorizeAvailable != null &&
                          widget.onMemorize != null)
                        AppActionWidth(
                          child: _MemorizeButton(
                            key: ValueKey(s.catalogNodeId),
                            check: () =>
                                widget.memorizeAvailable!(s.catalogNodeId),
                            label: t.memorize,
                            onTap: () => widget.onMemorize!(
                              s.catalogNodeId,
                              sheet.nodeTitle,
                            ),
                          ),
                        ),
                      if (sheet.previousSlug != null ||
                          sheet.nextSlug != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: sheet.previousSlug == null
                                  ? const SizedBox.shrink()
                                  : TextButton.icon(
                                      onPressed: () => widget.onOpenSheet(
                                        sheet.previousSlug!,
                                      ),
                                      icon: const Icon(Icons.chevron_left),
                                      label: Text(t.previous),
                                    ),
                            ),
                            Expanded(
                              child: sheet.nextSlug == null
                                  ? const SizedBox.shrink()
                                  : TextButton.icon(
                                      iconAlignment: IconAlignment.end,
                                      onPressed: () =>
                                          widget.onOpenSheet(sheet.nextSlug!),
                                      icon: const Icon(Icons.chevron_right),
                                      label: Text(t.next),
                                    ),
                            ),
                          ],
                        ),
                      ],
                      if (sheet.references.isNotEmpty ||
                          sheet.referenceDate != null)
                        _References(
                          key: _refsKey,
                          sheet: sheet,
                          t: t,
                          onOpenLink: widget.onOpenLink,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.icon, this.text, {this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color ?? colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color ?? colors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudiedLabel extends StatelessWidget {
  const _StudiedLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_rounded, color: colors.success),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _References extends StatelessWidget {
  const _References({
    required this.sheet,
    required this.t,
    required this.onOpenLink,
    super.key,
  });

  final TheorySheet sheet;
  final TheoryStrings t;
  final Future<void> Function(Uri uri)? onOpenLink;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final date = sheet.referenceDate;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: colors.border),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            header: true,
            child: Text(
              t.references,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
          ),
          if (date != null) ...[
            const SizedBox(height: 4),
            Text(
              t.referenceDate(t.formatDate(date)),
              style: TextStyle(fontSize: 13, color: colors.textSecondary),
            ),
          ],
          for (final r in sheet.references) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              r.source,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            if (r.citation != null)
              Text(r.citation!, style: TextStyle(color: colors.textSecondary)),
            if (_https(r.url) case final uri?)
              InkWell(
                onTap: () => confirmAndOpenExternalLink(
                  context,
                  uri,
                  onOpen: onOpenLink,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      uri.toString(),
                      style: TextStyle(
                        color: colors.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  static Uri? _https(String? url) {
    final u = url == null ? null : Uri.tryParse(url);
    return u != null && u.scheme == 'https' && u.host.isNotEmpty ? u : null;
  }
}

class _MemorizeButton extends StatefulWidget {
  const _MemorizeButton({
    required this.check,
    required this.label,
    required this.onTap,
    super.key,
  });
  final Future<bool> Function() check;
  final String label;
  final VoidCallback onTap;

  @override
  State<_MemorizeButton> createState() => _MemorizeButtonState();
}

class _MemorizeButtonState extends State<_MemorizeButton> {
  // Uma consulta por abertura da ficha: o leitor reconstrói a cada rolagem.
  late final Future<bool> _available = widget.check();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _available,
    builder: (context, snap) => snap.data != true
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: OutlinedButton(
              onPressed: widget.onTap,
              child: Text(widget.label, textAlign: TextAlign.center),
            ),
          ),
  );
}
