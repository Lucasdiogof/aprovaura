import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide StepState;
import 'package:mocktail/mocktail.dart';
import 'package:aura/shared/widgets/section_eyebrow.dart';
import 'package:aura/core/di/injection_container.dart';
import 'package:aura/core/error/failures.dart';
import 'package:aura/core/error/result.dart';
import 'package:aura/features/learning/domain/entities/learning_track.dart';
import 'package:aura/features/learning/domain/repositories/learning_repository.dart';
import 'package:aura/features/learning/presentation/widgets/learning_home_section.dart';

import '../../../helpers/pump_app.dart';

class _Repo extends Mock implements LearningRepository {}

const _continue = ContinueLearning(
  trackSlug: 't',
  trackTitle: 'Trilha T',
  stepTitle: 'Etapa nova',
  completedSteps: 4,
  stepCount: 5,
  completed: true,
  pendingNewSteps: 1,
);

void main() {
  late _Repo repo;

  setUp(() async {
    await sl.reset();
    repo = _Repo();
    sl.registerSingleton<LearningRepository>(repo);
  });
  tearDown(sl.reset);

  void serve({
    ContinueLearning? data,
    bool hasTracks = false,
    bool fail = false,
  }) {
    when(
      () => repo.continueLearning(),
    ).thenAnswer((_) async => fail ? Error(NetworkFailure()) : Success(data));
    when(() => repo.availability()).thenAnswer(
      (_) async => fail
          ? Error(NetworkFailure())
          : Success(
              LearningAvailability(
                trackSubjects: hasTracks ? const ['matematica'] : const [],
                hasTracks: hasTracks,
              ),
            ),
    );
  }

  Future<void> pump(WidgetTester t) async {
    await t.pumpApp(const Scaffold(body: LearningHomeSection()));
    await t.pumpAndSettle();
  }

  testWidgets('sem conteúdo elegível: nada na Home', (t) async {
    serve();
    await pump(t);
    expect(find.text('Trilhas de estudo'), findsNothing);
    expect(find.text('TRILHAS'), findsNothing);
  });

  testWidgets('falha/offline sem cópia: esconde em silêncio', (t) async {
    serve(fail: true);
    await pump(t);
    expect(find.text('Trilhas de estudo'), findsNothing);
    expect(find.text('TRILHAS'), findsNothing);
  });

  testWidgets('com trilhas e nada a continuar: atalho Explorar', (t) async {
    serve(hasTracks: true);
    await pump(t);
    expect(find.text('Trilhas de estudo'), findsOneWidget);
  });

  testWidgets('concluída com etapas novas volta ao Continuar', (t) async {
    serve(data: _continue, hasTracks: true);
    await pump(t);
    expect(find.text('TRILHAS'), findsOneWidget);
    expect(find.text('Continue estudando'), findsNothing);
    expect(find.text('4 de 5 etapas · 1 etapa nova'), findsOneWidget);
    // O título é o atalho para a lista completa (sem botão "Ver trilhas").
    expect(find.text('Ver trilhas'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(SectionEyebrow),
        matching: find.byType(GestureDetector),
      ),
      findsOneWidget,
    );
  });

  testWidgets('continuar sem trilhas publicadas: título sem atalho', (t) async {
    serve(data: _continue);
    await pump(t);
    expect(find.text('TRILHAS'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SectionEyebrow),
        matching: find.byType(GestureDetector),
      ),
      findsNothing,
    );
  });

  testWidgets('fonte 2.0: título da trilha ganha linhas em vez de cortar', (
    t,
  ) async {
    serve(data: _continue, hasTracks: true);
    await t.pumpApp(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: const Scaffold(body: LearningHomeSection()),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.widget<Text>(find.text('Trilha T')).maxLines, 4);
  });
}
