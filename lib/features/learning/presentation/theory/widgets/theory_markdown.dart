import 'package:flutter/material.dart' as m show TextTheme, ThemeData;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_colors.dart';
import 'package:aura/features/learning/l10n/theory_strings.dart';

/// Renderiza o Markdown restrito das fichas (ver docs/learning/CONTRATOS.md).
/// Sem HTML e sem WebView: HTML cru vira texto. Links só https, com
/// confirmação; imagens só https; fórmulas `$..$` e `$$..$$` via flutter_math.
/// Não rola sozinho: vai dentro da rolagem da página.
class TheoryMarkdown extends StatelessWidget {
  const TheoryMarkdown({
    required this.data,
    super.key,
    this.onOpenLink,
    this.scale = 1,
    this.centered = false,
  });

  /// Centraliza parágrafos (cartões de flashcard).
  final bool centered;

  /// Multiplica os tamanhos de fonte (fórmulas incluídas); padrão 1.
  final double scale;

  final String data;

  /// Abre a URL já confirmada. Padrão: navegador externo.
  final Future<void> Function(Uri uri)? onOpenLink;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final t = TheoryStrings(context.watch<LocaleCubit>().state);
    // fromTheme pede o ThemeData do Flutter, não o do material_ui; só o brilho importa.
    final theme = m.ThemeData(
      brightness: Theme.of(context).brightness,
      textTheme: const m.TextTheme(bodyMedium: TextStyle(fontSize: 16)),
    );
    final body = TextStyle(
      fontSize: 16 * scale,
      height: 1.55,
      color: colors.textPrimary,
    );
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 14, height: 1.45);
    const cell = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    final bigText = MediaQuery.textScalerOf(context).scale(10) > 13;

    final sheet = MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: body,
      textAlign: centered ? WrapAlignment.center : WrapAlignment.start,
      a: TextStyle(color: colors.primary, decoration: TextDecoration.underline),
      h1: body.copyWith(fontSize: 24, fontWeight: FontWeight.w700),
      h2: body.copyWith(fontSize: 21, fontWeight: FontWeight.w700, height: 1.3),
      h3: body.copyWith(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3),
      h2Padding: const EdgeInsets.only(top: 12),
      h3Padding: const EdgeInsets.only(top: 8),
      listBullet: body,
      strong: const TextStyle(fontWeight: FontWeight.w700),
      em: const TextStyle(fontStyle: FontStyle.italic),
      code: mono.copyWith(
        color: colors.textPrimary,
        backgroundColor: colors.secondary,
      ),
      codeblockPadding: const EdgeInsets.all(12),
      codeblockDecoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      blockquotePadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      blockquoteDecoration: BoxDecoration(
        color: colors.surface,
        border: Border(left: BorderSide(color: colors.primary, width: 3)),
      ),
      tableHead: body.copyWith(fontWeight: FontWeight.w700, fontSize: 15),
      tableBody: body.copyWith(fontSize: 15),
      tableCellsPadding: cell,
      // Fonte ampliada: colunas flexíveis espremeriam o texto letra a letra;
      // com largura intrínseca a tabela rola na horizontal (barra visível).
      tableColumnWidth: bigText
          ? const IntrinsicColumnWidth()
          : const FlexColumnWidth(),
      tableScrollbarThumbVisibility: bigText,
      tableBorder: TableBorder.all(color: colors.border),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      blockSpacing: 12,
    );

    return MarkdownBody(
      data: data,
      styleSheet: sheet,
      softLineBreak: true,
      blockSyntaxes: [_BlockMathSyntax()],
      inlineSyntaxes: [_InlineMathSyntax()],
      builders: {
        'mathInline': _MathBuilder(block: false, t: t, base: body),
        'mathBlock': _MathBuilder(block: true, t: t, base: body),
      },
      onTapLink: (text, href, title) => _onTap(context, href),
      imageBuilder: (uri, title, alt) => _TheoryImage(uri: uri, alt: alt, t: t),
    );
  }

  Future<void> _onTap(BuildContext context, String? href) {
    final uri = href == null ? null : Uri.tryParse(href);
    return uri == null
        ? Future.value()
        : confirmAndOpenExternalLink(context, uri, onOpen: onOpenLink);
  }
}

