import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/core/l10n/app_language.dart';
import 'package:aura/core/l10n/locale_cubit.dart';
import 'package:aura/core/theme/app_theme.dart';
import 'package:aura/shared/widgets/app_aura_loader.dart';
import 'package:aura/features/mock_exam/domain/entities/mock_exam_availability.dart';
import 'package:aura/features/mock_exam/domain/entities/mock_exam_difficulty.dart';
import 'package:aura/features/mock_exam/domain/repositories/mock_exam_repository.dart';
import 'package:aura/features/mock_exam/presentation/pages/mock_exam_setup_page.dart';
import 'package:aura/features/mock_exam/presentation/widgets/mock_exam_subject_tile.dart';
import 'package:aura/features/subjects/domain/entities/subject_names.dart';

import '../../../../helpers/pump_app.dart';

class _MockMockExamRepository extends Mock implements MockExamRepository {}

void main() {
  group(MockExamSetupPage, () {
    late MockExamRepository repository;

    setUp(() async {
      await sl.reset();
      repository = _MockMockExamRepository();
      sl.registerLazySingleton<MockExamRepository>(() => repository);
      when(() => repository.getAvailability()).thenAnswer(
        (_) async => const Success(
          MockExamAvailability({
            'geografia': {
              MockExamDifficulty.facil: 142,
              MockExamDifficulty.medio: 178,
              MockExamDifficulty.dificil: 63,
              MockExamDifficulty.misto: 383,
            },
            'portugues': {
              MockExamDifficulty.facil: 59,
              MockExamDifficulty.medio: 61,
              MockExamDifficulty.dificil: 18,
              MockExamDifficulty.misto: 138,
            },
          }),
        ),
      );
    });

    ElevatedButton startButton(WidgetTester tester) =>
        tester.widget(find.widgetWithText(ElevatedButton, 'Iniciar simulado'));

    testWidgets('a long catalog can be searched without losing the pick', (
      tester,
    ) async {
      when(() => repository.getAvailability()).thenAnswer(
        (_) async => Success(
          MockExamAvailability({
            for (final k in catalogSubjectMeta.keys)
              k: const {MockExamDifficulty.misto: 50},
          }),
        ),
      );
      await tester.pumpApp(const MockExamSetupPage());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'orcamentaria');
      await tester.pumpAndSettle();
      expect(find.byType(MockExamSubjectTile), findsOneWidget);
      await tester.tap(find.byType(MockExamSubjectTile));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma matéria encontrada.'), findsOneWidget);
      expect(find.text('1 matéria · 5 questões'), findsOneWidget);
    });

    testWidgets('the footer only shows once the subjects have loaded', (
      tester,
    ) async {
      await tester.pumpApp(const MockExamSetupPage());
      expect(find.byType(AppAuraLoader), findsOneWidget);
      expect(find.text('Iniciar simulado'), findsNothing);
      expect(find.text('Selecione ao menos uma matéria'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('Iniciar simulado'), findsOneWidget);
    });

    testWidgets('lists subjects collapsed with the start button disabled', (
      tester,
    ) async {
      await tester.pumpApp(const MockExamSetupPage());
      await tester.pumpAndSettle();

      expect(find.text('Geografia'), findsOneWidget);
      expect(find.text('Português'), findsOneWidget);
      expect(find.text('Nível'), findsNothing);
      expect(find.text('Selecione ao menos uma matéria'), findsOneWidget);
      expect(startButton(tester).onPressed, isNull);
    });

    testWidgets(
      'selecting expands the config, updates the footer, enables start',
      (tester) async {
        await tester.pumpApp(const MockExamSetupPage());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Geografia'));
        await tester.pumpAndSettle();

        expect(find.text('Nível'), findsOneWidget);
        expect(find.text('Questões disponíveis: 383'), findsOneWidget);
        expect(find.text('1 matéria · 5 questões'), findsOneWidget);
        expect(startButton(tester).onPressed, isNotNull);

        await tester.tap(find.text('Difícil'));
        await tester.pumpAndSettle();
        expect(find.text('Questões disponíveis: 63'), findsOneWidget);

        await tester.tap(find.byTooltip('Mais questões'));
        await tester.pumpAndSettle();
        expect(find.text('1 matéria · 10 questões'), findsOneWidget);
      },
    );

    testWidgets('start opens the confirmation with exam mode spelled out', (
      tester,
    ) async {
      await tester.pumpApp(const MockExamSetupPage());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Geografia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Iniciar simulado'));
      await tester.pumpAndSettle();

      expect(find.text('Seu simulado'), findsOneWidget);
      expect(find.text('Modo prova'), findsOneWidget);
      expect(
        find.text('O resultado será mostrado somente ao finalizar.'),
        findsOneWidget,
      );
      expect(find.text('Misto · 5 questões'), findsOneWidget);

      // "Voltar e editar" never creates anything.
      await tester.tap(find.text('Voltar e editar'));
      await tester.pumpAndSettle();
      verifyNever(() => repository.createMockExam(any()));
    });

    testWidgets('fits a narrow phone in dark mode with every subject open', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        BlocProvider<LocaleCubit>(
          create: (_) => LocaleCubit()..emit(AppLanguage.portuguese),
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const MockExamSetupPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Geografia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Português'));
      await tester.pumpAndSettle();

      expect(find.text('Nível'), findsNWidgets(2));
      expect(find.text('2 matérias · 10 questões'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('large text (1.3x) at 360px, dark: no overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        BlocProvider<LocaleCubit>(
          create: (_) => LocaleCubit()..emit(AppLanguage.portuguese),
          child: MaterialApp(
            theme: AppTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const MockExamSetupPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Geografia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Português'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
