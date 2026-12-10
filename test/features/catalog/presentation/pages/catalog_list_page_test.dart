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

    setUp(() async {
      await sl.reset();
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

    Future<void> pumpPage(WidgetTester tester) async {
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
      await tester.pumpAndSettle();
    }

    final geo = Subject.geografia.key;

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
