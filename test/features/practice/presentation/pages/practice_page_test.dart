import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/content_category/data/subject_catalog_repository.dart';
import 'package:aura/features/content_category/domain/content_category.dart';
import 'package:aura/features/content_category/presentation/cubit/content_category_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/features/essay/domain/entities/essay_theme_summary.dart';
import 'package:aura/features/essay/domain/repositories/essay_repository.dart';
import 'package:aura/features/essay/presentation/pages/essay_themes_page.dart';
import 'package:aura/features/practice/presentation/pages/practice_page.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';
import 'package:aura/features/subjects/presentation/widgets/subject_card.dart';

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

    testWidgets('Redação opens its own route, not the catalog', (tester) async {
      await tester.pumpApp(const PracticePage());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Redação'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Redação'));
      await tester.pumpAndSettle();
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
      // Tall enough that the whole (lazily built) grid is on screen at once.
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
      expect(order, ['matematica', 'quimica', 'redacao']);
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
}
