import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/practice/presentation/widgets/practice_cards.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  testWidgets('o herói mostra o número real como protagonista', (tester) async {
    await tester.pumpApp(
      Scaffold(
        body: PracticeHero(
          icon: Icons.bolt_rounded,
          eyebrow: 'Revisar erros',
          value: 239,
          unit: 'questões para revisar',
          body: 'Transforme seus erros em aprendizado.',
          cta: 'Revisar agora',
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Revisar erros'), findsOneWidget);
    expect(find.textContaining('239'), findsOneWidget);
    expect(find.textContaining('questões para revisar'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
  });

  testWidgets('herói de erros sem tagline é mais baixo e mantém o essencial', (
    tester,
  ) async {
    Widget hero({String? body}) => Scaffold(
      body: SingleChildScrollView(
        child: PracticeHero(
          key: ValueKey(body),
          icon: Icons.published_with_changes_rounded,
          eyebrow: 'Revisar erros',
          value: 154,
          unit: 'questões para revisar',
          body: body,
          cta: 'Revisar agora',
          onTap: () {},
        ),
      ),
    );
    await tester.pumpApp(hero(body: 'Transforme seus erros em aprendizado.'));
    final withBody = tester.getSize(find.byType(PracticeHero)).height;
    await tester.pumpApp(hero());
    final without = tester.getSize(find.byType(PracticeHero)).height;
    expect(without, lessThan(withBody));
    expect(without, lessThan(72));
    expect(find.text('Revisar erros'), findsOneWidget);
    expect(find.textContaining('154'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.textContaining('Transforme'), findsNothing);
  });

  testWidgets('o herói sem número usa o título', (tester) async {
    await tester.pumpApp(
      Scaffold(
        body: PracticeHero(
          icon: Icons.bolt_rounded,
          eyebrow: 'Prática rápida',
          title: 'Treine agora',
          body: 'Questões variadas.',
          cta: 'Começar',
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Treine agora'), findsOneWidget);
  });

  testWidgets('o tile responde ao toque', (tester) async {
    var taps = 0;
    await tester.pumpApp(
      Scaffold(
        body: PracticeTile(
          icon: Icons.style_rounded,
          title: 'Flashcards',
          subtitle: 'Revisão espaçada',

          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Flashcards'));
    expect(taps, 1);
  });
}
