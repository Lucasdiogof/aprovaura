import 'package:material_ui/material_ui.dart';
import 'package:aura/shared/widgets/modern_app_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/content_category/data/subject_catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/domain/subject_area.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/features/essay/domain/entities/essay_theme_summary.dart';
import 'package:aura/features/essay/domain/repositories/essay_repository.dart';
import 'package:aura/features/essay/presentation/pages/essay_themes_page.dart';
import 'package:aura/features/practice/presentation/pages/practice_page.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_card.dart';
import 'package:aura/shared/widgets/aura/aura_animated_border.dart';

import '../../../../helpers/pump_app.dart';

class _MockEssayRepository extends Mock implements EssayRepository {}

/// Serves a fixed subject list per objective, like the RPC would.
class _FakeSubjectCatalog implements SubjectCatalogRepository {
  _FakeSubjectCatalog(this.byCategory);

  final Map<ContentCategory, List<String>> byCategory;

  @override
  Future<List<String>> subjectKeys(ContentCategory category) async =>
      byCategory[category] ?? const [];

  @override
  List<String>? peekSubjectKeys(ContentCategory category) => null;

  @override
  Future<List<String>> refreshSubjectKeys(ContentCategory category) =>
      subjectKeys(category);

  @override
  int? countOf(ContentCategory category, String subject) => 7;
}

