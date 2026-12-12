import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/l10n/theory_strings.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_markdown.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_reader_view.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_sheet_list.dart';

import '../../../../helpers/pump_app.dart';

const _pt = TheoryStrings(AppLanguage.portuguese);

TheorySheetSummary _s(String id, {bool read = false, bool fav = false}) =>
    TheorySheetSummary(
      id: id,
      slug: id,
      title: 'Ficha $id',
      kind: TheoryKind.resumo,
      catalogNodeId: 'n1',
      subject: 'math',
      readMinutes: 5,
      orderIndex: int.parse(id),
      isRead: read,
      isFavorite: fav,
    );

TheorySheet _sheet({
  String body = 'Texto',
  bool served = true,
  DateTime? expires,
  String? next = 'b',
  bool read = false,
  int questions = 3,
}) => TheorySheet(
  summary: _s('1', read: read),
  bodyMd: body,
  nodeTitle: 'Funções',
  references: const [
    TheoryReference(source: 'MEC', citation: 'BNCC', url: 'https://mec.gov.br'),
  ],
  referenceDate: DateTime(2026, 1, 2),
  expiresAt: expires,
  nextSlug: next,
  questionCount: questions,
  requestedLocaleServed: served,
);

Future<void> _size(WidgetTester t, double w, {double scale = 1}) async {
  t.view.physicalSize = Size(w, 800);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

Widget _reader(
  TheorySheet sheet, {
  VoidCallback? fav,
  VoidCallback? read,
  ValueChanged<String>? practice,
  ValueChanged<String>? open,
  Future<void> Function(Uri)? link,
}) => TheoryReaderView(
  sheet: sheet,
  t: _pt,
  onToggleFavorite: fav ?? () {},
  onMarkStudied: read ?? () {},
  onOpenSheet: open ?? (_) {},
  onPractice: practice,
  now: DateTime(2026, 6, 1),
  onOpenLink: link,
);

void main() {
  group('markdown', () {
    testWidgets('renderiza título, tabela, fórmulas e não interpreta HTML', (
      t,
    ) async {
      await t.pumpApp(
        const SingleChildScrollView(
          child: TheoryMarkdown(
            data:
                '## Título\n\nValor \$x^2\$ e R\$ 5 e R\$ 6.\n\n\$\$\n\\frac{a}{b}\n\$\$\n\n'
                '| A | B |\n|---|---|\n| 1 | 2 |\n\n<b>html</b>',
          ),
        ),
      );
      expect(find.text('Título'), findsOneWidget);
      expect(find.byType(Table), findsOneWidget);
      expect(find.byType(Math), findsNWidgets(2));
      expect(find.bySemanticsLabel('Fórmula: a sobre b'), findsOneWidget);
      expect(find.textContaining('html'), findsOneWidget);
    });

    testWidgets('fórmula em linha flui no parágrafo (um só bloco de texto)', (
      t,
    ) async {
      await t.pumpApp(
        const SingleChildScrollView(
          child: TheoryMarkdown(
            data: r'Uma função tem a forma $f(x)=ax^2$, com $b = 2$. Fim.',
          ),
        ),
      );
      expect(find.byType(Math), findsNWidgets(2));
      final wrap = t.widget<Wrap>(find.byType(Wrap).first);
      expect(wrap.children, hasLength(1));
    });

    testWidgets('moeda escapada vira dolar literal e nao abre formula', (
      t,
    ) async {
      await t.pumpApp(
        const SingleChildScrollView(
          child: TheoryMarkdown(
            data: r'Custa R\$ 5,00 e depois R\$ 10,00, ou US\$ 3.',
          ),
        ),
      );
      expect(find.byType(Math), findsNothing);
      expect(find.textContaining(r'R$ 5,00 e depois R$ 10,00'), findsOneWidget);
      expect(find.textContaining(r'\'), findsNothing);
    });

    testWidgets('link http não abre; https pede confirmação', (t) async {
      Uri? opened;
      await t.pumpApp(
        SingleChildScrollView(
          child: TheoryMarkdown(
            data: '[ruim](http://x.com) [bom](https://x.com/a)',
            onOpenLink: (u) async => opened = u,
          ),
        ),
      );
      // aciona via função pública (toque em TextSpan não é estável em teste)
      final ctx = t.element(find.byType(TheoryMarkdown));
      await confirmAndOpenExternalLink(ctx, Uri.parse('http://x.com'));
      await t.pump();
      expect(find.text('Abrir'), findsNothing);
      final f = confirmAndOpenExternalLink(
        ctx,
        Uri.parse('https://x.com/a'),
        onOpen: (u) async => opened = u,
      );
      await t.pumpAndSettle();
      expect(find.text('Abrir'), findsOneWidget);
      await t.tap(find.text('Abrir'));
      await f;
      expect(opened, Uri.parse('https://x.com/a'));
    });
  });

  group('lista', () {
    testWidgets('vazia não finge conteúdo', (t) async {
      await t.pumpApp(
        TheorySheetList(sheets: const [], onOpen: (_) {}, t: _pt),
      );
      expect(find.text('Ainda não há teoria neste tópico'), findsOneWidget);
    });

    testWidgets('agrupa por tópico, mostra lida/favorita e abre', (t) async {
      await _size(t, 360, scale: 1.5);
      TheorySheetSummary? opened;
      await t.pumpApp(
        TheorySheetList(
          sheets: [_s('2', fav: true), _s('1', read: true)],
          t: _pt,
          groupByTopic: true,
          topicTitles: const {'n1': 'Funções'},
          savedContent: true,
          onRetry: () {},
          onOpen: (s) => opened = s,
        ),
      );
      expect(find.text('Funções'), findsOneWidget);
      expect(find.text('Conteúdo salvo', skipOffstage: false), findsNothing);
      expect(find.textContaining('conteúdo salvo'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Ficha 1, Resumo · 5 min de leitura, Lida'),
        findsOneWidget,
      );
      await t.tap(find.text('Ficha 1'));
      expect(opened?.id, '1');
      expect(t.takeException(), isNull);
    });
  });

  group('leitor', () {
    for (final w in [360.0, 1200.0]) {
      testWidgets('largura $w, fonte 1.5, ações e avisos', (t) async {
        await _size(t, w, scale: 1.5);
        String? practiced;
        String? opened;
        var calls = 0;
        var fav = 0, read = 0;
        await t.pumpApp(
          _reader(
            _sheet(served: false, expires: DateTime(2026, 1, 1)),
            fav: () => fav++,
            read: () => read++,
            practice: (n) => practiced = n,
            open: (s) => opened = s,
          ),
        );
        expect(find.textContaining('versão em português'), findsOneWidget);
        expect(find.textContaining('desatualizada'), findsOneWidget);
        await t.tap(find.byTooltip('Favoritar ficha'));
        await t.ensureVisible(find.text('Marcar como estudada'));
        await t.tap(find.text('Marcar como estudada'));
        await t.scrollUntilVisible(
          find.text('Praticar questões deste tópico'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await t.tap(find.text('Praticar questões deste tópico'));
        await t.tap(find.text('Próxima'));
        expect([fav, read, practiced, opened], [1, 1, 'n1', 'b']);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('sem aviso quando idioma servido e ficha em dia; já estudada', (
      t,
    ) async {
      await t.pumpApp(_reader(_sheet(read: true, questions: 0)));
      expect(find.textContaining('desatualizada'), findsNothing);
      expect(find.textContaining('versão em português'), findsNothing);
      expect(find.text('Marcar como estudada'), findsNothing);
      expect(find.text('Estudada'), findsOneWidget);
      expect(find.text('Praticar questões deste tópico'), findsNothing);
      expect(find.byTooltip('Mais ações'), findsOneWidget);
    });

    testWidgets('progresso de leitura acompanha a rolagem', (t) async {
      await t.pumpApp(
        _reader(_sheet(body: List.filled(80, 'Linha\n').join('\n'))),
      );
      await t.pump();
      expect(find.bySemanticsLabel('Progresso de leitura: 0%'), findsOneWidget);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await t.pump();
      expect(
        find.bySemanticsLabel('Progresso de leitura: 100%'),
        findsOneWidget,
      );
    });
  });

  group('memorizar com flashcards', () {
    for (final has in [true, false]) {
      testWidgets(has ? 'aparece com cartoes publicados' : 'some sem cartoes', (
        t,
      ) async {
        String? opened;
        var calls = 0;
        await t.pumpApp(
          TheoryReaderView(
            sheet: _sheet(),
            t: _pt,
            onToggleFavorite: () {},
            onMarkStudied: () {},
            onOpenSheet: (_) {},
            now: DateTime(2026, 6, 1),
            memorizeAvailable: (_) async {
              calls++;
              return has;
            },
            onMemorize: (id, _) => opened = id,
          ),
        );
        await t.pumpAndSettle();
        // Rebuilds por rolagem nao repetem a consulta.
        await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
        await t.pumpAndSettle();
        await t.drag(find.byType(Scrollable).first, const Offset(0, 200));
        await t.pumpAndSettle();
        expect(calls, 1);
        final b = find.text(_pt.memorize);
        if (!has) {
          expect(b, findsNothing);
          return;
        }
        await t.ensureVisible(b);
        await t.tap(b);
        expect(opened, isNotNull);
      });
    }
  });
}