/// Só https; pergunta antes de sair do app. [onOpen] existe para testes.
Future<void> confirmAndOpenExternalLink(
  BuildContext context,
  Uri uri, {
  Future<void> Function(Uri uri)? onOpen,
}) async {
  if (uri.scheme != 'https' || uri.host.isEmpty) return;
  final t = TheoryStrings(context.read<LocaleCubit>().state);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(t.openLinkTitle),
      content: Text(t.openLinkBody(uri.toString())),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(t.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(t.openLink),
        ),
      ],
    ),
  );
  if (ok != true) return;
  await (onOpen ?? (u) => launchUrl(u, mode: LaunchMode.externalApplication))(
    uri,
  );
}

/// `$x^2$`: sem espaço logo após/antes dos `$` e sem dígito depois do
/// fechamento, para não confundir com valores em dinheiro ("$5 e $6").
class _InlineMathSyntax extends md.InlineSyntax {
  _InlineMathSyntax() : super(r'\$(?![\s$])([^$\n]+?)(?<![\s])\$(?!\d)');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.text('mathInline', match[1]!));
    return true;
  }
}

/// `$$ ... $$` em uma ou várias linhas.
class _BlockMathSyntax extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^\s*\$\$');

  @override
  md.Node? parse(md.BlockParser parser) {
    final first = parser.current.content.trim().substring(2);
    parser.advance();
    final end = first.indexOf(r'$$');
    if (end >= 0) {
      return md.Element.text('mathBlock', first.substring(0, end).trim());
    }
    final buf = StringBuffer(first)..writeln();
    while (!parser.isDone) {
      final line = parser.current.content;
      parser.advance();
      final i = line.indexOf(r'$$');
      if (i >= 0) {
        buf.write(line.substring(0, i));
        break;
      }
      buf.writeln(line);
    }
    return md.Element.text('mathBlock', buf.toString().trim());
  }
}

class _MathBuilder extends MarkdownElementBuilder {
  _MathBuilder({required this.block, required this.t, required this.base});

  final bool block;
  final TheoryStrings t;
  final TextStyle base;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final tex = element.textContent;
    // O Math já aplica a escala de fonte do sistema; escalar aqui também
    // dobrava o efeito (fonte 2.0 virava 4.0) e estourava a linha.
    final math = Math.tex(
      tex,
      mathStyle: block ? MathStyle.display : MathStyle.text,
      textStyle: base.copyWith(fontSize: block ? 19 : 16),
      onErrorFallback: (_) => Text(tex, style: base),
    );
    // Fórmula mais larga que a coluna rola na horizontal em vez de estourar
    // (com fonte ampliada até a fórmula em linha pode passar da largura).
    final scroll = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: math,
    );
    final child = block ? Center(child: scroll) : scroll;
    final labelled = Semantics(
      label: t.formula(tex),
      excludeSemantics: true,
      child: child,
    );
    if (block) return labelled;
    // Fórmula em linha: vira um WidgetSpan dentro de um Text, que o
    // flutter_markdown funde com o texto vizinho (o parágrafo flui normalmente).
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: labelled,
          ),
        ],
      ),
      style: base,
    );
  }
}

class _TheoryImage extends StatelessWidget {
  const _TheoryImage({required this.uri, required this.alt, required this.t});

  final Uri uri;
  final String? alt;
  final TheoryStrings t;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget placeholder(IconData icon, String text) => Container(
      height: 120,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colors.textSecondary),
          const SizedBox(width: 8),
          Flexible(
            child: Text(text, style: TextStyle(color: colors.textSecondary)),
          ),
        ],
      ),
    );
    final label = t.imageLabel(alt);
    return Semantics(
      image: true,
      label: label,
      excludeSemantics: true,
      child: uri.scheme != 'https'
          ? placeholder(Icons.image_not_supported_outlined, t.imageUnavailable)
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                uri.toString(),
                fit: BoxFit.contain,
                loadingBuilder: (_, child, p) => p == null
                    ? child
                    : placeholder(Icons.image_outlined, label),
                errorBuilder: (_, _, _) => placeholder(
                  Icons.image_not_supported_outlined,
                  t.imageUnavailable,
                ),
              ),
            ),
    );
  }
}