void main() {
  late EssayRepository essayRepository;

  late _FakeSubjectCatalog catalog;

  setUp(() async {
    await sl.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    sl.registerSingleton<ContentCategoryCubit>(
      ContentCategoryCubit(prefs, () => 'u1'),
    );
    catalog = _FakeSubjectCatalog({
      for (final c in ContentCategory.values)
        c: c == ContentCategory.concurso
            ? const <String>[]
            : [for (final s in Subject.values) s.key],
    });
    sl.registerSingleton<SubjectCatalogRepository>(catalog);
    essayRepository = _MockEssayRepository();
    sl.registerLazySingleton<EssayRepository>(() => essayRepository);
    when(
      () => essayRepository.listThemes(),
    ).thenAnswer((_) async => const Success(<EssayThemeSummary>[]));
  });

  group(PracticePage, () {
    testWidgets('shows every subject plus Redação', (tester) async {
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      // The grid builds lazily, so this checks both ends of it instead of
      // counting tiles that were never built.
      expect(
        find.descendant(
          of: find.byType(SubjectCard),
          matching: find.text(
            Subject.values.first.label(AppLanguage.portuguese),
          ),
        ),
        findsOneWidget,
      );
      expect(find.byType(SubjectCard), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('Redação'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Redação'), findsOneWidget);
    });

    testWidgets('the list scrolls behind the floating bar', (tester) async {
      await tester.pumpApp(behindFloatingBar(const PracticePage()));
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byType(CustomScrollView)).bottom,
        tester.getRect(find.byType(PracticePage)).bottom,
      );
    });

    testWidgets('Redação opens its own route, not the catalog', (tester) async {
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Redação'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Redação'));
      // The section under the chips now wears the running light, which
      // never settles: pump a fixed time instead.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Redação'));
      await tester.pumpAndSettle();

      expect(find.byType(EssayThemesPage), findsOneWidget);
    });

    testWidgets('nothing in the grid claims a percentage', (tester) async {
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      // Essays have no progress to show, and the subject tiles never had
      // one either -- so a bar anywhere here would be invented.
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  });

  group('objetivos (ENEM / Vestibulares / Concursos)', () {
    testWidgets('three fixed tabs and the Todas area filter', (tester) async {
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      expect(find.text('ENEM'), findsOneWidget);
      expect(find.text('Vestibulares'), findsOneWidget);
      expect(find.text('Concursos'), findsOneWidget);
      expect(find.text('Todas'), findsOneWidget);
    });

    testWidgets('a category without subjects says em breve, never borrows '
        'another one', (tester) async {
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Concursos'));
      await tester.pumpAndSettle();

      expect(find.byType(SubjectCard), findsNothing);
      expect(find.textContaining('em breve'), findsOneWidget);
      expect(sl<ContentCategoryCubit>().state, ContentCategory.concurso);
    });

    testWidgets('subjects unknown to the app render with fallbacks', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      catalog.byCategory[ContentCategory.concurso] = [
        'matematica',
        'direito_penal',
      ];

      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concursos'));
      await tester.pumpAndSettle();

      final keys = tester
          .widgetList<SubjectCard>(find.byType(SubjectCard))
          .map((c) => c.subject.key)
          .toList();
      expect(keys, ['matematica', 'direito_penal']);
      expect(find.text('Direito penal'), findsOneWidget);
    });
  });

  group('grid order', () {
    testWidgets('Redação closes the grid; the rest follows the catalog order', (
      tester,
    ) async {
      // Tall enough that the whole list is on screen at once.
      tester.view.physicalSize = const Size(390, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      catalog.byCategory[ContentCategory.enem] = [
        'matematica',
        'quimica',
        'redacao',
      ];

      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      final order = tester
          .widgetList<SubjectCard>(find.byType(SubjectCard))
          .map((c) => c.subject.key)
          .toList();
      // Grouped by area (Linguagens, Natureza, Matemática); order kept inside.
      expect(order, ['redacao', 'quimica', 'matematica']);
    });

    testWidgets('the Redação tile opens the essay themes', (tester) async {
      tester.view.physicalSize = const Size(390, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Redação'));
      await tester.pumpAndSettle();
      expect(find.byType(EssayThemesPage), findsOneWidget);
    });
  });

  group('seções por área', () {
    int litSections(WidgetTester tester) => tester
        .widgetList<AuraAnimatedBorder>(find.byType(AuraAnimatedBorder))
        .where((b) => b.active)
        .length;

    testWidgets('titles follow the filter chips; none lit at the top', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      // Each area is a chip and a title; "Todas" is only a chip.
      expect(find.text('Linguagens'), findsNWidgets(2));
      expect(find.text('Natureza'), findsNWidgets(2));
      expect(litSections(tester), 0);
    });

    testWidgets('a chip scrolls to its section and lights only that one; '
        'Todas goes back and puts the light out', (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );

      // The chip row is wider than the phone: bring the last chip in.
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(-400, 0),
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, 'Matemática').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(scrollable.position.pixels, greaterThan(0));
      // The light rests while moving and comes back once scrolling stops.
      await tester.pump(const Duration(milliseconds: 400));
      expect(litSections(tester), 1);
      expect(
        sl<ContentCategoryCubit>().savedArea(ContentCategory.enem),
        'matematica',
      );

      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(600, 0),
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(InkWell, 'Todas'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 400));
      expect(scrollable.position.pixels, 0);
      expect(litSections(tester), 0);
    });

    testWidgets('manual scrolling moves the highlight', (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -5000));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      expect(litSections(tester), 1);
      // Scrolling highlights but never counts as "using" a filter.
      expect(
        sl<ContentCategoryCubit>().savedArea(ContentCategory.enem),
        isNull,
      );
    });
  });

  testWidgets('50 open/close cycles leave nothing running', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (var i = 0; i < 50; i++) {
      await tester.pumpApp(const PracticePage());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpApp(const SizedBox.shrink());
    }
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a mid-list section stops right under the pinned chips', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await sl<ContentCategoryCubit>().select(ContentCategory.concurso);
    catalog.byCategory[ContentCategory.concurso] = [
      for (final a in SubjectArea.of(ContentCategory.concurso)) ...a.subjects,
    ];
    await tester.pumpApp(const PracticePage());
    await tester.pumpAndSettle();

    tester
        .widget<InkWell>(
          find.widgetWithText(InkWell, 'Tecnologia da informação').first,
        )
        .onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 600));

    // Chip row (70) + section margin (6) + padding (12) + outline (1) + a
    // line's own top: the title sits just under the chips, no gap.
    final title = tester.getTopLeft(find.text('Tecnologia da informação').last);
    final header = tester.getBottomLeft(find.byType(ModernAppBar)).dy;
    expect(title.dy - header, inInclusiveRange(85, 95));
  });

  testWidgets('always opens on Todas at the top; the last used filter is the '
      'first chip after it', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await sl<ContentCategoryCubit>().saveArea(
      ContentCategory.enem,
      'matematica',
    );

    await tester.pumpApp(const PracticePage());
    await tester.pumpAndSettle();

    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    expect(scrollable.position.pixels, 0);
    expect(
      tester
          .widgetList<AuraAnimatedBorder>(find.byType(AuraAnimatedBorder))
          .where((b) => b.active),
      isEmpty,
    );
    // Chips in order: Todas, the saved one, then the rest as before.
    final todas = tester.getTopLeft(find.widgetWithText(InkWell, 'Todas')).dx;
    final saved = tester
        .getTopLeft(find.widgetWithText(InkWell, 'Matemática').first)
        .dx;
    final first = tester
        .getTopLeft(find.widgetWithText(InkWell, 'Linguagens'))
        .dx;
    expect(todas < saved && saved < first, isTrue);
  });
}
