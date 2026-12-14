import 'package:aura/features/flashcards/domain/flashcard_models.dart';
import 'package:aura/features/flashcards/domain/flashcard_sm2.dart';
import 'package:aura/features/flashcards/domain/flashcard_summary.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_cubit.dart';
import 'package:aura/features/flashcards/presentation/flashcard_session_page.dart';
import 'package:aura/features/learning/presentation/theory/widgets/theory_markdown.dart';
import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../helpers/pump_app.dart';

class _Session extends MockCubit<FlashcardSessionState>
    implements FlashcardSessionCubit {}

void main() {
  const card = Flashcard(
    id: 'FC-synthetic',
    nodeId: 'fixture',
    subject: 'fixture',
    front: 'SYNTHETIC FRONT',
    back: 'SYNTHETIC BACK',
    schedule: FlashcardSchedule(),
    requestedLocaleServed: true,
  );
  testWidgets('answer hidden before reveal; rating buttons after reveal', (
    tester,
  ) async {
    final cubit = _Session();
    when(() => cubit.reveal()).thenAnswer((_) async {});
    whenListen(
      cubit,
      const Stream<FlashcardSessionState>.empty(),
      initialState: const FlashcardSessionActive(
        card: card,
        index: 0,
        total: 1,
      ),
    );
    await tester.pumpApp(
      BlocProvider<FlashcardSessionCubit>.value(
        value: cubit,
        child: const FlashcardSessionPage(),
      ),
    );
    expect(find.byType(TheoryMarkdown), findsOneWidget);
    expect(find.text('Revelar resposta'), findsOneWidget);
    await tester.tap(find.text('Revelar resposta'));
    verify(() => cubit.reveal()).called(1);
    when(() => cubit.state).thenReturn(
      const FlashcardSessionActive(
        card: card,
        index: 0,
        total: 1,
        revealed: true,
      ),
    );
    await tester.pumpApp(
      BlocProvider<FlashcardSessionCubit>.value(
        value: cubit,
        child: const FlashcardSessionPage(key: ValueKey('revealed')),
      ),
    );
    expect(find.byType(TheoryMarkdown), findsNWidgets(2));
    expect(find.textContaining('Errei'), findsOneWidget);
    expect(find.textContaining('Fácil'), findsOneWidget);
  });
  testWidgets('empty state has no card body', (tester) async {
    final cubit = _Session();
    whenListen(
      cubit,
      const Stream<FlashcardSessionState>.empty(),
      initialState: const FlashcardSessionEmpty(
        FlashcardEmptyReason.dailyLimit,
        newAvailable: 5,
      ),
    );
    await tester.pumpApp(
      BlocProvider<FlashcardSessionCubit>.value(
        value: cubit,
        child: const FlashcardSessionPage(),
      ),
    );
    expect(find.text('Meta diária de novos cartões atingida'), findsOneWidget);
    expect(find.byType(TheoryMarkdown), findsNothing);
  });
}
