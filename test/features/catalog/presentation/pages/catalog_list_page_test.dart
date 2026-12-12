import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/network/connection_monitor.dart';
import 'package:aura/features/catalog/domain/entities/catalog_node.dart';
import 'package:aura/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:aura/features/catalog/presentation/pages/catalog_list_page.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/router/app_route_observer.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/entities/theory_sheet.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/cubit/learning_availability_cubit.dart';
import 'package:aura/features/learning/presentation/widgets/learning_home_section.dart';
import 'package:aura/features/learning/presentation/widgets/subject_sections.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aura/features/progress/domain/entities/topic_progress.dart';
import 'package:aura/features/progress/domain/repositories/progress_repository.dart';
import 'package:aura/features/subjects/domain/entities/subject.dart';

import '../../../../helpers/pump_app.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockProgressRepository extends Mock implements ProgressRepository {}

class _MockConnectionMonitor extends Mock implements ConnectionMonitor {}

class _MockLearningRepository extends Mock implements LearningRepository {}

class _PtLocale extends LocaleCubit {
  _PtLocale() {
    emit(AppLanguage.portuguese);
  }
}

void main() {
  _learningTabsTests();
  group(CatalogListPage, () {
    late CatalogRepository catalogRepository;
    late ProgressRepository progressRepository;

    setUp(() async {
      await sl.reset();
      catalogRepository = _MockCatalogRepository();
      progressRepository = _MockProgressRepository();
      sl
        ..registerLazySingleton<CatalogRepository>(() => catalogRepository)
        ..registerLazySingleton<ProgressRepository>(() => progressRepository)
        ..registerLazySingleton<ConnectionMonitor>(_MockConnectionMonitor.new);
      when(
        () => catalogRepository.cachedChildren(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => catalogRepository.getOverview(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => null); // older server: two-step path
      when(
        () => progressRepository.cachedBatchProgress(
          any(),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => null);
    });

    testWidgets('renders each node title once the catalog loads', (
      tester,
    ) async {
      when(
        () => catalogRepository.getChildren(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer(
        (_) async => const Success([
          CatalogNode(id: 'n1', title: 'Estados'),
          CatalogNode(id: 'n2', title: 'Relevo'),
        ]),
      );
      when(
        () => progressRepository.getBatchProgress(
          any(),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer(
        (_) async =>
            const Success({'n1': TopicProgress(completed: 2, total: 5)}),
      );

      await tester.pumpApp(
        const CatalogListPage(subject: Subject.geografia, title: 'Geografia'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Estados'), findsOneWidget);
      expect(find.text('Relevo'), findsOneWidget);
    });

    testWidgets('shows the error state when loading fails', (tester) async {
      when(
        () => catalogRepository.getChildren(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => const Error(_FakeFailure()));

      await tester.pumpApp(
        const CatalogListPage(subject: Subject.geografia, title: 'Geografia'),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });

    testWidgets('shows a loading indicator before the catalog resolves', (
      tester,
    ) async {
      // Never completes during the test -- no real Timer involved, just
      // holds the cubit in its loading state for the assertion below.
      final pending = Completer<Result<List<CatalogNode>>>();
      when(
        () => catalogRepository.getChildren(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) => pending.future);

      await tester.pumpApp(
        const CatalogListPage(subject: Subject.geografia, title: 'Geografia'),
      );
      await tester.pump();

      expect(find.byType(AppAuraLoader), findsOneWidget);
    });

    testWidgets('local loading: the medium loader in the content area, never '
        'the blocking overlay; then the content takes its place', (
      tester,
    ) async {
      final pending = Completer<Result<List<CatalogNode>>>();
      when(
        () => catalogRepository.getChildren(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) => pending.future);
      when(
        () => progressRepository.getBatchProgress(
          any(),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => const Success({}));

      // No app-level blocking overlay provided at all: a local load must
      // not need (or touch) it.
      await tester.pumpApp(
        const CatalogListPage(subject: Subject.geografia, title: 'Geografia'),
      );
      await tester.pump();

      expect(
        tester.getSize(find.byType(AppAuraLoader)),
        const Size.square(AppAuraLoader.mediumSize),
      );
      // The page chrome stays: only the content area waits.
      expect(find.text('Geografia'), findsWidgets);

      pending.complete(
        const Success([CatalogNode(id: 'n1', title: 'Estados')]),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(AppAuraLoader), findsNothing);
      expect(find.text('Estados'), findsOneWidget);
    });
  });
}

void _learningTabsTests() {
  group('abas por disponibilidade', () {
    late CatalogRepository catalog;
    late ProgressRepository progress;
    late LearningRepository learning;
    var clock = DateTime(2026);
    var scope = 'u1|enem';

    tearDown(() => LearningAvailabilityStore.now = DateTime.now);

    setUp(() async {
      await sl.reset();
      clock = DateTime(2026);
      scope = 'u1|enem';
      LearningAvailabilityStore.now = () => clock;
      SharedPreferences.setMockInitialValues({});
      catalog = _MockCatalogRepository();
      progress = _MockProgressRepository();
      learning = _MockLearningRepository();
      sl
        ..registerLazySingleton<CatalogRepository>(() => catalog)
        ..registerLazySingleton<ProgressRepository>(() => progress)
        ..registerLazySingleton<LearningRepository>(() => learning)
        ..registerLazySingleton<ConnectionMonitor>(_MockConnectionMonitor.new);
      when(
        () => catalog.cachedChildren(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => catalog.getOverview(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => null); // older server: two-step path
      when(
        () => catalog.getChildren(
          subject: any(named: 'subject'),
          parentId: any(named: 'parentId'),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer(
        (_) async => const Success([CatalogNode(id: 'n1', title: 'Estados')]),
      );
      when(
        () => progress.cachedBatchProgress(
          any(),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => progress.getBatchProgress(
          any(),
          difficulty: any(named: 'difficulty'),
        ),
      ).thenAnswer((_) async => const Success({}));
      when(
        () => learning.listSheets(
          catalogNodeId: any(named: 'catalogNodeId'),
          subject: any(named: 'subject'),
          kind: any(named: 'kind'),
        ),
      ).thenAnswer((_) async => const Success(<TheorySheetSummary>[]));
      when(
        () => learning.cachedSheets(
          catalogNodeId: any(named: 'catalogNodeId'),
          subject: any(named: 'subject'),
        ),
      ).thenAnswer((_) async => null);
      when(() => learning.availabilityScope()).thenAnswer((_) => scope);
      when(() => learning.cachedAvailability()).thenReturn(null);
    });

    void available({
      List<String> theory = const [],
      List<String> tracks = const [],
    }) => when(() => learning.availability()).thenAnswer(
      (_) async => Success(
        LearningAvailability(
          theorySubjects: theory,
          trackSubjects: tracks,
          hasTheory: theory.isNotEmpty,
          hasTracks: tracks.isNotEmpty,
        ),
      ),
    );

    Future<void> pumpPage(WidgetTester tester, {bool settle = true}) async {
      await tester.pumpWidget(
        BlocProvider<LocaleCubit>(
          create: (_) => _PtLocale(),
          child: MaterialApp(
            theme: AppTheme.light,
            navigatorObservers: [appRouteObserver],
            home: const CatalogListPage(
              subject: Subject.geografia,
              title: 'Geografia',
            ),
          ),
        ),
      );
      if (settle) await tester.pumpAndSettle();
    }

    final geo = Subject.geografia.key;
    final withTheory = LearningAvailability(
      theorySubjects: [geo],
      hasTheory: true,
    );

    Finder content() => find.text('Estados');
    Finder tabs() => find.byType(SubjectSectionTabs);

    /// Posição final do conteúdo (e da barra) com a resposta já conhecida.
    Future<(Offset, Rect?)> reference(
      WidgetTester tester,
      LearningAvailability? known,
    ) async {
      scope = 'referencia';
      when(() => learning.cachedAvailability()).thenReturn(known);
      when(() => learning.availability()).thenAnswer(
        (_) async => known == null ? Error(NetworkFailure()) : Success(known),
      );
      await pumpPage(tester);
      final rect = tester.getRect(tabs());
      final bar = rect.height == 0 ? null : rect;
      final top = tester.getTopLeft(content());
      await tester.pumpWidget(const SizedBox());
      return (top, bar);
    }

    /// Primeiro acesso (sem cópia): abre a página com a consulta pendente,
    /// deixa o catálogo carregar e só então responde.
    Future<Rect?> firstVisit(
      WidgetTester tester,
      Completer<Result<LearningAvailability>> pending,
    ) async {
      scope = 'primeiro-acesso';
      when(() => learning.cachedAvailability()).thenReturn(null);
      when(() => learning.availability()).thenAnswer((_) => pending.future);
      await pumpPage(tester, settle: false);
      await tester.pump();
      await tester.pump();
      // Barra reservada; o conteúdo espera para nascer na posição final.
      expect(tester.widget<SubjectSectionTabs>(tabs()).placeholder, isTrue);
      expect(find.text('Teoria').hitTestable(), findsNothing);
      expect(content(), findsNothing);
      return tester.getRect(tabs());
    }

    group('sem deslocamento de layout', () {
      testWidgets('cópia salva: abas no 1º frame e nada se move', (
        tester,
      ) async {
        when(() => learning.cachedAvailability()).thenReturn(withTheory);
        final pending = Completer<Result<LearningAvailability>>();
        when(() => learning.availability()).thenAnswer((_) => pending.future);
        await pumpPage(tester, settle: false);
        expect(find.text('Teoria'), findsOneWidget);
        await tester.pump();
        await tester.pump();
        final before = tester.getTopLeft(content());
        final barBefore = tester.getRect(tabs());
        pending.complete(Success(withTheory));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(content()), before);
        expect(tester.getRect(tabs()), barBefore);
      });

      testWidgets('sem cópia → com abas: barra reservada vira a real', (
        tester,
      ) async {
        final (finalTop, finalBar) = await reference(tester, withTheory);
        final pending = Completer<Result<LearningAvailability>>();
        final placeholder = await firstVisit(tester, pending);
        expect(placeholder, finalBar);
        pending.complete(Success(withTheory));
        await tester.pumpAndSettle();
        expect(find.text('Teoria'), findsOneWidget);
        expect(tester.getRect(tabs()), placeholder);
        expect(tester.getTopLeft(content()), finalTop);
      });

      testWidgets('sem cópia → só Questões: conteúdo nasce no lugar', (
        tester,
      ) async {
        final (finalTop, finalBar) = await reference(
          tester,
          LearningAvailability.none,
        );
        expect(finalBar, isNull);
        final pending = Completer<Result<LearningAvailability>>();
        await firstVisit(tester, pending);
        pending.complete(const Success(LearningAvailability.none));
        await tester.pumpAndSettle();
        expect(find.text('Questões'), findsNothing);
        expect(tester.getTopLeft(content()), finalTop);
      });

      testWidgets('sem cópia → falha: esconde, conteúdo nasce no lugar', (
        tester,
      ) async {
        final (finalTop, _) = await reference(tester, null);
        final pending = Completer<Result<LearningAvailability>>();
        await firstVisit(tester, pending);
        pending.complete(Error(NetworkFailure()));
        await tester.pumpAndSettle();
        expect(find.text('Teoria'), findsNothing);
        expect(tester.getTopLeft(content()), finalTop);
      });
    });

    testWidgets('fonte 2.0 no celular: esqueleto, 3 e 2 abas na mesma '
        'altura; rótulo nunca parte a palavra', (tester) async {
      tester.view
        ..physicalSize = const Size(390 * 3, 844 * 3)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      Future<double> height({
        bool placeholder = false,
        List<SubjectSection> sections = SubjectSection.values,
        SubjectSection selected = SubjectSection.questions,
      }) async {
        await tester.pumpWidget(
          BlocProvider<LocaleCubit>(
            create: (_) => _PtLocale(),
            child: MaterialApp(
              theme: AppTheme.light,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(390, 844),
                  textScaler: TextScaler.linear(2),
                ),
                child: Scaffold(
                  body: Column(
                    children: [
                      SubjectSectionTabs(
                        selected: selected,
                        sections: sections,
                        placeholder: placeholder,
                        accentColor: Colors.teal,
                        onChanged: (_) {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        for (final text in tester.widgetList<Text>(
          find.descendant(of: tabs(), matching: find.byType(Text)),
        )) {
          expect(text.maxLines, 1);
        }
        return tester.getSize(tabs()).height;
      }

      final skeleton = await height(placeholder: true);
      expect(await height(), skeleton);
      expect(await height(selected: SubjectSection.theory), skeleton);
      expect(
        await height(
          sections: const [SubjectSection.questions, SubjectSection.theory],
          selected: SubjectSection.theory,
        ),
        skeleton,
      );
    });

    testWidgets('uma consulta compartilhada: matéria, tópico (botão de '
        'teoria), voltar várias vezes e Home', (tester) async {
      available(theory: [geo]);
      when(
        () => learning.continueLearning(),
      ).thenAnswer((_) async => const Success(null));
      await pumpPage(tester);
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      for (var i = 0; i < 3; i++) {
        await tester.tap(content());
        await tester.pumpAndSettle();
        expect(find.byType(TopicTheoryButton), findsOneWidget);
        nav.pop();
        await tester.pumpAndSettle();
        clock = clock.add(const Duration(seconds: 5));
      }
      unawaited(
        nav.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: LearningHomeSection()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      verify(() => learning.availability()).called(1);

      // Passado o intervalo, voltar revalida (uma vez).
      clock = clock.add(LearningAvailabilityStore.minInterval);
      nav.pop();
      await tester.pumpAndSettle();
      verify(() => learning.availability()).called(1);
    });

    testWidgets('outra conta não herda a resposta da anterior', (tester) async {
      available(theory: [geo]);
      await pumpPage(tester);
      expect(find.text('Teoria'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      scope = 'u2|enem';
      available();
      await pumpPage(tester);
      expect(find.text('Teoria'), findsNothing);
      verify(() => learning.availability()).called(2);
    });

    testWidgets('só Questões: não renderiza a barra de abas', (tester) async {
      available(theory: ['biologia'], tracks: ['biologia']);
      await pumpPage(tester);
      expect(find.text('Questões'), findsNothing);
      expect(find.text('Teoria'), findsNothing);
      expect(find.text('Trilhas'), findsNothing);
      expect(find.text('Estados'), findsOneWidget);
    });

    testWidgets('falha/offline sem cópia: esconde em silêncio', (tester) async {
      when(
        () => learning.availability(),
      ).thenAnswer((_) async => Error(NetworkFailure()));
      await pumpPage(tester);
      expect(find.text('Teoria'), findsNothing);
      expect(find.text('Estados'), findsOneWidget);
    });

    testWidgets('só teoria: Questões e Teoria, sem Trilhas', (tester) async {
      available(theory: [geo]);
      await pumpPage(tester);
      expect(find.text('Questões'), findsOneWidget);
      expect(find.text('Teoria'), findsOneWidget);
      expect(find.text('Trilhas'), findsNothing);
    });

    testWidgets('aba selecionada que some volta para Questões', (tester) async {
      available(theory: [geo]);
      await pumpPage(tester);
      await tester.tap(find.text('Teoria'));
      await tester.pumpAndSettle();
      expect(find.text('Estados'), findsNothing);

      // Enquanto o aluno estava em outra tela, a teoria foi despublicada.
      available();
      clock = clock.add(LearningAvailabilityStore.minInterval);
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        nav.push(MaterialPageRoute<void>(builder: (_) => const SizedBox())),
      );
      await tester.pumpAndSettle();
      nav.pop();
      await tester.pumpAndSettle();
      expect(find.text('Teoria'), findsNothing);
      expect(find.text('Estados'), findsOneWidget);
    });
  });
}

class _FakeFailure extends Failure {
  const _FakeFailure() : super('boom');
}
