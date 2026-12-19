import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aura/features/practice/presentation/widgets/practice_cards.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  testWidgets('o herÃ³i mostra o nÃºmero real como protagonista', (
    tester,
  ) async {
    await tester.pumpApp(
      Scaffold(
        body: PracticeHero(
          icon: Icons.bolt_rounded,
          eyebrow: 'Revisar erros',
          value: 239,
          unit: 'questÃµes para revisar',
          body: 'Transforme seus erros em aprendizado.',
          cta: 'Revisar agora',
          onTap: () {},
        ),
      ),
    );
    expect(find.text('239'), findsOneWidget);
    expect(find.text('questÃµes para revisar'), findsOneWidget);
    expect(find.text('Revisar agora'), findsOneWidget);
  });

  testWidgets(
    'herÃ³i de erros sem tagline Ã© mais baixo e mantÃ©m o essencial',
    (tester) async {
      Widget hero({String? body}) => Scaffold(
        body: SingleChildScrollView(
          child: PracticeHero(
            key: ValueKey(body),
            icon: Icons.published_with_changes_rounded,
            eyebrow: 'Revisar erros',
            value: 154,
            unit: 'questÃµes para revisar',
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
      expect(without, lessThan(withBody - 15));
      expect(find.text('REVISAR ERROS'), findsOneWidget);
      expect(find.text('154'), findsOneWidget);
      expect(find.text('Revisar agora'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
      expect(find.textContaining('Transforme'), findsNothing);
    },
  );

  testWidgets('o herÃ³i sem nÃºmero usa o tÃ­tulo', (tester) async {
    await tester.pumpApp(
      Scaffold(
        body: PracticeHero(
          icon: Icons.bolt_rounded,
          eyebrow: 'PrÃ¡tica rÃ¡pida',
          title: 'Treine agora',
          body: 'QuestÃµes variadas.',
          cta: 'ComeÃ§ar',
          onTap: () {},
        ),
      ),
    );
    expect(find.text('Treine agora'), findsOneWidget);
    expect(find.text('ComeÃ§ar'), findsOneWidget);
  });

  testWidgets('o tile responde ao toque', (tester) async {
    var taps = 0;
    await tester.pumpApp(
      Scaffold(
        body: PracticeTile(
          icon: Icons.style_rounded,
          title: 'Flashcards',
          subtitle: 'RevisÃ£o espaÃ§ada',

          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Flashcards'));
    expect(taps, 1);
  });
}
